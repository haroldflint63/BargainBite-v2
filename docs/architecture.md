# Architecture

BargainByte is a web app that does most of its work in the student's browser. A small server holds the keys for paid services, and an optional database keeps a copy of the class schedule. This page shows the parts, how they depend on each other, and what happens when one of them fails.

## The whole system

```mermaid
flowchart LR
    subgraph device [Student's device]
        screens[Screens]
        state[App state]
        rules[Rules in plain code<br/>meal plan, budget, ranking,<br/>routes, food rules, AI checks]
        agent[Assistant loop<br/>and its 16 tools]
        local[(Browser storage)]
        screens <--> state
        state --> rules
        screens --> agent --> state
        state <--> local
    end
    subgraph server [BargainByte server]
        proxy[AI proxy<br/>prompts, models,<br/>limits and keys]
        search[Recipe search<br/>vectors in memory]
        dining[Dining status]
    end
    subgraph outside [Outside services]
        models[Groq, Cohere,<br/>OCR.space, Pinecone]
        public[Weather, satellites,<br/>alerts, maps, recipes]
        csun[CSUN's app]
    end
    db[(Supabase, optional)]

    agent == same site only ==> proxy --> models
    screens ==> search --> models
    state ==> dining --> csun
    state --> public
    state -. own rows only .-> db
```

Three trust boundaries matter:

1. **Browser to server** (thick arrows). A visitor can change anything in the browser, so the server fixes prompts and models, limits sizes and rates, and accepts only requests from its own site.
2. **Browser to database.** The app talks to it directly, so the database checks every row itself.
3. **Model to app.** What a model writes is treated as a draft. Code checks it before it is shown, and the student confirms every change.

[Deployment](deployment.md) shows where each part runs.

## Why so much runs in the browser

Routes, meal plans, grocery plans and rankings are calculations on small data: 100 recipes, 22 places and one campus map. On the device they answer in milliseconds, work offline, cost nothing to run, and keep the student's data at home. The price is a larger download, and that the calculations can be read by anyone. They contain no secrets.

## Parts of the app

Everything is under `bb_app/lib/v2`.

| Folder | Contents | Explained in |
|---|---|---|
| `data` | Types, the app state, saved data, recipes, places | [Data dictionary](data-dictionary.md) |
| `planner` | Weekly plan, budget planner, calendar export | [Budget planner](budget-optimization.md) |
| `recommend` | Ranking and its reasons | [Recommendations](recommendation-engine.md) |
| `search` | Recipe search | [Search and retrieval](rag-pipeline.md) |
| `agent` | Assistant, tools, checks | [AI guardrails](ai-guardrails.md) |
| `campus` | Map, routes, sun and shade | [Walking routes](geospatial-routing.md) |
| `satellite` | Orbits and imaging passes | [Satellite data](satellite-intelligence.md) |
| `cooking` | Timers, voice commands, screen lock | |
| `services` | Clients for everything outside the app | [Weather](weather-integration.md) |
| `screens`, `widgets`, `theme` | What the student sees | [Accessibility](accessibility.md) |

One rule holds this together: **screens use rules and data, never the other way around.** `test/architecture_test.dart` reads the imports and fails when a file breaks the rule. It is why most tests need no screen.

## From the start to a page

```mermaid
flowchart TD
    main[main.dart<br/>creates and connects everything] --> frame[AppFrame<br/>theme, text size, focus ring]
    frame --> router[AppRouterDelegate<br/>turns the address into pages]
    router --> shell[BBV2Shell<br/>menu and the open page]
    router --> recipe[RecipePage and CookScreen<br/>over the page]
    shell --> screens[12 pages]

    nav([AppNav<br/>what is open]) -.-> router
    state([BBAppState<br/>what the student entered]) -.-> screens
    chat([AskController<br/>the conversation]) -.-> screens

    chat --> loop[DiningAgent] --> tools[AgentTools] --> state
    state --> store[(LocalStore)]
    state --> supabase[(SupabaseService)]
    state --> open[ConditionsService and OpenData]
```

Dotted lines are state that screens listen to. There are three such objects, provided by the `provider` package:

- `BBAppState` holds what the student entered, the weather and the classes. Derived values, such as the weekly plan, are worked out from it and never saved.
- `AppNav` holds which page and recipes are open. The address bar follows it, and it follows the back button.
- `AskController` holds the conversation with the assistant.

Services are passed in through constructors, so a test can replace the network, the clock and the storage. There is one clock, `BBAppState.now`, and it runs on campus time whatever the device says.

## Who the student is

There is no login. An anonymous account appears only when there is something to store:

```mermaid
sequenceDiagram
    actor S as Student
    participant A as App in the browser
    participant U as Supabase Auth
    participant D as Database
    S->>A: Opens the app
    Note over A: No account yet
    S->>A: Adds a class
    A->>A: Saves it in the browser
    A->>U: Create an anonymous account
    U-->>A: Token with a random user ID
    A->>D: Class, with the token
    D->>D: Row-level security compares<br/>the ID in the row and the token
    D-->>A: Saved
    S->>A: Delete my data
    A->>A: Empties the browser storage
    A->>D: delete_my_account()
    D-->>A: Account and classes are gone
    Note over A,D: No answer? The app remembers it<br/>and tries again at the next start.
```

## When something fails

Public data follows one path, in `lib/v2/services/open_data.dart`:

```mermaid
flowchart TD
    need[A page needs outside data] --> fresh{Is the saved<br/>copy fresh?}
    fresh -- yes --> show[Show it]
    fresh -- no --> paused{Did it fail in<br/>the last minute?}
    paused -- no --> call[Ask, 8 seconds at most]
    call -- answer --> save[Save a copy] --> show
    call -- busy, broken or slow --> retry[Once more after 1 second]
    retry -- answer --> save
    retry -- nothing --> old{Is the copy<br/>still usable?}
    call -- refused --> old
    paused -- yes --> old
    old -- yes --> cached[Show it with its time,<br/>marked Cached]
    old -- no --> gone[Say what is missing<br/>and what to do instead]
```

| What fails | What the student gets |
|---|---|
| The model of the assistant | The server tries two other models. Then the app answers from its own data and says so |
| Search by meaning | A search that compares words, with a note |
| A model or service, several times in a row | The server stops calling it for 30 seconds, or for as long as the service asks |
| The database | Nothing changes. Classes are in the browser and are sent later |
| The connection | After one visit, the app opens from its own store. Live data shows its age or says it is missing |
| Browser storage | The app works, and forgets everything when it is closed |
| One part of a page | A short message in its place. The rest of the page stays |

## Security

| What could go wrong | What stands in the way |
|---|---|
| A key leaks | Keys exist only on the server, in its settings. The app calls our `/api` and never sees one |
| Someone uses our AI services for their own purpose | Prompts, tools and models are fixed on the server. Other websites are refused, and a visitor gets 120 requests a minute. A script can pretend to be the app, so set spending limits with the providers too |
| A script gets into the page | The Content-Security-Policy in `bb_app/web/vercel.json` runs only our own scripts, and lets the page talk only to the services it needs. The build adds the fingerprint of each script inside the page |
| A student reads someone else's classes | Row-level security in the database, tested with two accounts. [Database](database-schema.md) |
| Text in a photo or recipe gives the model orders | It can reach little, and every change needs a confirmation. [AI guardrails](ai-guardrails.md#prompt-injection) |
| A photo gives away where it was taken | The browser redraws it without place and camera details before it is sent. [Privacy](privacy.md) |

## Loading and offline use

`web/service_worker.js` keeps the files of one release and serves them on the next visit. Pages come from the server first, so that a new release is noticed. [ADR 11](adr/0011-own-service-worker.md) explains why Flutter's own version was replaced.

## Known weak spots

- `BBAppState` is the largest class. It mixes the student's data with loading the weather. Splitting it would pay off when a second developer works on it.
- Prices and opening hours are written into `csun_data.dart`, because CSUN publishes no data for them. A change needs a release.
- The Android, iOS and desktop folders exist, but only the web version is tested.
