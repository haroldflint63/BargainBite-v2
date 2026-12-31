# Testing

What is tested, with which kind of test, and what is not. Models and prompts are scored rather than tested: see [Evaluation](evaluation.md).

## Principles

1. **Test the rule, not the screen.** Rules live in code without any screen, so most tests are fast and exact. A browser test checks only what the smaller ones cannot.
2. **Same result every time.** Tests fix the clock, replace the network and use saved answers. No test calls a paid service.
3. **Break it on purpose.** An important check has to be seen failing once, for example by removing the rule that it guards.
4. **A bug gets a test before its fix.**

## Kinds of tests

| Kind | Where | Command | What it proves |
|---|---|---|---|
| Rules and data | `bb_app/test` | `flutter test` | Planner, budget, ranking, routes, food rules, AI checks and prices are right. More than 400 with the next two |
| Widgets | `bb_app/test` | `flutter test` | Pages show the right thing for a state, and react |
| Accessibility | `accessibility_test.dart` | `flutter test` | Contrast, target size, large text, reading order and keyboard on every page and panel |
| Structure | `architecture_test.dart` | `flutter test` | Rules do not depend on screens |
| Pictures | `looks_test.dart` | `flutter test`, on macOS | Eight pages look as they did |
| Server | `api_test` | `npm test` | Limits, errors, fallbacks, and no secret in an answer |
| API contract | `api_test/contract.test.mjs` | `npm test` | Every answer matches the OpenAPI file, and the reference page is complete |
| Database | `db_test` | `npm test` | Migrations can run twice, and a student reaches only their own rows. Uses a real PostgreSQL in memory |
| Browser | `e2e` | `npm run e2e` | Whole tasks in the built site, with [axe](https://github.com/dequelabs/axe-core). In Chrome on a desktop and a phone size, and in WebKit, the engine of Safari, on the size of an iPhone |
| Data scripts | `tools/*/test_*.py` | `python3 -m unittest discover -s tools/recipes` | Recipes, map, plant index, solver and training are sound |
| Hosting | `infra/aws/main.tftest.hcl` | `terraform test` | The AWS definition is private and limited. AWS is imitated |
| Documents | `docs`, `README.md` | `node scripts/check_docs.mjs`, `scripts/check_diagrams.sh` | Links, diagrams, spelling, style, and numbers that match the measurements |

## Which test for which change

| You change | Add or run |
|---|---|
| A rule or a calculation | A test in `bb_app/test`, without a widget |
| A page | `accessibility_test.dart`, and a widget test for new behavior |
| The way through several pages | A test in `e2e` |
| The API | The OpenAPI file first. The contract tests then fail until code and file agree |
| A table | `db_test/schema.test.mjs`, for the owner and for a stranger |
| A recipe | Nothing. `tools/recipes` checks each one |
| A prompt or a tool | The [evaluation](evaluation.md), before and after |

## Situations that must work

| Situation | Tested in |
|---|---|
| Dorm with and without a microwave, without a fridge, without appliances, kettle only, shared kitchen, full kitchen | `food_rules_test.dart` |
| Unknown equipment, a choice between two tools, food that must stay cold, overnight waiting | `food_rules_test.dart` |
| Recipes from other websites with missing facts | `v2_regression_test.dart`, `food_rules_test.dart` |
| Missing nutrition, unknown allergens, diets | `food_rules_test.dart`, `recommender_test.dart` |
| What a search request rules out | `search_request_test.dart`, with 80 requests |
| Amounts, servings, cost for one serving, whole packages | `amounts_test.dart`, `shopping_test.dart`, `tools/recipes` |
| Classes that change, overlap or fill the day | `week_planner_test.dart`, `e2e/schedule.spec.mjs` |
| Closed places | `recommender_test.dart`, `week_planner_test.dart` |
| Prices, promises and claims that no tool gave | `guardrail_cases_test.dart`, `dining_agent_test.dart`, `e2e/ask.spec.mjs` |
| The model is down, slow or writes nonsense | `dining_agent_test.dart`, `api_test/ai_proxy.test.mjs` |
| Nothing found for a question | `dining_agent_test.dart` |
| Old satellite data, or a source that fails | `conditions_test.dart`, `campus_screen_test.dart`, `orbit_test.dart` |
| No connection at all | `e2e/offline.spec.mjs`, `e2e/without_services.spec.mjs` |
| Photos with a place inside | `photo_test.dart`, `e2e/photos.spec.mjs` |
| Another student's data | `db_test/schema.test.mjs` |

## In CI

Seven jobs run for each pull request and again on `main`:

| Job | Runs |
|---|---|
| App | Format, analysis and all Flutter tests |
| Pictures of the pages | `looks_test.dart` on macOS, where the reference pictures were made. Each version of macOS draws the soft edges of letters in its own way, so only those may differ |
| Server and database | `npm test`, and a check of the OpenAPI file |
| Browser | A full build, then all Playwright tests |
| Data and models | Recipe catalog up to date, all Python tests |
| Documents | Links, diagrams, numbers, Markdown style and spelling |
| Container and AWS definition | Builds the container and waits until it is healthy, validates and tests Terraform |

A failed browser test leaves a recording of every step, and a failed picture test leaves the difference. Both can be downloaded from the run.

A deployment starts only when all seven have passed on `main`. A smoke test then checks the live site: see [Deployment](deployment.md#from-a-change-to-the-live-site).

## Not tested

- **Real services in CI.** The tests use saved answers. The daily limits of the free plans would make them fail at random. Before a release, run `node scripts/check_docs.mjs --online` for links and photos, and `python tools/recipes/check_videos.py` for videos.
- **Firefox, and Safari itself.** Playwright brings its own build of WebKit, which is close to the Safari on an iPhone, but not the same.
- **Real phones.** Tests imitate the size, the touch and the system of a phone, not its speed or its keyboard.
- **Many students at once.** There was no load test. [Deployment](deployment.md#growing) says which limits come first.
- **Real screen readers**, as [Accessibility](accessibility.md) explains.
- **The Android and iOS folders.** Only the web app is built.
