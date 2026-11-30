data "google_project" "this" {}

data "aws_caller_identity" "current" {}

locals {
  lambda_role_name = "${var.name_prefix}-lambda"
  pool_id          = "${var.name_prefix_aws}-pool"
  provider_id      = "aws-provider"
}

resource "google_project_service" "apis" {
  for_each = toset([
    "iam.googleapis.com",
    "iamcredentials.googleapis.com",
    "sts.googleapis.com",
  ])
  service            = each.value
  disable_on_destroy = false
}

# Existing service accounts whose keys will be rotated
data "google_service_account" "target" {
  for_each   = var.target_service_accounts
  account_id = each.value
}

# Identity the Lambda impersonates in GCP (no long-lived GCP credential in AWS)
resource "google_service_account" "rotator" {
  account_id   = "${var.name_prefix}"
  display_name = "AWS Lambda SA key rotator"
  depends_on   = [google_project_service.apis]
}

# Least privilege: key admin only on the target SAs, not project-wide
resource "google_service_account_iam_member" "rotator_key_admin" {
  for_each           = data.google_service_account.target
  service_account_id = each.value.name
  role               = "roles/iam.serviceAccountKeyAdmin"
  member             = "serviceAccount:${google_service_account.rotator.email}"
}

resource "google_iam_workload_identity_pool" "aws" {
  workload_identity_pool_id = local.pool_id
  display_name              = "AWS key rotation"
  depends_on                = [google_project_service.apis]
}

resource "google_iam_workload_identity_pool_provider" "aws" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.aws.workload_identity_pool_id
  workload_identity_pool_provider_id = local.provider_id

  aws {
    account_id = data.aws_caller_identity.current.account_id
  }

  attribute_mapping = {
    "google.subject"     = "assertion.arn"
    "attribute.aws_role" = "assertion.arn.contains('assumed-role') ? assertion.arn.extract('{account_arn}assumed-role/') + 'assumed-role/' + assertion.arn.extract('assumed-role/{role_name}/') : assertion.arn"
  }

  # Only this Lambda's execution role can authenticate
  attribute_condition = "assertion.arn.startsWith('arn:aws:sts::${data.aws_caller_identity.current.account_id}:assumed-role/${local.lambda_role_name}/')"
}

# Allow the AWS role to impersonate the rotator SA
resource "google_service_account_iam_member" "wif_impersonation" {
  service_account_id = google_service_account.rotator.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.aws.name}/attribute.aws_role/arn:aws:sts::${data.aws_caller_identity.current.account_id}:assumed-role/${local.lambda_role_name}"
}

locals {
  # External-account credential config consumed by google-auth inside Lambda
  wif_config = jsonencode({
    type                              = "external_account"
    audience                          = "//iam.googleapis.com/${google_iam_workload_identity_pool_provider.aws.name}"
    subject_token_type                = "urn:ietf:params:aws:token-type:aws4_request"
    service_account_impersonation_url = "https://iamcredentials.googleapis.com/v1/projects/-/serviceAccounts/${google_service_account.rotator.email}:generateAccessToken"
    token_url                         = "https://sts.googleapis.com/v1/token"
    credential_source = {
      environment_id                 = "aws1"
      regional_cred_verification_url = "https://sts.{region}.amazonaws.com?Action=GetCallerIdentity&Version=2011-06-15"
    }
  })
}
