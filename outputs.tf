output "secret_arns" {
  value = { for k, s in aws_secretsmanager_secret.sa_key : k => s.arn }
}

output "lambda_name" {
  value = aws_lambda_function.rotator.function_name
}

output "rotator_service_account" {
  value = google_service_account.rotator.email
}

output "wif_provider" {
  value = google_iam_workload_identity_pool_provider.aws.name
}

output "alerts_topic_arn" {
  value = aws_sns_topic.alerts.arn
}