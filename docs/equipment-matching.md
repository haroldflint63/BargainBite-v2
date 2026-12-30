# Equipment matching

This page describes the rules that decide which recipes a student sees. They are the same everywhere: on the Recipes page, in the meal plan, in the grocery planner, in the suggestions and in the assistant's answers.

## One function for all of it

`FoodRules` in `lib/v2/data/student_data.dart` holds the student's equipment, diet and allergens. Its method `conflict(recipe)` returns the reason why a recipe does not fit, or nothing when it does:

```dart
const rules = FoodRules(
  equipment: {Equipment.microwave, Equipment.fridge},
  diet: Diet.vegetarian,
  avoid: {Allergen.peanuts},
);
rules.conflict(recipe); // "Needs stovetop", "Not vegetarian" or "Contains peanuts"
```

Every part of the app that offers food asks this function. A reason, not just "no", lets the screens explain themselves.

## Rules

1. **Each tool group needs one match.** A recipe lists groups. It needs one tool from each group: `[[oven, airFryer], [blender]]` means a blender, and an oven or an air fryer.
2. **Without a fridge, food that must stay cold is out.** 74 of the 100 recipes contain such food, and only 13 of them use the fridge as a tool. The rest of an opened package would spoil.
3. **Optional tools never exclude a recipe.**
4. **Unknown never fits.** If a recipe does not list its equipment, diet or allergens, and the student has a rule about it, the recipe is left out.
5. **A bowl, a knife, a fork and a spoon are assumed.**
6. **A new student has a mini fridge, a microwave and a kettle** until they change that in the profile.

## Examples

| Student has | Recipe needs | Result |
|---|---|---|
| Microwave, fridge | Microwave, and cheese | Fits |
| Microwave | Microwave, and cheese | "Some ingredients must stay cold, and you have no fridge" |
| Kettle | Microwave | "Needs microwave" |
| Air fryer | Oven or air fryer | Fits |
| Microwave | Rice cooker and blender | "Needs rice cooker and blender" |
| Nothing | No appliances, and nothing cold | Fits |
| Every tool | Not listed | "Its equipment is not verified" |

## Where the rules apply

| Place | What happens to a recipe that does not fit |
|---|---|
| Recipes, no filter | Shown, with a badge for the kitchen it needs |
| Recipes, "Fits my profile" or "Equipment" | Hidden |
| Recipes, a search such as "no oven" or "only a microwave" | Hidden, and the page says so. [How requests are read](rag-pipeline.md#requests-that-rule-something-out) |
| A recipe's page | Opens, and says why it does not fit |
| Meal plan and grocery planner | Never planned |
| A meal the student picked earlier | Taken out of the plan and listed with a note, for example after a change of diet |
| Suggestions | Never suggested |
| Assistant | Never returned by a search. If the student asks for the recipe by name, the tool returns it together with the conflict |

Menu items from campus places list no allergens or diet. A student who has set either gets no suggestions from those menus, because the app cannot check them.

## Filters on the Recipes page

`RecipeQuery` in `lib/v2/data/recipe_search.dart` holds the filters. They run in the browser and can be combined.

| Filter | Keeps a recipe when |
|---|---|
| Dorm-friendly | Its category is one of the seven dorm categories |
| Shared or full kitchen | It needs a rice cooker, an air fryer, a stovetop or an oven |
| Fits my profile | `FoodRules.conflict` finds nothing |
| Equipment | It can be made with the chosen tools |
| Meal | It is meant for that meal |
| No cooking | Nothing is heated |
| Microwave | It needs a microwave |
| Under $2, Under $3 | The estimated cost of one serving is not higher |
| 15 minutes or less | Preparation, cooking and waiting take no longer |
| High protein | One serving has at least 25 g of protein |
| Vegetarian, Vegan | Every ingredient, optional ones included, fits the diet |

A recipe whose cost, time or equipment is unknown never passes a filter on it.

## Tests

`bb_app/test/food_rules_test.dart` checks every recipe against seven kitchens: with a microwave, without one, without a fridge, without any appliance, with only a kettle, shared and full. It also covers tool choices, unknown facts, overnight food and a grocery plan without a fridge.
