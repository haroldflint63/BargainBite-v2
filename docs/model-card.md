# Model card: meal ranking

This card describes the model that orders "Recommended for you". [Machine learning](machine-learning.md) explains how it was made.

## Details

| | |
|---|---|
| Type | Conditional logit: a linear model with 13 weights and a softmax over the options |
| Version | Weights fitted on December 29, 2026, random seed 20261229 |
| Weights | `bb_app/lib/v2/recommend/ranking_weights.g.dart`, also in `ranking.json` below |
| Training code | `tools/ml/train.py`: Adam, 400 steps, L2 penalty 0.001 |
| Runs | In the browser. No request leaves the device |
| Input | Price, protein, calories, minutes, walk, warm or cold, and whether it is saved, eaten lately or home-cooked. The student's meal budget, free minutes and goal. The hour's temperature and chance of rain |
| Output | An order, and the contribution of each input |

## Intended use

Ordering food that a CSUN student could eat now, after hard limits on diet, allergens, equipment, budget, opening hours and time have removed everything that does not fit.

**Not intended for:**

- deciding what is safe to eat. The model never sees allergens. A separate rule removes such food first
- dietary or medical advice
- any claim about what real students like
- other campuses, prices or menus, without new weights

## Training data

5,760 choices of 480 **simulated** students, and 1,440 choices of 120 other simulated students for the test. The weather is real. See the [dataset card](dataset-card.md).

## Results

The share of test choices where the picked option came first, with a 95% interval, is in `bb_app/evals/results/ranking.json` and in the table in [Machine learning](machine-learning.md#what-was-compared). In short: 22.1% for this model, 20.6% for sorting by distance, 8.1% for random order. The difference from sorting by distance is within the uncertainty.

The model was not evaluated on real students, and not by group. The simulated students have no age, gender, income or origin, so nothing is known about differences between groups.

## Risks

| Risk | What limits it |
|---|---|
| The weights reflect the developer's idea of a student | The app says that the ranking was tuned on made-up choices, and feedback shifts it |
| Cheap or close food is shown first, even if it is less healthy | Protein and calories count too, and every suggestion lists its reasons |
| A student treats the order as advice | "Why recommended?" states the reasons, and no health claim is made |
| Feedback reveals habits | It stays on the device and can be deleted |

## Maintenance

A new version needs all checks in [MLOps](mlops.md). The weights are plain text in Git, so going back to an earlier model means reverting one file.
