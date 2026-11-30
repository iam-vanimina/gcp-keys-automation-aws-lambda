variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "gcp_project_id" {
  type        = string
  description = "GCP project that owns the service accounts whose keys are rotated."
  default     = "ambient-isotope-466812-a6"
}

variable "gcp_region" {
  type    = string
  default = "asia-south1"
}

variable "name_prefix" {
  type    = string
  default = "gcp-sa-key-rotator"
}

variable "name_prefix_aws" {
  type    = string
  default = "aws-sa-key-rotator"
}


variable "target_service_accounts" {
  type        = map(string)
  description = "Logical name => existing GCP service account ID (the part before @). Use dedicated SAs: old keys not in the keep-set are pruned."
  # example: { app1 = "app1-sa", etl = "etl-sa" }
  default = {
  app1 = "venkat-test@ambient-isotope-466812-a6.iam.gserviceaccount.com"
  #etl  = "etl-sa"
}
}

variable "rotation_days" {
  type    = number
  default = 30
}

variable "prune_old_keys" {
  type        = bool
  default     = true
  description = "After rotation keep only the new key and the previous key; delete other user-managed keys in GCP."
}

variable "log_retention_days" {
  type    = number
  default = 30
}

variable "alert_emails" {
  type        = list(string)
  default     = []
  description = "Email addresses subscribed to rotation alerts (each must confirm the SNS subscription)."
}

variable "notify_on_success" {
  type        = bool
  default     = false
  description = "Also send a notification when a rotation succeeds."
}