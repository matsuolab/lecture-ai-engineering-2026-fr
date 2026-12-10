output "aws_account_id" {
  description = "ID du compte AWS de déploiement (à masquer si besoin avant de le partager)"
  value       = data.aws_caller_identity.current.account_id
}

output "aws_region" {
  description = "Région de déploiement"
  value       = data.aws_region.current.region
}

output "cloudfront_url" {
  description = "URL publique de l’application (CloudFront)"
  value       = "https://${aws_cloudfront_distribution.website.domain_name}"
}

output "api_gateway_url" {
  description = "URL du stage API Gateway"
  value       = "${aws_api_gateway_stage.prod.invoke_url}/"
}

output "chat_api_endpoint" {
  description = "URL de l’API de chat utilisée par l’interface"
  value       = local.chat_api_endpoint
}

output "model_id" {
  description = "ID du modèle Bedrock invoqué par Lambda"
  value       = var.model_id
}

output "chat_lambda_function_name" {
  description = "Nom de la fonction Lambda de chat pour les journaux et les tests"
  value       = aws_lambda_function.chat.function_name
}

output "user_pool_id" {
  description = "ID du groupe d’utilisateurs Cognito"
  value       = aws_cognito_user_pool.chatbot.id
}

output "user_pool_client_id" {
  description = "ID du client du groupe d’utilisateurs Cognito"
  value       = aws_cognito_user_pool_client.chatbot.id
}

output "website_bucket_name" {
  description = "Nom du compartiment S3 des fichiers de l’interface"
  value       = aws_s3_bucket.website.bucket
}

output "cloudfront_distribution_id" {
  description = "ID de la distribution CloudFront pour l’invalidation du cache et autres opérations"
  value       = aws_cloudfront_distribution.website.id
}
