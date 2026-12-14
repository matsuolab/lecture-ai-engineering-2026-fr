# Lecture 02 : résultats de référence obtenus par l’enseignant sur T4

Les questions et les réponses du modèle sont traduites à partir de [l’exécution de l’enseignant en japonais sur T4](https://github.com/matsuolab/lecture-ai-engineering-2026/tree/99750187aece75d2a3625a4eec77b657db54a0bd/lectures/02/reference). Les champs `raw` conservent les clés manquantes et les réponses erronées. Les durées, les notes et les catégories proviennent de cette exécution.

Si aucun GPU n’est disponible ou si l’entraînement ne se termine pas à temps, suivez la section **4b** du notebook (`notebooks/lora_format_tuning.ipynb`) pour comparer et analyser les résultats présentés ici.
Pour rendre le travail, réglez `executed_training_myself` sur `False` en section 7 et indiquez dans `lectures/02/answer.md` les parties exécutées vous-même.

| Fichier | Contenu |
|---|---|
| [`result.json`](result.json) | Configuration (`config`), versions des bibliothèques, résumés avant et après (`before` / `after`), questions ayant régressé et résultats des questions de connaissance |
| [`eval_before.json`](eval_before.json) | Sorties traduites et notes d’origine des 21 questions avant entraînement |
| [`eval_after.json`](eval_after.json) | Sorties traduites et notes d’origine des 21 questions après entraînement |

Dans la section 6, le notebook d’origine vérifiait la présence de chaque question dans le jeu de test. C’est pourquoi la dernière question témoin porte la valeur `Présent dans la FAQ: false` dans les résultats enregistrés. Ce notebook vérifie aussi les jeux d’entraînement et de validation pour repérer les questions couvertes par la FAQ.

- Ouvrez les fichiers dans GitHub ou enregistrez-les avec « Download raw file »
- Même avec la même graine aléatoire (`seed`), l’entraînement sur GPU n’est pas parfaitement reproductible. Il est normal que les questions encore échouées diffèrent de vos résultats. Comparez les types d’échecs
