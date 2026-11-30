# ---------- Secrets (one per GCP service account) ----------
resource "aws_secretsmanager_secret" "sa_key" {
  for_each                = data.google_service_account.target
  name                    = "gcp-sa-keys/${each.key}"
  description             = "Rotating key for ${each.value.email}"
  recovery_window_in_days = 7
}

# Placeholder so the rotation Lambda knows which SA to rotate.
# The first rotation (rotate_immediately) replaces it with a real key.
resource "aws_secretsmanager_secret_version" "placeholder" {
  for_each  = aws_secretsmanager_secret.sa_key
  secret_id = each.value.id
  secret_string = jsonencode({
    type           = "service_account"
    project_id     = var.gcp_project_id
    client_email   = data.google_service_account.target[each.key].email
    private_key_id = "placeholder-pending-first-rotation"
  })

  lifecycle {
    ignore_changes = [secret_string]
  }
}

# ---------- Lambda packaging ----------
resource "terraform_data" "build" {
  triggers_replace = [
    filesha256("${path.module}/lambda/rotate.py"),
    filesha256("${path.module}/lambda/requirements.txt")
  ]

  provisioner "local-exec" {
    command = <<-EOT
      rm -rf ${path.module}/build && mkdir -p ${path.module}/build
      pip install -q -r ${path.module}/lambda/requirements.txt -t ${path.module}/build \
        --platform manylinux2014_x86_64 --implementation cp --python-version 3.12 --only-binary=:all:
      cp ${path.module}/lambda/rotate.py ${path.module}/build/
    EOT
  }
}

data "archive_file" "lambda" {
  type        = "zip"
  source_dir  = "${path.module}/build"
  output_path = "${path.module}/rotator.zip"
  depends_on  = [terraform_data.build]
}

# ---------- IAM for Lambda ----------
data "aws_iam_policy_document" "assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "lambda" {
  name               = local.lambda_role_name # must match the WIF attribute condition
  assume_role_policy = data.aws_iam_policy_document.assume.json
}

resource "aws_iam_role_policy_attachment" "basic" {
  role       = aws_iam_role.lambda.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

data "aws_iam_policy_document" "secrets" {
  statement {
    actions = [
      "secretsmanager:DescribeSecret",
      "secretsmanager:GetSecretValue",
      "secretsmanager:PutSecretValue",
      "secretsmanager:UpdateSecretVersionStage",
    ]
    resources = [for s in aws_secretsmanager_secret.sa_key : s.arn]
  }
}

resource "aws_iam_role_policy" "secrets" {
  name   = "secrets-access"
  role   = aws_iam_role.lambda.id
  policy = data.aws_iam_policy_document.secrets.json
}

# ---------- Lambda ----------
resource "aws_cloudwatch_log_group" "lambda" {
  name              = "/aws/lambda/${var.name_prefix}"
  retention_in_days = var.log_retention_days
}

resource "aws_lambda_function" "rotator" {
  function_name    = var.name_prefix
  role             = aws_iam_role.lambda.arn
  runtime          = "python3.12"
  architectures    = ["x86_64"]
  handler          = "rotate.lambda_handler"
  filename         = data.archive_file.lambda.output_path
  source_code_hash = data.archive_file.lambda.output_base64sha256
  timeout          = 120
  memory_size      = 256

  environment {
    variables = {
      GCP_WIF_CONFIG = local.wif_config
      PRUNE_OLD_KEYS = tostring(var.prune_old_keys)
    }
  }

  depends_on = [aws_cloudwatch_log_group.lambda, aws_iam_role_policy_attachment.basic]
}

resource "aws_lambda_permission" "secretsmanager" {
  statement_id   = "AllowSecretsManagerInvoke"
  action         = "lambda:InvokeFunction"
  function_name  = aws_lambda_function.rotator.function_name
  principal      = "secretsmanager.amazonaws.com"
  source_account = data.aws_caller_identity.current.account_id
}

# ---------- Rotation schedule ----------
resource "aws_secretsmanager_secret_rotation" "sa_key" {
  for_each            = aws_secretsmanager_secret.sa_key
  secret_id           = each.value.id
  rotation_lambda_arn = aws_lambda_function.rotator.arn
  rotate_immediately  = true

  rotation_rules {
    automatically_after_days = var.rotation_days
  }

  depends_on = [
    aws_lambda_permission.secretsmanager,
    aws_secretsmanager_secret_version.placeholder,
    google_service_account_iam_member.rotator_key_admin,
    google_service_account_iam_member.wif_impersonation,
  ]
}
