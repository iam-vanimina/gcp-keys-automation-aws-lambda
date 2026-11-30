

<img width="592" height="244" alt="image" src="https://github.com/user-attachments/assets/7d6de47c-cf14-44a8-ab04-edf58719a516" />


<img width="661" height="361" alt="image" src="https://github.com/user-attachments/assets/3ecee131-be2e-4419-a3dc-a705b8b33fc9" />


```
venka@Think-VVRAM MINGW64 /c/gcp/gcp-keys-automation-aws-lambda (main)
$ tofu plan
data.google_project.this: Reading...
data.google_service_account.target["app1"]: Reading...
data.google_service_account.target["app1"]: Read complete after 0s [id=projects/ambient-isotope-466812-a6/serviceAccounts/venkat-test@ambient-isotope-466812-a6.iam.gserviceaccount.com]
data.aws_iam_policy_document.assume: Reading...
data.aws_caller_identity.current: Reading...
data.aws_iam_policy_document.assume: Read complete after 0s [id=2690255455]
data.aws_caller_identity.current: Read complete after 1s [id=606075279204]
data.google_project.this: Read complete after 3s [id=projects/ambient-isotope-466812-a6]

OpenTofu used the selected providers to generate the following execution plan. Resource actions are indicated with the following symbols:
  + create
 <= read (data resources)

OpenTofu will perform the following actions:

  # data.archive_file.lambda will be read during apply
  # (depends on a resource or a module with changes pending)
 <= data "archive_file" "lambda" {
      + id                  = (known after apply)
      + output_base64sha256 = (known after apply)
      + output_base64sha512 = (known after apply)
      + output_md5          = (known after apply)
      + output_path         = "./rotator.zip"
      + output_sha          = (known after apply)
      + output_sha256       = (known after apply)
      + output_sha512       = (known after apply)
      + output_size         = (known after apply)
      + source_dir          = "./build"
      + type                = "zip"
    }

  # data.aws_iam_policy_document.alerts_topic will be read during apply
  # (config refers to values not yet known)
 <= data "aws_iam_policy_document" "alerts_topic" {
      + id            = (known after apply)
      + json          = (known after apply)
      + minified_json = (known after apply)

      + statement {
          + actions   = [
              + "sns:Publish",
            ]
          + resources = [
              + (known after apply),
            ]
          + sid       = "AllowEventBridgePublish"

          + principals {
              + identifiers = [
                  + "events.amazonaws.com",
                ]
              + type        = "Service"
            }
        }
      + statement {
          + actions   = [
              + "sns:Publish",
            ]
          + resources = [
              + (known after apply),
            ]
          + sid       = "AllowCloudWatchAlarmsPublish"

          + condition {
              + test     = "StringEquals"
              + values   = [
                  + "606075279204",
                ]
              + variable = "aws:SourceAccount"
            }

          + principals {
              + identifiers = [
                  + "cloudwatch.amazonaws.com",
                ]
              + type        = "Service"
            }
        }
    }

  # data.aws_iam_policy_document.secrets will be read during apply
  # (config refers to values not yet known)
 <= data "aws_iam_policy_document" "secrets" {
      + id            = (known after apply)
      + json          = (known after apply)
      + minified_json = (known after apply)

      + statement {
          + actions   = [
              + "secretsmanager:DescribeSecret",
              + "secretsmanager:GetSecretValue",
              + "secretsmanager:PutSecretValue",
              + "secretsmanager:UpdateSecretVersionStage",
            ]
          + resources = [
              + (known after apply),
            ]
        }
    }

  # aws_cloudwatch_event_rule.rotation_failed will be created
  + resource "aws_cloudwatch_event_rule" "rotation_failed" {
      + arn            = (known after apply)
      + description    = "GCP SA key rotation failed"
      + event_bus_name = "default"
      + event_pattern  = (known after apply)
      + force_destroy  = false
      + id             = (known after apply)
      + name           = "gcp-sa-key-rotator-rotation-failed"
      + name_prefix    = (known after apply)
      + tags_all       = (known after apply)
    }

  # aws_cloudwatch_event_target.rotation_failed will be created
  + resource "aws_cloudwatch_event_target" "rotation_failed" {
      + arn            = (known after apply)
      + event_bus_name = "default"
      + force_destroy  = false
      + id             = (known after apply)
      + rule           = "gcp-sa-key-rotator-rotation-failed"
      + target_id      = "sns"

      + input_transformer {
          + input_paths    = {
              + "secret" = "$.detail.additionalEventData.SecretId"
              + "time"   = "$.time"
            }
          + input_template = "\"GCP SA key rotation FAILED for <secret> at <time>. Check CloudWatch logs for gcp-sa-key-rotator.\""
        }
    }

  # aws_cloudwatch_log_group.lambda will be created
  + resource "aws_cloudwatch_log_group" "lambda" {
      + arn               = (known after apply)
      + id                = (known after apply)
      + log_group_class   = (known after apply)
      + name              = "/aws/lambda/gcp-sa-key-rotator"
      + name_prefix       = (known after apply)
      + retention_in_days = 30
      + skip_destroy      = false
      + tags_all          = (known after apply)
    }

  # aws_cloudwatch_metric_alarm.lambda_errors will be created
  + resource "aws_cloudwatch_metric_alarm" "lambda_errors" {
      + actions_enabled                       = true
      + alarm_actions                         = (known after apply)
      + alarm_description                     = "Rotation Lambda raised an error"
      + alarm_name                            = "gcp-sa-key-rotator-lambda-errors"
      + arn                                   = (known after apply)
      + comparison_operator                   = "GreaterThanThreshold"
      + dimensions                            = {
          + "FunctionName" = "gcp-sa-key-rotator"
        }
      + evaluate_low_sample_count_percentiles = (known after apply)
      + evaluation_periods                    = 1
      + id                                    = (known after apply)
      + metric_name                           = "Errors"
      + namespace                             = "AWS/Lambda"
      + period                                = 300
      + statistic                             = "Sum"
      + tags_all                              = (known after apply)
      + threshold                             = 0
      + treat_missing_data                    = "notBreaching"
    }

  # aws_cloudwatch_metric_alarm.rotation_stale will be created
  + resource "aws_cloudwatch_metric_alarm" "rotation_stale" {
      + actions_enabled                       = true
      + alarm_actions                         = (known after apply)
      + alarm_description                     = "Rotation Lambda has not run within the expected window"
      + alarm_name                            = "gcp-sa-key-rotator-rotation-stale"
      + arn                                   = (known after apply)
      + comparison_operator                   = "LessThanThreshold"
      + datapoints_to_alarm                   = 32
      + dimensions                            = {
          + "FunctionName" = "gcp-sa-key-rotator"
        }
      + evaluate_low_sample_count_percentiles = (known after apply)
      + evaluation_periods                    = 32
      + id                                    = (known after apply)
      + metric_name                           = "Invocations"
      + namespace                             = "AWS/Lambda"
      + period                                = 86400
      + statistic                             = "Sum"
      + tags_all                              = (known after apply)
      + threshold                             = 1
      + treat_missing_data                    = "breaching"
    }

  # aws_iam_role.lambda will be created
  + resource "aws_iam_role" "lambda" {
      + arn                   = (known after apply)
      + assume_role_policy    = jsonencode(
            {
              + Statement = [
                  + {
                      + Action    = "sts:AssumeRole"
                      + Effect    = "Allow"
                      + Principal = {
                          + Service = "lambda.amazonaws.com"
                        }
                    },
                ]
              + Version   = "2012-10-17"
            }
        )
      + create_date           = (known after apply)
      + force_detach_policies = false
      + id                    = (known after apply)
      + managed_policy_arns   = (known after apply)
      + max_session_duration  = 3600
      + name                  = "gcp-sa-key-rotator-lambda"
      + name_prefix           = (known after apply)
      + path                  = "/"
      + tags_all              = (known after apply)
      + unique_id             = (known after apply)

      + inline_policy (known after apply)
    }

  # aws_iam_role_policy.secrets will be created
  + resource "aws_iam_role_policy" "secrets" {
      + id          = (known after apply)
      + name        = "secrets-access"
      + name_prefix = (known after apply)
      + policy      = (known after apply)
      + role        = (known after apply)
    }

  # aws_iam_role_policy_attachment.basic will be created
  + resource "aws_iam_role_policy_attachment" "basic" {
      + id         = (known after apply)
      + policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
      + role       = "gcp-sa-key-rotator-lambda"
    }

  # aws_lambda_function.rotator will be created
  + resource "aws_lambda_function" "rotator" {
      + architectures                  = [
          + "x86_64",
        ]
      + arn                            = (known after apply)
      + code_sha256                    = (known after apply)
      + filename                       = "./rotator.zip"
      + function_name                  = "gcp-sa-key-rotator"
      + handler                        = "rotate.lambda_handler"
      + id                             = (known after apply)
      + invoke_arn                     = (known after apply)
      + last_modified                  = (known after apply)
      + memory_size                    = 256
      + package_type                   = "Zip"
      + publish                        = false
      + qualified_arn                  = (known after apply)
      + qualified_invoke_arn           = (known after apply)
      + reserved_concurrent_executions = -1
      + role                           = (known after apply)
      + runtime                        = "python3.12"
      + signing_job_arn                = (known after apply)
      + signing_profile_version_arn    = (known after apply)
      + skip_destroy                   = false
      + source_code_hash               = (known after apply)
      + source_code_size               = (known after apply)
      + tags_all                       = (known after apply)
      + timeout                        = 120
      + version                        = (known after apply)

      + environment {
          + variables = (known after apply)
        }

      + ephemeral_storage (known after apply)

      + logging_config (known after apply)

      + tracing_config (known after apply)
    }

  # aws_lambda_permission.secretsmanager will be created
  + resource "aws_lambda_permission" "secretsmanager" {
      + action              = "lambda:InvokeFunction"
      + function_name       = "gcp-sa-key-rotator"
      + id                  = (known after apply)
      + principal           = "secretsmanager.amazonaws.com"
      + source_account      = "606075279204"
      + statement_id        = "AllowSecretsManagerInvoke"
      + statement_id_prefix = (known after apply)
    }

  # aws_secretsmanager_secret.sa_key["app1"] will be created
  + resource "aws_secretsmanager_secret" "sa_key" {
      + arn                            = (known after apply)
      + description                    = "Rotating key for venkat-test@ambient-isotope-466812-a6.iam.gserviceaccount.com"
      + force_overwrite_replica_secret = false
      + id                             = (known after apply)
      + name                           = "gcp-sa-keys/app1"
      + name_prefix                    = (known after apply)
      + policy                         = (known after apply)
      + recovery_window_in_days        = 7
      + tags_all                       = (known after apply)

      + replica (known after apply)
    }

  # aws_secretsmanager_secret_rotation.sa_key["app1"] will be created
  + resource "aws_secretsmanager_secret_rotation" "sa_key" {
      + id                  = (known after apply)
      + rotate_immediately  = true
      + rotation_enabled    = (known after apply)
      + rotation_lambda_arn = (known after apply)
      + secret_id           = (known after apply)

      + rotation_rules {
          + automatically_after_days = 30
        }
    }

  # aws_secretsmanager_secret_version.placeholder["app1"] will be created
  + resource "aws_secretsmanager_secret_version" "placeholder" {
      + arn                  = (known after apply)
      + has_secret_string_wo = (known after apply)
      + id                   = (known after apply)
      + secret_id            = (known after apply)
      + secret_string        = (sensitive value)
      + secret_string_wo     = (write-only attribute)
      + version_id           = (known after apply)
      + version_stages       = (known after apply)
    }

  # aws_sns_topic.alerts will be created
  + resource "aws_sns_topic" "alerts" {
      + arn                         = (known after apply)
      + beginning_archive_time      = (known after apply)
      + content_based_deduplication = false
      + fifo_throughput_scope       = (known after apply)
      + fifo_topic                  = false
      + id                          = (known after apply)
      + name                        = "gcp-sa-key-rotator-alerts"
      + name_prefix                 = (known after apply)
      + owner                       = (known after apply)
      + policy                      = (known after apply)
      + signature_version           = (known after apply)
      + tags_all                    = (known after apply)
      + tracing_config              = (known after apply)
    }

  # aws_sns_topic_policy.alerts will be created
  + resource "aws_sns_topic_policy" "alerts" {
      + arn    = (known after apply)
      + id     = (known after apply)
      + owner  = (known after apply)
      + policy = (known after apply)
    }

  # google_iam_workload_identity_pool.aws will be created
  + resource "google_iam_workload_identity_pool" "aws" {
      + display_name              = "AWS key rotation"
      + id                        = (known after apply)
      + name                      = (known after apply)
      + project                   = "ambient-isotope-466812-a6"
      + state                     = (known after apply)
      + workload_identity_pool_id = "aws-sa-key-rotator-pool"
    }

  # google_iam_workload_identity_pool_provider.aws will be created
  + resource "google_iam_workload_identity_pool_provider" "aws" {
      + attribute_condition                = "assertion.arn.startsWith('arn:aws:sts::606075279204:assumed-role/gcp-sa-key-rotator-lambda/')"
      + attribute_mapping                  = {
          + "attribute.aws_role" = "assertion.arn.contains('assumed-role') ? assertion.arn.extract('{account_arn}assumed-role/') + 'assumed-role/' + assertion.arn.extract('assumed-role/{role_name}/') : assertion.arn"
          + "google.subject"     = "assertion.arn"
        }
      + id                                 = (known after apply)
      + name                               = (known after apply)
      + project                            = "ambient-isotope-466812-a6"
      + state                              = (known after apply)
      + workload_identity_pool_id          = "aws-sa-key-rotator-pool"
      + workload_identity_pool_provider_id = "aws-provider"

      + aws {
          + account_id = "606075279204"
        }
    }

  # google_project_service.apis["iam.googleapis.com"] will be created
  + resource "google_project_service" "apis" {
      + disable_on_destroy = false
      + id                 = (known after apply)
      + project            = "ambient-isotope-466812-a6"
      + service            = "iam.googleapis.com"
    }

  # google_project_service.apis["iamcredentials.googleapis.com"] will be created
  + resource "google_project_service" "apis" {
      + disable_on_destroy = false
      + id                 = (known after apply)
      + project            = "ambient-isotope-466812-a6"
      + service            = "iamcredentials.googleapis.com"
    }

  # google_project_service.apis["sts.googleapis.com"] will be created
  + resource "google_project_service" "apis" {
      + disable_on_destroy = false
      + id                 = (known after apply)
      + project            = "ambient-isotope-466812-a6"
      + service            = "sts.googleapis.com"
    }

  # google_service_account.rotator will be created
  + resource "google_service_account" "rotator" {
      + account_id   = "gcp-sa-key-rotator"
      + disabled     = false
      + display_name = "AWS Lambda SA key rotator"
      + email        = "gcp-sa-key-rotator@ambient-isotope-466812-a6.iam.gserviceaccount.com"
      + id           = (known after apply)
      + member       = "serviceAccount:gcp-sa-key-rotator@ambient-isotope-466812-a6.iam.gserviceaccount.com"
      + name         = (known after apply)
      + project      = "ambient-isotope-466812-a6"
      + unique_id    = (known after apply)
    }

  # google_service_account_iam_member.rotator_key_admin["app1"] will be created
  + resource "google_service_account_iam_member" "rotator_key_admin" {
      + etag               = (known after apply)
      + id                 = (known after apply)
      + member             = "serviceAccount:gcp-sa-key-rotator@ambient-isotope-466812-a6.iam.gserviceaccount.com"
      + role               = "roles/iam.serviceAccountKeyAdmin"
      + service_account_id = "projects/ambient-isotope-466812-a6/serviceAccounts/venkat-test@ambient-isotope-466812-a6.iam.gserviceaccount.com"
    }

  # google_service_account_iam_member.wif_impersonation will be created
  + resource "google_service_account_iam_member" "wif_impersonation" {
      + etag               = (known after apply)
      + id                 = (known after apply)
      + member             = (known after apply)
      + role               = "roles/iam.workloadIdentityUser"
      + service_account_id = (known after apply)
    }

  # terraform_data.build will be created
  + resource "terraform_data" "build" {
      + id               = (known after apply)
      + triggers_replace = [
          + "39ea71fd4f99c55e75e20bb7547683f33f92a1be7c9a787cef02406b15f99b2d",
          + "a741cd116e30f31ffd062268f9ca467590cf9fec276f5a80e5b96246e2791cb3",
        ]
    }

Plan: 24 to add, 0 to change, 0 to destroy.

Changes to Outputs:
  + alerts_topic_arn        = (known after apply)
  + lambda_name             = "gcp-sa-key-rotator"
  + rotator_service_account = "gcp-sa-key-rotator@ambient-isotope-466812-a6.iam.gserviceaccount.com"
  + secret_arns             = {
      + app1 = (known after apply)
    }
  + wif_provider            = (known after apply)

───────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────

Note: You didn't use the -out option to save this plan, so OpenTofu can't guarantee to take exactly these actions if you run "tofu apply" now.

venka@Think-VVRAM MINGW64 /c/gcp/gcp-keys-automation-aws-lambda (main)
$


```

```
venka@Think-VVRAM MINGW64 /c/gcp/gcp-keys-automation-aws-lambda (main)
$ tofu apply
data.aws_caller_identity.current: Reading...
data.aws_iam_policy_document.assume: Reading...
data.aws_iam_policy_document.assume: Read complete after 0s [id=2690255455]
data.aws_caller_identity.current: Read complete after 0s [id=606075279204]
data.google_service_account.target["app1"]: Reading...
data.google_project.this: Reading...
data.google_service_account.target["app1"]: Read complete after 2s [id=projects/ambient-isotope-466812-a6/serviceAccounts/venkat-test@ambient-isotope-466812-a6.iam.gserviceaccount.com]
data.google_project.this: Read complete after 3s [id=projects/ambient-isotope-466812-a6]

OpenTofu used the selected providers to generate the following execution plan. Resource actions are indicated with the following symbols:
  + create
 <= read (data resources)

OpenTofu will perform the following actions:

  # data.archive_file.lambda will be read during apply
  # (depends on a resource or a module with changes pending)
 <= data "archive_file" "lambda" {
      + id                  = (known after apply)
      + output_base64sha256 = (known after apply)
      + output_base64sha512 = (known after apply)
      + output_md5          = (known after apply)
      + output_path         = "./rotator.zip"
      + output_sha          = (known after apply)
      + output_sha256       = (known after apply)
      + output_sha512       = (known after apply)
      + output_size         = (known after apply)
      + source_dir          = "./build"
      + type                = "zip"
    }

  # data.aws_iam_policy_document.alerts_topic will be read during apply
  # (config refers to values not yet known)
 <= data "aws_iam_policy_document" "alerts_topic" {
      + id            = (known after apply)
      + json          = (known after apply)
      + minified_json = (known after apply)

      + statement {
          + actions   = [
              + "sns:Publish",
            ]
          + resources = [
              + (known after apply),
            ]
          + sid       = "AllowEventBridgePublish"

          + principals {
              + identifiers = [
                  + "events.amazonaws.com",
                ]
              + type        = "Service"
            }
        }
      + statement {
          + actions   = [
              + "sns:Publish",
            ]
          + resources = [
              + (known after apply),
            ]
          + sid       = "AllowCloudWatchAlarmsPublish"

          + condition {
              + test     = "StringEquals"
              + values   = [
                  + "606075279204",
                ]
              + variable = "aws:SourceAccount"
            }

          + principals {
              + identifiers = [
                  + "cloudwatch.amazonaws.com",
                ]
              + type        = "Service"
            }
        }
    }

  # data.aws_iam_policy_document.secrets will be read during apply
  # (config refers to values not yet known)
 <= data "aws_iam_policy_document" "secrets" {
      + id            = (known after apply)
      + json          = (known after apply)
      + minified_json = (known after apply)

      + statement {
          + actions   = [
              + "secretsmanager:DescribeSecret",
              + "secretsmanager:GetSecretValue",
              + "secretsmanager:PutSecretValue",
              + "secretsmanager:UpdateSecretVersionStage",
            ]
          + resources = [
              + (known after apply),
            ]
        }
    }

  # aws_cloudwatch_event_rule.rotation_failed will be created
  + resource "aws_cloudwatch_event_rule" "rotation_failed" {
      + arn            = (known after apply)
      + description    = "GCP SA key rotation failed"
      + event_bus_name = "default"
      + event_pattern  = (known after apply)
      + force_destroy  = false
      + id             = (known after apply)
      + name           = "gcp-sa-key-rotator-rotation-failed"
      + name_prefix    = (known after apply)
      + tags_all       = (known after apply)
    }

  # aws_cloudwatch_event_target.rotation_failed will be created
  + resource "aws_cloudwatch_event_target" "rotation_failed" {
      + arn            = (known after apply)
      + event_bus_name = "default"
      + force_destroy  = false
      + id             = (known after apply)
      + rule           = "gcp-sa-key-rotator-rotation-failed"
      + target_id      = "sns"

      + input_transformer {
          + input_paths    = {
              + "secret" = "$.detail.additionalEventData.SecretId"
              + "time"   = "$.time"
            }
          + input_template = "\"GCP SA key rotation FAILED for <secret> at <time>. Check CloudWatch logs for gcp-sa-key-rotator.\""
        }
    }

  # aws_cloudwatch_log_group.lambda will be created
  + resource "aws_cloudwatch_log_group" "lambda" {
      + arn               = (known after apply)
      + id                = (known after apply)
      + log_group_class   = (known after apply)
      + name              = "/aws/lambda/gcp-sa-key-rotator"
      + name_prefix       = (known after apply)
      + retention_in_days = 30
      + skip_destroy      = false
      + tags_all          = (known after apply)
    }

  # aws_cloudwatch_metric_alarm.lambda_errors will be created
  + resource "aws_cloudwatch_metric_alarm" "lambda_errors" {
      + actions_enabled                       = true
      + alarm_actions                         = (known after apply)
      + alarm_description                     = "Rotation Lambda raised an error"
      + alarm_name                            = "gcp-sa-key-rotator-lambda-errors"
      + arn                                   = (known after apply)
      + comparison_operator                   = "GreaterThanThreshold"
      + dimensions                            = {
          + "FunctionName" = "gcp-sa-key-rotator"
        }
      + evaluate_low_sample_count_percentiles = (known after apply)
      + evaluation_periods                    = 1
      + id                                    = (known after apply)
      + metric_name                           = "Errors"
      + namespace                             = "AWS/Lambda"
      + period                                = 300
      + statistic                             = "Sum"
      + tags_all                              = (known after apply)
      + threshold                             = 0
      + treat_missing_data                    = "notBreaching"
    }

  # aws_cloudwatch_metric_alarm.rotation_stale will be created
  + resource "aws_cloudwatch_metric_alarm" "rotation_stale" {
      + actions_enabled                       = true
      + alarm_actions                         = (known after apply)
      + alarm_description                     = "Rotation Lambda has not run within the expected window"
      + alarm_name                            = "gcp-sa-key-rotator-rotation-stale"
      + arn                                   = (known after apply)
      + comparison_operator                   = "LessThanThreshold"
      + datapoints_to_alarm                   = 32
      + dimensions                            = {
          + "FunctionName" = "gcp-sa-key-rotator"
        }
      + evaluate_low_sample_count_percentiles = (known after apply)
      + evaluation_periods                    = 32
      + id                                    = (known after apply)
      + metric_name                           = "Invocations"
      + namespace                             = "AWS/Lambda"
      + period                                = 86400
      + statistic                             = "Sum"
      + tags_all                              = (known after apply)
      + threshold                             = 1
      + treat_missing_data                    = "breaching"
    }

  # aws_iam_role.lambda will be created
  + resource "aws_iam_role" "lambda" {
      + arn                   = (known after apply)
      + assume_role_policy    = jsonencode(
            {
              + Statement = [
                  + {
                      + Action    = "sts:AssumeRole"
                      + Effect    = "Allow"
                      + Principal = {
                          + Service = "lambda.amazonaws.com"
                        }
                    },
                ]
              + Version   = "2012-10-17"
            }
        )
      + create_date           = (known after apply)
      + force_detach_policies = false
      + id                    = (known after apply)
      + managed_policy_arns   = (known after apply)
      + max_session_duration  = 3600
      + name                  = "gcp-sa-key-rotator-lambda"
      + name_prefix           = (known after apply)
      + path                  = "/"
      + tags_all              = (known after apply)
      + unique_id             = (known after apply)

      + inline_policy (known after apply)
    }

  # aws_iam_role_policy.secrets will be created
  + resource "aws_iam_role_policy" "secrets" {
      + id          = (known after apply)
      + name        = "secrets-access"
      + name_prefix = (known after apply)
      + policy      = (known after apply)
      + role        = (known after apply)
    }

  # aws_iam_role_policy_attachment.basic will be created
  + resource "aws_iam_role_policy_attachment" "basic" {
      + id         = (known after apply)
      + policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
      + role       = "gcp-sa-key-rotator-lambda"
    }

  # aws_lambda_function.rotator will be created
  + resource "aws_lambda_function" "rotator" {
      + architectures                  = [
          + "x86_64",
        ]
      + arn                            = (known after apply)
      + code_sha256                    = (known after apply)
      + filename                       = "./rotator.zip"
      + function_name                  = "gcp-sa-key-rotator"
      + handler                        = "rotate.lambda_handler"
      + id                             = (known after apply)
      + invoke_arn                     = (known after apply)
      + last_modified                  = (known after apply)
      + memory_size                    = 256
      + package_type                   = "Zip"
      + publish                        = false
      + qualified_arn                  = (known after apply)
      + qualified_invoke_arn           = (known after apply)
      + reserved_concurrent_executions = -1
      + role                           = (known after apply)
      + runtime                        = "python3.12"
      + signing_job_arn                = (known after apply)
      + signing_profile_version_arn    = (known after apply)
      + skip_destroy                   = false
      + source_code_hash               = (known after apply)
      + source_code_size               = (known after apply)
      + tags_all                       = (known after apply)
      + timeout                        = 120
      + version                        = (known after apply)

      + environment {
          + variables = (known after apply)
        }

      + ephemeral_storage (known after apply)

      + logging_config (known after apply)

      + tracing_config (known after apply)
    }

  # aws_lambda_permission.secretsmanager will be created
  + resource "aws_lambda_permission" "secretsmanager" {
      + action              = "lambda:InvokeFunction"
      + function_name       = "gcp-sa-key-rotator"
      + id                  = (known after apply)
      + principal           = "secretsmanager.amazonaws.com"
      + source_account      = "606075279204"
      + statement_id        = "AllowSecretsManagerInvoke"
      + statement_id_prefix = (known after apply)
    }

  # aws_secretsmanager_secret.sa_key["app1"] will be created
  + resource "aws_secretsmanager_secret" "sa_key" {
      + arn                            = (known after apply)
      + description                    = "Rotating key for venkat-test@ambient-isotope-466812-a6.iam.gserviceaccount.com"
      + force_overwrite_replica_secret = false
      + id                             = (known after apply)
      + name                           = "gcp-sa-keys/app1"
      + name_prefix                    = (known after apply)
      + policy                         = (known after apply)
      + recovery_window_in_days        = 7
      + tags_all                       = (known after apply)

      + replica (known after apply)
    }

  # aws_secretsmanager_secret_rotation.sa_key["app1"] will be created
  + resource "aws_secretsmanager_secret_rotation" "sa_key" {
      + id                  = (known after apply)
      + rotate_immediately  = true
      + rotation_enabled    = (known after apply)
      + rotation_lambda_arn = (known after apply)
      + secret_id           = (known after apply)

      + rotation_rules {
          + automatically_after_days = 30
        }
    }

  # aws_secretsmanager_secret_version.placeholder["app1"] will be created
  + resource "aws_secretsmanager_secret_version" "placeholder" {
      + arn                  = (known after apply)
      + has_secret_string_wo = (known after apply)
      + id                   = (known after apply)
      + secret_id            = (known after apply)
      + secret_string        = (sensitive value)
      + secret_string_wo     = (write-only attribute)
      + version_id           = (known after apply)
      + version_stages       = (known after apply)
    }

  # aws_sns_topic.alerts will be created
  + resource "aws_sns_topic" "alerts" {
      + arn                         = (known after apply)
      + beginning_archive_time      = (known after apply)
      + content_based_deduplication = false
      + fifo_throughput_scope       = (known after apply)
      + fifo_topic                  = false
      + id                          = (known after apply)
      + name                        = "gcp-sa-key-rotator-alerts"
      + name_prefix                 = (known after apply)
      + owner                       = (known after apply)
      + policy                      = (known after apply)
      + signature_version           = (known after apply)
      + tags_all                    = (known after apply)
      + tracing_config              = (known after apply)
    }

  # aws_sns_topic_policy.alerts will be created
  + resource "aws_sns_topic_policy" "alerts" {
      + arn    = (known after apply)
      + id     = (known after apply)
      + owner  = (known after apply)
      + policy = (known after apply)
    }

  # google_iam_workload_identity_pool.aws will be created
  + resource "google_iam_workload_identity_pool" "aws" {
      + display_name              = "AWS key rotation"
      + id                        = (known after apply)
      + name                      = (known after apply)
      + project                   = "ambient-isotope-466812-a6"
      + state                     = (known after apply)
      + workload_identity_pool_id = "aws-sa-key-rotator-pool"
    }

  # google_iam_workload_identity_pool_provider.aws will be created
  + resource "google_iam_workload_identity_pool_provider" "aws" {
      + attribute_condition                = "assertion.arn.startsWith('arn:aws:sts::606075279204:assumed-role/gcp-sa-key-rotator-lambda/')"
      + attribute_mapping                  = {
          + "attribute.aws_role" = "assertion.arn.contains('assumed-role') ? assertion.arn.extract('{account_arn}assumed-role/') + 'assumed-role/' + assertion.arn.extract('assumed-role/{role_name}/') : assertion.arn"
          + "google.subject"     = "assertion.arn"
        }
      + id                                 = (known after apply)
      + name                               = (known after apply)
      + project                            = "ambient-isotope-466812-a6"
      + state                              = (known after apply)
      + workload_identity_pool_id          = "aws-sa-key-rotator-pool"
      + workload_identity_pool_provider_id = "aws-provider"

      + aws {
          + account_id = "606075279204"
        }
    }

  # google_project_service.apis["iam.googleapis.com"] will be created
  + resource "google_project_service" "apis" {
      + disable_on_destroy = false
      + id                 = (known after apply)
      + project            = "ambient-isotope-466812-a6"
      + service            = "iam.googleapis.com"
    }

  # google_project_service.apis["iamcredentials.googleapis.com"] will be created
  + resource "google_project_service" "apis" {
      + disable_on_destroy = false
      + id                 = (known after apply)
      + project            = "ambient-isotope-466812-a6"
      + service            = "iamcredentials.googleapis.com"
    }

  # google_project_service.apis["sts.googleapis.com"] will be created
  + resource "google_project_service" "apis" {
      + disable_on_destroy = false
      + id                 = (known after apply)
      + project            = "ambient-isotope-466812-a6"
      + service            = "sts.googleapis.com"
    }

  # google_service_account.rotator will be created
  + resource "google_service_account" "rotator" {
      + account_id   = "gcp-sa-key-rotator"
      + disabled     = false
      + display_name = "AWS Lambda SA key rotator"
      + email        = "gcp-sa-key-rotator@ambient-isotope-466812-a6.iam.gserviceaccount.com"
      + id           = (known after apply)
      + member       = "serviceAccount:gcp-sa-key-rotator@ambient-isotope-466812-a6.iam.gserviceaccount.com"
      + name         = (known after apply)
      + project      = "ambient-isotope-466812-a6"
      + unique_id    = (known after apply)
    }

  # google_service_account_iam_member.rotator_key_admin["app1"] will be created
  + resource "google_service_account_iam_member" "rotator_key_admin" {
      + etag               = (known after apply)
      + id                 = (known after apply)
      + member             = "serviceAccount:gcp-sa-key-rotator@ambient-isotope-466812-a6.iam.gserviceaccount.com"
      + role               = "roles/iam.serviceAccountKeyAdmin"
      + service_account_id = "projects/ambient-isotope-466812-a6/serviceAccounts/venkat-test@ambient-isotope-466812-a6.iam.gserviceaccount.com"
    }

  # google_service_account_iam_member.wif_impersonation will be created
  + resource "google_service_account_iam_member" "wif_impersonation" {
      + etag               = (known after apply)
      + id                 = (known after apply)
      + member             = (known after apply)
      + role               = "roles/iam.workloadIdentityUser"
      + service_account_id = (known after apply)
    }

  # terraform_data.build will be created
  + resource "terraform_data" "build" {
      + id               = (known after apply)
      + triggers_replace = [
          + "39ea71fd4f99c55e75e20bb7547683f33f92a1be7c9a787cef02406b15f99b2d",
          + "a741cd116e30f31ffd062268f9ca467590cf9fec276f5a80e5b96246e2791cb3",
        ]
    }

Plan: 24 to add, 0 to change, 0 to destroy.

Changes to Outputs:
  + alerts_topic_arn        = (known after apply)
  + lambda_name             = "gcp-sa-key-rotator"
  + rotator_service_account = "gcp-sa-key-rotator@ambient-isotope-466812-a6.iam.gserviceaccount.com"
  + secret_arns             = {
      + app1 = (known after apply)
    }
  + wif_provider            = (known after apply)

Do you want to perform these actions?
  OpenTofu will perform the actions described above.
  Only 'yes' will be accepted to approve.

  Enter a value: yes

```
