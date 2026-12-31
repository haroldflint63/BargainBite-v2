# API reference

BargainByte has two kinds of interface: a small HTTP API on the server, and the functions that run in the browser. This page describes both. The HTTP part also exists as an [OpenAPI file](openapi.yaml) for tools.

## Which part does what

| Feature | Where it runs | Section |
|---|---|---|
| Assistant | Loop, tools and checks in the browser, model behind the server | [Ask the assistant](#ask-the-assistant) |
| Recipe search by meaning | Server | [Search recipes](#search-recipes) |
| Recipe filters, videos | Browser | [Recipes](#recipes) |
| Recommendations | Browser | [Recommendations](#recommendations) |
| Weekly meal plan, class schedule | Browser, with an optional copy in the database | [Schedule and meal plan](#schedule-and-meal-plan) |
| Grocery plan for a budget | Browser | [Budget planner](#budget-planner) |
| Weather, satellites, alerts | Browser, straight from the source | [Conditions](#conditions) |
| Walking routes and shade | Browser | [Walking routes](#walking-routes) |
| Open or closed now | Server | [Dining status](#dining-status) |

## HTTP API

Base address: `https://bargainbyte-csun.vercel.app`, or `http://localhost:8080` for a local server.

### Rules for every request

- **Access.** There is no login and no API key for callers. Addresses under `/api/ai/` answer only pages of the same site: the `Origin` header must name the host that is called. Browsers set it, so other websites cannot use the API. A script can forge it, which is why there are limits as well.
- **Rate limit.** 120 requests a minute for one network address, across `/api/ai/`. The limit is counted in the memory of each running copy, so it is approximate.
- **Caching.** Answers to `POST` requests are not cached.
- **Pages.** No list is long enough to need them.
- **Privacy.** The server passes content on to the provider and keeps none of it. Logs hold the service, the status and the time. [Privacy](privacy.md) lists what goes where.

### Errors

Every error has the same form. The text for people is written in the app, not here.

```json
{ "error": "too_many_requests" }
```

| Status | `error` | Meaning | What a caller should do |
|---|---|---|---|
| 400 | `invalid_json`, `invalid_request` | The body breaks a rule below | Correct it. Do not repeat it |
| 403 | `forbidden_origin` | The request comes from another site | |
| 404 | `not_found`, `unknown_provider`, `unknown_resource` | No such address | |
| 405 | `method_not_allowed` | Another method is needed | |
| 413 | `too_large` | The body is over the limit | Send less |
| 415 | `unsupported_audio` | Not WAV, WebM, MP4 or Ogg | |
| 429 | `too_many_requests`, `provider_error` | Our limit, or the provider's | Wait for `Retry-After` seconds |
| 502 | `provider_unreachable`, `source_unavailable` | No answer in time | Use the fallback, or try again later |
| 503 | `not_configured` | The server has no key for this | Use the fallback |
| 503 | `provider_auth_failed` | The provider refuses our key | Tell the operator |
| 503 | `provider_paused` | The provider failed three times in a row | Wait for `Retry-After` seconds |
| Other | `provider_error` | The provider's own status | |

Checks run in this order: origin, rate limit, key, size, body.

### Health

`GET /api/health` says which services have a key. It calls none of them.

```bash
curl https://bargainbyte-csun.vercel.app/api/health
```

```json
{
  "status": "ok",
  "configured": {
    "assistant": true,
    "recipe_search": true,
    "receipt_reader": true,
    "receipt_names": true
  }
}
```

No parameters. Never cached. `configured` says that a key exists, not that it works.

### Dining status

`GET /api/campus/dining` returns the places on the dining page of CSUN's app, and whether each is open now.

```bash
curl https://bargainbyte-csun.vercel.app/api/campus/dining
```

```json
{
  "source": "https://m.csun.edu/student_redesigned_2024/…/_/id_dining",
  "checked_at": "2026-12-30T12:23:41.149Z",
  "venues": [
    {
      "name": "Baba's Pizza",
      "open": false,
      "status": "Closed",
      "menu_url": "https://dineoncampus.com/csun/whats-on-the-menu/baba-s-pizza/2026-12-30/every-day"
    }
  ]
}
```

| Field | Type | Meaning |
|---|---|---|
| `checked_at` | date and time, UTC | When CSUN's page was read |
| `venues[].open` | yes, no or `null` | `null` when the page says neither |
| `venues[].status` | text | The words on the page |
| `venues[].menu_url` | address or `null` | The menu for today |

No parameters, and open to any caller. The CDN keeps an answer for 10 minutes and may serve it for 10 more while it asks again, so it can be 20 minutes old. Errors: 502 `source_unavailable` when the page does not answer in 8 seconds or has changed.

### Ask the assistant

`POST /api/ai/agent` is one step of a conversation. The model answers, or asks the app to run a tool. The app runs it and calls again with the result.

| Field | Type | Required | Rules |
|---|---|---|---|
| `messages` | list | Yes | 1 to 30 messages |
| `messages[].role` | text | Yes | `user`, `assistant` or `tool`. `system` is refused |
| `messages[].content` | text | Yes, unless there are `tool_calls` | At most 8,000 characters |
| `messages[].tool_call_id` | text | For `tool` | The call that this result answers |
| `messages[].tool_calls` | list | No | At most 8, from an earlier answer |

```bash
curl https://bargainbyte-csun.vercel.app/api/ai/agent \
  --header 'Origin: https://bargainbyte-csun.vercel.app' \
  --json '{"messages": [{"role": "user", "content": "What can I eat for under $5?"}]}'
```

```json
{
  "choices": [
    {
      "message": {
        "role": "assistant",
        "content": "",
        "tool_calls": [
          {
            "id": "call_1",
            "type": "function",
            "function": { "name": "search_meals", "arguments": "{\"max_price_usd\": 5}" }
          }
        ]
      }
    }
  ]
}
```

At most 64 KB. The prompt, the tools and the model are fixed on the server. If one model fails, two others are tried, 7 seconds each. The answer is a draft: the app checks it before showing it, as [AI guardrails](ai-guardrails.md) describes. Anyone else who uses this address must do the same.

#### Tools

They run on the device, against the app's own data.

| Tool | Answers |
|---|---|
| `search_meals`, `find_open_venues`, `suggest_next_meal` | What to eat on campus, and what is open |
| `search_recipes`, `get_recipe`, `get_pantry`, `plan_groceries` | Cooking, food at home and groceries |
| `get_week_plan` | Classes, free time, planned meals and money |
| `get_conditions`, `get_walking_route` | Weather, alerts and walks |
| `propose_add_class`, `propose_remove_class`, `propose_log_meal`, `propose_plan_meal`, `propose_grocery_items`, `propose_goal` | A change that the student has to confirm |

The arguments of each are in `api/_agent.mjs`. A test compares them with the tools in the app.

### Advise on the week

`POST /api/ai/coach` turns facts about a week into three lines of advice.

| Field | Type | Required | Rules |
|---|---|---|---|
| `facts` | text | Yes | 1 to 8,000 characters |

```json
{ "facts": "Goal: Cheapest.\nBudget: The plan costs $41.20, $18.80 under the weekly budget of $60.00." }
```

The answer has the same form as the assistant's, with the advice in `content`. The app leaves the classes out of the facts, because the advice does not need them.

### Search recipes

`POST /api/ai/semantic` orders all recipes by how close they are to a request.

| Field | Type | Required | Rules |
|---|---|---|---|
| `query` | text | Yes | 1 to 300 characters |

```json
{ "query": "warm soup without a stove" }
```

```json
{
  "results": [
    { "id": "mw_soup_beans_greens", "score": 0.3499 },
    { "id": "st_potato_soup", "score": 0.346 }
  ]
}
```

It returns every recipe, best first. `score` is a cosine similarity, useful for ordering and not as a percentage. The list ignores diet and equipment, so a caller has to filter it: the second recipe above needs a stove. The page of a recipe is `/recipes/<id>`. Results change only when the recipes do.

### Read a schedule or a pantry

`POST /api/ai/schedule` finds classes in a photo. `POST /api/ai/pantry` finds foods.

| Field | Type | Required | Rules |
|---|---|---|---|
| `image` | text | Yes | A data URL with a PNG, JPEG or WebP picture. The whole body is at most 4 MB |

```json
{ "image": "data:image/jpeg;base64,/9j/4AAQSkZJRg…" }
```

The answer has the form of a model's message. Its `content` is JSON as text:

```json
{ "classes": [{ "label": "COMP 380", "days": ["Tue"], "start": "14:00", "end": "15:15", "building": "JD 1600" }] }
```

```json
{ "items": ["black beans", "eggs"] }
```

Text in a photo can contain anything, so treat the result as a suggestion. The app shows it to the student before it saves anything. Remove the place and other details from a photo before sending it, as the app does.

### Read a receipt

It takes two requests. `POST /api/ai/ocr` reads the text, and `POST /api/ai/receipt` writes out the short names.

`/api/ai/ocr` takes a form (`multipart/form-data`) of at most 4 MB with the photo in `file`, and optional fields of the [OCR.space API](https://ocr.space/ocrapi). The answer is the text:

```json
{ "ParsedResults": [{ "ParsedText": "TRADER JOE'S\nBANANAS\t0.95" }] }
```

`/api/ai/receipt` takes the names of the lines:

| Field | Type | Required | Rules |
|---|---|---|---|
| `lines` | list of text | Yes | 1 to 40 lines of 1 to 200 characters |

```json
{ "lines": ["BNNA ORG", "CHKN BRST"] }
```

Its answer has `message.content[0].text`, which is JSON as text:

```json
{
  "items": [
    { "index": 1, "name": "Organic bananas", "category": "Produce" },
    { "index": 2, "name": "Chicken breast", "category": "Meat and fish" }
  ]
}
```

Send no prices, dates or store names. They are not needed.

### Turn speech into text

`POST /api/ai/transcribe` takes the recording itself as the body, at most 4 MB, with `Content-Type` `audio/wav`, `audio/webm`, `audio/mp4` or `audio/ogg`. It is always read as English.

```json
{ "text": "What is open near Jacaranda Hall?" }
```

## Functions in the browser

These are Dart classes in `bb_app/lib/v2`. They need no server, and they are what an integration inside the app would call. Each has tests that show how.

### Recipes

```dart
const query = RecipeQuery(maxCost: 2, canUse: {Equipment.microwave});
final found = [for (final r in SampleRecipes.all) if (query.allows(r, rules)) r];
```

| Filter | Type | Keeps |
|---|---|---|
| `text` | text | Recipes that contain every word |
| `kitchen` | `all`, `dorm`, `full` | Dorm-friendly recipes, or those for a shared or full kitchen |
| `meal` | text | `breakfast`, `lunch`, `snack` or `dinner` |
| `maxCost`, `maxMinutes` | dollars for one serving, minutes | Cheaper and quicker ones. A recipe with an unknown value is left out |
| `highProtein`, `noCooking`, `microwave` | yes or no | |
| `diet` | `any`, `vegetarian`, `vegan` | |
| `canUse` | set of equipment | Recipes that need nothing else |
| `fitsMe` | yes or no | Recipes that fit the student's kitchen, diet and allergens |

`RecipeRetriever.search(text, allow: …)` searches by meaning and falls back to comparing words. `byMeaning` in the result says which one happened. `Recipe.videoUrl` is the address of a video, or `null`.

### Recommendations

```dart
final suggestions = Recommender(state).recommend();
```

Returns `items`, best first, each with its score and the reasons for it, and `excluded`, how many options each limit removed. `ignoreTime: true` includes food for after the next class. See [Recommendations](recommendation-engine.md).

### Schedule and meal plan

| Call on `BBAppState` | Effect |
|---|---|
| `classes`, `nextClass` | The schedule, and the next class with its start |
| `clash(day, start, end)` | The class that overlaps, or `null` |
| `saveCourse(blocks)` | Adds a course, or replaces its meetings |
| `removeCourse(courseId)`, `undoClasses()` | Removes a course, and takes the last change back |
| `weekPlan` | Meals for the week around the classes |

`clash` does not stop anyone from saving. The form that calls it does. Changes are kept in the browser, and in the database if there is one.

### Budget planner

```dart
final result = BudgetPlanner(const BudgetRequest(budgetCents: 3500, days: 5)).plan();
switch (result) {
  case BudgetPlan(:final dishes, :final groceries): // …
  case NoBudgetPlan(:final reason, :final cheapest): // …
}
```

| Field of `BudgetRequest` | Default | Meaning |
|---|---|---|
| `budgetCents` | | Most that the store may charge |
| `days`, `meals` | 5, three a day | What to plan |
| `minProteinPerDay`, `minCaloriesPerMeal` | 0, 350 | Averages |
| `maxRepeats` | 3 | How often a recipe may appear |
| `rules` | the default kitchen | Equipment, diet, allergens |
| `pantryFoods` | none | Foods at home, which cost nothing |

The same request always gives the same plan. When nothing fits, the answer says which limit is in the way. See [Budget planner](budget-optimization.md).

### Conditions

```dart
final conditions = await ConditionsService(openData).load();
final forecast = await ForecastService().today();
```

Every value from `ConditionsService` is a `Reading`: `value`, `kind` (such as Recent observation or Cached), `source`, `fetchedAt` and `validAt`. A source that does not answer gives `null`, and never an old value without its label. Sources, units and freshness are in [Weather](weather-integration.md) and [Satellite data](satellite-intelligence.md).

### Walking routes

```dart
final routes = WalkPlanner(map).routes(state, from, to, time);
final shadiest = routes[RouteChoice.shade];
```

| Field of `WalkingRoute` | Unit | Meaning |
|---|---|---|
| `meters`, `minutes` | | Length, and time on foot |
| `shade` | 0 to 1 | Estimated share in shade. `null` when the sun is down |
| `sunDose` | kJ/m² | Estimated sunlight on the walker. `null` without a sunlight value |
| `steps` | | Mapped stairways on the way |
| `checked` | 0 to 1 | Share that is marked as wheelchair accessible. The rest is not known |

`null` means that the map has no connection. The values are estimates, and none of them says that a route is safe. See [Walking routes](geospatial-routing.md).

## Changes

The HTTP API serves this app only and has no versions. `api_test/contract.test.mjs` sends requests through the real functions and fails when they, the OpenAPI file and this page disagree.
