# Recommendations

"Recommended for you" on Home ranks campus menu items and recipes for this moment: the money left, the minutes before the next class, the weather and the student's goal. This page explains how one suggestion is made and how the app can say why. How the weights were learned is in [Machine learning](machine-learning.md).

## Two steps, in this order

```mermaid
flowchart TD
    TASTE[("Taste<br>on this device")] --> SCORE["Score: 13 numbers<br>times 13 weights"]
    ALL["All campus deals<br>and 100 recipes"] --> LIMITS{"Limits"}
    LIMITS -- "breaks one" --> OUT["Left out and counted"]
    LIMITS -- "fits" --> SCORE
    SCORE --> SHOW["Ranked, with reasons"]
    SHOW -- "More or less like this" --> TASTE
```

**Limits come first and are never traded against a good score.** An option is left out when:

| Limit | Rule |
|---|---|
| Diet, allergens, equipment | It breaks a [food rule](equipment-matching.md). Menu items list neither diet nor allergens, so a student with such a rule gets none of them |
| Meal | It is a recipe for another meal of the day |
| Budget | It costs more than what is left this week, or its price is unknown |
| Opening hours | The place is closed |
| Time | Making or collecting it, plus the walk, takes longer than the time before class |

If every option is out, Home says so and links to the profile. It never loosens a limit on its own.

**Then a linear model ranks the rest.** `lib/v2/recommend/features.dart` turns each option into 13 numbers:

| Number | What it is |
|---|---|
| `price` | Price divided by the budget for one meal. That is the money left, spread over the meals left this week |
| `protein`, `energy` | Grams divided by 25, and calories divided by 600 |
| `time` | Minutes needed divided by minutes free |
| `walk` | Minutes on foot divided by 10 |
| `bad_weather_walk` | `walk` in rain, heat or cold |
| `warm_meal_when_cold`, `cold_meal_when_hot` | Whether its temperature suits the day. Below 60°F and above 80°F only |
| `saved`, `eaten_lately`, `cooked` | Whether the student saved it, had it in the last seven days, or makes it at home |
| `protein_goal`, `price_goal` | `protein` or `price` again, for a student with that goal |

## Why a suggestion can explain itself

Each number is compared with the average of all options on offer right now. The score is the sum of weight times difference. For a linear model, these parts are its exact SHAP values: they add up to the score, with nothing left over.

So "Why recommended?" shows the real reasons, strongest first, and not a story written afterwards. Something that all options share, such as calm weather, comes out as zero and is never given as a reason. Parts under 0.08 are too small to mention.

## Learning from the student

"More like this" and "Less like this" move six weights a little: price, protein, energy, time, walk and cooking. The step is 0.15 times the difference from the average, and no weight moves by more than 1 in total. Feedback cannot change a limit, the goal or the effect of the weather.

These changes stay on the device. They are not sent anywhere and train no model. "Delete my data" removes them.

## A new student

There is nothing to learn from at first, so the starting weights have to be sensible by themselves. A new student gets the defaults: a balanced goal, a $60 weekly budget and a dorm kitchen. The first suggestions depend on the time, the weather and those defaults. This is the usual cold-start problem, and it is why the model uses facts about the food and the moment, not about other students.

## Meal plan

The meal plan uses the same limits but its own, simpler ranking, because it has to fill a whole week and avoid repeats. `lib/v2/planner/week_planner.dart`:

- finds breaks between classes that leave at least 20 minutes, and keeps meals two hours apart
- plans breakfast near 8 AM, lunch near noon and dinner near 6 PM
- needs an hour around cooking before it plans a class
- respects meals that the student chose, then prefers dishes that are not in the plan yet, then scores by goal
- plans a meal on campus when a break is too short to cook

## Limits

- The weights come from simulated students. They were never compared with what real students choose.
- Six weights and one tap at a time learn slowly. A handful of taps changes little.
- Campus menu items are examples with estimated prices. CSUN's real menus and prices are not available as data.
- If the forecast is missing, the weather counts as mild, and "Why recommended?" says that it was not counted.
