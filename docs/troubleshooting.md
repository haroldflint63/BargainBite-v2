# Troubleshooting

Find what you see, then try the steps in order.

- [For students](#for-students)
- [For developers](#for-developers)
- [For whoever runs the site](#for-whoever-runs-the-site)

## For students

| You see | Reason | Try this |
|---|---|---|
| A loading bar for a long time | The first visit downloads about 3.4 MB | Wait, or use campus Wi-Fi. Later visits are much faster |
| An older version of the app | The browser still has the last one | Load the page again. A new version shows on the next visit |
| "This part could not be shown" | An error in one part of the page | Load the page again. If it stays, [report it](https://github.com/haroldflint63/BargainBite-v2/issues) |
| "Nothing fits all your limits" on Home | Your equipment, diet, allergens or budget rule out every option | Check them on **Profile**. The app never loosens a limit by itself |
| "From the app, not AI." | The AI service did not answer, or its answer had a wrong number | Nothing is wrong. Ask again in a minute if you want a longer answer |
| No weather or satellite data | The source or your connection is down | Suggestions work without it. Try again in ten minutes |
| "You are not on campus right now" | Your location is too far from campus for a walking route | Choose a starting building |
| "This browser cannot open that photo" | iPhones save photos as HEIC, which many browsers cannot read | Take a screenshot of the photo and choose that |
| Voice does not work | The microphone is blocked, or the browser has no speech recognition | Allow the microphone for this site. Chrome, Edge and Safari support voice commands |
| Your classes and meals are gone | They are kept in one browser. A private window, another device or cleared browsing data starts empty | On **Profile**, use **Download my data** to keep a copy |
| Everything is closed | CSUN is on a break, or it is late | Recipes and **Budget meals** work all year |

## For developers

### The site

| You see | Do this |
|---|---|
| `flutter: command not found` | Add Flutter's `bin` folder to your `PATH`, as its [install guide](https://docs.flutter.dev/get-started/install) shows |
| Errors about the Dart or Flutter version | Install Flutter 3.29.2. Other versions are not tested |
| `EADDRINUSE` from `npm start` | Another program uses port 8080. Run `PORT=8081 npm start` |
| Your change does not show | The service worker still has the old build. Load the page twice, or open a private window |
| A page gives 404 from `npm start` | The site has not been built. Run `./scripts/build_web.sh` |
| AI features use their fallbacks | Open `/api/health`. If it says `false`, write the key in `.env` and start the server again |
| `403 forbidden_origin` from curl | Add `--header 'Origin: http://localhost:8080'` |

### Tests

| You see | Do this |
|---|---|
| "The recipe catalog is out of date" | Run `python3 tools/recipes/build.py`, then `dart format` on the file it wrote |
| The search index belongs to other recipes | Run `node tools/search/build_index.mjs`. It needs `PINECONE_API_KEY` |
| `looks_test.dart` fails | Look at the pictures in `bb_app/test/failures`. If the change is wanted, run it with `--update-goldens` |
| Playwright cannot find Chrome or WebKit | Install [Chrome](https://www.google.com/chrome/), and run `npx playwright install webkit` once |
| Browser tests see an old page | They test the last build. Run `./scripts/build_web.sh` first |
| LightGBM does not load on a Mac | Run `brew install libomp` |
| An evaluation says that the free quota is used up | Groq allows 100 requests a day for each model. Continue tomorrow |

## For whoever runs the site

[Observability](observability.md) shows how to read the logs.

### The deployment fails

- **"The token provided is not valid".** The `VERCEL_TOKEN` secret has expired. Create a new token in your Vercel account settings and save it in GitHub under **Settings → Secrets and variables → Actions**. Then run the workflow again.
- **The smoke test fails after the deployment.** The new version is already live. Run `vercel rollback`, then look for the cause.

### The assistant is slow or uses fallbacks

1. Find `provider_call` lines in the logs.
2. **`status` 429** means that a limit is used up. The server already tries three models in turn. If all are used up, wait until the next day or move to a paid plan with a spending limit.
3. **`status` 503** for one service means that its key is wrong or was withdrawn. Create a new one, save it in Vercel, and deploy again, because running functions keep the old value.
4. **`provider_paused`** means that the service failed three times in a row. The server tries again by itself after 30 seconds or the time that the service asked for.
5. **High `ms`, `status` 200** means that the model is slow today. Set `AGENT_MODEL` to a smaller one.

### Somebody misuses the API

Many `visitor_limited` lines mean that one address sends too much. The limit already turns it away. If it goes on:

1. Block the address in Vercel under **Firewall**.
2. Set a spending limit with each provider. That is the only sure protection, because an attacker can use many addresses.
3. If a key could have leaked, replace it. Keys are never sent to a browser, so check who has access to the project first.

### Classes are not saved on the server

The app keeps them in the browser and tries again later, so students lose nothing. Check in this order:

1. Does the project still exist? Supabase pauses free projects that nobody uses, and removes them later. Restore it, or set up a new one with [these steps](database-schema.md#setting-it-up).
2. Are anonymous sign-ins turned on?
3. Do `SUPABASE_URL` and `SUPABASE_ANON_KEY` in GitHub belong to this project? They are part of the build, so a change needs a new deployment.

### The dining status is missing

`source_failed` in the logs gives the reason. If CSUN changed its page, correct the parser in `api/campus/[resource].mjs` and its saved example in `api_test/campus.test.mjs`. Until then, the app uses estimated hours and says so.

### Data looks old

| Data | Update it with |
|---|---|
| Plant map | `python tools/satellite/ndvi.py` |
| Campus paths and buildings | [tools/campus](../tools/campus/README.md) |
| Food prices and nutrition | `tools/recipes/extract_sources.py`, as the note at its top explains, then the catalog |
| Videos that were removed | `python tools/recipes/check_videos.py` lists them |
| Prices and hours on campus | By hand, in `csun_data.dart` |
