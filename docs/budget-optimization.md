# Grocery planning on a budget

"Budget meals" on the Recipes page answers one question: what should I cook for the next few days so that the bill at the store is as low as possible? It plans for one person. This page explains why that is harder than picking the cheapest recipes, and how close the answer comes to the best one.

## Why the cheapest recipes are not the answer

Stores sell whole packages. A recipe that uses a quarter of a jar of peanut butter costs a whole jar the first time and almost nothing the next three times. The price of one meal therefore depends on all the others, and so the planner has to choose the whole week together.

It also counts batches: a recipe for four servings feeds four meals of the plan from one batch.

## What the student can ask for

| Setting | Default | Meaning |
|---|---|---|
| Budget | The weekly budget | The most the store may charge for whole packages |
| Days and meals | 5 days, all three meals | 1 to 7 days |
| Protein | No minimum | An average per day |
| Repeats | 3 | How often one recipe may appear |

The equipment, diet and allergens come from the profile. Foods in the pantry count as free and as enough, because the app knows what a student has but not how much. An average of 350 kcal per meal is always required, or the cheapest plan would be a handful of crackers.

**No limit is ever relaxed quietly.** If no plan fits, the app says which limit is the problem and what would work, such as "The cheapest plan found costs $30.10 at the store, which is over your $25.00."

## How it searches

`lib/v2/planner/budget_planner.dart` uses simulated annealing. In plain words:

1. Fill every meal with a random recipe that is allowed there.
2. Swap one meal, or all helpings of one dish, for another recipe. Every third time or so, try a dish that is already in the plan, because a second helping costs little.
3. Keep the change if the plan got better. Sometimes keep it even if it got worse, often at the start and rarely at the end. This lets the search leave a plan that is only good compared with its neighbors.
4. Do this 15,000 times, start again from another random plan, 12 times in all, and return the best plan that meets every limit.

While it searches, each missing gram of protein costs 40 cents and each missing calorie 2 cents. That is more than any food costs, so breaking a limit never pays.

The same request always gives the same plan, because the random numbers start from a fixed seed. "Try another plan" changes the seed.

## How good the plans are

An exact solver finds the lowest bill that exists. `tools/optimizer/exact.py` solves the same problem with OR-Tools CP-SAT and proves the answer. It can take many seconds and does not run in a browser, so it is the referee, not part of the app.

<!-- results: budget -->

| Measure | Result |
| --- | --- |
| Requests, generated at random | 20 |
| Impossible, and the planner said so | 1 |
| Possible, and a plan was found | 19 of 19 |
| Its bill was the lowest one possible | 19 of 19 |
| Time to plan, median | 53 ms |
| Time to plan, slowest | 77 ms |

<!-- end results -->

The random requests were made after the search was finished. Another 12 cases run with every test. Its settings were chosen on eight of those. The planner has to stay within 3% of the lowest bill on all 12, and today it misses it on one, by 1.9%.

To repeat the comparison, in `bb_app`:

```bash
WRITE_PROBLEMS=/tmp/problems.json flutter test evals/budget_eval_test.dart
python ../tools/optimizer/exact.py /tmp/problems.json evals/results/budget_exact.json
flutter test evals/budget_eval_test.dart
```

## Limits

- **Prices are averages.** They are U.S. averages from the Bureau of Labor Statistics, or our own estimates where none exists. A real store charges something else. [Recipes and costs](recipe-classification.md) explains the sources.
- The planner looks for the lowest bill, not for the best diet. It knows protein and calories, and no vitamins, salt or fiber.
- Leftover packages are listed with the plan, but next week's plan does not know about them until the student adds them to the pantry.
- It plans from BargainByte's own 100 recipes only.

[ADR 9](adr/0009-budget-planning-in-the-browser.md) records why this runs in the browser instead of on a server with OR-Tools.
