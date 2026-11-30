resource "aws_sns_topic" "alerts" {
  name = "${var.name_prefix}-alerts"
}

resource "aws_sns_topic_subscription" "email" {
  for_each  = toset(var.alert_emails)
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = each.value
}

data "aws_iam_policy_document" "alerts_topic" {
  statement {
    sid       = "AllowEventBridgePublish"
    actions   = ["sns:Publish"]
    resources = [aws_sns_topic.alerts.arn]
    principals {
      type        = "Service"
      identifiers = ["events.amazonaws.com"]
    }
  }

  statement {
    sid       = "AllowCloudWatchAlarmsPublish"
    actions   = ["sns:Publish"]
    resources = [aws_sns_topic.alerts.arn]
    principals {
      type        = "Service"
      identifiers = ["cloudwatch.amazonaws.com"]
    }
    condition {
      test     = "StringEquals"
      variable = "aws:SourceAccount"
      values   = [data.aws_caller_identity.current.account_id]
    }
  }
}

resource "aws_sns_topic_policy" "alerts" {
  arn    = aws_sns_topic.alerts.arn
  policy = data.aws_iam_policy_document.alerts_topic.json
}

# 1) Secrets Manager reports a failed rotation (any of the managed secrets)
resource "aws_cloudwatch_event_rule" "rotation_failed" {
  name        = "${var.name_prefix}-rotation-failed"
  description = "GCP SA key rotation failed"
  event_pattern = jsonencode({
    source        = ["aws.secretsmanager"]
    "detail-type" = ["AWS Service Event via CloudTrail"]
    detail = {
      eventName = ["RotationFailed"]
      additionalEventData = {
        SecretId = [for s in aws_secretsmanager_secret.sa_key : s.arn]
      }
    }
  })
}

resource "aws_cloudwatch_event_target" "rotation_failed" {
  rule      = aws_cloudwatch_event_rule.rotation_failed.name
  target_id = "sns"
  arn       = aws_sns_topic.alerts.arn

  input_transformer {
    input_paths = {
      secret = "$.detail.additionalEventData.SecretId"
      time   = "$.time"
    }
    input_template = "\"GCP SA key rotation FAILED for <secret> at <time>. Check CloudWatch logs for ${var.name_prefix}.\""
  }
}

# 2) Optional success notice
resource "aws_cloudwatch_event_rule" "rotation_succeeded" {
  count       = var.notify_on_success ? 1 : 0
  name        = "${var.name_prefix}-rotation-succeeded"
  description = "GCP SA key rotation succeeded"
  event_pattern = jsonencode({
    source        = ["aws.secretsmanager"]
    "detail-type" = ["AWS Service Event via CloudTrail"]
    detail = {
      eventName = ["RotationSucceeded"]
      additionalEventData = {
        SecretId = [for s in aws_secretsmanager_secret.sa_key : s.arn]
      }
    }
  })
}

resource "aws_cloudwatch_event_target" "rotation_succeeded" {
  count     = var.notify_on_success ? 1 : 0
  rule      = aws_cloudwatch_event_rule.rotation_succeeded[0].name
  target_id = "sns"
  arn       = aws_sns_topic.alerts.arn

  input_transformer {
    input_paths = {
      secret = "$.detail.additionalEventData.SecretId"
      time   = "$.time"
    }
    input_template = "\"GCP SA key rotation succeeded for <secret> at <time>.\""
  }
}

# 3) Catches Lambda crashes/timeouts that never reach Secrets Manager's own event
resource "aws_cloudwatch_metric_alarm" "lambda_errors" {
  alarm_name          = "${var.name_prefix}-lambda-errors"
  namespace           = "AWS/Lambda"
  metric_name         = "Errors"
  dimensions          = { FunctionName = aws_lambda_function.rotator.function_name }
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 0
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"
  alarm_description   = "Rotation Lambda raised an error"
  alarm_actions       = [aws_sns_topic.alerts.arn]
}

# 4) Safety net: no rotation has happened for longer than expected.
#    Fires if the Lambda hasn't been invoked at all within rotation_days + 2 days.
resource "aws_cloudwatch_metric_alarm" "rotation_stale" {
  alarm_name          = "${var.name_prefix}-rotation-stale"
  namespace           = "AWS/Lambda"
  metric_name         = "Invocations"
  dimensions          = { FunctionName = aws_lambda_function.rotator.function_name }
  statistic           = "Sum"
  period              = 86400
  evaluation_periods  = var.rotation_days + 2
  datapoints_to_alarm = var.rotation_days + 2
  threshold           = 1
  comparison_operator = "LessThanThreshold"
  treat_missing_data  = "breaching"
  alarm_description   = "Rotation Lambda has not run within the expected window"
  alarm_actions       = [aws_sns_topic.alerts.arn]
}
