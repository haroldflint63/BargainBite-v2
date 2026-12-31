# Machine learning

The [suggestions](recommendation-engine.md) rank meals with 13 weights. This page explains how the weights were learned without any real users, what was compared, and what the result does and does not prove.

> **The training data is simulated.** BargainByte has no user data. Every score on this page says how well a method recovers rules that we wrote ourselves. None of them says how well it would predict a real student.

## Training pipeline

```mermaid
flowchart TD
    subgraph external["External service"]
        OM["Open-Meteo archive<br>weather and satellite sunlight"]
    end
    subgraph data["Data in the repository"]
        W[("campus_weather.csv<br>5,042 hours")]
        R[("Recipes and<br>example menu items")]
    end
    OM -- weather.py --> W
    W --> SIM["Simulate 600 students<br>7,200 choices"]
    R --> SIM
    SIM --> SPLIT{"Split by student"}
    SPLIT -- "480 students" --> TRAIN["Fit six models"]
    SPLIT -- "120 students" --> TEST["Score them and<br>four simple rules"]
    TRAIN --> TEST
    TEST --> JSON[("ranking.json")]
    TRAIN --> DART[("ranking_weights.g.dart")]
    TRAIN --> CASES[("40 shared cases")]
    TEST -. "optional" .-> ML[("MLflow")]
    DART --> APP["Suggestions in the app"]
    CASES --> CHECK["Test: Dart and Python agree"]
    APP --> CHECK
```

One command runs everything except the download, in about ten seconds:

```bash
pip install -r tools/requirements-train.txt   # on a Mac, also: brew install libomp
python tools/ml/train.py
```

Running it again writes exactly the same files. With `--mlflow DIR` it also logs each method to a local MLflow database, after `pip install mlflow`.

## The problem

At each meal a student sees 12 options and picks one. That is a choice, not a rating, so the model has to predict which of the 12 is picked. The app's model is a conditional logit, the standard model for such choices:

```text
P(option) = exp(weights · features) / sum over all 12 of exp(weights · features)
```

It has one weight for each feature, which makes it small enough to ship as 13 numbers, fast enough to run on every rebuild of the page, and simple enough to explain each suggestion exactly.

## What was compared

<!-- results: ranking -->

| Method | First guess is right | 95% interval | In the first three | MRR |
| --- | --- | --- | --- | --- |
| Random order | 8.1% | 6.7% to 9.4% | 24.3% | 0.25 |
| Cheapest first | 11.4% | 9.4% to 13.3% | 31.3% | 0.30 |
| Old planner formula | 15.3% | 13.5% to 17.2% | 39.0% | 0.35 |
| Nearest first | 20.6% | 18.3% to 22.8% | 44.9% | 0.40 |
| Gradient boosting | 20.8% | 18.7% to 22.6% | 47.9% | 0.41 |
| LightGBM ranker | 20.8% | 18.8% to 22.8% | 48.9% | 0.42 |
| Choice model without weather | 21.4% | 19.2% to 23.5% | 48.8% | 0.42 |
| **Choice model (in the app)** | **22.1%** | **19.9% to 24.2%** | **49.9%** | **0.43** |
| Choice model with satellite sunlight | 22.2% | 20.0% to 24.2% | 50.1% | 0.43 |
| Logistic regression | 22.4% | 20.3% to 24.9% | 49.8% | 0.42 |

<!-- end results -->

The test has 1,440 choices of 120 students that no model saw. Choices of one student are alike, so the intervals come from resampling whole students 1,000 times, not single choices.

How to read this:

- **The learned models beat random order and the old formula clearly.** The old formula was the hand-written one in the first planner.
- **They do not clearly beat "Nearest first".** The intervals overlap. Distance matters a lot to the simulated students, so a one-line rule gets close.
- **The ceiling is low on purpose.** The simulation adds random noise to every choice. No method can guess noise.
- **Trees did not help.** Gradient boosting and LightGBM are larger, cannot be explained exactly, and score no better here.

The choice model was picked because it ties with the best and is the smallest and clearest, not because it wins.

## What did not work: satellite sunlight

The idea was that students avoid a sunny walk on a hot day, and the simulation contains exactly that rule. Still, adding satellite sunlight as a feature moved the first guess from 22.1% to 22.2%. On the 359 hot and sunny test choices, where it should matter most, it was 25.9% with sunlight and 26.5% without.

The reason is that few hours of the year are both hot and sunny enough, and the feature for bad weather already covers most of that. The feature was left out of the app. Campus Intelligence tells visitors the same.

## Keeping two languages in step

Training is in Python and the app is in Dart, so the features are computed by two programs. Three checks keep them equal:

1. `train.py` writes 40 random cases with their features and scores. A Dart test computes the same cases and compares.
2. A Python test trains the model again from scratch and compares the weights with the file in the app.
3. The same test recomputes the published scores and compares them with `ranking.json`.

## With real students

The method would stay, and the data would change. That needs consent first: a clear opt-in, a way to leave, and no names. Then:

1. Record what was offered and what was picked. Without the options that were not picked, the choice model cannot be trained.
2. Keep a small random share of suggestions. Otherwise the model only learns from what it already shows.
3. Train on earlier weeks and test on later ones, as it would be used.
4. Compare with "Nearest first" before shipping. If the model cannot beat it, use the rule.

None of this exists today. The [model card](model-card.md) and the [dataset card](dataset-card.md) hold the formal details, and [MLOps](mlops.md) describes how a new model reaches the app.
