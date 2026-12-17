# AIE2026 : dépôt des exercices et des devoirs

Ce dépôt sert aux exercices et aux devoirs du cours AI Engineering Pilot Course (AIE2026).
Tout au long du cours, vous développerez progressivement un **agent qui vous aide à apprendre l’ingénierie de l’IA**.

## Environnement prévu

Les exercices sont conçus pour être réalisés **avec un navigateur uniquement**. Aucune installation sur votre PC n’est nécessaire.

| Outil | Utilisation | Points à retenir |
|---|---|---|
| Compte GitHub **personnel** | Créer un fork de ce dépôt et rendre le travail avec une branche de travail et une PR | Les comptes gérés par une entreprise ou un établissement peuvent restreindre Codespaces et Copilot |
| GitHub Codespaces | Environnement de développement pour Lecture 01, Lecture 03, Lecture 05, etc. La configuration `.devcontainer/` prépare automatiquement un conteneur avec Python 3.12, uv et Node.js | Le quota gratuit d’un compte personnel est de 120 heures-cœur par mois (environ 60 heures avec 2 cœurs). **Arrêtez le Codespace après utilisation** |
| GitHub Copilot (Free suffit) | Complétion de code et chat | Free impose un plafond mensuel pour les complétions et le chat |
| Gemini API (offre gratuite de Google AI Studio) | Appeler le LLM. Créez une clé avec un compte Google **personnel** et transmettez-la via le secret Codespaces `GEMINI_API_KEY` | L’offre gratuite impose des limites par minute et par jour (voir « Hypothèses et contraintes ») |
| Google Colab (GPU T4, offre gratuite) | Uniquement pour l’entraînement LoRA de Lecture 02 | La durée d’utilisation du GPU est limitée. Supprimez l’environnement d’exécution à la fin |
| Compte AWS attribué par le cours | Déploiement du cours 07. Connectez-vous avec `aws sso login` | Les ressources sont facturées. Nettoyez-les après l’exercice et le devoir |

Pour travailler sur votre PC, installez Python 3.12 et [uv](https://docs.astral.sh/uv/), exécutez `uv sync --frozen`, puis définissez la variable d’environnement `GEMINI_API_KEY`.

## Pour commencer (Lecture 01)

1. Créez un **fork** de ce dépôt dans votre compte
2. Créez une clé Gemini API dans [Google AI Studio](https://aistudio.google.com/apikey)
3. Dans GitHub, ajoutez `GEMINI_API_KEY` sous **Settings → Codespaces → Secrets** et sélectionnez votre fork parmi les dépôts autorisés
4. Dans votre fork, choisissez **Code → Codespaces → Create codespace on main**
5. Vérifiez le fonctionnement dans le terminal

```bash
uv run pytest -q
uv run python -m app.ask "Qu’est-ce que LoRA ?"
```

Consultez [les instructions détaillées : lectures/01/problem.md](lectures/01/problem.md).

<a id="lecture-05-rag"></a>

## Lecture 05 : rechercher dans les documents de cours

La base de recherche fournie couvre 214 pages des cours principaux de Lecture 01 à Lecture 03. Elle reprend les vecteurs de la source japonaise et renvoie le texte traduit. Le contexte complet contient 8 documents et 398 pages, dont les exercices des cours 01 et 02.

Les consignes d’exercice et de devoir sont dans [lectures/05/problem.md](lectures/05/problem.md). Notez vos résultats dans [lectures/05/answer.md](lectures/05/answer.md).

La base de recherche `data/rag_data/index.sqlite3` est fournie avec les embeddings des 214 pages des cours principaux de Lecture 01 à Lecture 03. Définissez `GEMINI_API_KEY` et installez les dépendances à la racine du dépôt pour essayer la recherche et les réponses. L’embedding des questions et la génération des réponses utilisent l’API.

```bash
uv sync --frozen
uv run python -m app.retrieval "LoRA QLoRA différence"
uv run python -m app.agent --trace "Quelle différence entre LoRA et QLoRA ?"
uv run python -m app.agent --graph --trace "Quelle différence entre LoRA et QLoRA ?"
```

Si vous modifiez les textes ou la configuration des embeddings, créez une base expérimentale. Dans le terminal où `AIE_RAG_DB` est défini, la création et la recherche utilisent toutes deux ce chemin.

```bash
export AIE_RAG_DB="$PWD/.cache/rag/custom.sqlite3"
uv run python -m scripts.build_rag_index
```

Pour recréer cette base expérimentale, ajoutez `--rebuild` à la commande de création. Pour revenir à la base fournie, exécutez `unset AIE_RAG_DB`. Les modes Tree (`--tree`) et contexte complet (`--full-context`) n’ont pas besoin de base de recherche.

## Cours 07 — Déployer un chat sur AWS

Consultez [l’exercice et le devoir](lectures/07/problem.md) et [le modèle de rendu](lectures/07/answer.md). Déployez [simplechat](simplechat/) (Bedrock) avec Terraform. Après la synchronisation, reconstruisez le conteneur Codespaces pour installer Terraform et AWS CLI. Le [README de l’application](simplechat/README.md) récapitule les commandes.

## Cours 08 — Consigner les changements et appliquer un contrôle qualité

Consultez [l’exercice et le devoir](lectures/08/problem.md) et [le modèle](lectures/08/answer.md). Le contrôle exécute les tests et les cas de régression, puis consigne les résultats en local dans MLflow.

```bash
uv run --with mlflow==3.18.0 python -m app.gate
uv run python -m app.gate --stage 0
uv run --with mlflow==3.18.0 mlflow server --backend-store-uri sqlite:///.cache/mlflow/mlflow.db --port 5000
```

## Cours 09 — Lancer open-quri et comparer les réponses après une modification du prompt système

Consultez [l’exercice et le devoir](lectures/09/problem.md) et [le modèle de réponse](lectures/09/answer.md).

Lancez [matsuolab/open-quri](https://github.com/matsuolab/open-quri) dans Codespaces ou en local avec l’archive ZIP de l’index fournie. Rendez vos résultats dans `answer.md` dans votre fork du dépôt du cours.

## Structure

```
.devcontainer/   Définition de l’environnement Codespaces (Python 3.12, uv, Node.js, Terraform, AWS CLI ; uv sync --frozen au démarrage)
app/
  config.py      Lecture du nom du modèle et de la clé API
  ask.py         Lecture 01 : poser une question au LLM
  tools.py       Lecture 03 : outils de l’agent (recherche dans le glossaire, etc.)
  agent.py       Lecture 03 : agent d’aide avec Pydantic AI (Lecture 05 recherche dans les supports de cours)
  judge.py       Lecture 04 : faire évaluer un jeu de cas par un LLM et mesurer l’accord avec les annotations humaines
  retrieval.py   Lecture 05 : recherche dans les documents, parcours Tree et Graph, contexte complet
  mcp_server.py  Lecture 06 : serveur MCP qui expose le glossaire
  mcp_agent.py   Lecture 06 : agent qui utilise les outils des serveurs MCP (client MCP)
  mcp_servers.json Lecture 06 : configuration des serveurs MCP à utiliser (format mcpServers)
  gate.py        Cours 08 : contrôle qualité et enregistrement MLflow
data/
  glossary.json  Glossaire du cours
  lectures/      Points essentiels de chaque séance
  eval/          Lecture 04 : jeu d’évaluation (lec04_cases.jsonl) et grille d’évaluation (rubric.md)
                  Cours 08 : cas, configuration et référence (lec08_*)
  rag_data/      Lecture 05 : textes (lectures.json), table des matières (tree.json), relations entre pages et termes (graph.json), base de recherche (index.sqlite3)
tools/
  annotate.py    Lecture 04 : interface d’annotation (Streamlit, ajouté temporairement avec uv run --with)
.streamlit/      Configuration Streamlit (accès par le transfert de ports Codespaces)
lectures/NN/
  problem.md     Exercices et devoirs de la séance
  answer.md      Fichier à remplir et à rendre
  08/gate.yml    Cours 08 : modèle GitHub Actions
notebooks/       Lecture 02 : notebook LoRA à exécuter dans Google Colab (lora_format_tuning.ipynb)
scripts/
  build_rag_index.py Lecture 05 : créer les embeddings des documents et la base de recherche
  make_sft_dataset.py Lecture 02 : préparer les données d’entraînement
simplechat/      Chat déployé sur AWS au cours 07
tests/           Tests (sans clé API)
pyproject.toml / uv.lock  Dépendances et versions verrouillées
```

## Rendre le travail

1. Créez une branche de travail pour chaque séance (exemple : `git switch -c lec01`)
2. Réalisez les exercices et le devoir, puis remplissez `lectures/NN/answer.md`
3. Faites un push et créez une PR de la branche de travail vers `main`, **dans votre propre fork**

Chaque devoir propose trois niveaux : « bases », « mise en œuvre » et « approfondissement ». Il suffit d’en réaliser un. Pour le cours 07, suivez dans l’ordre Bases, Mise en œuvre, Approfondissement 1 et 2, puis rendez ce que vous avez terminé.

## Hypothèses et contraintes

- **Les versions des dépendances sont verrouillées** (`uv.lock` : Python 3.12, pydantic-ai-slim 2.57.0, google-genai 2.31.0). Elles ne seront pas mises à jour pendant le cours. Installez-les telles quelles avec `uv sync --frozen`.
- **Le modèle par défaut est `gemini-3.5-flash-lite`**. Vous pouvez le changer avec la variable d’environnement `AIE_MODEL` (voir « Changer de modèle »). Vous pouvez aussi utiliser d’autres modèles ou une API souscrite à titre personnel
- **L’offre gratuite de Gemini API impose des limites de débit**. L’agent (à partir de Lecture 03) appelle plusieurs fois le LLM pour une question et atteint donc les limites plus vite que dans Lecture 01. Si le message `Limite de débit atteinte` apparaît, attendez environ une minute. Si `Le modèle est saturé (503)` persiste, essayez `AIE_MODEL=gemini-3.1-flash-lite`
- **Transmettez la clé API uniquement via la variable d’environnement `GEMINI_API_KEY`**. Ne la collez pas dans le code, les commits ou un chat. En cas de fuite, supprimez-la dans AI Studio et créez-en une autre
- Codespaces peut accéder à Internet, mais les connexions entrantes vers Codespaces sont bloquées (le transfert de ports est privé par défaut). Les serveurs MCP que vous lancez au cours 06 s’exécutent dans Codespaces
- Les tests (`uv run pytest -q`) fonctionnent sans clé API (ils utilisent TestModel, qui n’appelle pas de LLM)

## Règles à respecter

- **N’écrivez pas de clé API dans le code ou les commits.** Utilisez un secret Codespaces
- **Arrêtez Codespaces après utilisation.** Si vous épuisez le quota gratuit, vous ne pourrez plus le démarrer
- Vous pouvez utiliser des outils d’IA comme Copilot. Lisez et comprenez le code proposé avant de l’adopter

## Changer de modèle

Le modèle par défaut est `gemini-3.5-flash-lite`. Vous pouvez le changer avec la variable d’environnement `AIE_MODEL`.

```bash
AIE_MODEL=gemini-3.5-flash uv run python -m app.ask "Qu’est-ce que LoRA ?"
```

L’offre gratuite limite le nombre de requêtes par minute et par jour. Consultez [les limites de débit de Gemini API](https://ai.google.dev/gemini-api/docs/rate-limits).
