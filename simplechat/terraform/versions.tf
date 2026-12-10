# Figer les versions de Terraform et des fournisseurs qu’il utilise pour gérer les ressources cloud.
# Les versions de fournisseurs retenues sont consignées dans .terraform.lock.hcl et partagées via Git.
terraform {
  required_version = ">= 1.10.0, < 2.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.73"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.8"
    }
  }

  # L’état relie la configuration aux ressources réelles et est conservé
  # dans un compartiment S3 de votre compte AWS. Il survit à la suppression du Codespace.
  # Renseignez le compartiment et les autres valeurs dans backend.hcl puis chargez-le ainsi :
  #   terraform init -backend-config=backend.hcl
  # scripts/setup-state-bucket.sh crée backend.hcl.
  # use_lockfile = true utilise un fichier de verrou S3 pour éviter les opérations simultanées.
  backend "s3" {}
}
