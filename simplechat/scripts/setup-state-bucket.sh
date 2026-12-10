#!/usr/bin/env bash
# ------------------------------------------------------------
# Créer le compartiment S3 de l’état Terraform et écrire terraform/backend.hcl.
#
# Utilisation (à la racine du dépôt) :
#   ./scripts/setup-state-bucket.sh
#
# - Réutilisez le compartiment s’il existe, vérifiez sa configuration et écrivez backend.hcl.
#   Relancez le script pour reprendre le travail dans un nouveau Codespace.
# - Utilisez la variable AWS_REGION. La valeur par défaut est us-east-1.
# ------------------------------------------------------------
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="${SCRIPT_DIR}/../terraform"

REGION="${AWS_REGION:-us-east-1}"
STATE_KEY="simplechat/terraform.tfstate"

ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
CALLER_ARN="$(aws sts get-caller-identity --query Arn --output text)"
BUCKET="${STATE_BUCKET:-simplechat-tfstate-${ACCOUNT_ID}-${REGION}}"

# Masquer le nom de session SSO à la fin de l’ARN, car il peut contenir une adresse e-mail.
CALLER_ROLE="${CALLER_ARN}"
if [[ "${CALLER_ARN}" == *":assumed-role/"*/* ]]; then
  CALLER_ROLE="${CALLER_ARN%/*}/(nom de session masqué)"
fi

echo "Compte AWS : ${ACCOUNT_ID}"
echo "Rôle d’exécution     : ${CALLER_ROLE}"
echo "Région     : ${REGION}"
echo "Compartiment d’état : ${BUCKET}"
echo

if aws s3api head-bucket --bucket "${BUCKET}" --expected-bucket-owner "${ACCOUNT_ID}" >/dev/null 2>&1; then
  echo "Le compartiment existe déjà. Vérification de sa configuration."
else
  echo "Création du compartiment."
  if [ "${REGION}" = "us-east-1" ]; then
    aws s3api create-bucket --bucket "${BUCKET}" --region "${REGION}" >/dev/null
  else
    aws s3api create-bucket --bucket "${BUCKET}" --region "${REGION}" \
      --create-bucket-configuration "LocationConstraint=${REGION}" >/dev/null
  fi
  aws s3api wait bucket-exists --bucket "${BUCKET}" --expected-bucket-owner "${ACCOUNT_ID}"
fi

# Bloquer l’accès public.
aws s3api put-public-access-block --bucket "${BUCKET}" \
  --public-access-block-configuration \
  "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"

# Activer le versionnement pour pouvoir restaurer un état antérieur en cas de dommage accidentel.
aws s3api put-bucket-versioning --bucket "${BUCKET}" \
  --versioning-configuration Status=Enabled

# Chiffrement au repos (SSE-S3)
aws s3api put-bucket-encryption --bucket "${BUCKET}" \
  --server-side-encryption-configuration \
  '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"},"BucketKeyEnabled":true}]}'

# Exiger HTTPS.
aws s3api put-bucket-policy --bucket "${BUCKET}" --policy "$(cat <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "DenyInsecureTransport",
      "Effect": "Deny",
      "Principal": "*",
      "Action": "s3:*",
      "Resource": ["arn:aws:s3:::${BUCKET}", "arn:aws:s3:::${BUCKET}/*"],
      "Condition": {"Bool": {"aws:SecureTransport": "false"}}
    }
  ]
}
EOF
)"

aws s3api put-bucket-tagging --bucket "${BUCKET}" \
  --tagging 'TagSet=[{Key=Project,Value=simplechat},{Key=Purpose,Value=terraform-state}]'

# Écrire la configuration du backend pour Terraform.
cat > "${TF_DIR}/backend.hcl" <<EOF
bucket       = "${BUCKET}"
key          = "${STATE_KEY}"
region       = "${REGION}"
encrypt      = true
use_lockfile = true
EOF

echo
echo "Fichier terraform/backend.hcl créé :"
cat "${TF_DIR}/backend.hcl"
echo
echo "Dans le dossier terraform, exécutez :"
echo "  terraform init -backend-config=backend.hcl"
