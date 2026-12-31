# Developer guide

Short instructions for the changes that come up most. If you have not run the project yet, do the [Getting started](getting-started.md) tutorial first. [Architecture](architecture.md) explains why the parts are where they are.

## Everyday commands

Run these in the root folder, unless the table says otherwise.

| To | Run |
|---|---|
| Start the app with hot reload | `./scripts/run.sh` |
| Build it and serve it as in production | `./scripts/build_web.sh && npm start` |
| Format and check the Dart code, in `bb_app` | `dart format lib test evals && flutter analyze` |
| Test the app, in `bb_app` | `flutter test` |
| Test the server and the database rules | `npm test` |
| Test in Chrome and WebKit, after a build | `npm run e2e`. Before the first time, `npx playwright install webkit` |
| Test the data scripts | `python3 -m unittest discover -s tools/recipes`, and the other folders in `tools` |
| Check the documents | `node scripts/check_docs.mjs && node scripts/results.mjs --check`. After a change to a diagram, `./scripts/check_diagrams.sh` |

[Testing](testing-strategy.md) says which kind of test fits which change.

### Python packages

Building the app and the recipe catalog needs only Python itself. The other scripts need packages:

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r tools/requirements.txt         # maps, satellites, solver, fonts
pip install -r tools/requirements-train.txt   # only to train the ranking model
```

### Hot reload with the AI services

`./scripts/run.sh` alone runs the app without a server, so AI features use their fallbacks. To work on them, start the API and tell the app where it is:

```bash
npm start                                                    # first terminal
AI_PROXY_URL=http://localhost:8080/api/ai ./scripts/run.sh   # second terminal
```

The API runs with the keys in `.env`. Only the local server accepts calls from another port. The live site never does.

## Recipes and campus data

### Add or change a recipe

1. Edit `tools/recipes/recipes_dorm.txt` or `recipes_kitchen.txt`. The [format](../tools/recipes/README.md#how-to-write-a-recipe) fits in one table.
2. Build the catalog:

   ```bash
   python3 tools/recipes/build.py
   dart format bb_app/lib/v2/data/recipe_catalog.g.dart
   ```

3. If the name, summary, equipment or an ingredient changed, build the search index too. It needs `PINECONE_API_KEY`:

   ```bash
   node tools/search/build_index.mjs
   ```

   `npm test` fails while the index is out of date.

Never edit a file that ends in `.g.dart`. Category, allergens, diet, cost and nutrition are worked out from the ingredients and equipment, so there is no place to type them in.

### Change a price or opening hours on campus

CSUN publishes no data for these. They are in `bb_app/lib/v2/data/csun_data.dart` (places, average prices, hours) and `deals_repository.dart` (example deals). Keep the label that says so on screen.

### Update the campus map

Follow [tools/campus](../tools/campus/README.md). It asks OpenStreetMap for new data and works out the walking times again.

## Pages and data

### Add a page

1. Add a value to `AppPage` in `bb_app/lib/v2/nav.dart`: address, name, icon and width.
2. The compiler now points at the `switch` in `shell.dart`. Return your screen there.
3. Start the screen with `PageHeader`, inside a `PageList`. That gives it a heading, the right width and the reading order.
4. Add the address to the rewrites in `bb_app/web/vercel.json` and to `infra/aws/pages.js.tftpl`. Tests compare all three.
5. Add the page to `e2e/pages.spec.mjs`, which opens it in a browser and runs the accessibility check.

### Save something new

1. Add the field to `BBAppState`, and to its `toJson` and the code that reads it. Old copies do not have the field, so give it a default.
2. Describe it in the [Data dictionary](data-dictionary.md#saved-on-the-device).

**Download my data** and **Delete my data** then include it, because both work on the whole object.

### Read a new outside source

1. Fetch it through `OpenData.get`. This adds the time limit, one retry, the saved copy and the pause after a failure.
2. Wrap each value in a `Reading` with its source, time and `DataKind`, and show them.
3. Decide what the page says when the source gives nothing, and check it in `e2e/without_services.spec.mjs`.
4. If the browser contacts the source, add it to [Privacy](privacy.md#what-other-websites-can-see). If it has terms of use or asks for credit, add that where the data is shown.

A source that needs a key goes behind the server: add a resource in `api/`, and describe it in `docs/openapi.yaml`.

### Change the database

1. Add a file to `supabase/migrations`, named with the date, that can run twice without harm.
2. Make the same change in `supabase/schema.sql`, for new databases.
3. Test the access rules in `db_test/schema.test.mjs`. These tests run a real PostgreSQL in memory.
4. The app must keep working with a database that has not been migrated, because migrations are run by hand.

## Assistant and models

### Add a tool to the assistant

1. Declare it in `api/_agent.mjs`: name, one-sentence description, and arguments with their limits. The model reads only this.
2. Write the function in `bb_app/lib/v2/agent/agent_tools.dart` and add it to the `_tools` map. Read arguments through `ToolArgs`, which rejects bad ones with an error that the model can correct.
3. A tool that changes something must return a `ProposedAction` and start with `propose_`. Nothing changes until the student confirms.
4. If it returns a new kind of number, check that `guardrails.dart` recognizes it.
5. Add it to the [API reference](api-reference.md#tools). A test compares the app, the server and that page.
6. Add a question to `bb_app/evals/agent_eval_test.dart` and run it. It uses the real model, and about 60 of the free plan's 100 daily requests.

### Change a prompt

Prompts are in `api/_agent.mjs` and `api/_text.mjs`. Tests cannot tell you whether a prompt is better, so run the [evaluation](evaluation.md) before and after.

### Train the ranking model

```bash
python tools/ml/train.py
node scripts/results.mjs
```

[MLOps](mlops.md#releasing-a-new-ranking-model) lists what to compare before you commit the result.

## Appearance and text

- Colors, sizes and spacing come from `bb_app/lib/v2/theme/bb_theme.dart`. `accessibility_test.dart` checks contrast, button size and large text on every page.
- Text on the screen follows the [content style guide](content-style-guide.md).
- After a wanted change to a page, update the reference pictures. This works on macOS only, because each system draws letters differently:

  ```bash
  cd bb_app && flutter test test/looks_test.dart --update-goldens
  ```

  Look at the changed pictures in `bb_app/test/looks` before you commit them.

## Code that fits in

- Screens use rules and data, never the other way around. `architecture_test.dart` fails when an import breaks this.
- The time comes from `BBAppState.now`, never from `DateTime.now()`. Campus time and test clocks depend on it.
- Pass services in through constructors, so that a test can replace them.
- A comment says why, not what. If code needs an explanation of what it does, make the code simpler.
- No key, password or private address goes into Dart code, because anyone can read the compiled app.

## Before a pull request

1. Format, analyze and run the tests from the first table.
2. If a number in the documents came from an evaluation, run `node scripts/results.mjs`.
3. Say in the description what changed, why, and what you tested.

GitHub Actions then runs [seven jobs](testing-strategy.md#in-ci). All of them have to pass before a change can go live.
