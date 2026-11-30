I'll write the OpenTofu project and the Lambda code.

I wrote the OpenTofu project and the Lambda code, but I haven't run `tofu plan` or `apply`, so expect to fix small things on first run.

**How it works**

1. Each GCP service account gets its own AWS Secrets Manager secret (`gcp-sa-keys/<name>`). It starts with a placeholder that holds only the service account email.
2. Secrets Manager's native rotation calls one Lambda on a schedule (default 30 days) and once immediately on apply. The Lambda follows the standard four steps:
   - **createSecret:** creates a new GCP key and stores it as `AWSPENDING`.
   - **setSecret:** does nothing, because GCP keys are active as soon as they exist.
   - **testSecret:** authenticates with the new key, retrying while it propagates.
   - **finishSecret:** promotes the new key to `AWSCURRENT` and deletes old GCP keys.
3. The Lambda has no stored GCP credential. Its AWS role is trusted through GCP Workload Identity Federation to impersonate a "rotator" service account. That account has `roles/iam.serviceAccountKeyAdmin` only on the target service accounts, not project-wide. The federation provider only accepts that one Lambda role.
4. Pruning keeps the new key and the previous key (`AWSPREVIOUS`) valid, so consumers have one full rotation period to pick up the new key. The Lambda deletes any other user-managed keys on that service account.

**Files**

- `gcp.tf`: APIs, rotator service account, key-admin bindings, Workload Identity pool and AWS provider, impersonation binding.
- `aws.tf`: secrets, placeholder versions, Lambda packaging and role, rotation schedule.
- `lambda/rotate.py`: the rotation handler.
- `variables.tf`, `versions.tf`, `outputs.tf`, `terraform.tfvars.example`: inputs, providers and outputs.

**To deploy**

```bash
cd gcp-key-rotation
cp terraform.tfvars.example terraform.tfvars   # edit project + service accounts
gcloud auth application-default login
tofu init && tofu apply
```

You need `pip` and Python on the machine running `tofu`, because the Lambda dependencies (`google-auth`, `requests`) are built locally into the zip.

**Things to check**

- **Org policy:** if `constraints/iam.disableServiceAccountKeyCreation` is enforced, key creation will fail. You need an exception for these service accounts.
- **Dedicated service accounts:** pruning deletes all other user-managed keys on the service account, so don't point it at accounts that have manually issued keys.
- **Consumers:** applications should read the secret at runtime (the `AWSCURRENT` version) rather than caching the key for longer than your rotation period.
- **Encryption:** the secrets use the default AWS key. For a customer-managed KMS key, add `kms_key_id` to the secret and `kms:Decrypt` and `kms:GenerateDataKey` to the Lambda role.
- **Alerts:** add a CloudWatch alarm on the Lambda's `Errors` metric so a failed rotation doesn't go unnoticed.

I added SNS alerting in alerts.tf. It's untested like the rest, and variables.tf, outputs.tf and terraform.tfvars.example were updated to match.

What it adds

SNS topic: <name_prefix>-alerts, with email subscriptions from the new alert_emails variable. Each address has to click the AWS confirmation link before it receives anything.
Failed-rotation rule: an EventBridge rule catches Secrets Manager's RotationFailed event for your managed secrets and sends a short message naming the secret. This rule works on the default event bus with no CloudTrail trail of your own.
Lambda error alarm: a CloudWatch alarm fires on any Lambda error. It covers crashes and timeouts that may never produce a RotationFailed event.
Stale-rotation alarm: this fires if the Lambda hasn't been invoked at all for rotation_days + 2 days. It catches a disabled schedule or a broken permission, where there's no error to alert on.
Success notice (optional): set notify_on_success = true if you want an email for each successful rotation. It's off by default to avoid noise.

Only the Lambda error alarm is likely to fire on a normal Lambda failure, and the RotationFailed event can fire alongside it for the same incident, so you may get two emails.


