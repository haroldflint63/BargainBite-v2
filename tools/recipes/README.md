# Recipe catalog

`build.py` turns the text files here into `bb_app/lib/v2/data/recipe_catalog.g.dart`.
Edit the text files, never the generated file.

```bash
pip install -r ../requirements.txt
python tools/recipes/build.py          # write the catalog
python tools/recipes/build.py --check  # fail if the catalog is out of date
```

| File | Contents |
|---|---|
| `recipes_dorm.txt`, `recipes_kitchen.txt` | The recipes: ingredients with weights, steps, timers and equipment |
| `foods.txt` | Every ingredient: USDA record, package price and size, allergens, diet, cold storage |
| `usda_nutrition.json` | Nutrients per 100 g, from USDA FoodData Central (SR Legacy, public domain) |
| `bls_prices.json` | U.S. average prices, from the Bureau of Labor Statistics public API |
| `videos.json` | YouTube videos of similar dishes |
| `photos.json` | Photos, their authors and licenses |

## What is measured, and what is not

- **Nutrition** is the sum of the listed weights times the USDA values. Optional ingredients are not counted.
- **Cost** uses the BLS average price when one exists. Otherwise it uses an estimated package price, marked in `foods.txt`. Neither is a store price.
- **Allergens, diet and category** follow from the ingredients and equipment, so they cannot disagree with the recipe.
- **Times** are estimates. No recipe has had a formal kitchen test, and the app says so.

The build stops on an unknown ingredient, a missing weight, a timer longer than the stated time, or a cooked-meat recipe without a safe temperature.

`extract_sources.py` rebuilds `usda_nutrition.json` from the SR Legacy CSV download, and refreshes `bls_prices.json`.
