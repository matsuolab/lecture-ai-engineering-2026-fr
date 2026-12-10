#!/usr/bin/env bash
# ------------------------------------------------------------
# Supprimer le compartiment S3 utilisé pour l’état Terraform à la fin de l’exercice.
#
# Utilisation (à la racine du dépôt) :
#   ./scripts/delete-state-bucket.sh
#
# - Exécutez d’abord terraform destroy.
#   Le script se termine sans rien supprimer si l’état contient encore des ressources.
# - Toutes les versions du compartiment sont supprimées définitivement.
# ------------------------------------------------------------
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TF_DIR="${SCRIPT_DIR}/../terraform"

REGION="${AWS_REGION:-us-east-1}"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
BUCKET="${STATE_BUCKET:-simplechat-tfstate-${ACCOUNT_ID}-${REGION}}"

echo "Compte AWS : ${ACCOUNT_ID}"
echo "Compartiment d’état : ${BUCKET}"
echo

if ! aws s3api head-bucket --bucket "${BUCKET}" --expected-bucket-owner "${ACCOUNT_ID}" >/dev/null 2>&1; then
  echo "Compartiment introuvable. Rien à supprimer."
  exit 0
fi

# Vérifier si l’état contient encore des ressources.
if [ -z "${SKIP_STATE_CHECK:-}" ]; then
  REMAINING="$(terraform -chdir="${TF_DIR}" state list 2>/dev/null || echo "__ERROR__")"
  if [ "${REMAINING}" = "__ERROR__" ]; then
    echo "Impossible d’exécuter terraform state list."
    echo "Exécutez terraform init -backend-config=backend.hcl dans le dossier terraform, puis réessayez."
    exit 1
  fi
  if [ -n "${REMAINING}" ]; then
    echo "L’état contient encore des ressources. Exécutez d’abord terraform destroy :"
    echo "${REMAINING}"
    exit 1
  fi
  echo "L’état ne contient aucune ressource gérée."
fi

read -r -p "Saisissez le nom du compartiment pour le supprimer : " ANSWER
if [ "${ANSWER}" != "${BUCKET}" ]; then
  echo "Opération annulée : le nom ne correspond pas."
  exit 1
fi

# Supprimer toutes les versions et les marqueurs de suppression, puis le compartiment.
for KIND in Versions DeleteMarkers; do
  while :; do
    COUNT="$(aws s3api list-object-versions --bucket "${BUCKET}" --max-items 500 \
      --query "length(${KIND} || \`[]\`)" --output text)"
    [ "${COUNT}" = "0" ] && break
    aws s3api delete-objects --bucket "${BUCKET}" --delete "$(aws s3api list-object-versions \
      --bucket "${BUCKET}" --max-items 500 \
      --query "{Objects: ${KIND}[].{Key: Key, VersionId: VersionId}, Quiet: \`true\`}" --output json)" >/dev/null
    echo "${KIND}: ${COUNT} éléments supprimés."
  done
done

aws s3api delete-bucket --bucket "${BUCKET}" --region "${REGION}"
rm -f "${TF_DIR}/backend.hcl"
echo "Compartiment ${BUCKET} supprimé."
