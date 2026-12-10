# lambda/index.py
import json
import os
import boto3
import re  # Importer le module d’expressions régulières.
from datetime import datetime, timedelta, timezone
from botocore.config import Config
from botocore.exceptions import ClientError


# Extraire la région du contexte Lambda.
def extract_region_from_arn(arn):
    # Format de l’ARN : arn:aws:lambda:region:account-id:function:function-name
    match = re.search('arn:aws:lambda:([^:]+):', arn)
    if match:
        return match.group(1)
    return "us-east-1"  # Région par défaut

# Initialiser le client global avant l’exécution du gestionnaire.
bedrock_client = None
bedrock_region = None

# ID du modèle
MODEL_ID = os.environ.get("MODEL_ID", "us.amazon.nova-lite-v1:0")

# ------------------------------------------------------------
# Basculement vers l’accès Bedrock partagé
# Dispositif temporaire pour le cours 07. Ne l’utilisez pas pour le projet final.
# Le rôle partagé est supprimé après la date limite du devoir.
#
# Si Bedrock est indisponible sur votre compte (vérification en cours ou quota
# journalier de jetons nul), endossez le rôle partagé du compte de l’équipe du cours
# et invoquez Bedrock sur ce compte. Seuls les modèles Amazon Nova sont disponibles.
# ------------------------------------------------------------
SHARED_BEDROCK_ROLE_ARN = os.environ.get("SHARED_BEDROCK_ROLE_ARN", "")
use_shared_bedrock = False   # Après le basculement, cette instance Lambda conserve l’accès partagé.
shared_bedrock_client = None
shared_bedrock_expiration = None


def cannot_use_own_bedrock(error):
    # Vérifier si l’erreur indique que Bedrock est indisponible sur ce compte.
    if not isinstance(error, ClientError):
        return False
    code = error.response.get("Error", {}).get("Code", "")
    message = error.response.get("Error", {}).get("Message", "")
    return ((code == "AccessDeniedException" and "being verified" in message)
            or (code == "ThrottlingException" and "tokens per day" in message))


def get_shared_bedrock_client():
    # Endosser le rôle partagé et créer un client Bedrock avec ses identifiants temporaires.
    # Les identifiants expirent au bout d’une heure. Renouvelez-les à moins de cinq minutes de l’expiration.
    global shared_bedrock_client, shared_bedrock_expiration
    now = datetime.now(timezone.utc)
    if shared_bedrock_client is None or shared_bedrock_expiration - now < timedelta(minutes=5):
        sts = boto3.client('sts', region_name=bedrock_region)
        credentials = sts.assume_role(
            RoleArn=SHARED_BEDROCK_ROLE_ARN,
            RoleSessionName="simplechat-shared-bedrock"
        )["Credentials"]
        shared_bedrock_client = boto3.client(
            'bedrock-runtime',
            region_name=bedrock_region,
            aws_access_key_id=credentials["AccessKeyId"],
            aws_secret_access_key=credentials["SecretAccessKey"],
            aws_session_token=credentials["SessionToken"]
        )
        shared_bedrock_expiration = credentials["Expiration"]
    return shared_bedrock_client


def invoke_bedrock(**kwargs):
    # Invoquer d’abord Bedrock sur votre compte. Basculer uniquement en cas d’indisponibilité.
    global use_shared_bedrock
    if not use_shared_bedrock:
        try:
            return bedrock_client.invoke_model(**kwargs)
        except ClientError as error:
            if not SHARED_BEDROCK_ROLE_ARN or not cannot_use_own_bedrock(error):
                raise
            print("This account cannot use Bedrock yet:", error.response["Error"]["Code"])
            print("Switching to the shared Bedrock role (temporary, for lecture 7):", SHARED_BEDROCK_ROLE_ARN)
            use_shared_bedrock = True
    return get_shared_bedrock_client().invoke_model(**kwargs)

# Limiter le volume par requête pour maîtriser le coût de Bedrock.
MAX_MESSAGE_CHARS = 4000     # Caractères par message
MAX_HISTORY_MESSAGES = 20    # Messages d’historique envoyés au modèle, les plus anciens étant écartés en premier

# En-têtes de réponse HTTP pour l’interface (CORS)
RESPONSE_HEADERS = {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type,X-Amz-Date,Authorization,X-Api-Key,X-Amz-Security-Token",
    "Access-Control-Allow-Methods": "OPTIONS,POST"
}


# Exception pour les requêtes invalides (renvoie HTTP 400).
class BadRequest(Exception):
    pass


def make_response(status_code, body):
    return {
        "statusCode": status_code,
        "headers": RESPONSE_HEADERS,
        "body": json.dumps(body)
    }


# Valider le corps de la requête, puis extraire le message et l’historique.
def parse_request(event):
    try:
        body = json.loads(event.get('body') or '')
    except json.JSONDecodeError:
        raise BadRequest("request body must be JSON")
    if not isinstance(body, dict):
        raise BadRequest("request body must be a JSON object")

    message = body.get('message')
    if not isinstance(message, str) or not message.strip():
        raise BadRequest("message must be a non-empty string")
    if len(message) > MAX_MESSAGE_CHARS:
        raise BadRequest(f"message must be at most {MAX_MESSAGE_CHARS} characters")

    conversation_history = body.get('conversationHistory', [])
    if not isinstance(conversation_history, list):
        raise BadRequest("conversationHistory must be a list")
    for msg in conversation_history:
        if (not isinstance(msg, dict)
                or msg.get("role") not in ("user", "assistant")
                or not isinstance(msg.get("content"), str)
                or len(msg["content"]) > MAX_MESSAGE_CHARS):
            raise BadRequest("conversationHistory has an invalid message")

    # Conserver uniquement les MAX_HISTORY_MESSAGES messages les plus récents.
    # La conversation doit commencer par l’utilisateur. Écartez les premiers tours de l’assistant.
    history = conversation_history[-MAX_HISTORY_MESSAGES:]
    while history and history[0]["role"] != "user":
        history = history[1:]

    return message, history


def lambda_handler(event, context):
    try:
        # Lire la région d’exécution dans le contexte, puis initialiser le client.
        global bedrock_client, bedrock_region
        if bedrock_client is None:
            bedrock_region = extract_region_from_arn(context.invoked_function_arn)
            # Limiter à une nouvelle tentative pour ne pas retarder le basculement vers le compte partagé.
            bedrock_client = boto3.client('bedrock-runtime', region_name=bedrock_region,
                                          config=Config(retries={"mode": "standard", "max_attempts": 2}))
            print(f"Initialized Bedrock client in region: {bedrock_region}")

        # L’événement peut contenir des jetons dans Authorization et des adresses e-mail.
        # Évitez donc de journaliser l’événement brut.

        # Analyser le corps de la requête.
        message, conversation_history = parse_request(event)

        print("Processing message:", message)
        print("Using model:", MODEL_ID)

        # Utiliser l’historique de la conversation.
        messages = conversation_history.copy()

        # Ajouter le message de l’utilisateur.
        messages.append({
            "role": "user",
            "content": message
        })

        # Construire le contenu de la requête pour Nova Lite.
        # Inclure l’historique de la conversation.
        bedrock_messages = []
        for msg in messages:
            if msg["role"] == "user":
                bedrock_messages.append({
                    "role": "user",
                    "content": [{"text": msg["content"]}]
                })
            elif msg["role"] == "assistant":
                bedrock_messages.append({
                    "role": "assistant",
                    "content": [{"text": msg["content"]}]
                })

        # Contenu de la requête pour invoke_model
        request_payload = {
            "messages": bedrock_messages,
            "inferenceConfig": {
                "maxTokens": 512,
                "stopSequences": [],
                "temperature": 0.7,
                "topP": 0.9
            }
        }

        # Utiliser ensure_ascii=False pour conserver un texte Unicode lisible sans séquences d’échappement.
        print("Calling Bedrock invoke_model API with payload:", json.dumps(request_payload, ensure_ascii=False))

        # Appeler invoke_model via Bedrock partagé si le service est indisponible sur ce compte.
        response = invoke_bedrock(
            modelId=MODEL_ID,
            body=json.dumps(request_payload),
            contentType="application/json"
        )

        # Analyser la réponse.
        response_body = json.loads(response['body'].read())
        print("Bedrock response:", json.dumps(response_body, default=str, ensure_ascii=False))

        # Valider la réponse.
        if not response_body.get('output') or not response_body['output'].get('message') or not response_body['output']['message'].get('content'):
            raise Exception("No response content from the model")

        # Récupérer la réponse de l’assistant.
        assistant_response = response_body['output']['message']['content'][0]['text']

        # Ajouter la réponse de l’assistant à l’historique.
        messages.append({
            "role": "assistant",
            "content": assistant_response
        })

        # Renvoyer une réponse de succès.
        return make_response(200, {
            "success": True,
            "response": assistant_response,
            "conversationHistory": messages
        })

    except BadRequest as error:
        print("Bad request:", str(error))
        return make_response(400, {
            "success": False,
            "error": str(error)
        })

    except Exception as error:
        # Réserver aux journaux les détails de diagnostic, dont les ARN des rôles.
        print("Error:", str(error))
        return make_response(500, {
            "success": False,
            "error": "Internal server error"
        })
