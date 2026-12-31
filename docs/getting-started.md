# Getting started

In this tutorial you run BargainByte on your own computer, change a recipe, and see how the project catches a mistake. You need no account and no key.

You will use a terminal. The commands are for macOS and Linux. On Windows, run them in [WSL](https://learn.microsoft.com/windows/wsl/install).

## 1. Install the tools

| Tool | Version | Check it with |
|---|---|---|
| [Git](https://git-scm.com/downloads) | Any | `git --version` |
| [Flutter](https://docs.flutter.dev/install/archive) | 3.29.2 | `flutter --version` |
| [Node.js](https://nodejs.org) | 22 or newer | `node --version` |
| [Python](https://www.python.org/downloads/) | 3.9 or newer | `python3 --version` |
| [Chrome](https://www.google.com/chrome/) | Any recent | |

Other versions of Flutter may work, but only this one is tested.

If you have Docker and only want to see the app, skip to [Run it in a container](#run-it-in-a-container).

## 2. Get the code and start the site

```bash
git clone https://github.com/haroldflint63/BargainBite-v2.git bargainbyte
cd bargainbyte
npm ci
./scripts/build_web.sh
npm start
```

The build takes a few minutes the first time. The last command prints an address and keeps running:

```text
http://localhost:8080
```

Open it. You should see a greeting, a search field and the heading **Recommended for you**.

## 3. Try three things

Without keys, the app does the work itself. That makes these a good first check:

1. Open **Recipes** and select **Equipment**. Choose only what you own. The list keeps what you can make.
2. Open **Map**, choose a place, and compare **Fastest** with **Most shade**.
3. Open **Ask AI** and select **What can I eat for under $5?** The answer is marked "From the app, not AI.", because no model is set up.

## 4. Change a recipe

Recipes are plain text. Open `tools/recipes/recipes_dorm.txt` and find `@r_mug_eggs`. Below the line that starts with `~`, add a tip of your own:

```text
~ Let the mug cool for a minute. The handle gets hot.
```

Build the catalog from the text:

```bash
python3 tools/recipes/build.py
dart format bb_app/lib/v2/data/recipe_catalog.g.dart
```

```text
100 recipes, 137 foods
```

Now start the app in development mode. Chrome opens by itself:

```bash
./scripts/run.sh
```

Add `/recipes/r_mug_eggs` to the address, or search for "mug eggs". Your tip is below the steps.

## 5. Make a mistake on purpose

In the same recipe, change `egg` to `eggs` in the first ingredient:

```text
+ 2 large eggs|eggs|100
```

Build again. The build stops, and names the line where the recipe starts:

```text
recipes_dorm.txt:48 r_mug_eggs: unknown food ['eggs']
```

An ingredient has to exist in `foods.txt`, because nutrition, cost, allergens and diet all come from there. A recipe with an unknown one could hide an allergen, so there is no way to ship it.

Undo your changes:

```bash
git checkout tools/recipes bb_app/lib/v2/data/recipe_catalog.g.dart
```

## 6. Run some tests

```bash
cd bb_app
flutter test test/food_rules_test.dart
```

These tests check the rule you just met from the other side: no student is shown a recipe that their kitchen, diet or allergens rule out.

## 7. Turn on the AI features (optional)

1. Create a free key at [console.groq.com](https://console.groq.com).
2. Copy `.env.example` to `.env` and write the key after `GROQ_API_KEY=`. Git ignores this file.
3. Stop `npm start` with Ctrl+C and start it again.
4. Open <http://localhost:8080/api/health>. It should say `"assistant": true`.
5. Ask the same question as before. A model now chooses what to look up.

The free plan allows 100 requests a day for each model, and one question uses two or three. The other keys are listed in [Deployment](deployment.md#settings).

## Run it in a container

```bash
git clone https://github.com/haroldflint63/BargainBite-v2.git bargainbyte
cd bargainbyte
docker compose up --build
```

Open <http://localhost:8080>. The first build downloads Flutter and takes several minutes.

## Where to go next

- [User guide](user-guide.md): what the app can do.
- [Developer guide](developer-guide.md): how to add a recipe, a page or an assistant tool.
- [Architecture](architecture.md): how the parts fit together.
- [Troubleshooting](troubleshooting.md): if a step did not work.
