# Cours 08 — Consigner les changements et appliquer un contrôle qualité

## Objectifs

Consignez chaque évaluation dans MLflow avec le modèle, les instructions, les données de référence, les outils, la version du jeu d’évaluation et les résultats. Détectez une régression qui échappe aux tests, puis expliquez-la en comparant exécutions et traces. Travaillez dans les GitHub Codespaces de votre fork. Utilisez la clé Gemini du cours 01. MLflow fonctionne dans Codespaces sans compte supplémentaire.

## Contrôle qualité et référence

`app/gate.py` bloque avant fusion les changements qui ne satisfont pas les critères. La phase 0 lance les tests et compare la configuration de référence, sans LLM. Si elle réussit, la phase 1 produit les réponses à trois cas de régression (deux ou trois réponses du modèle et une recherche par cas) et applique des règles en code. Un seul échec arrête le contrôle.

Les quatre règles exigent une référence à un cours et une page, un appel à `search_materials`, l’absence de champ `error` dans le résultat et une référence au cours attendu. Pour une évaluation du sens de la réponse, voir le cours 04.

Le fichier de référence contient l’empreinte de départ de cette langue. Les trois mesures de l’enseignant sur l’édition japonaise figurent sous `japanese_reference`. Pour comparer des mesures dans cette langue, utilisez votre exécution de STEP 1.

## Fichiers

- [app/gate.py](../../app/gate.py) exécute le contrôle et enregistre les résultats dans MLflow. Vous le modifierez dans le devoir de mise en œuvre.
- [Cas de régression](../../data/eval/lec08_regression.jsonl) : une question par cours 01 à 03. [Configuration](../../data/eval/lec08_gate.json) : version et règles. [Référence](../../data/eval/lec08_baseline.json) : empreinte et mesures japonaises.
- [app/agent.py](../../app/agent.py) : retirez une instruction à STEP 2, puis rétablissez-la à STEP 3.
- [gate.yml](gate.yml) : modèle de workflow pour l’approfondissement.

## Exercice (30 minutes)

Comptez environ 23 minutes jusqu’à STEP 4, préparation comprise.

### Préparation — Créer lec08 (3 min)

Dans votre fork, choisissez **Sync fork → Update branch** si proposé. Exécutez dans Codespaces :

```bash
git switch main
git pull --no-rebase
git switch -c lec08
uv sync --frozen
```

Téléchargez MLflow avant le cours. Le premier lancement prend environ 40 secondes. Vérifiez la version `3.18.0`.

```bash
uv run --with mlflow==3.18.0 python -c "import mlflow; print(mlflow.__version__)"
```

Faites un commit du travail précédent avant de changer de branche. Si elle existe, utilisez `git switch lec08`. Si le pull produit un conflit, utilisez `git merge --abort`, puis partez du tag ci-dessous.

#### Partir du tag si le travail précédent est en cours

```bash
git fetch -f https://github.com/matsuolab/lecture-ai-engineering-2026-fr.git tag lec08-start
git switch -c lec08 lec08-start
uv sync --frozen
```

Cette méthode fonctionne aussi si Sync fork signale un conflit. Laissez **Discard commits** de côté pour garder vos commits.

### STEP 1 — Lancer le contrôle et consigner la référence (6 min)

```bash
uv run --with mlflow==3.18.0 python -m app.gate
```

Exemple de résultat. Les temps et les réponses du modèle peuvent varier.

```text
[decision] Tous les cas de régression ont réussi.
```

Dans `[config]`, les 12 caractères après `instructions` identifient `INSTRUCTIONS` dans `app/agent.py`. La modification d’un caractère suffit à changer l’empreinte. Les modifications d’un devoir précédent peuvent apparaître dans les différences et vous pouvez poursuivre.

Ouvrez un terminal avec **+** pour lancer MLflow, puis revenez au premier terminal pour la suite.

```bash
uv run --with mlflow==3.18.0 mlflow server --backend-store-uri sqlite:///.cache/mlflow/mlflow.db --port 5000
```

Une fois `127.0.0.1:5000` affiché, cliquez sur **Open in Browser** ou sur le globe du port 5000 dans **Ports**. Dans `lec08-gate`, ouvrez votre exécution. Consultez les paramètres (`model`, `model_version`, `instructions_sha`, `tools_sha`, `index_sha`, `embedding_model`, `rag_top_k`, `eval_set`, `eval_set_sha`, `judge`) et les mesures (`pass_rate`, `citation_rate`, `requests_per_question`, tokens, latence moyenne, médiane et maximale). Dans la trace, repérez `lecture`, `page` et, si disponible, `citation` dans `search_materials`.

```text
Agent.run_sync          (exécution de l’agent)
  Agent.run
    GoogleModel.request (le modèle demande une recherche)
    search_materials    (renvoie cours et page)
    GoogleModel.request (le modèle répond)
```

### STEP 2 — Provoquer et analyser une régression (8 min)

Retirez uniquement cette ligne de `INSTRUCTIONS` dans `app/agent.py` :

```text
- Citez la référence du champ `citation` pour chaque élément justificatif lorsque le champ est présent. Sinon, indiquez le cours et la page. Distinguez les exemples, les réponses erronées et les anciennes spécifications présentés dans les documents.
```

```bash
git diff app/agent.py
uv run pytest -q
```

Les tests utilisent un modèle déterministe et peuvent réussir même si le modèle réel cesse de citer ses sources. Lancez le contrôle et vérifiez le code de sortie.

```bash
uv run --with mlflow==3.18.0 python -m app.gate --name no-citations
echo $?
```

```text
[decision] 3 cas de régression ont échoué. Le contrôle a arrêté le changement. (code de sortie 1)
```

0 indique la réussite et 1 l’échec d’un test ou d’une règle. Les références peuvent disparaître ou changer de format. Le contrôle reconnaît les références fournies et une forme comme `Lecture 2 · PDF p.52`. Un numéro de page seul est insuffisant. Comparez `instructions_sha` et `citation_rate` entre STEP 1 et `no-citations`. Si la recherche renvoie des pages mais que la réponse ne les cite pas, la trace situe le problème dans la génération de la réponse.

### STEP 3 — Rétablir l’instruction et relancer (3 min)

```bash
git restore app/agent.py
git diff app/agent.py
```

Un diff vide confirme que la version du cours a été restaurée. Si vous aviez des modifications voulues, réinsérez uniquement la ligne supprimée.

```bash
uv run --with mlflow==3.18.0 python -m app.gate --name restored
```

Comparez avec STEP 1. Les empreintes de la configuration publiée doivent correspondre à nouveau. Si la sortie varie, examinez le cas qui a échoué et réessayez.

### STEP 4 — Rendre le travail et arrêter Codespaces (3 min)

Consignez les résultats dans [answer.md](answer.md) :

```text
- STEP 1 et 3 ont réussi. STEP 2 a échoué sur les références et le cours attendu. L’empreinte instructions_sha a changé et la recherche renvoyait toujours des pages.
```

```bash
git add -A
git commit -m "Lecture 08 exercise"
git push -u origin lec08
```

Ouvrez une PR de `lec08` vers `main` dans votre propre fork. Rendez le travail réalisé et poursuivez sur la même branche si besoin. Git ignore les données MLflow locales. Arrêtez MLflow avec **Ctrl+C** dans son terminal, puis choisissez **Stop Current Codespace**.

### Dépannage

- Après les nouvelles tentatives espacées de 30 secondes, attendez environ une minute si le quota reste atteint. Pour une clé absente, ajoutez le secret Codespaces puis redémarrez.
- Utilisez `--with mlflow==3.18.0`. Si le port 5000 est occupé, arrêtez votre précédent serveur ou passez au port 5001. Si aucune exécution n’apparaît, vérifiez l’URI SQLite et le dossier de lancement. Utilisez le premier terminal pour les autres commandes.
- Si `app.gate` manque, mettez `main` à jour puis fusionnez-le dans `lec08`. À la phase 0, notez le nom du test en échec. À la phase 1, lisez l’extrait et la trace. Demandez de l’aide avec le symptôme et le message si nécessaire.

## Devoir — Choisir un niveau

### Bases — Évaluer le modèle de secours

Changez uniquement `AIE_MODEL`. Trois passages représentent neuf questions.

```bash
AIE_MODEL=gemini-3.1-flash-lite uv run --with mlflow==3.18.0 python -m app.gate --repeat 3 --name backup-model
```

Vérifiez que Modèle apparaît parmi les changements. Comparez à STEP 1 dans MLflow. Regardez `pass_rate`, `citation_rate`, `latency_sec`, `latency_sec_median`, `latency_sec_max`, `requests_per_question`, `input_tokens`, `output_tokens` et `model_version`. Une valeur extrême peut fausser la moyenne. Les quotas sont propres à chaque modèle. Justifiez votre décision.

### Mise en œuvre — Vérifier que les références ont été récupérées

Dans `check_answer` de `app/gate.py`, extrayez le cours et toutes les pages citées, y compris `Lecture 2 · PDF p.51, p.52`. Comparez ces couples avec `retrieved` (cours, page affichée). Si la pagination traduite diffère, prenez la page de la référence principale. Ajoutez par exemple `cited_pages_retrieved` et son libellé dans `CHECK_NAMES`. Attendez True pour p.52 et False pour p.99 :

```bash
uv run python -c "from app.gate import check_answer; print(check_answer('Lecture 2 · PDF traduit, p. 52', ['search_materials'], [], 2, {(2, 52)}))"
uv run python -c "from app.gate import check_answer; print(check_answer('Lecture 2 · PDF traduit, p. 99', ['search_materials'], [], 2, {(2, 52)}))"
```

```bash
uv run --with mlflow==3.18.0 python -m app.gate --name new-rule
```

Confirmez que les cas de régression réussissent encore. La règle détecte les pages inventées sans nouvel appel au modèle.

### Approfondissement — Automatiser dans GitHub Actions

1. Dans votre fork sur `lec08`, copiez [gate.yml](gate.yml) dans `.github/workflows/gate.yml`, faites un commit et lancez `git pull` dans Codespaces.
2. Activez les workflows si **Actions** indique qu’ils sont désactivés. Sur l’écran de démarrage, poursuivez sans créer de workflow distinct.
3. Enregistrez `GEMINI_API_KEY` dans **Settings → Secrets and variables → Actions**. C’est un secret distinct de Codespaces. En son absence, seule la phase 0 s’exécute.
4. Créez une branche d’essai et retirez la même ligne qu’à STEP 2 :

```bash
git switch -c lec08-gate-test
# Remove the same line as in STEP 2 and save app/agent.py.
git add app/agent.py
git commit -m "Remove citation instruction to test the gate"
git push -u origin lec08-gate-test
```

5. Ouvrez une PR de `lec08-gate-test` vers `lec08` dans le même fork. Une PR externe ne reçoit pas le secret. Examinez l’échec dans **Details**, puis annulez le commit et observez la réussite.

```bash
git revert --no-edit HEAD
git push
```

6. Fermez la PR. Si aucun job ne démarre, vérifiez **Settings → Actions → General → Actions permissions**. Un commit vide permet de relancer. Consignez l’échec et le rétablissement et examinez comment la protection de branches ou CODEOWNERS peut imposer une revue des modifications du contrôle et des cas.

### Rendre le devoir

Dans [answer.md](answer.md), notez le niveau, le travail, les résultats et vos vérifications. Vous pouvez utiliser l’IA. Poussez sur `lec08`.

## Références

- [Traces MLflow et Pydantic AI](https://mlflow.org/docs/latest/genai/tracing/integrations/listing/pydantic_ai/) · [Héberger MLflow](https://mlflow.org/docs/latest/self-hosting/)
- [Quotas Gemini](https://ai.google.dev/gemini-api/docs/rate-limits)
- [GitHub Actions](https://docs.github.com/en/actions) · [Secrets Actions](https://docs.github.com/en/actions/how-tos/write-workflows/choose-what-workflows-do/use-secrets) · [CODEOWNERS](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-code-owners)
