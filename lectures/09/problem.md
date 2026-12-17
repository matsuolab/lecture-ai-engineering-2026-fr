# Exercice et devoir du cours 09 — Lancer open-quri et comparer les réponses après une modification du prompt système

## Objectifs

Mettez en pratique les quatre étapes d’amélioration vues au cours 09 sur un petit nombre de cas. Recueillez et classez les réponses, formulez une hypothèse sur la cause du problème, choisissez une seule modification minimale et comparez les résultats avant et après. À la fin, vous saurez effectuer ces quatre opérations.

- Lancer open-quri sur votre ordinateur ou dans Codespaces et obtenir une réponse à une question.
- Lire la trace dans le terminal et examiner les passages qui ont servi à produire la réponse.
- Modifier un seul élément du prompt système.
- Reposer la même question et comparer les deux réponses.

[open-quri](https://github.com/matsuolab/open-quri) est le dépôt public issu de Quri, l’assistant conversationnel qui répond aux questions sur le cours. Vous pouvez utiliser votre ordinateur ou GitHub Codespaces. Si vous pouvez configurer un environnement local, il sera plus fiable pour l’exercice et le devoir. Seul le devoir est à rendre. Comme pour les cours précédents, remplissez `lectures/09/answer.md` dans votre fork du dépôt du cours et ouvrez une pull request (PR). Vous pouvez reprendre les questions et les modifications de l’exercice.

Choisissez OpenAI ou Gemini pour générer les réponses. Quri (quri.omnicamp.us) utilise les modèles d’OpenAI. Choisissez OpenAI si vous acceptez de payer les frais d’API. Pour rester dans les limites de l’offre gratuite, utilisez la clé API Gemini enregistrée au cours 01.

## Matériel nécessaire

Vous exécuterez open-quri et rendrez votre devoir dans le dépôt du cours.

| Élément | Emplacement | Rôle |
|---|---|---|
| open-quri | Votre ordinateur ou un Codespace de votre fork | Agent et interface de réponse aux questions |
| Index des supports | `apps/demo-api/data/index.sqlite` dans open-quri | Contenu à interroger. Décompressez l’archive ZIP fournie pour obtenir ce fichier. |
| Traces | Terminal de `pnpm dev` et `apps/demo-api/data/traces.jsonl` dans open-quri | Recherches, passages renvoyés et éléments justificatifs pour chaque question |
| Prompt système | `_ANSWER_RULES` dans `packages/chat-core/src/quri_chat_core/infrastructure/pydantic_ai_engine.py` dans open-quri | Règles de rédaction des réponses que vous modifierez à l’étape 3 (STEP 3) |
| Fichier à rendre | [lectures/09/answer.md](answer.md) dans le dépôt du cours | Résultats du devoir |

L’index contient les supports en japonais des cours 01 à 08 et les documents communs de la formation `aie-2026` sur Quri (quri.omnicamp.us). Les supports sont distribués séparément du dépôt open-quri. Téléchargez l’index dans le dossier réservé aux personnes inscrites au cours.

- [Index des supports sur Google Drive](https://drive.google.com/drive/folders/1kOOZ3clEJuBNbzxcH8nkg7p2XpcSaYO)

| Archive ZIP | Utilisation |
|---|---|
| `aie-index-openai.zip` | Avec une clé API OpenAI, pour utiliser les modèles d’OpenAI comme Quri (quri.omnicamp.us). L’API est payante. |
| `aie-index-gemini.zip` | Avec la clé API Gemini du cours 01 pour profiter de l’offre gratuite. |

## Exercice (40 minutes)

Prévoyez environ 38 minutes de la préparation à la fin de STEP 4.

### Préparation — Configurer open-quri (environ 5 minutes)

Choisissez l’installation locale (A) ou Codespaces (B). Si possible, optez pour A. Vous pourrez réutiliser l’environnement pour le devoir sans avoir à arrêter le Codespace ni à surveiller le solde d’heures gratuites.

#### Option A — Sur votre ordinateur

Terminez cette préparation avant le cours pour commencer directement par STEP 1. La procédure a été testée sur macOS. Sous Windows, suivez-la dans WSL.

1. Installez les trois outils suivants ou vérifiez les versions installées.
   - Node.js 24. Le résultat de `node -v` doit commencer par `v24`.
   - pnpm 10. Exécutez `corepack enable` avec Corepack fourni avec Node.js.
   - [uv](https://docs.astral.sh/uv/getting-started/installation/) 0.12.10 ou version ultérieure. Vérifiez avec `uv --version`. uv installe automatiquement Python 3.13.
2. Clonez open-quri et installez ses dépendances.

```bash
git clone https://github.com/matsuolab/open-quri.git
cd open-quri
pnpm install --frozen-lockfile --filter 'learning-app...'
uv sync --frozen --package quri-demo-api
```

3. Copiez l’exemple de configuration pour créer `apps/demo-api/.env`.

```bash
cp apps/demo-api/.env.example apps/demo-api/.env
```

4. Ouvrez `apps/demo-api/.env` dans votre éditeur, configurez le modèle et enregistrez le fichier. Git ignore ce fichier.
   - **OpenAI** — Collez votre clé API après `OPENAI_API_KEY=`. Vérifiez que `ANSWER_AGENT_MODEL_NAME` vaut `gpt-5.6-luna` et corrigez la valeur si nécessaire.
   - **Gemini** — Remplacez les trois premières lignes, de `LLM_PROVIDER=openai` à la ligne `ANSWER_AGENT_MODEL_NAME=` incluse, par les lignes ci-dessous. Remplacez `...` par votre clé API Gemini du cours 01.

```text
LLM_PROVIDER=gemini
GEMINI_API_KEY=...
ANSWER_AGENT_MODEL_NAME=gemini-3.5-flash-lite
```

5. Téléchargez l’archive ZIP du modèle choisi depuis Google Drive et décompressez-la dans `apps/demo-api/`. L’exemple utilise OpenAI. Pour Gemini, utilisez `aie-index-gemini.zip`. Adaptez le chemin au dossier de téléchargement.

```bash
unzip ~/Downloads/aie-index-openai.zip -d apps/demo-api
```

Dès que `apps/demo-api/data/index.sqlite` existe, passez à STEP 1.

#### Option B — Dans Codespaces

La création d’un Codespace prend quelques minutes. Lancez-la pendant les explications.

1. Ouvrez [matsuolab/open-quri](https://github.com/matsuolab/open-quri) et cliquez sur **Fork** en haut à droite pour créer un fork dans votre compte.
2. Dans la section **Secrets** de [Settings → Codespaces](https://github.com/settings/codespaces) sur GitHub, enregistrez les secrets nécessaires. Dans les deux cas, sélectionnez votre nouveau fork d’open-quri sous **Repository access**. Gardez les clés hors du code et des commits.
   - **OpenAI** — Utilisez **New secret** pour ajouter `OPENAI_API_KEY` avec votre clé API OpenAI et `ANSWER_AGENT_MODEL_NAME` avec la valeur `gpt-5.6-luna`.
   - **Gemini** — Modifiez le secret `GEMINI_API_KEY` enregistré au cours 01, ajoutez le fork sous **Repository access** et enregistrez.
3. Sur la page du fork d’open-quri, cliquez sur **Code → Codespaces → Create codespace on main**. VS Code s’ouvre dans le navigateur et les dépendances s’installent automatiquement. Attendez le retour de l’invite du terminal.
4. **Pour Gemini uniquement** — Dans l’explorateur à gauche, créez `apps/demo-api/.env`, ajoutez les deux lignes suivantes et enregistrez. Git ignore ce fichier.

```text
LLM_PROVIDER=gemini
ANSWER_AGENT_MODEL_NAME=gemini-3.5-flash-lite
```

5. Téléchargez l’archive ZIP correspondante depuis Google Drive. Glissez-la dans `apps/demo-api/` dans l’explorateur, puis exécutez la commande suivante. Pour Gemini, remplacez le nom de l’archive OpenAI par `aie-index-gemini.zip`.

```bash
cd apps/demo-api && unzip aie-index-openai.zip && cd ../..
```

La préparation est terminée lorsque `apps/demo-api/data/index.sqlite` existe.

- Si vous avez effectué le point 2 après avoir créé le Codespace, cliquez en bas à gauche sur **Codespaces → Stop Current Codespace**, puis rouvrez-le depuis votre fork.
- Avec Gemini, si le fichier `.env` manque, `LLM_PROVIDER` garde la valeur par défaut `openai`. L’application cherche une clé OpenAI et démarre en mode simulé si elle n’en trouve pas.
- Si l’archive ZIP ne correspond pas à `LLM_PROVIDER`, le démarrage s’interrompt en signalant une incompatibilité des modèles de plongement vectoriel.

### STEP 1 — Lancer l’application et poser une question (environ 10 minutes)

**Objectif** — Envoyer une question depuis l’interface et obtenir une réponse.

1. Lancez `pnpm dev`. Vérifiez le message de démarrage de `demo-api` sur `http://localhost:8001` et de `learning-app`, ainsi que la valeur `LLM_PROVIDER=openai` ou `LLM_PROVIDER=gemini` selon votre choix.
2. En local, ouvrez http://localhost:5173 dans votre navigateur. Dans Codespaces, ouvrez le port 5173 depuis l’onglet **Ports** si la page ne s’ouvre pas automatiquement.
3. Posez une question sur les supports et vérifiez que vous obtenez une réponse.
4. Dans le terminal de `pnpm dev`, lisez les lignes entre `--- trace ---` et `--- end trace ---`.

Vous retrouverez les quatre éléments observés avec `--trace` aux cours 03, 05 et 06 (question, recherche, passages renvoyés, réponse et citations), auxquels s’ajoute un relevé des éléments justificatifs.

| Ligne | Contenu |
|---|---|
| `[question]` | Votre question |
| `[tool call]` | Appel de recherche et termes recherchés (`query`) |
| `[tool return]` | Nombre de passages renvoyés et, pour chacun, identifiant, titre de la source, type de recherche, score et extrait |
| `[answer basis]` | Type de réponse déclaré par le modèle, par exemple `grounded` pour une réponse fondée sur les supports, nombre de passages à l’appui et motifs d’exclusion de certains identifiants |
| `[citations]` | Sources affichées dans l’interface |
| `[answer]` | Longueur de la réponse en caractères, durée en secondes et nombre de jetons |
| `[versions]` | Nom du modèle et empreinte du prompt système (`prompt=`) |

Ces informations sont aussi enregistrées dans `apps/demo-api/data/traces.jsonl` à raison d’une ligne par question.

### STEP 2 — Poser trois questions et prendre des notes (environ 9 minutes)

**Objectif** — Attribuer une appréciation (○, △ ou ×) et une courte note à chaque réponse.

1. Préparez trois questions dont vous pouvez vérifier la réponse dans les supports.
2. Envoyez-les une par une, lisez chaque réponse et attribuez-lui ○, △ ou ×.
3. Lisez les traces. La recherche a-t-elle renvoyé les passages nécessaires ? Des identifiants ont-ils été écartés lors de la sélection des éléments justificatifs ?
4. Notez en quelques mots l’origine probable du problème.

Variez les types de questions en vous inspirant des exemples suivants.

| Thème | Exemple |
|---|---|
| Procédure ou commande | Quelle commande utiliser pour recréer une branche d’exercice ? |
| Plusieurs cours | En quoi les exercices des cours 03 et 05 diffèrent-ils ? |
| Chiffres ou échéances | Quelle est la date limite de remise du devoir ? |
| Conditions | À quelles conditions le devoir est-il considéré comme terminé ? |

- Les trois réponses peuvent obtenir ○. Dans ce cas, appuyez-vous sur les passages renvoyés pour expliquer ce qui a permis de bien répondre.
- Prévoyez une question sur une procédure ou une commande pour STEP 3.

### STEP 3 — Modifier un seul élément du prompt système et reposer la question (environ 10 minutes)

**Objectif** — Conserver les deux réponses à une même question, avant et après la modification.

1. Dans open-quri, ouvrez le fichier suivant. `_ANSWER_RULES` est le prompt système qui régit la rédaction de la réponse. Dans Codespaces, ouvrez un autre terminal en plus de celui de `pnpm dev` et tapez `code` suivi du chemin.

```text
packages/chat-core/src/quri_chat_core/infrastructure/pydantic_ai_engine.py
```

2. Cherchez `"If only partial or indirect evidence exists in the materials, hedge your answer "`. La ligne suivante est `"and separate the material-grounded part from the general-knowledge supplement.\n"`. Entre `supplement.` et `\n"`, insérez un espace simple, puis ajoutez la phrase anglaise ci-dessous sur la même ligne, à l’intérieur des guillemets (`"`). L’enregistrement relance automatiquement demo-api.

```text
Even when the materials support most of the answer, label any step, command, or recommendation that does not appear in the retrieved materials as a general-knowledge supplement.
```

Cette consigne demande de signaler comme complément de connaissances générales toute étape, commande ou recommandation absente des documents retrouvés, même si ces documents étayent l’essentiel de la réponse.

3. Ouvrez une nouvelle conversation et renvoyez mot pour mot une question de STEP 2. Choisissez celle dont la réponse contenait, d’après vos notes, des éléments absents des passages. À défaut, reprenez la question sur une procédure ou une commande.
4. Comparez les réponses avant et après la modification. Vérifiez aussi que `prompt=` a changé sur la ligne `[versions]` de la trace.

- Une nouvelle conversation évite que les échanges précédents influencent la réponse.
- Décrivez le résultat tel quel, même si la réponse reste identique ou si les mentions ajoutées la rendent difficile à lire.

### STEP 4 — Arrêter open-quri (environ 4 minutes)

**Objectif** — Conserver les résultats et arrêter open-quri ainsi que le Codespace, le cas échéant.

1. Conservez vos questions, appréciations, notes, les deux réponses de STEP 3 et les valeurs `prompt=` correspondantes. Vous pourrez les reprendre dans `answer.md` pour le devoir.
2. Si vous avez modifié le fichier à STEP 3, annulez la modification et enregistrez.
3. Appuyez sur **Ctrl+C** dans le terminal de `pnpm dev`. Dans Codespaces, cliquez ensuite en bas à gauche sur **Codespaces → Stop Current Codespace**.

Seul le devoir est à rendre. Vous pouvez terminer les étapes restantes en faisant le devoir.

### Dépannage

Si le problème persiste, indiquez les symptômes et le message affiché dans le chat du cours.

| Symptôme | Solution |
|---|---|
| La création du Codespace reste bloquée | Actualisez la page. Si nécessaire, recréez le Codespace. |
| Démarrage en mode simulé en local | Vérifiez `LLM_PROVIDER`, la clé (`OPENAI_API_KEY` ou `GEMINI_API_KEY`) et `ANSWER_AGENT_MODEL_NAME` dans `apps/demo-api/.env`, ainsi que la présence de `apps/demo-api/data/index.sqlite`. Une version de uv antérieure à 0.12.10 peut aussi déclencher ce mode. Vérifiez avec `uv --version` et exécutez `uv self update` si nécessaire. |
| Démarrage en mode simulé dans Codespaces | Vérifiez que le fork d’open-quri figure dans **Repository access** du secret. Vérifiez aussi `LLM_PROVIDER` dans `apps/demo-api/.env` pour Gemini et l’index dans `apps/demo-api/data/index.sqlite`. Après toute modification d’un secret, arrêtez et rouvrez le Codespace. |
| Modèles de plongement incompatibles au démarrage | Faites correspondre l’archive à `LLM_PROVIDER`. Utilisez `aie-index-gemini.zip` pour Gemini ou `aie-index-openai.zip` pour OpenAI. |
| Le port 5173 ne s’ouvre pas | Vérifiez que `pnpm dev` tourne et, dans Codespaces, que le port est transféré sous **Ports**. |
| `pnpm install` signale une version incompatible de Node.js | Vérifiez que la sortie de `node -v` commence par `v24`. Avec nvm, lancez `nvm use` dans open-quri. Le fichier `.nvmrc` indique 24. |
| Erreur 429 ou 503 | Le code 429 indique une limite de requêtes, par exemple celle de l’offre gratuite Gemini. Le code 503 indique une surcharge. Attendez une minute et réessayez. Si le code 503 persiste, attendez plus longtemps. |
| Aucune réponse après STEP 3 | Lisez l’erreur dans le terminal. Vérifiez que la phrase ajoutée est entre guillemets, corrigez et enregistrez. |
| La réponse reste identique après la modification | Vérifiez `prompt=` dans la trace. Si la valeur est inchangée, vérifiez que vous avez enregistré le fichier. |
| Aucune trace dans le terminal | Retirez le réglage `QURI_TRACE=0` de `.env` s’il est présent et redémarrez. |

## Devoir — Réaliser un niveau au choix

Choisissez un seul des trois niveaux.

| Niveau | Travail demandé |
|---|---|
| Bases | Rédigez au moins 10 questions d’évaluation. Attribuez ○, △ ou × aux réponses, classez les échecs et comptez les cas par catégorie. |
| Mise en œuvre | Réalisez le niveau Bases avec au moins 20 questions. Choisissez une catégorie, lisez tous ses cas et formulez une hypothèse. Modifiez un seul élément et comparez deux cas avant et après. |
| Approfondissement | Réduisez le délai ou le coût sans dégrader la qualité. Réalisez le niveau Bases avec au moins 20 questions, modifiez un seul élément et comparez toutes les réponses. Vérifiez si la durée ou le nombre de jetons diminue sans augmenter le nombre de ×. |

Réutilisez l’environnement de l’exercice pour éviter de répéter la préparation. Si vous gardez la même configuration d’open-quri et le même modèle, les trois questions et les notes de STEP 2 comptent pour le devoir. Pour les niveaux Mise en œuvre et Approfondissement, vous pouvez reprendre la modification et la comparaison de STEP 3.

Avec l’offre gratuite Gemini, envoyez environ deux questions par minute. Vous pouvez répartir le travail sur plusieurs jours, car le quota quotidien se renouvelle chaque jour. Renvoyez les questions qui ont provoqué une erreur, car elles ne laissent aucune trace.

### Bases

Recueillez et classez les réponses avec les réglages initiaux.

1. Préparez au moins 10 questions dont vous pouvez vérifier la réponse dans les supports.
2. Envoyez-les une par une et évaluez chaque réponse avec ○, △ ou ×.
3. Lisez chaque trace et prenez une courte note. Sur Quri (quri.omnicamp.us), les traces sont inaccessibles. Appuyez-vous alors sur les réponses et les sources citées.
4. Regroupez vos notes par catégorie et comptez les cas dans chacune.

- Si vous vous en tenez au niveau Bases, vous pouvez utiliser Quri (quri.omnicamp.us). Pour les autres niveaux, utilisez open-quri dès le début. Les comparaisons exigent les mêmes conditions initiales de modèle, d’index et de prompt système.
- Plus vous posez de questions, plus il est facile de comparer les effectifs des catégories.

### Mise en œuvre

Formulez une hypothèse, modifiez un élément et comparez les résultats.

1. Réalisez le niveau Bases dans open-quri avec au moins 20 questions. Choisissez une catégorie selon la fréquence et la gravité des échecs.
2. Lisez tous les cas de la catégorie. Formulez une hypothèse sur la cause du problème, précisez à quelle étape il survient (recherche, passages renvoyés, génération de la réponse, etc.) et justifiez votre hypothèse.
3. Apportez une seule modification en lien avec votre hypothèse, par exemple au prompt système ou aux paramètres de recherche. Vous pouvez reprendre celle de STEP 3 si elle convient.
4. Renvoyez une question de la catégorie choisie et une question précédemment notée ○. Comparez les réponses à chacune avant et après.

Le cas noté ○ permet de vérifier que la modification n’a pas dégradé une autre réponse.

### Approfondissement

Avec open-quri, réduisez la durée ou le coût des réponses tout en préservant leur qualité.

1. Réalisez le niveau Bases avec au moins 20 questions et conservez toutes les appréciations et traces initiales.
2. Faites un seul changement. Choisissez un modèle moins cher, réduisez le nombre de passages renvoyés ou raccourcissez le prompt système.
3. Renvoyez toutes les questions. Comparez les effectifs de ○, △ et ×, la durée en secondes et les nombres de jetons en entrée et en sortie indiqués dans les traces.
4. Indiquez si la durée ou le nombre de jetons a baissé sans augmentation du nombre de ×. Si les économies s’accompagnent d’une hausse du nombre de ×, signalez-le aussi.

Utilisez `jq` pour additionner les durées et les nombres de jetons dans `apps/demo-api/data/traces.jsonl`.

```bash
jq -s '{"Questions": length, "Secondes": (map(.elapsed_s) | add), "Jetons en entrée": (map(.usage.input_tokens) | add), "Jetons en sortie": (map(.usage.output_tokens) | add)}' apps/demo-api/data/traces.jsonl
```

- Pour séparer les deux séries, copiez `traces.jsonl` sous un autre nom avant la modification. Videz le fichier d’origine avant de renvoyer les questions.
- Comme au niveau Mise en œuvre, ne changez qu’un seul élément. Si vous modifiez à la fois le modèle et le nombre de passages, vous aurez du mal à distinguer leurs effets.

### Remise du devoir

1. Dans votre fork du dépôt du cours, cliquez sur **Sync fork → Update branch**, puis ouvrez Codespaces comme d’habitude. Créez la branche `lec09` dans le terminal.

```bash
git switch main
git pull --no-rebase
git switch -c lec09
```

2. Dans `lectures/09/answer.md`, indiquez l’environnement, le modèle, les questions, les appréciations et le nombre d’échecs par catégorie. Pour les niveaux Mise en œuvre et Approfondissement, remplissez aussi la section « Modification et comparaison ». Dans la section « Devoir », indiquez le niveau, l’hypothèse (Mise en œuvre et Approfondissement), les résultats, vos constats et vos questions.
3. Faites un commit puis un push. Sur GitHub, ouvrez une PR de `lec09` vers `main` dans votre propre fork. Vérifiez que le dépôt de base est bien votre fork.

```bash
git add -A
git commit -m "Devoir du cours 09"
git push -u origin lec09
```

- Si `git switch main` s’interrompt à cause de modifications non enregistrées dans un commit, faites un commit sur la branche précédente et réessayez.
- Si le message `a branch named 'lec09' already exists` s’affiche, lancez `git switch lec09`.

Le délai habituel est d’une semaine après le cours. Vous pouvez utiliser des outils d’IA. Décrivez ce que vous avez vérifié vous-même.

## Références

- [open-quri](https://github.com/matsuolab/open-quri)
- [Husain & Shankar (2026), Evals FAQ — analyse des erreurs](https://hamel.dev/blog/posts/evals-faq/)
- [Clés API OpenAI](https://platform.openai.com/api-keys)
- [Limites de requêtes de l’API Gemini](https://ai.google.dev/gemini-api/docs/rate-limits)
- [Secrets de GitHub Codespaces](https://docs.github.com/en/codespaces/managing-your-codespaces/managing-your-account-specific-secrets-for-github-codespaces)
