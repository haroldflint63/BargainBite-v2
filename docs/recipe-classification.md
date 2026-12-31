# Recipe classification

A student with a microwave must never be sent to a recipe that needs an oven. So every recipe carries the kitchen it needs, and that label follows from the recipe's own data. Nobody types it in, and no model guesses it.

## The categories

| Category | Shown as | Recipes | Rule |
|---|---|---|---|
| `noAppliances` | No appliances | 12 | No tools, and nothing that has to stay cold |
| `noCook` | No cooking | 2 | No tools, but an ingredient has to stay cold until you use it |
| `dormRefrigerated` | Mini fridge | 13 | A fridge only, for example to chill overnight |
| `dormMicrowave` | Microwave | 25 | A microwave only |
| `dormKettle` | Electric kettle | 9 | An electric kettle only |
| `dormBlender` | Blender | 7 | A blender only |
| `dormBasic` | Basic dorm kit | 0 | Two or more of the four tools above |
| `sharedKitchen` | Shared kitchen | 10 | A rice cooker or an air fryer |
| `fullKitchen` | Full kitchen | 22 | A stovetop or an oven |
| `unknown` | Equipment not verified | none of ours | From another site, without proof |

The first seven count as dorm-friendly. The app still says that housing rules vary, because it does not know the rules of a residence hall.

## How a recipe gets its category

```mermaid
flowchart TD
    subgraph Sources[Text files in tools/recipes]
        A[recipes_dorm.txt<br/>recipes_kitchen.txt]
        B[foods.txt]
        C[(usda_nutrition.json)]
        D[(bls_prices.json)]
        E[photos.json<br/>videos.json]
    end
    A --> F[build.py]
    B --> F
    C --> F
    D --> F
    E --> F
    F --> G{Does every rule hold?}
    G -- no --> H[Build stops and<br/>names the recipe]
    G -- yes --> I[Work out nutrition, cost,<br/>allergens, diet, category]
    I --> J[recipe_catalog.g.dart<br/>in the app]
    I --> K[_recipe_docs.json<br/>for the search index]
    I --> L[A page for each recipe<br/>and a sitemap]
```

1. Someone writes the ingredients with weights, the steps, and the tools each recipe needs.
2. `build.py` checks the recipe. It stops on an unknown ingredient, a missing weight, a step that names a tool that is not listed, or raw meat without a safe temperature.
3. It works out the category from the tools with the function `category()`.
4. It writes Dart constants. A recipe with a wrong or missing field therefore cannot compile, and the app needs no database to show recipes.

If a recipe allows a choice, such as "oven or air fryer", the easier kitchen counts.

[Recipe catalog](../tools/recipes/README.md) explains the file format, and how nutrition and cost are worked out.

## Labels that lean to the safe side

- Allergens and diet labels count optional ingredients. Cost and nutrition do not.
- "Vegan" needs every ingredient to be a plant. Honey does not count as one.
- Allergens are the nine major ones in United States law. They come from the ingredient list. A package can add others, so the app never says that a recipe is free of something.

## Recipes from other sites

The Recipes page also shows recipes from TheMealDB. They come without equipment, cost or allergens, and the app does not fill the gaps:

- Words such as "bake" or "skillet" in the steps prove that an oven or a stove is needed. Such a recipe is marked as full kitchen.
- If no such word appears, the category stays `unknown`. Not seeing an oven proves nothing.
- An `unknown` recipe never passes an equipment, diet, allergen, cost or time filter. The app does not plan it either.

## Tests

`tools/recipes/test_recipes.py` checks the build rules, and `bb_app/test/food_rules_test.dart` checks what the app does with the result. `python tools/recipes/build.py --check` fails when the generated files do not match the text files.

## Limits

- No recipe has had a formal kitchen test. Times are estimates.
- A microwave's power is not part of the data. The steps say what the food should look like when it is done.
- 137 foods are known, and 129 of them are in use. A recipe with another ingredient needs a new line in `foods.txt` first.
