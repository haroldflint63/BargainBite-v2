# Recipe catalog

`build.py` turns the text files here into `bb_app/lib/v2/data/recipe_catalog.g.dart` and the search index source `api/_recipe_docs.json`.
Edit the text files, never the generated ones.

```bash
python3 tools/recipes/build.py          # write the catalog
dart format bb_app/lib/v2/data/recipe_catalog.g.dart
python3 tools/recipes/build.py --check  # fail if the catalog is out of date

pip install -r tools/requirements.txt   # once, for the scripts that go online
python3 tools/recipes/check_videos.py   # fail if a linked video is gone
```

After a change to a recipe, the search index is out of date too. See [Building the index](../../docs/rag-pipeline.md#building-the-index).

| File | Contents |
|---|---|
| `recipes_dorm.txt`, `recipes_kitchen.txt` | The recipes: ingredients with weights, steps, timers and equipment |
| `foods.txt` | Every ingredient: USDA record, package price and size, allergens, diet, cold storage |
| `usda_nutrition.json` | Nutrients per 100 g, from USDA FoodData Central (SR Legacy, public domain) |
| `bls_prices.json` | U.S. average prices, from the Bureau of Labor Statistics public API |
| `videos.json` | One YouTube video per recipe, where a suitable one was found |
| `photos.json` | Photos, their authors and licenses |

`extract_sources.py` rebuilds `usda_nutrition.json` from the SR Legacy CSV download and refreshes `bls_prices.json`.

## How to write a recipe

```text
@mw_edamame_rice|Edamame Sesame Rice|lunch,dinner|microwave|1|3|4|0|2|edamame rice bowl
= Rice and edamame with soy sauce and sesame oil.
+ 1 cup frozen shelled edamame|edamame|118
+ 1 small carrot, grated|carrot|50|opt
- Microwave the edamame with 2 tablespoons of water, covered, until hot, about 3 minutes. {180}
~ Buy edamame that is already shelled.
^ Use chickpeas in place of edamame.
```

| Line | Meaning |
|---|---|
| `@` | id, name, meals, equipment, servings, then prep, cooking, waiting and cleanup minutes, and a photo search phrase |
| `=` | One-sentence summary |
| `+` | Ingredient as shown, its key in `foods.txt`, edible grams, and `opt` if it is optional |
| `-` | One step. `{180}` adds a 180-second timer, `{P600}` a 600-second one for waiting time |
| `~` | Tip |
| `^` | Substitution |

Equipment is `none` or a list: `microwave,fridge` needs both, `oven/airFryer` needs either, and `blender?` is optional.
The build stops on an unknown ingredient, a missing weight, a timer longer than the stated time, or a cooked-meat recipe without a safe temperature.

## What is measured, and what is not

- **Nutrition** is the sum of the listed weights times the USDA values. Optional ingredients are not counted.
- **Cost** uses the BLS average price when one exists. Otherwise it uses our own package price estimate from `foods.txt`. Neither is a store price.
- **Allergens, diet and category** follow from the ingredients and equipment, so they cannot disagree with the recipe.
- **Times** are estimates. No recipe has had a formal kitchen test, and the app says so.

## Photos and videos

- **Photos** were found through Openverse and Wikimedia Commons, under CC0, CC BY, CC BY-SA or public domain. They show a similar dish, not ours, and the app labels them that way. A photo must not show food that breaks the recipe's diet label.
- **Videos** must name the same dish made with the same appliance, so a microwave recipe never links to a stovetop tutorial. They were chosen by title and thumbnail, not by watching each one in full. `check_videos.py` asks YouTube whether each video still exists and can be embedded.
- A recipe without a suitable photo or video has none.
