variable "aws_region" {
  description = "Région AWS du déploiement"
  type        = string
  default     = "us-east-1"
}

variable "allowed_account_ids" {
  description = "ID des comptes AWS autorisés pour ce déploiement. null désactive la restriction."
  type        = list(string)
  default     = null
}

variable "allowed_emails" {
  description = "Adresses autorisées à se connecter. Les autres adresses ne permettent ni l’inscription ni la connexion."
  type        = list(string)

  validation {
    condition     = length(var.allowed_emails) > 0
    error_message = "Indiquez au moins une adresse de connexion dans allowed_emails."
  }

  validation {
    condition     = alltrue([for e in var.allowed_emails : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", e))])
    error_message = "Saisissez une adresse valide dans allowed_emails (par exemple name@example.ac.jp)."
  }

  validation {
    condition     = alltrue([for e in var.allowed_emails : !endswith(lower(e), "@example.com")])
    error_message = "Remplacez l’adresse d’exemple (@example.com) dans allowed_emails par la vôtre."
  }

  validation {
    condition     = length(distinct([for e in var.allowed_emails : lower(e)])) == length(var.allowed_emails)
    error_message = "Supprimez les doublons dans allowed_emails."
  }
}

variable "project_name" {
  description = "Nom de projet pour les préfixes de ressources et les étiquettes (minuscules ASCII, chiffres et tirets)"
  type        = string
  default     = "simplechat"

  validation {
    condition     = can(regex("^[a-z0-9-]{3,20}$", var.project_name))
    error_message = "Pour project_name, utilisez de 3 à 20 minuscules, chiffres ou tirets."
  }
}

variable "model_id" {
  description = "ID du modèle Bedrock invoqué par Lambda (ID du profil d’inférence)"
  type        = string
  default     = "us.amazon.nova-lite-v1:0"
}

# Dispositif temporaire pour le cours 07. Ne l’utilisez pas pour le projet final.
# Le rôle partagé est supprimé après la date limite du devoir.
variable "shared_bedrock_role_arn" {
  description = "Rôle Bedrock partagé utilisé par Lambda si Bedrock est indisponible sur ce compte (laisser vide pour le désactiver)"
  type        = string
  default     = "arn:aws:iam::801829805030:role/simplechat-shared-bedrock"
}

variable "lambda_timeout_seconds" {
  description = "Délai maximal de la Lambda de chat en secondes"
  type        = number
  default     = 30
}

variable "log_retention_days" {
  description = "Durée de conservation des journaux Lambda dans CloudWatch Logs, en jours"
  type        = number
  default     = 7
}
