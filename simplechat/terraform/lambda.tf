# ------------------------------------------------------------
# Backend de l’application : AWS Lambda (lambda/index.py)
# ------------------------------------------------------------
locals {
  chat_function_name = "${var.project_name}-chat"
}

# Rôle d’exécution endossé par Lambda
data "aws_iam_policy_document" "lambda_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["lambda.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "chat_lambda" {
  name               = "${var.project_name}-chat-lambda-role"
  assume_role_policy = data.aws_iam_policy_document.lambda_assume_role.json
}

# Autorisation d’écrire dans CloudWatch Logs (politique gérée par AWS)
resource "aws_iam_role_policy_attachment" "chat_lambda_basic" {
  role       = aws_iam_role.chat_lambda.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# Autorisation d’invoquer le modèle Bedrock
data "aws_iam_policy_document" "chat_lambda_bedrock" {
  statement {
    actions = [
      "bedrock:InvokeModel",
      "bedrock:InvokeModelWithResponseStream",
    ]
    resources = ["*"]
  }

  # Autorisation d’endosser le rôle Bedrock partagé, utilisé temporairement pour le cours 07.
  dynamic "statement" {
    for_each = var.shared_bedrock_role_arn == "" ? [] : [var.shared_bedrock_role_arn]
    content {
      actions   = ["sts:AssumeRole"]
      resources = [statement.value]
    }
  }
}

resource "aws_iam_role_policy" "chat_lambda_bedrock" {
  name   = "bedrock-invoke"
  role   = aws_iam_role.chat_lambda.id
  policy = data.aws_iam_policy_document.chat_lambda_bedrock.json
}

# Gérer le groupe de journaux dans Terraform et définir sa durée de conservation.
# Un groupe créé automatiquement par Lambda subsisterait après terraform destroy.
resource "aws_cloudwatch_log_group" "chat_lambda" {
  name              = "/aws/lambda/${local.chat_function_name}"
  retention_in_days = var.log_retention_days
}

# Compresser le dossier lambda/ dans une archive ZIP.
data "archive_file" "chat_lambda" {
  type        = "zip"
  source_dir  = "${path.module}/../lambda"
  output_path = "${path.module}/.build/chat_lambda.zip"
  excludes    = ["__pycache__"]
}

resource "aws_lambda_function" "chat" {
  function_name = local.chat_function_name
  role          = aws_iam_role.chat_lambda.arn

  runtime     = "python3.14"
  handler     = "index.lambda_handler"
  timeout     = var.lambda_timeout_seconds
  memory_size = 128

  filename         = data.archive_file.chat_lambda.output_path
  source_code_hash = data.archive_file.chat_lambda.output_base64sha256

  environment {
    variables = {
      MODEL_ID                = var.model_id
      SHARED_BEDROCK_ROLE_ARN = var.shared_bedrock_role_arn
    }
  }

  depends_on = [
    aws_iam_role_policy_attachment.chat_lambda_basic,
    aws_iam_role_policy.chat_lambda_bedrock,
    aws_cloudwatch_log_group.chat_lambda,
  ]
}
