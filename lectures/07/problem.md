# Cours 07 — Exercice et devoir de déploiement d’un chat sur AWS

## Objectifs

Déployez une application de chat Amazon Bedrock dans le compte AWS attribué par le cours. Lisez le plan Terraform pour vérifier la cible, les ressources et leurs autorisations avant l’application. Vérifiez la connexion, la réponse et les journaux, estimez le coût mensuel et apprenez à modifier, redéployer et nettoyer les ressources.

Travaillez dans GitHub Codespaces à partir de votre fork. Connectez-vous au compte fourni avec `aws sso login`. L’exercice utilise Bedrock. Pour l’approfondissement 1, vous pouvez reprendre la clé Gemini du cours 01.

## Application et fichiers

[simplechat](../../simplechat/) exige une connexion. Consultez le [diagramme](../../simplechat/architecture.png) et le [README](../../simplechat/README.md).

| Rôle | Service | Définition |
|---|---|---|
| Diffusion web | CloudFront | `frontend_hosting.tf` |
| Fichiers web | S3 | `frontend_hosting.tf`, `frontend_upload.tf` |
| Authentification | Cognito | `cognito.tf` |
| Entrée API | API Gateway | `api_gateway.tf` |
| Traitement | Lambda (Python) | `lambda.tf`, `simplechat/lambda/index.py` |
| Réponse | Bedrock (Amazon Nova Lite) | Modèle et droits dans `lambda.tf` |
| Journaux | CloudWatch Logs | `lambda.tf` |

Les définitions se trouvent dans [simplechat/terraform](../../simplechat/terraform/). Pour l’exercice, vous modifiez `terraform.tfvars`, à partir de [terraform.tfvars.example](../../simplechat/terraform/terraform.tfvars.example). À STEP 2, exécutez le [script de création du compartiment d’état](../../simplechat/scripts/setup-state-bucket.sh) et compilez [l’interface React](../../simplechat/frontend/) avec Vite. Utilisez le [script de suppression](../../simplechat/scripts/delete-state-bucket.sh) au nettoyage.

## Coût et nettoyage

Les ressources AWS peuvent rester facturées après l’arrêt ou la suppression de Codespaces. Rendez l’exercice et le devoir, puis procédez au [nettoyage](#cleanup) lorsque vous avez fini. Indiquez la date prévue dans `answer.md` si vous poursuivez après l’échéance, puis mettez à jour le fichier. L’état S3 permet de [reprendre dans un autre Codespace](#new-codespace).

## Exercice (30 minutes)

Comptez environ 26 minutes jusqu’à STEP 6. Vous pouvez préparer l’environnement avant le cours.

### Préparation — Créer lec07 et reconstruire le conteneur (5 min)

1. Sur la page de votre fork, choisissez **Sync fork → Update branch** si une mise à jour est proposée.
2. Dans le terminal Codespaces :

```bash
git switch main
git pull --no-rebase
git switch -c lec07
```

3. Lancez **Codespaces: Rebuild Container** depuis la barre de recherche et confirmez **Rebuild**. L’opération dure quelques minutes et conserve vos fichiers.
4. Après reconnexion, vérifiez la branche et les versions :

```bash
git branch --show-current
terraform version
aws --version
node --version
```

Si la branche existe déjà ou si vous voyez `main`, utilisez `git switch lec07`. Si Terraform manque, reconstruisez ou recréez le Codespace. Enregistrez les modifications de la branche précédente dans un commit avant de changer. En cas de conflit au pull, exécutez `git merge --abort` et suivez la méthode ci-dessous.

#### Si le travail précédent est en cours

Partez du tag localisé `lec07-start`, puis reconstruisez le conteneur comme au point 3. Cette méthode fonctionne aussi si Sync fork signale un conflit. Laissez **Discard commits** de côté pour conserver vos commits. `-f` actualise votre copie locale du tag.

```bash
git fetch -f https://github.com/matsuolab/lecture-ai-engineering-2026-fr.git tag lec07-start
git switch -c lec07 lec07-start
```

### STEP 1 — Se connecter à AWS et vérifier le compte (3 min)

Au premier accès, configurez le profil avec le code appareil :

```bash
aws configure sso --use-device-code
```

| Invite | Valeur |
|---|---|
| SSO session name | `aie-sso` |
| SSO start URL | `https://d-9567b5c296.awsapps.com/start` |
| SSO region | `ap-northeast-1` |
| SSO registration scopes | Entrée pour `sso:account:access` |
| Default client Region | `us-east-1` |
| CLI default output format | `json` |
| Profile name | `lecture-practical-ai-engineering` |

Ouvrez l’URL affichée et approuvez le code pour continuer. La CLI sélectionne automatiquement le compte et le rôle `Student`. Le service de connexion est à Tokyo, le déploiement en Virginie du Nord. Pour une prochaine connexion ou une session expirée :

```bash
aws sso login --use-device-code --profile lecture-practical-ai-engineering
```

Sélectionnez le profil dans chaque nouveau terminal :

```bash
export AWS_PROFILE=lecture-practical-ai-engineering
aws sts get-caller-identity
```

Vérifiez votre identifiant dans `Account` et `AWSReservedSSO_Student_` dans `Arn`. L’ARN contient votre adresse. Ne copiez pas cette sortie dans le devoir ou le chat. Testez Bedrock :

```bash
aws bedrock-runtime converse \
  --model-id us.amazon.nova-lite-v1:0 \
  --messages '[{"role":"user","content":[{"text":"Hello"}]}]' \
  --query 'output.message.content[0].text' --output text
```

Une ligne de texte signifie que l’appel a réussi. En cas d’`AccessDeniedException` (compte en cours de vérification) ou de `ThrottlingException` (quota journalier), passez à STEP 2. Consultez [Bedrock partagé](#shared-bedrock).

### STEP 2 — Préparer l’état et compiler l’interface (3 min)

À la racine du dépôt, lancez le script. Vérifiez le compte et le fichier `terraform/backend.hcl` généré.

```bash
./simplechat/scripts/setup-state-bucket.sh
```

```bash
cd simplechat/frontend
npm ci
npm run build
cd ../terraform
```

Le compartiment `simplechat-tfstate-<compte>-<région>` bloque l’accès public et utilise le versionnage et le chiffrement. Le script réutilise le compartiment existant. L’état persiste si le Codespace est supprimé et sert à gérer et à retirer les ressources. Git ignore `backend.hcl`, qui contient l’ID de compte. Les fichiers compilés se trouvent dans `simplechat/frontend/build/`.

### STEP 3 — Lire le plan Terraform (3 min)

Dans `simplechat/terraform`, copiez l’exemple :

```bash
cp terraform.tfvars.example terraform.tfvars
```

Décommentez `allowed_account_ids` et indiquez votre compte. Terraform s’arrêtera sur un compte différent. Remplacez `you@example.com` dans `allowed_emails`. Seules les adresses déclarées peuvent se connecter. L’inscription est désactivée.

```hcl
allowed_account_ids = ["123456789012"]
allowed_emails      = ["your-name@example.ac.jp"]
```

Initialisez le backend S3 et installez le fournisseur verrouillé. `fmt -check` reste silencieux si le format est correct. Validez et enregistrez le plan :

```bash
terraform init -backend-config=backend.hcl
terraform fmt -check
terraform validate
terraform plan -out=day7.tfplan
```

Pour un utilisateur, attendez `Plan: 36 to add, 0 to change, 0 to destroy.`. Chaque adresse supplémentaire crée une ressource de plus. Repérez CloudFront, le groupe et l’utilisateur Cognito, et Lambda. Dans `aws_iam_role_policy.chat_lambda_bedrock`, vérifiez `bedrock:InvokeModel`, `bedrock:InvokeModelWithResponseStream` et `sts:AssumeRole` pour le [rôle partagé](#shared-bedrock). Arrêtez en cas de suppression, remplacement, autorisation trop large ou compte inattendu.

5. Affichez le plan enregistré en masquant identifiants et adresses :

```bash
terraform show -no-color day7.tfplan | sed -E 's/[0-9]{12}/<ACCOUNT_ID>/g; s/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+/<EMAIL>/g'
```

Utilisez cette sortie expurgée pour tout extrait, devoir compris. Les sorties brutes peuvent révéler les identifiants et adresses. Vérifiez le masquage. Pour l’exercice, ne copiez que le bloc de `# aws_lambda_function.chat will be created` à son accolade finale. Contrôlez le nom de fonction, le runtime, `MODEL_ID`, `SHARED_BEDROCK_ROLE_ARN` et le délai.

### STEP 4 — Appliquer et obtenir l’URL (5 min)

```bash
terraform apply day7.tfplan
terraform output
```

Pour une adresse, attendez `Apply complete! Resources: 36 added, 0 changed, 0 destroyed.`. CloudFront prend environ 3 à 5 minutes. Cognito envoie les invitations. Notez la dernière ligne et `cloudfront_distribution_id`. Ouvrez `cloudfront_url` vous-même et gardez-la hors du devoir.

```text
api_gateway_url = "https://xxxxxxxxxx.execute-api.us-east-1.amazonaws.com/prod/"
aws_account_id = "123456789012"
aws_region = "us-east-1"
chat_api_endpoint = "https://xxxxxxxxxx.execute-api.us-east-1.amazonaws.com/prod/chat"
chat_lambda_function_name = "simplechat-chat"
cloudfront_distribution_id = "EXXXXXXXXXXXXX"
cloudfront_url = "https://dxxxxxxxxxxxxx.cloudfront.net"
model_id = "us.amazon.nova-lite-v1:0"
user_pool_client_id = "xxxxxxxxxxxxxxxxxxxxxxxxxx"
user_pool_id = "us-east-1_xxxxxxxxx"
website_bucket_name = "simplechat-web-xxxxxxxxxxxxxxxxxxxxxxxxxx"
```

Le plan enregistré limite l’application aux changements relus. Si l’état a changé, Terraform signale `Saved plan is stale`.

### STEP 5 — Vérifier connexion, réponse et journaux (5 min)

1. Ouvrez `cloudfront_url`. Cherchez le courriel **simplechat: temporary password**.
2. Saisissez l’adresse et le mot de passe provisoire dans **Email** et **Password**, puis cliquez sur **Sign in**. Confirmez un nouveau mot de passe de huit caractères ou plus avec majuscules, minuscules et chiffres.
3. Envoyez une courte question et vérifiez la réponse.
4. Dans le terminal, appelez l’API sans connexion. L’autorisation Cognito dans API Gateway doit renvoyer 401. Lambda ne traite pas cet appel.

```bash
curl -i -X POST "$(terraform output -raw chat_api_endpoint)" \
  -H 'Content-Type: application/json' \
  -d '{"message":"hello","conversationHistory":[]}'
```

Consultez les journaux de la question authentifiée :

```bash
aws logs tail "/aws/lambda/$(terraform output -raw chat_lambda_function_name)" --since 10m \
  --filter-pattern '?"Using model" ?"Bedrock response" ?REPORT'
```

Collez uniquement ces lignes dans `answer.md`. `Using model:` indique le modèle, `usage` dans `Bedrock response:` compte les tokens et `REPORT` indique le temps et la mémoire. Regardez les courriers indésirables si nécessaire. Le mot de passe temporaire expire après sept jours. Consultez le [dépannage](#troubleshooting) pour renvoyer une invitation. L’interface ne propose pas **Create Account**.

### STEP 6 — Consigner et rendre le travail (2 min)

Reportez les résultats de STEP 3–5 dans [answer.md](answer.md). Avec `git status`, vérifiez que seul ce fichier a changé. `terraform.tfvars` et `backend.hcl` sont ignorés.

```bash
cd ../..
git status
git add lectures/07/answer.md
git commit -m "Exercice du cours 07"
git push -u origin lec07
```

Ouvrez une PR de `lec07` vers `main` dans votre propre fork. Remettez ce que vous avez fait, puis poussez la suite sur la même branche. Gardez les ressources pour le [devoir](#homework).

<a id="cleanup"></a>

### Nettoyage

Une fois le devoir rendu et AWS devenu inutile, supprimez l’application et l’état. Pour reprendre, il faudra repartir de STEP 2. Notez et poussez les résultats du nettoyage. Si vous le reportez, notez la date et gardez l’URL privée. Les frais continuent.

Avant de saisir `yes`, lisez le plan de suppression. CloudFront peut prendre 3 à 10 minutes.

```bash
cd simplechat/terraform
terraform plan -destroy
terraform destroy
```

Après `Destroy complete!` (36 ressources pour une adresse dans l’exercice), supprimez le compartiment d’état. Le script exige de saisir son nom et s’arrête si l’état contient encore des ressources gérées.

```bash
cd ../..
./simplechat/scripts/delete-state-bucket.sh
```

Vérifiez dans la console AWS que vos ressources S3, CloudFront, Lambda, API Gateway, Cognito et CloudWatch Logs ont disparu. Si vous avez créé un secret Gemini, retirez-le aussi à [l’étape 4](#gemini). Choisissez **Stop Current Codespace**.

<a id="new-codespace"></a>

### Reprendre depuis un nouveau Codespace

L’état reste dans S3. Configurez le SSO si nécessaire puis exécutez à la racine :

```bash
aws sso login --use-device-code --profile lecture-practical-ai-engineering
export AWS_PROFILE=lecture-practical-ai-engineering
aws sts get-caller-identity
./simplechat/scripts/setup-state-bucket.sh
cd simplechat/frontend && npm ci && npm run build && cd ../terraform
cp terraform.tfvars.example terraform.tfvars
terraform init -backend-config=backend.hcl
terraform plan
```

Remettez les valeurs de compte, d’adresse et de modèle dans `terraform.tfvars`, puis relancez le plan. Attendez `No changes.` si les valeurs sont identiques.

<a id="shared-bedrock"></a>

### Bedrock partagé

Ce dispositif est réservé au cours 07. Le rôle disparaît après l’échéance. Lambda essaie d’abord votre compte. Seules l’`AccessDeniedException` de vérification ou la `ThrottlingException` liée à un quota journalier nul déclenchent `shared_bedrock_role_arn`. L’instance active continue de l’utiliser. Ajoutez `?Switching` au filtre des journaux.

Le rôle accepte uniquement les modèles Amazon Nova, par exemple `us.amazon.nova-lite-v1:0` et `us.amazon.nova-micro-v1:0`. Un autre modèle ou un rôle expiré peut provoquer 500. Le quota est partagé; attendez puis réessayez si les journaux signalent 429. N’utilisez pas ce dispositif pour les projets suivants.

<a id="troubleshooting"></a>

### Dépannage

Demandez de l’aide en masquant identifiants, adresses, tokens et mots de passe.

| Symptôme | Vérification |
|---|---|
| Terraform introuvable | Reconstruisez le conteneur |
| SSO expiré ou identifiants absents | Relancez le SSO et exportez `AWS_PROFILE` |
| AWS account ID not allowed | Comparez le compte STS et `allowed_account_ids` |
| Backend initialization required | Créez `backend.hcl` en STEP 2 et lancez init |
| `frontend/build/index.html` absent | Compilez l’interface |
| État verrouillé | Attendez la fin de l’autre commande |
| Invitation perdue ou expirée | Vérifiez les indésirables et utilisez `admin-create-user` avec `--message-action RESEND` comme dans le README |
| Incorrect username or password | Vérifiez l’adresse, le mot de passe et la liste autorisée. Relancez plan et apply après modification |
| 500 | Consultez `Error:` dans Lambda, le modèle, les droits et le quota partagé |
| Suppression ou remplacement inattendu | Arrêtez avant apply et consultez `git diff` |

Le [README de simplechat](../../simplechat/README.md) décrit les tests isolés.

<a id="homework"></a>

## Devoir — Effectuer les niveaux dans l’ordre

Suivez **Bases → Mise en œuvre → Approfondissement 1 → Approfondissement 2**. Rendez ce que vous avez terminé. Documentez puis annulez les modifications de mise en œuvre et d’approfondissement 1 avant de passer au niveau suivant. L’approfondissement 2 repart de l’état de base. Faites le [nettoyage](#cleanup) quand vous avez fini d’utiliser AWS.

### Bases

Terminez STEP 5. Notez heure, modèle, tokens et durée. Décrivez qui peut voir l’interface, appeler l’API et s’inscrire. Associez les rôles d’architecture aux ressources de `terraform state list`. Estimez le volume mensuel (p. ex. 100 personnes × 10 questions × 20 jours = 20 000). Avec les tokens de `usage` et les [prix Bedrock](https://aws.amazon.com/bedrock/pricing/), calculez questions × (tokens d’entrée × prix d’entrée + tokens de sortie × prix de sortie). L’historique augmente l’entrée. Ajoutez exécution, stockage et trafic, avant réductions gratuites.

### Mise en œuvre

Changez un seul élément et répétez la même question. Modifier `model_id` pour Nova Micro met à jour `MODEL_ID`; modifier `maxTokens` ou `temperature` dans `index.py` change `source_code_hash`; recompiler le texte de l’interface remplace les fichiers hachés et met à jour `index.html). Arrêtez si le compartiment ou la distribution sont remplacés. Pour un autre modèle, contrôlez les droits, le format et le prix.

```bash
cd simplechat/terraform
terraform plan -out=day7.tfplan
terraform apply day7.tfplan
```

Consignez raison, plan expurgé, résultat et retour arrière. Examinez `git diff` puis restaurez les fichiers concernés. Rétablissez `terraform.tfvars` à la main. Appliquez un plan relu avant la suite.

### Approfondissement 1 — Changer le point d’accès LLM

Modifiez `invoke_bedrock(...)` dans `simplechat/lambda/index.py`. Essayez d’abord une requête minimale, puis redéployez et comparez. Vous pouvez utiliser Gemini (`GEMINI_API_KEY`), une autre API, ou Ollama en local via un accès authentifié (p. ex. ngrok). Contrôlez authentification, prix, quotas et, en local, performances et arrêt. Diagnostiquez URL/HTTPS (404), accès (401/403), JSON (400/422), format de réponse, quotas (429) et délais (Lambda 30 s, API Gateway 29 s).

<a id="gemini"></a>

#### Connecter Gemini

1. Envoyez une requête minimale :

```bash
curl -s "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent" \
  -H "x-goog-api-key: $GEMINI_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"contents":[{"role":"user","parts":[{"text":"Résumez l’histoire de Momotaro en trois lignes."}]}]}'
```

Lisez `candidates[0].content.parts[0].text` et `usageMetadata`.
2. Remplacez `invoke_model` et IAM par `generateContent` et `x-goog-api-key`. Adaptez `messages` à `contents`, `content` à `parts` et `assistant` à `model` uniquement pour Gemini. Gardez `conversationHistory`. Utilisez `generationConfig/maxOutputTokens` et mappez texte et tokens. `urllib.request` fonctionne sans bibliothèque externe. Emballez toute dépendance avec Lambda. Configurez `MODEL_ID` via `model_id = "gemini-3.5-flash-lite"`.
3. Enregistrez la clé hors de Terraform. Les variables et `aws_secretsmanager_secret_version` exposeraient la clé dans l’état même avec `sensitive = true`.

```bash
aws secretsmanager create-secret --name simplechat/gemini-api-key --secret-string "$GEMINI_API_KEY"
```

Dans `lambda.tf` lisez les métadonnées avec `data "aws_secretsmanager_secret"`. Limitez `secretsmanager:GetSecretValue` à ce secret et passez son ARN dans l’environnement. Lisez `get_secret_value(SecretId=...)["SecretString"]` avec boto3 et gardez la clé en mémoire. Relisez le plan IAM/Lambda avant application. Retirez au besoin les droits Bedrock devenus inutiles.

4. Supprimez le secret après le [nettoyage](#cleanup). Terraform ne le gère pas; il coûte environ 0,40 USD par mois.

```bash
aws secretsmanager delete-secret --secret-id simplechat/gemini-api-key --force-delete-without-recovery
```

Gardez la clé hors du code et de Git. Les autres utilisateurs consomment votre quota. Gemini peut utiliser les données de l’offre gratuite pour améliorer ses services, donc évitez les données personnelles ou confidentielles. Consignez les échecs (par ex. 429) et le fondement de la correction.

<a id="restore-bedrock"></a>

#### Rétablir Bedrock avant l’approfondissement 2

Vérifiez le diff et rétablissez `simplechat/lambda/index.py`, `simplechat/terraform/lambda.tf` et les autres changements. Pour un commit, utilisez `git restore --source=<commit> <fichier>`. Rétablissez à la main `model_id = "us.amazon.nova-lite-v1:0"`. Vérifiez que le plan retire le droit Secrets Manager et modifie Lambda. Si le droit est une ressource distincte, une suppression est prévue. Appliquez et vérifiez la réponse et `Using model:`. Notez le résultat et supprimez le secret lors du nettoyage final.

<a id="blue-green"></a>

### Approfondissement 2 — Blue/Green et retour arrière

Maintenez Blue pendant que vous préparez Green. Le canari envoie une fraction du trafic vers Green. Des versions Lambda immuables et un alias pondéré `live` permettent de basculer sans modifier l’interface.

```text
Navigateur → API Gateway → alias live ─┬→ Version 1 (Blue) 90%
                                       └→ Version 2 (Green) 10%
```

Repartez de l’état de base, sans modification dans `simplechat/`, avec Nova Lite et `No changes.`. Faites 2-1 avant 2-2. Enregistrez, relisez et appliquez `day7.tfplan` à chaque étape. Masquez les plans partagés avec la commande STEP 3.

#### 2-1 — Basculer puis revenir en arrière

1. Ajoutez `publish = true` à `aws_lambda_function.chat` et créez `lambda_alias.tf`. Ajoutez les variables dans `variables.tf` et la sortie dans `outputs.tf`. Dans `api_gateway.tf`, mettez `aws_lambda_alias.live.invoke_arn` dans `uri` et ajoutez `qualifier = aws_lambda_alias.live.name` à `aws_lambda_permission.api_gateway`.

```hcl
resource "aws_lambda_alias" "live" {
  name             = "live"
  function_name    = aws_lambda_function.chat.function_name
  function_version = coalesce(var.stable_version, aws_lambda_function.chat.version)

  # N’envoyer du trafic à la dernière version que si canary_weight dépasse zéro.
  dynamic "routing_config" {
    for_each = var.canary_weight > 0 ? [1] : []
    content {
      additional_version_weights = {
        (aws_lambda_function.chat.version) = var.canary_weight
      }
    }
  }

  lifecycle {
    precondition {
      condition     = var.canary_weight == 0 || (var.stable_version != null && var.stable_version != aws_lambda_function.chat.version)
      error_message = "Si canary_weight dépasse zéro, définissez stable_version sur une version antérieure."
    }
  }
}
```

```hcl
variable "stable_version" {
  description = "Version principale (Blue) de l’alias live. null sélectionne la dernière version."
  type        = string
  default     = null
}

variable "canary_weight" {
  description = "Part envoyée vers la dernière version (Green), de 0 inclus à 1 exclu."
  type        = number
  default     = 0

  validation {
    condition     = var.canary_weight >= 0 && var.canary_weight < 1
    error_message = "canary_weight doit être supérieur ou égal à 0 et inférieur à 1."
  }
}

output "chat_lambda_latest_version" {
  value = aws_lambda_function.chat.version
}
```

Attendez 3 ajouts, 3 changements et 2 suppressions pour les remplacements. Vérifiez `terraform output chat_lambda_latest_version` et testez le chat. Adaptez les numéros aux versions effectives. En cas de 500 juste après apply, attendez 1 à 2 minutes.

2. Fixez les critères avant Green (zéro erreur, latence au plus deux fois Blue, réponses complètes et pertinentes). Prévoyez quoi faire avec moins de trois mesures.
3. Modifiez l’unique ligne du modèle et ajoutez les deux paramètres. Gardez `allowed_account_ids`. Un doublon donne `Attribute redefined`. Attendez deux changements et aucun ajout ou retrait.

```hcl
model_id       = "us.amazon.nova-micro-v1:0" # Remplacez la ligne existante.
stable_version = "1"                         # Utilisez le numéro de version vérifié à l’étape 1.
canary_weight  = 0.1
```

4. Appelez l’alias 30 fois et comptez `ExecutedVersion` :

```bash
FN=$(terraform output -raw chat_lambda_function_name)
for i in $(seq 1 30); do
  aws lambda invoke --function-name "${FN}:live" \
    --cli-binary-format raw-in-base64-out \
    --payload '{"body":"{\"message\":\"Hello\",\"conversationHistory\":[]}"}' \
    --query ExecutedVersion --output text /dev/null
done | sort | uniq -c
```

```bash
aws logs tail "/aws/lambda/${FN}" --since 10m \
  --filter-pattern '?"Using model" ?"Bedrock response" ?REPORT ?Error'
```

Comparez les versions dans les journaux, les modèles et `REPORT Duration`, en écartant `Init Duration`. À 10 %, environ 1 à 6 des 30 appels arrivent sur Green. Répétez si nécessaire puis décidez selon vos critères.

5. Définissez `stable_version = "2"` et `canary_weight = 0`. Vérifiez la modification de l’alias, la suppression de `routing_config`, puis tout le trafic vers la version 2.
6. Revenez à `stable_version = "1"` et mesurez le temps. La version 1 conserve Nova Lite malgré Nova Micro dans les variables. Corriger le code publie une version suivante sans changer la cible Blue de l’alias.
7. Observez la dérive introduite par une modification CLI de l’alias. Consignez puis résorbez l’écart entre le code et la ressource déployée.

```bash
aws lambda update-alias --function-name "${FN}" --name live --function-version 2
terraform plan
```

#### 2-2 — Faire intervenir un agent avec approbation humaine

Répétez avec Copilot, Gemini CLI ou Claude Code en approbation manuelle. Faites arrêter l’agent avant apply, après le canari et avant le changement ou le retour. Examinez d’abord cible anonymisée, compteurs, ressources et remplacements, ensuite mesures et recommandation, enfin plan et routage réel. Choisissez un changement et des critères différents de 2-1.

```text
Aidez-moi à déployer simplechat en Blue/Green avec l’alias live. Travaillez dans simplechat/terraform et suivez la section 2-1 de lectures/07/problem.md.

Changement Green : <exemple : fixer maxTokens à 16 pour tronquer la réponse>
Critères : <exemple : aucune erreur, latence au plus double de Blue, aucune coupure selon stopReason>

Arrêtez-vous et faites un rapport avant d’appliquer Green, après le canari et avant d’appliquer la bascule ou le retour. Attendez mon approbation explicite. Montrez le plan, puis un tableau des appels, erreurs et latences par version et une recommandation argumentée. Appliquez uniquement le fichier de plan approuvé. N’utilisez pas -auto-approve, terraform destroy, les commandes d’état, force-unlock ou les modifications des paramètres AWS. Modifiez uniquement terraform.tfvars et les fichiers requis. Masquez comptes, adresses et tokens. En cas d’écart, arrêtez-vous et demandez.
```

L’agent dispose de vos droits. Lisez les commandes et leurs sorties avant chaque approbation. Un maximum de 16 tokens peut tronquer une réponse de 30 à 50 tokens même sans erreur. Vérifiez le texte et `stopReason`. Notez l’agent, les instructions, rapports, décisions, écarts et différences avec 2-1.

### Rendre le devoir

Dans [answer.md](answer.md), notez votre niveau, votre travail, les résultats et vos questions. Distinguez l’usage de l’IA et vos propres vérifications. Poussez sur `lec07`.

## Références

- [Flux Terraform](https://developer.hashicorp.com/terraform/intro/core-workflow) · [S3](https://developer.hashicorp.com/terraform/language/backend/s3) · [Fournisseur AWS](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [AWS CLI et SSO](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sso.html) · [Prix Bedrock](https://aws.amazon.com/bedrock/pricing/) · [Secrets Manager](https://docs.aws.amazon.com/secretsmanager/latest/userguide/create_secret.html)
- [Gemini](https://ai.google.dev/gemini-api/docs/text-generation) · [Quotas Gemini](https://ai.google.dev/gemini-api/docs/rate-limits)
- [Versions Lambda](https://docs.aws.amazon.com/lambda/latest/dg/configuration-versions.html) · [Alias pondéré](https://docs.aws.amazon.com/lambda/latest/dg/configuring-alias-routing.html) · [Ressource Terraform](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/lambda_alias)
- [Reconstruire un Codespace](https://docs.github.com/en/codespaces/developing-in-a-codespace/rebuilding-the-container-in-a-codespace)
