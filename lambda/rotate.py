"""
AWS Secrets Manager rotation Lambda for GCP service account keys.

Auth to GCP: AWS Lambda role -> Workload Identity Federation -> impersonate rotator SA.
Steps follow the standard Secrets Manager contract:
createSecret / setSecret / testSecret / finishSecret
"""
import base64
import json
import logging
import os
import time

import boto3
from google.auth import aws as google_aws
from google.auth.exceptions import RefreshError
from google.auth.transport.requests import AuthorizedSession, Request
from google.oauth2 import service_account

logger = logging.getLogger()
logger.setLevel(logging.INFO)

sm = boto3.client("secretsmanager")
IAM_API = "https://iam.googleapis.com/v1"
SCOPES = ["https://www.googleapis.com/auth/cloud-platform"]


def _gcp_session() -> AuthorizedSession:
    info = json.loads(os.environ["GCP_WIF_CONFIG"])
    creds = google_aws.Credentials.from_info(info, scopes=SCOPES)
    return AuthorizedSession(creds)


def _get(arn, stage, version_id=None):
    kwargs = {"SecretId": arn, "VersionStage": stage}
    if version_id:
        kwargs["VersionId"] = version_id
    return json.loads(sm.get_secret_value(**kwargs)["SecretString"])


def lambda_handler(event, context):
    arn = event["SecretId"]
    token = event["ClientRequestToken"]
    step = event["Step"]

    meta = sm.describe_secret(SecretId=arn)
    if not meta.get("RotationEnabled"):
        raise ValueError(f"Rotation not enabled for {arn}")

    stages = meta["VersionIdsToStages"]
    if token not in stages:
        raise ValueError(f"Version {token} has no stage for {arn}")
    if "AWSCURRENT" in stages[token]:
        logger.info("Version already AWSCURRENT, nothing to do")
        return
    if "AWSPENDING" not in stages[token]:
        raise ValueError(f"Version {token} not staged AWSPENDING")

    {
        "createSecret": create_secret,
        "setSecret": set_secret,
        "testSecret": test_secret,
        "finishSecret": finish_secret,
    }[step](arn, token)


def create_secret(arn, token):
    current = _get(arn, "AWSCURRENT")
    try:
        _get(arn, "AWSPENDING", token)
        logger.info("AWSPENDING already exists")
        return
    except sm.exceptions.ResourceNotFoundException:
        pass

    email = current["client_email"]
    resp = _gcp_session().post(
        f"{IAM_API}/projects/-/serviceAccounts/{email}/keys",
        json={
            "privateKeyType": "TYPE_GOOGLE_CREDENTIALS_FILE",
            "keyAlgorithm": "KEY_ALG_RSA_2048",
        },
    )
    resp.raise_for_status()
    key_json = base64.b64decode(resp.json()["privateKeyData"]).decode()

    sm.put_secret_value(
        SecretId=arn,
        ClientRequestToken=token,
        SecretString=key_json,
        VersionStages=["AWSPENDING"],
    )
    logger.info("Created new key for %s", email)


def set_secret(arn, token):
    # Nothing to do: GCP keys are active as soon as they are created.
    pass


def test_secret(arn, token):
    pending = _get(arn, "AWSPENDING", token)
    creds = service_account.Credentials.from_service_account_info(pending, scopes=SCOPES)
    # New keys can take a few seconds to propagate
    for attempt in range(6):
        try:
            creds.refresh(Request())
            logger.info("New key authenticated successfully")
            return
        except RefreshError as exc:
            logger.warning("Auth attempt %d failed: %s", attempt + 1, exc)
            time.sleep(5 * (attempt + 1))
    raise RuntimeError("New GCP key failed validation")


def finish_secret(arn, token):
    meta = sm.describe_secret(SecretId=arn)
    current_version = next(v for v, s in meta["VersionIdsToStages"].items() if "AWSCURRENT" in s)
    if current_version == token:
        return

    sm.update_secret_version_stage(
        SecretId=arn,
        VersionStage="AWSCURRENT",
        MoveToVersionId=token,
        RemoveFromVersionId=current_version,
    )
    logger.info("Promoted %s to AWSCURRENT", token)

    if os.environ.get("PRUNE_OLD_KEYS", "true").lower() == "true":
        _prune(arn)


def _prune(arn):
    """Keep the new key and the previous key (grace period); delete other user-managed keys."""
    new = _get(arn, "AWSCURRENT")
    keep = {new["private_key_id"]}
    try:
        keep.add(_get(arn, "AWSPREVIOUS")["private_key_id"])
    except sm.exceptions.ResourceNotFoundException:
        pass

    session = _gcp_session()
    email = new["client_email"]
    resp = session.get(f"{IAM_API}/projects/-/serviceAccounts/{email}/keys", params={"keyTypes": "USER_MANAGED"})
    resp.raise_for_status()

    for key in resp.json().get("keys", []):
        key_id = key["name"].rsplit("/", 1)[-1]
        if key_id not in keep:
            session.delete(f"{IAM_API}/{key['name']}").raise_for_status()
            logger.info("Deleted old key %s for %s", key_id, email)
