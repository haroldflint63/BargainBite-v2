# BargainByte

[![CI](https://github.com/haroldflint63/BargainBite-v2/actions/workflows/ci.yml/badge.svg)](https://github.com/haroldflint63/BargainBite-v2/actions/workflows/ci.yml)

BargainByte helps students at California State University, Northridge (CSUN) eat well on a small budget. It plans meals around classes, finds recipes for the kitchen they have, and shows a shady way to food on campus.

**[Open the app](https://bargainbyte-csun.vercel.app)** · **[Take the 90-second tour](https://bargainbyte-csun.vercel.app/demo)** · **[Read the documentation](docs/README.md)**

![Home, with the money left this week, the next meal, the next class, the weather and food that fits right now](docs/screenshots/home.webp)

## The problem

You have 40 minutes between two classes, eight dollars, and no idea what is open. In your room there is a microwave and a mini fridge. Recipe websites assume a full kitchen, and maps assume that everybody wants the shortest way, even on a hot afternoon.

BargainByte is for students in that situation: in a dorm, in a shared apartment, or on campus all day. There is nothing to install and no account to create.

## What students can do

- **Find food for this moment.** Suggestions fit the budget, the free time, the diet and the weather, and each one can say why it was chosen.
- **Cook with what they own.** 100 recipes are labeled by the equipment they need. A recipe that needs more is never suggested.
- **Plan a week.** Meals go in the gaps between classes. A schedule can be typed in or read from a photo.
- **Buy for several days.** The planner looks for the lowest bill at the store, in whole packages.
- **Walk in the shade.** Routes follow real campus paths: fastest, shortest, most shade, or without steps.
- **Ask.** The assistant looks things up in the app. Code checks its prices and numbers before anyone sees them, and nothing changes until the student confirms.
- **Keep track.** Logged meals, dining dollars and photos of receipts show what is left this week.

Campus prices are examples and opening hours are estimates, because CSUN publishes neither as data. Only "open now" comes from the university's app.

| | |
|---|---|
| ![Map with a walking route through the shade of buildings and trees](docs/screenshots/map.webp) | ![Answer of the assistant, with the lookups it used](docs/screenshots/ask-ai.webp) |
| **Map:** the shadiest way, and what it costs in minutes | **Ask AI:** every lookup is visible, every number checked |
| ![Meal plan of a week with classes, meals and costs](docs/screenshots/plan.webp) | ![Page with test results of each part of the app](docs/screenshots/under-the-hood.webp) |
| **Meal plan:** meals that fit between classes | **Under the hood:** what each part scored, and on which data |

## What is interesting in the code

**The model writes, and code decides what is shown.** A language model chooses among 16 tools and writes a draft. Plain code compares every price, number and promise with what the tools returned. A wrong draft goes back once with the reasons. If it is wrong again, the app answers without the model. Emergencies never reach it. [AI guardrails](docs/ai-guardrails.md)

**Search understands requests, and code understands "no".** "Quick bite before class" finds recipes that contain none of these words. But "no peanuts" used to find five peanut dishes, because similarity in meaning ignores the "no". Code now reads such words and turns them into filters. Hybrid search with a reranker was measured too. It needed more parts and found less. [Recipe search](docs/rag-pipeline.md)

**The cheapest dishes do not make the cheapest bill.** Stores sell whole packages, so dishes that share ingredients cost less together. The planner solves this in the browser in about 50 milliseconds, and an exact solver checks it during development. [Grocery planning](docs/budget-optimization.md)

**Routes know where the shade is.** The app works out the sun's position and the shadows of 1,114 buildings and 1,154 trees, then searches 5,886 path segments. A satellite says whether the sun is strong enough to make a detour worth it. No location leaves the device. [Walking routes](docs/geospatial-routing.md)

**The ranking admits what it does not know.** There is no data about what students choose, so the model learned from simulated students, and the app says so. It is linear, which makes its reasons exact. More complex models were no better. [Machine learning](docs/machine-learning.md)

**It expects everything outside to fail.** Each source has a limit, a saved copy and a fallback that is named on the page. After one visit, the app opens without a connection. The browser tests run with all outside services blocked. [Architecture](docs/architecture.md#when-something-fails)

## Results

Measured, not estimated. None of these numbers comes from real students. [How the benchmarks are made](docs/benchmark-methodology.md) and [Evaluation](docs/evaluation.md) explain the methods and their weak points.

<!-- results: summary -->

| What | Result | Measured on |
| --- | --- | --- |
| Recipe search by meaning | 86% of the right recipes are in the first five, against 52% with keywords | 40 requests written by the developer |
| Assistant | 29 of 30 questions passed, median 1.6 s | Questions written by the developer, one run each. qwen3.8-27b gave 61 of the 63 replies |
| Checks on AI answers | 377 of 377 cases handled correctly | 137 written and 240 generated sentences. The checks were tuned on them |
| Grocery planner | Lowest possible bill in 19 of 19 plans, median 53 ms | 20 generated requests, compared with an exact solver |
| Meal ranking | First guess right 22.1% of the time. Nearest first gets 20.6%, random order 8.1% | 1,440 choices of simulated students |
| Home page, desktop | 0.4 s on the first visit, then 0.4 s | Laptop, files from the same computer |
| Home page, slow phone | 18.5 s on the first visit, then 2.2 s | Imitated: slower processor and 1.6 Mbit/s |

<!-- end results -->

## Architecture

Most of the work happens in the student's browser. A small server holds the keys, and an optional database keeps a copy of the class schedule.

```mermaid
flowchart LR
    subgraph browser [Student's browser]
        ui[Screens]
        rules[Rules, ranking, planners,<br/>routes and shade]
        agent[Assistant loop<br/>and answer checks]
        store[(Browser storage)]
        ui --- rules --- store
        ui --- agent --- rules
    end
    subgraph server [Server, holds the keys]
        proxy[AI proxy]
        search[Recipe search]
        dining[Dining status]
    end
    ai[Groq, Pinecone,<br/>Cohere, OCR.space]
    data[Weather, satellites,<br/>maps, recipes]
    csun[CSUN's app]
    db[(PostgreSQL,<br/>optional)]

    agent --> proxy --> ai
    ui --> search --> ai
    rules --> dining --> csun
    rules --> data
    rules -. own rows only .-> db
```

| Part | In short | More |
|---|---|---|
| App | Flutter for the web. Screens use rules and data, never the other way around, and a test holds that | [Architecture](docs/architecture.md) |
| Server | Small Node functions. They fix prompts and models, limit requests, and stop calling a service that fails | [API reference](docs/api-reference.md) |
| Database | PostgreSQL on Supabase. Row-level security lets each anonymous account reach only its own classes | [Database](docs/database-schema.md) |
| Map data | One file made from OpenStreetMap by a script, searched on the device | [Walking routes](docs/geospatial-routing.md) |
| Recipes | Text files that a script turns into code, nutrition, costs, allergens and labels | [Recipe classification](docs/recipe-classification.md) |
| Models | Trained by a script, exported as one JSON file, checked for equal results in Python and Dart | [MLOps](docs/mlops.md) |

### Satellite data

| Satellite | Delivered by | Shows | Detail | Used for |
|---|---|---|---|---|
| GOES (NOAA) | Open-Meteo | Sunlight in the last hours | About 2 km, hourly | Is a shady detour worth it? |
| GOES-West (NOAA) | NASA GIBS | Clouds | Every 30 minutes | Pictures on Campus Intelligence |
| Sentinel-2 (ESA) | Earth Search on AWS | Plants, as NDVI | 10 m, one clear day | A map layer |
| Sentinel-2, Landsat 8 and 9 | CelesTrak | Orbits | Predicted | When a camera can next see campus |

All of it is public. The project has no connection to a satellite, and says what each number can and cannot show. [Satellite data](docs/satellite-intelligence.md)

### Technology

| Area | Tools |
|---|---|
| App | Flutter 3.29, Dart, provider, flutter_map |
| Server | Node 22 on Vercel, in a container, or on AWS Lambda |
| Database | PostgreSQL with row-level security (Supabase) |
| AI | Groq (gpt-oss-120b with two fallbacks), Pinecone for embeddings, Cohere, OCR.space |
| Data and models | Python 3.13, scikit-learn, LightGBM, OR-Tools, rasterio |
| Tests | flutter_test, Node's test runner, PGlite, Playwright with axe, unittest, Terraform tests |
| Delivery | GitHub Actions, Docker, Terraform for AWS (tested, never deployed) |

## Run it yourself

You need [Flutter 3.29.2](https://docs.flutter.dev/install/archive), Node 22 and Python 3.9 or newer. No key is needed: without one, the app answers from its own data.

```bash
git clone https://github.com/haroldflint63/BargainBite-v2.git bargainbyte
cd bargainbyte
npm ci
./scripts/build_web.sh
npm start               # http://localhost:8080
```

With Docker only: `docker compose up --build`, then open the same address.

[Getting started](docs/getting-started.md) is a tutorial that also changes a recipe and turns on the AI features.

### Settings

All are optional. Copy `.env.example` to `.env`. Keys stay on the server and never reach the browser.

| Setting | Turns on |
|---|---|
| `GROQ_API_KEY` | Assistant, voice, schedules and pantries from photos, week advice |
| `PINECONE_API_KEY` | Recipe search by meaning |
| `OCR_SPACE_API_KEY`, `COHERE_API_KEY` | Reading and sorting receipts |
| `SUPABASE_URL`, `SUPABASE_ANON_KEY` | Copy of the class schedule in the database |

[Deployment](docs/deployment.md#settings) lists every setting, what happens without it, and how to host the app on Vercel, in a container or on AWS.

### Tests

```bash
(cd bb_app && flutter test)     # app: rules, pages, accessibility
npm test                        # server and database rules
npx playwright install webkit   # once
npm run e2e                     # the built app in Chrome and in Safari's engine
```

A pull request also checks the pictures of the pages, the data, the documents, the container and the AWS definition. `main` is deployed only when all of it passes, and the live site is then checked again. [Testing](docs/testing-strategy.md) says what is covered and what is not.

## Privacy

- No login, no advertising and no tracking. What a student enters stays in the browser.
- Classes are copied to the database under a random ID. **Delete my data** removes both.
- Questions, photos and voice go to an AI service only when a feature needs it. Place and camera details are removed from photos first.
- Location is used on the device to find a route, and is not saved.

[Privacy](docs/privacy.md) lists every service and what it receives.

## Known limitations

- It cannot promise that food is free of an allergen, or that a route is safe, shaded or accessible.
- No real student has used it yet. Test questions were written by the developer, and the ranking learned from simulated choices.
- The first visit is slow on a slow connection, about 18 seconds on an imitated phone. Later visits take 2.
- It exists in English only, and was not tested in Firefox or on a real phone.

The [full list](docs/known-limitations.md) also names what was left out on purpose.

## Decisions and tradeoffs

Twelve [decision records](docs/adr/README.md) explain the choices and their alternatives. Four that cost something:

| Choice | Gained | Paid |
|---|---|---|
| [Flutter for the web](docs/adr/0001-flutter-for-the-web.md) | One language for app, rules and tests | A slow first visit |
| [Work on the device](docs/adr/0005-routing-in-the-browser.md) | Privacy, speed, offline use, no server costs | A larger download, and data that changes only with a release |
| [Answers checked by code](docs/adr/0007-deterministic-guardrails.md) | Every rejection has a reason that can be tested | Some good answers are replaced by plainer ones |
| [No login](docs/adr/0002-data-on-the-device-first.md) | Usable within seconds, little to protect | Data does not move to a second device |

## Roadmap

Planned, not built:

1. Let ten students plan a real week, and correct what confuses them.
2. A light first page in plain HTML, so that a slow phone shows something useful at once.
3. Real menus and prices, if CSUN's dining services agree to share them.
4. Reports of errors in the browser, without personal data.

## License and attribution

There is no license yet, so all rights stay with the authors. Please ask before you reuse the code. Data and pictures have their own terms:

| Source | Used for | Terms |
|---|---|---|
| [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors | Campus paths, buildings, trees, map images | ODbL |
| [USDA FoodData Central](https://fdc.nal.usda.gov) | Nutrition | Public domain |
| [U.S. Bureau of Labor Statistics](https://www.bls.gov/cpi/factsheets/average-prices.htm) | Average prices of some foods | Public domain |
| [Open-Meteo](https://open-meteo.com) | Forecast, sunlight, air quality | CC BY 4.0, free for non-commercial use |
| [National Weather Service](https://www.weather.gov) | Alerts | Public domain |
| [NASA GIBS](https://www.earthdata.nasa.gov/engage/open-data-services-software/earthdata-developer-portal/gibs-api) and Blue Marble | Pictures of clouds and Earth | Free to use with credit |
| Copernicus Sentinel-2 | Plant map. Contains modified Copernicus Sentinel data 2026 | Free to use with credit |
| [CelesTrak](https://celestrak.org) | Orbits | Free to use |
| [USGS The National Map](https://www.usgs.gov/programs/national-geospatial-program/national-map) | Aerial photo | Public domain |
| [TheMealDB](https://www.themealdb.com) | Recipes from other cooks | Free key for development and education, not for app stores |
| [Open Food Facts](https://world.openfoodfacts.org) | Names of products by barcode | ODbL |
| [Wikimedia Commons](https://commons.wikimedia.org) | Photos of similar dishes | Free licenses, credited below each photo and in [photos.json](tools/recipes/photos.json) |
| [Unsplash](https://unsplash.com/license) | Photos of campus meals | Unsplash License |
| Videos | Linked, not copied | Belong to their makers |
| Inter, Plus Jakarta Sans | Fonts | SIL Open Font License |

BargainByte is a student project. CSUN and the sources above do not run or endorse it.

## Credits

The project began as BargainBite, a CSUN team project by [Chavez-N](https://github.com/Chavez-N), [angelcrowe](https://github.com/angelcrowe), [colbysnook](https://github.com/colbysnook), [josegodinez25](https://github.com/josegodinez25) and [haroldflint63](https://github.com/haroldflint63). Harold Flint built version 2 and has led the project since. The repository keeps its first name.

<!-- cspell:ignore BargainBite -->
