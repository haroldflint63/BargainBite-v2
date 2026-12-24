# BargainBite

[![CI](https://github.com/haroldflint63/BargainBite-v2/actions/workflows/ci.yml/badge.svg)](https://github.com/haroldflint63/BargainBite-v2/actions/workflows/ci.yml)

A Flutter app that helps CSUN students find cheap meals on campus and plan their week around their class schedule.

**[Live demo](https://bargainbyte-csun.vercel.app)**

![The assistant suggests meals under $5, then offers to add a class to the schedule](docs/screenshots/ask-ai.png)

## What it does

- **Ask AI:** ask "what can I eat for under $5?" or "add COMP 380 on Tuesday 2 to 4 PM", and an agent looks it up in the app's data. Type or speak
- **Import a schedule:** a vision model reads classes from a photo, and you choose which to add
- **Deals:** search on-campus meals by name or store, and sort by price, protein per dollar or calories per dollar
- **Map:** nine campus dining venues with opening hours, as pins and a list
- **Plan:** a weekly meal plan built around class times and dining-dollar balance, with AI coaching and calendar export. It is saved on the device
- **Recipes:** dorm-friendly recipes with semantic search

Prices and venue details are sample data, not a live feed from campus dining.

## How it works

```
Flutter app ──► Supabase (Postgres + anonymous auth, row-level security)
     │
     ├───────► Open-Meteo · TheMealDB · OpenStreetMap (free, no key)
     │
     └───────► /api/ai/* (Vercel function, holds the provider keys)
                    └──► Groq · Cohere · Pinecone rerank · OCR.space
```

### The AI agent

The model decides which lookup to run. The app runs it and supplies every fact.

```
question ─► model ─► tool call ─► AgentTools (Dart, app data) ─► model ─► price check ─► answer
              ▲                                                    │
              └──────────────── up to 5 steps ─────────────────────┘
```

- **Prices are checked in code.** [`price_check.dart`](bb_app/lib/v2/agent/price_check.dart) compares every dollar amount in an answer with what the tools returned. A mismatch goes back to the model once. If it is still wrong, the app shows matching meals from its own data instead.
- **The student approves every change.** The agent can propose a class or a goal, but only the Confirm button applies it.
- **The prompt and tools live on the server**, in [`api/_agent.mjs`](api/_agent.mjs), so a caller cannot replace them. A test checks that they match the Dart tools.
- **Three models back each other up.** The next one takes over when a model is rate limited or returns an invalid tool call. Groq's free plan allows 100 requests a day per model, so the app calls AI only when someone asks for it.
- **Evals score the real model** on 12 questions, including off-topic requests and a prompt injection: [`agent_eval_test.dart`](bb_app/evals/agent_eval_test.dart). CI does not run them.

The price check covers dollar amounts only. It does not verify other claims, such as opening hours.

### The rest

- **Keys stay on the server.** The app calls a small proxy, [`api/ai/[provider].mjs`](api/ai/%5Bprovider%5D.mjs), which adds the key, fixes the model and caps the request size and token count.
- **Every remote call has a fallback.** Without Supabase the app shows sample deals. Without the proxy, AI features use rule-based responses.
- **Clients cannot edit deals.** [`supabase/schema.sql`](supabase/schema.sql) makes deals read-only and limits schedules and meal logs to their owner.
- **Deploys wait for tests.** GitHub Actions deploys `main` only after analysis and tests pass.

The current app is in [`bb_app/lib/v2`](bb_app/lib/v2). The meal-planning rules are in [`planner/week_planner.dart`](bb_app/lib/v2/planner/week_planner.dart), and every AI call goes through [`ai_proxy_client.dart`](bb_app/lib/services/ai_proxy_client.dart). The original class-project screens (login, price submissions, chat, receipt scanning) are still available at the `/legacy` route. Login and price submissions there need a local Postgres server.

## Run it

Requires Flutter 3.29.

```bash
git clone https://github.com/haroldflint63/BargainBite-v2.git
cd BargainBite-v2
./scripts/run.sh
```

It runs with no configuration, using sample data. To connect Supabase, run `supabase/schema.sql` in its SQL editor, enable anonymous sign-ins, copy `.env.example` to `.env` and fill in the Supabase values.

To deploy with AI features, set `GROQ_API_KEY`, `COHERE_API_KEY`, `PINECONE_API_KEY` and `OCR_SPACE_API_KEY` in the Vercel project settings.

To try the AI features locally, put those keys in `.env`, then:

```bash
./scripts/build_web.sh && node scripts/dev_server.mjs   # http://localhost:8080
```

## Test it

```bash
cd bb_app && flutter analyze && flutter test
cd .. && node --test api_test/*.mjs
```

The evals call the real model, so CI does not run them. Start `dev_server.mjs`, then:

```bash
cd bb_app && flutter test evals
```

## Credits

BargainBite began as a CSUN team project by [Chavez-N](https://github.com/Chavez-N), [angelcrowe](https://github.com/angelcrowe), [colbysnook](https://github.com/colbysnook), [josegodinez25](https://github.com/josegodinez25) and [haroldflint63](https://github.com/haroldflint63). Harold Flint built version 2: the redesigned app, Supabase integration, AI features and deployment.
