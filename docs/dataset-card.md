# Dataset card: simulated meal choices

This card describes the data behind the [ranking model](model-card.md). **It is synthetic.** It contains no real student and no real purchase.

## Contents

| | |
|---|---|
| Size | 7,200 choices: 600 simulated students with 12 meals each |
| One record | 12 options with 14 numbers each, and which option was picked |
| Split | 480 students for training, 120 for testing. No student is in both |
| Where it is | Nowhere as a file. `tools/ml/train.py` creates it from a fixed seed in a few seconds, always the same |

## How a choice is made

For each meal, the script draws:

- one real hour of campus weather from December 2025 to November 2026
- a meal budget between $2.50 and $9.00, and 20 to 180 free minutes
- 12 options that suit the time of day, from the app's 100 recipes and its example menu items, each with a random walk of 1 to 20 minutes

The simulated student gives every option a value. Price, walking and the wait lower it. Protein, a saved recipe and food that suits the weather raise it. How much each counts is drawn once per student, for example some like to cook and some do not. The student has one of three goals. Random noise is added, and the option with the highest value is picked.

Some effects are curved on purpose. Going over the budget hurts more and more, and extra protein helps less and less. So a linear model cannot be exactly right.

## Real parts

| Part | Source | License |
|---|---|---|
| Temperature and rain, hourly, 7 AM to 8 PM | [Open-Meteo archive](https://open-meteo.com/en/docs/historical-weather-api) | CC BY 4.0 |
| Direct sunlight | [Open-Meteo](https://open-meteo.com/en/docs/satellite-radiation-api), from NOAA satellites | CC BY 4.0 |
| Recipes: price, nutrition, minutes | Our own catalog, see [Recipe classification](recipe-classification.md) | |

`tools/ml/weather.py` downloads the weather into `tools/ml/campus_weather.csv`. That file is in the repository, so training works offline and gives the same result later.

## Known gaps

- **The rules are ours.** They decide which features matter. A model trained on this data cannot discover anything we did not write into it.
- Walking times are random, so a cooked meal can have a long walk here. In the app it has none.
- Simulated students have no friends, moods, cravings, religion or allergies. Allergens and diets are not part of the data, because the app handles them with rules.
- Seasons follow one year of weather.

## Do not use it for

Conclusions about student behavior, nutrition or prices. It is a test bench for code.
