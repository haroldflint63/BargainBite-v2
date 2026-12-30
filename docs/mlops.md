# MLOps

This page describes how a change to a model, a prompt or a search index reaches the app, and how to go back. BargainByte has three such parts. They have different owners of the truth, so each has its own check.

| Part | Lives in | Made by | Checked in CI | Checked by hand |
|---|---|---|---|---|
| Ranking weights | `ranking_weights.g.dart` | `tools/ml/train.py` | Training again gives the same weights and scores | Compare `ranking.json` before and after |
| Recipe vectors | `api/_recipe_index.mjs` | `tools/search/build_index.mjs` | A hash proves that they belong to today's recipes | Search evaluation, 40 requests |
| Prompts and tools | `api/_agent.mjs`, `api/_text.mjs` | Edited by hand | 377 fixed sentences, and imitated conversations | Assistant evaluation, 27 questions, and 16 weeks for the coach |

CI never calls a paid or limited AI service. The evaluations that do are run by hand before a release, and their results are committed. [Evaluation](evaluation.md) has the commands.

## Releasing a new ranking model

1. Change `tools/ml/train.py` or the weather file.
2. Run it. It writes the weights, the scores and the shared test cases together, so they always match.
3. Read the difference in `bb_app/evals/results/ranking.json`. The new model should be at least as good as the old one and as "Nearest first".
4. Run `node scripts/results.mjs` to update the numbers in the documents.
5. Commit everything in one commit. The tests in Python and Dart must pass.

To go back, revert the commit. The weights are part of the app, so there is no model server that could be out of step.

## Reproducibility

- Fixed seed, and the weather data is in the repository.
- `tools/requirements.txt` and `tools/requirements-train.txt` fix the versions of the Python packages.
- Training twice gives the same files, byte for byte.
- MLflow is optional and local, for comparing experiments. The project runs no shared MLflow server.

## In production

| Signal | Status |
|---|---|
| Errors and response times of AI services | One log line per call, see [Observability](observability.md) |
| Model unavailable or too slow | Handled: the next model is tried, then the app answers without one |
| How often checks reject an answer | Counted on the device, shown on "Under the hood", and not sent |
| Drift of the ranking model | Not possible to measure without user data |

## Not built

An automatic retraining job, a feature store, A/B tests and a model registry are missing on purpose. With 13 weights, no user data and one developer, they would add parts to maintain and nothing to learn from. [Machine learning](machine-learning.md#with-real-students) describes what would have to come first.
