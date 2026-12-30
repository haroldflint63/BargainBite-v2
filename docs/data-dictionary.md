# Data dictionary

What each piece of data means, its unit, and where it comes from. The tables on the server are in [Database](database-schema.md), and requests to the API are in the [API reference](api-reference.md).

## Conventions

| Kind of value | How it is stored |
|---|---|
| Money | Whole cents. Prices in the deals list and in the student's settings are older and use dollars |
| Day of the week | 0 is Monday, 6 is Sunday |
| Time of day | Minutes after midnight, in campus time (America/Los_Angeles) |
| Date and time | ISO 8601 |
| Weight | Grams of edible food |
| Position | Degrees north and east (WGS 84) |
| Unknown | `null`. The app says "not known" and never fills in a guess |

## Saved on the device

One JSON object in the browser's storage, under `bargainbyte.v1`. **Download my data** saves the same object as a file.

| Field | Type | Meaning |
|---|---|---|
| `name` | text | What Home calls the student. Optional, and never sent anywhere |
| `home` | text | The building where walks start |
| `goal` | text | `balanced`, `cheapest` or `highProtein` |
| `dark`, `text_size` | yes or no, number | Appearance. 1.0 is normal text, 2.0 is the largest |
| `prefer_dorm` | yes or no | Prefer cooking to eating on campus |
| `dining_balance` | dollars | Dining dollars left |
| `weekly_budget` | dollars | Limit for the week |
| `equipment` | list | Appliances the student has: see [Equipment](#equipment) |
| `diet` | text | `any`, `vegetarian` or `vegan` |
| `avoid` | list | Allergens to leave out: see [Allergens](#allergens) |
| `favorites`, `recent` | lists | Recipe IDs, saved and last opened |
| `taste` | object | What feedback taught the ranking: a number from −1 to 1 for up to six features |
| `meals` | list | Meals the student logged |
| `receipts` | list | Grocery receipts, apart from meals so that food is not counted twice |
| `keep_days` | number | Days to keep meals and receipts. `null` keeps them |
| `pantry`, `shopping` | lists | Food at home, and food to buy |
| `picks` | list | Recipes put into the week: day, meal, recipe |
| `example_schedule` | yes or no | The classes shown are examples |
| `classes` | list | The class schedule |
| `usage` | object | See [Usage counts](#usage-counts) |
| `delete_account` | yes or no | Deleting the server's copy still has to be done |

### Entries in the lists

| Entry | Fields |
|---|---|
| Meal | `id`, `name`, `cents` paid, `at`, `usual_cents` (what this meal usually costs the student, only if they said so), `dining` (paid with dining dollars), `recipe`, `place` |
| Receipt | `id`, `store`, `cents`, `at`, `items` (names) |
| Pantry item | `name`, `food` (ID, when the app knows it), `use_by`, `source` (`typed`, `barcode`, `receipt`, `photo` or `list`) |
| Shopping item | `name`, `food`, `grams` that the chosen recipes need, `bought` |
| Class | The columns of `user_classes` in [Database](database-schema.md#tables) |

### Copies of public data

Answers from public services are kept under `bargainbyte.source.<name>` with the time they were read. Names: `sunlight`, `alerts`, `air`, `dining` and `orbit.…`. [Weather](weather-integration.md) says how long each is used.

### Usage counts

Counts and times for the student and for testing. They are never sent.

| Counted | Timed, the last 20 of each |
|---|---|
| `searches`, `emptySearches`, `equipmentFilters`, `saves`, `plannedMeals`, `videos`, `groceryPlans`, `liked`, `disliked`, `answers`, `correctedAnswers`, `fallbackAnswers` | `firstScreen`, `campusData`, `recipeSearch`, `answer`, `recipeFound` |

## Recipe

Text files in `tools/recipes` are the source. A build script works out everything marked "computed".

| Field | Unit | Meaning |
|---|---|---|
| `id`, `name`, `summary` | | `id` is also the address of the page |
| `items` | grams | Ingredients with their weight. Optional ones are left out of cost and nutrition |
| `method` | seconds | Steps. A step can have a timer, and can be waiting time |
| `requiredEquipment` | | Groups. Every group is needed, and any item of a group will do |
| `optionalEquipment` | | Helpful, not needed |
| `category` | | Computed from the equipment: see [Categories](#categories) |
| `needsColdStorage` | | Computed. True when an ingredient must stay cold |
| `servings` | | How many the recipe makes |
| `prepMinutes`, `cookMinutes`, `passiveMinutes`, `cleanupMinutes` | minutes | Estimates. `passive` is waiting, such as chilling |
| `estimatedCost` | dollars for one serving | Computed: weight × package price ÷ package weight |
| `calories`, `proteinGrams`, `carbGrams`, `fatGrams`, `fiberGrams`, `sodiumMg` | for one serving | Computed from USDA FoodData Central |
| `allergens`, `vegetarian`, `vegan` | | Computed from the ingredients |
| `verification` | | `calculated`: written for BargainByte. `external`: from another site, with its gaps left open |
| `videoUrl`, `videoTitle`, `videoCreator` | | Empty when no suitable video was found |
| `photoCredit`, `photoPage` | | Author, license and source of the photo |

[Recipe classification](recipe-classification.md) explains the rules.

## Food

| Field | Unit | Meaning |
|---|---|---|
| `packGrams` | grams | Edible food in one package |
| `packCents` | cents | Price of one package |
| `priceMonth` | | Month of the U.S. average price behind `packCents`. `null` means it is our own estimate |
| `needsCold` | | Must be kept in a fridge from the day it is bought |

## Lists of values

### Equipment

`fridge`, `microwave`, `kettle`, `blender`, `riceCooker`, `airFryer`, `stovetop`, `oven`. Bowls, mugs and forks are assumed.

### Categories

`noAppliances`, `noCook`, `dormRefrigerated`, `dormMicrowave`, `dormKettle`, `dormBlender`, `dormBasic`, `sharedKitchen`, `fullKitchen`, `unknown`

### Allergens

`egg`, `fish`, `milk`, `peanuts`, `sesame`, `shellfish`, `soy`, `treenuts`, `wheat`. These are the nine major allergens in U.S. labeling law.

### Kinds of data

Every live or computed value on the screen carries one of these labels: Recent observation, Forecast, Historical, Estimated, Cached, Unavailable, Example data.

## Places to eat

22 locations from CSUN's own dining page, in `lib/v2/data/csun_data.dart`.

| Field | Where it comes from |
|---|---|
| Name, building, position | CSUN's dining page and map |
| `openHour`, `closeHour`, `avgPrice`, `minutesToServe` | **Our planning estimates.** CSUN publishes no price list and no hours that a program can read |
| Open or closed now | CSUN's app, through the server |

## Campus map

`bb_app/assets/campus/campus.json`, built from OpenStreetMap by `tools/campus/build.py`. Positions are millionths of a degree north and east of `origin`.

| Field | Contents |
|---|---|
| `nodes` | Points: north, east, north, east, … |
| `edges` | Path segments, four numbers each: from, to, kind (0 path, 1 steps, 2 road), wheelchair access (0 not known, 1 yes, 2 no) |
| `buildings` | `n` name, `h` height in meters, `est` when the height is an estimate, `p` outline |
| `trees` | Points |

## Other files

| File | Contents |
|---|---|
| `bb_app/assets/campus/ndvi.json`, `ndvi.png` | Plant life on campus from one satellite scene: see [Satellite data](satellite-intelligence.md) |
| `bb_app/assets/campus/orbits.json` | Orbits of five imaging satellites, used when CelesTrak cannot be reached |
| `api/_recipe_docs.json`, `api/_recipe_index.mjs` | Recipe text and its numbers for the search by meaning |
| `bb_app/evals/results/*.json` | Measured results, read by the app and by the documents |
