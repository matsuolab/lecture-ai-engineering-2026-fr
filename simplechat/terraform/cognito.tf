# ------------------------------------------------------------
# Authentification : groupe d’utilisateurs Amazon Cognito
# ------------------------------------------------------------
resource "aws_cognito_user_pool" "chatbot" {
  name = "${var.project_name}-user-pool"

  # Utiliser les adresses e-mail pour la connexion.
  username_attributes      = ["email"]
  auto_verified_attributes = ["email"]

  # Désactiver l’inscription autonome.
  # Créer les utilisateurs avec aws_cognito_user uniquement pour les adresses de allowed_emails.
  admin_create_user_config {
    allow_admin_create_user_only = true

    # E-mail d’invitation (le mot de passe temporaire expire après sept jours par défaut)
    invite_message_template {
      email_subject = "simplechat: temporary password"
      email_message = "Your username is {username} and temporary password is {####}"
      sms_message   = "Your username is {username} and temporary password is {####}"
    }
  }

  password_policy {
    minimum_length    = 8
    require_lowercase = true
    require_uppercase = true
    require_numbers   = true
    require_symbols   = false
  }

  # Lorsque l’adresse e-mail utilisée pour la connexion change,
  # conserver l’ancienne adresse active jusqu’à la validation de la nouvelle.
  user_attribute_update_settings {
    attributes_require_verification_before_update = ["email"]
  }

  account_recovery_setting {
    recovery_mechanism {
      name     = "verified_email"
      priority = 1
    }
  }

  verification_message_template {
    default_email_option = "CONFIRM_WITH_CODE"
    email_subject        = "Verify your new account"
    email_message        = "The verification code to your new account is {####}"
  }

  schema {
    name                = "email"
    attribute_data_type = "String"
    required            = true
    mutable             = true

    string_attribute_constraints {
      min_length = 0
      max_length = 2048
    }
  }
}

# Utilisateurs autorisés (allowed_emails dans terraform.tfvars)
# Cognito envoie au nouvel utilisateur une invitation avec un mot de passe temporaire.
# L’utilisateur choisit un nouveau mot de passe à sa première connexion.
# Garder les mots de passe hors de Terraform, car ils seraient conservés en clair dans l’état.
resource "aws_cognito_user" "allowed" {
  count = length(var.allowed_emails)

  user_pool_id             = aws_cognito_user_pool.chatbot.id
  username                 = var.allowed_emails[count.index]
  desired_delivery_mediums = ["EMAIL"]

  attributes = {
    email          = var.allowed_emails[count.index]
    email_verified = true
  }
}

resource "aws_cognito_user_pool_client" "chatbot" {
  name         = "${var.project_name}-client"
  user_pool_id = aws_cognito_user_pool.chatbot.id

  generate_secret = false # Les clients web (SPA) n’utilisent pas de secret client.

  # L’interface se connecte avec Amplify et SRP.
  # Laisser l’authentification directe par mot de passe (USER_PASSWORD_AUTH) désactivée.
  # L’interface hébergée de Cognito et OAuth ne sont pas utilisés.
  explicit_auth_flows = [
    "ALLOW_USER_SRP_AUTH",
    "ALLOW_REFRESH_TOKEN_AUTH",
  ]
  supported_identity_providers = ["COGNITO"]

  # Ne pas indiquer si l’utilisateur existe en cas d’échec de connexion.
  # Cela empêche les tiers de vérifier quelles adresses sont inscrites.
  prevent_user_existence_errors = "ENABLED"

  # Cognito exige l’attribut email. Le conserver parmi les attributs modifiables.
  # user_attribute_update_settings régit la modification de cet attribut.
  read_attributes  = ["email", "email_verified", "name", "phone_number"]
  write_attributes = ["email", "name", "phone_number"]
}
