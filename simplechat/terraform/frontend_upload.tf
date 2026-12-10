# ------------------------------------------------------------
# Téléverser les fichiers de l’interface.
#   Exécutez d’abord npm run build dans frontend/ pour générer frontend/build.
# ------------------------------------------------------------
locals {
  frontend_build_dir = "${path.module}/../frontend/build"
  index_html_path    = "${local.frontend_build_dir}/index.html"

  # Lister les fichiers compilés, sauf index.html et config.js, traités séparément.
  frontend_files = setsubtract(fileset(local.frontend_build_dir, "**"), ["index.html", "config.js"])

  # Déterminer Content-Type à partir de l’extension.
  content_types = {
    html  = "text/html"
    js    = "application/javascript"
    css   = "text/css"
    json  = "application/json"
    map   = "application/json"
    txt   = "text/plain"
    ico   = "image/x-icon"
    png   = "image/png"
    jpg   = "image/jpeg"
    jpeg  = "image/jpeg"
    gif   = "image/gif"
    svg   = "image/svg+xml"
    webp  = "image/webp"
    woff  = "font/woff"
    woff2 = "font/woff2"
  }
}

# Mettre normalement en cache les fichiers JS et CSS compilés, leurs noms comportant une empreinte.
resource "aws_s3_object" "frontend" {
  for_each = local.frontend_files

  bucket       = aws_s3_bucket.website.id
  key          = each.value
  source       = "${local.frontend_build_dir}/${each.value}"
  etag         = filemd5("${local.frontend_build_dir}/${each.value}")
  content_type = lookup(local.content_types, lower(element(split(".", each.value), length(split(".", each.value)) - 1)), "application/octet-stream")
}

# Insérer une balise script pour charger config.js avant de téléverser index.html.
resource "aws_s3_object" "index_html" {
  bucket        = aws_s3_bucket.website.id
  key           = "index.html"
  content_type  = "text/html"
  cache_control = "no-cache" # Servir la page mise à jour dès le redéploiement.

  content = fileexists(local.index_html_path) ? replace(
    file(local.index_html_path),
    "</head>",
    "<script src=\"/config.js\"></script></head>",
  ) : ""

  lifecycle {
    precondition {
      condition     = fileexists(local.index_html_path)
      error_message = "Fichier frontend/build/index.html introuvable. Compilez l’interface avant de lancer Terraform."
    }
  }
}

# config.js transmet l’URL de l’API et les ID Cognito à l’interface.
resource "aws_s3_object" "config_js" {
  bucket        = aws_s3_bucket.website.id
  key           = "config.js"
  content_type  = "application/javascript"
  cache_control = "no-cache"

  content = templatefile("${path.module}/templates/config.js.tftpl", {
    api_endpoint        = local.chat_api_endpoint
    user_pool_id        = aws_cognito_user_pool.chatbot.id
    user_pool_client_id = aws_cognito_user_pool_client.chatbot.id
    region              = data.aws_region.current.region
  })
}
