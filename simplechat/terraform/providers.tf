provider "aws" {
  region = var.aws_region

  # Empêcher Terraform de déployer les ressources sur un compte non prévu.
  # Si terraform.tfvars indique l’ID de votre compte AWS, Terraform refuse
  # plan et apply avec les identifiants d’un autre compte.
  allowed_account_ids = var.allowed_account_ids

  # Étiquettes appliquées à toutes les ressources créées par ce fournisseur
  default_tags {
    tags = {
      Project     = var.project_name
      Environment = "Dev"
      ManagedBy   = "Terraform"
    }
  }
}

# Sources de données du compte et de la région de déploiement
data "aws_caller_identity" "current" {}
data "aws_region" "current" {}
