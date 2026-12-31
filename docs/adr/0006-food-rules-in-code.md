# 6. Equipment, diet and allergens as rules in code

**Status:** Accepted on December 29, 2026.

## Context

The first version had a label "dorm-friendly" that a person had typed in, and it could disagree with the steps of the recipe. Showing a stovetop recipe to someone with a microwave is annoying. Showing peanuts to someone with an allergy is dangerous.

## Decision

Work out every label from the recipe's own data. The build reads the ingredients and the tools of each step, and derives the category, the allergens and the diet. One function, `FoodRules.conflict`, decides everywhere whether a recipe fits a student, and gives the reason if it does not.

Unknown never counts as a match.

## Alternatives considered

| Option | Why not |
|---|---|
| Labels written by hand | They were wrong before, and nothing noticed |
| A language model that classifies recipes | Right most of the time is not enough for allergens, and nobody can say why it decided |
| Leave it to the search or the ranking | A good match could then outweigh an allergy |

## Consequences

- A recipe cannot be published with an unknown ingredient, because its allergens would be unknown.
- Recipes from other websites are marked "Equipment not verified", even when they look simple.
- Some food is left out although it would be fine, such as a recipe whose optional ingredient contains milk.
- No rule can promise that food is free of an allergen. The app says so.

## Validation

`food_rules_test.dart` checks every recipe against seven kitchens. `tools/recipes/test_recipes.py` checks that a tool named in a step is listed, and that optional ingredients count for allergens.
