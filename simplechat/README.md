# simplechat — Chat Bedrock (cours 07)

L’application utilise Terraform et exige une authentification Cognito. Voir [l’exercice et le devoir](../lectures/07/problem.md).

## Architecture

![Architecture](architecture.png)

CloudFront diffuse depuis S3 `index.html`, JavaScript et `config.js`. Cognito crée les comptes de `allowed_emails` avec des mots de passe provisoires. L’interface transmet le token à `POST /chat`. API Gateway le valide. Lambda appelle Bedrock et écrit dans CloudWatch Logs. Terraform génère la configuration avec les identifiants API et Cognito.

## Fichiers

```text
simplechat/
├── architecture.png
├── frontend/
├── lambda/
│   └── index.py
├── scripts/
│   ├── setup-state-bucket.sh
│   └── delete-state-bucket.sh
└── terraform/
    ├── versions.tf
    ├── providers.tf
    ├── variables.tf
    ├── terraform.tfvars.example
    ├── backend.hcl.example
    ├── cognito.tf
    ├── frontend_hosting.tf
    ├── frontend_upload.tf
    ├── lambda.tf
    ├── api_gateway.tf
    ├── outputs.tf
    ├── templates/config.js.tftpl
    └── .terraform.lock.hcl
```

## Configuration

`aws_region` vaut `us-east-1`. Limitez `allowed_account_ids` à votre compte. `allowed_emails` est obligatoire et rejette `@example.com`. `project_name` vaut `simplechat`; changez-le pour un autre déploiement. `model_id` utilise Nova Lite et `shared_bedrock_role_arn` est le [rôle temporaire](../lectures/07/problem.md#shared-bedrock). Délai Lambda : 30 s. Rétention des journaux : sept jours.

## Commandes

Connectez-vous à AWS et partez de la racine. Modifiez `terraform.tfvars` avant de relire et d’appliquer le plan.

```bash
aws sts get-caller-identity

./simplechat/scripts/setup-state-bucket.sh

(cd simplechat/frontend && npm ci && npm run build)

cd simplechat/terraform
cp terraform.tfvars.example terraform.tfvars
terraform init -backend-config=backend.hcl
terraform fmt -check
terraform validate
terraform plan -out=day7.tfplan
terraform apply day7.tfplan
terraform output

```

Supprimez le compartiment d’état après les ressources de l’application. Arrêter Codespaces ne met pas fin aux frais AWS.

```bash
terraform plan -destroy
terraform destroy
cd ../..
./simplechat/scripts/delete-state-bucket.sh
```

## État

Le compartiment versionné et chiffré enregistre `simplechat/terraform.tfstate`, bloque l’accès public et exige HTTPS. Gardez état et plans hors de Git; ne modifiez pas l’état à la main. `terraform.tfstate.tflock` empêche les opérations simultanées. Le script refuse aussi les requêtes HTTP non chiffrées.

## Dépannage

Contrôlez `cloudfront_url`. Pour 401/403 vérifiez Cognito; pour 400 lisez `error` et vérifiez la requête (4 000 caractères maximum). Pour 500 consultez `Error:` dans Lambda, les droits et le modèle. Vérifiez les délais Lambda et du modèle en cas de timeout.

### Journaux Lambda

```bash
cd simplechat/terraform
aws logs tail "/aws/lambda/$(terraform output -raw chat_lambda_function_name)" --since 10m
aws logs tail "/aws/lambda/$(terraform output -raw chat_lambda_function_name)" --follow
```

### Tester API Gateway

Dans votre compte ouvrez **API Gateway → simplechat-api → /chat → POST → Test**. Utilisez l’en-tête et le corps suivants :

```text
Content-Type: application/json
```

```json
{
  "message": "Tell me about AI and Machine learning",
  "conversationHistory": []
}
```

### Tester Lambda

Ouvrez l’onglet **Test** de `simplechat-chat`, puis saisissez cet événement :

```json
{
  "body": "{\"message\":\"Résumez l’histoire de Momotaro en trois lignes.\",\"conversationHistory\":[]}",
  "resource": "/chat",
  "path": "/chat",
  "httpMethod": "POST",
  "headers": {
    "Content-Type": "application/json"
  }
}
```

Ou exécutez depuis `simplechat/terraform` :

```bash
aws lambda invoke \
  --function-name "$(terraform output -raw chat_lambda_function_name)" \
  --cli-binary-format raw-in-base64-out \
  --payload '{"body":"{\"message\":\"Résumez l’histoire de Momotaro en trois lignes.\",\"conversationHistory\":[]}"}' \
  response.json && cat response.json
```

### Connexion

Vérifiez l’adresse dans `allowed_emails`. Pour renvoyer une invitation expirée à un utilisateur créé :

```bash
aws cognito-idp admin-create-user --user-pool-id "$(terraform output -raw user_pool_id)" \
  --username "YOUR_EMAIL" --message-action RESEND
```

### Verrou

Attendez la fin de Terraform. Après une interruption, si aucune opération n’est active, libérez seulement l’identifiant de verrou signalé :

```bash
terraform force-unlock "LOCK_ID"
```
