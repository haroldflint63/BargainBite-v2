# 🍔 BargainBite

[![CI](https://github.com/haroldflint63/BargainBite-v2/actions/workflows/ci.yml/badge.svg)](https://github.com/haroldflint63/BargainBite-v2/actions/workflows/ci.yml)
[![Deploy](https://github.com/haroldflint63/BargainBite-v2/actions/workflows/deploy-vercel.yml/badge.svg)](https://github.com/haroldflint63/BargainBite-v2/actions/workflows/deploy-vercel.yml)
[![Flutter](https://img.shields.io/badge/Flutter-3.27%2B-02569B?logo=flutter)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.6%2B-0175C2?logo=dart)](https://dart.dev)
[![Cohere](https://img.shields.io/badge/AI-Cohere%20command--r--plus-39BAFE)](https://docs.cohere.com)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](#license)

> **Find the cheapest meal on campus, in seconds.** A Flutter mobile/web app that surfaces real-time food deals around CSUN, with an AI assistant that recommends meals based on your budget, the weather, and what's actually open.

## 🚀 Live demo

| Host | URL | Notes |
| --- | --- | --- |
| **Vercel** (primary) | **https://bargainbyte-csun.vercel.app** | Production build, global CDN, Supabase wired in |
| **Render** (mirror) | Provision via [`render.yaml`](render.yaml) blueprint | Optional — same bundle, different region |

The Vercel deploy is fed by `bb_app/build/web` and re-deployed on `main` via:

```bash
./scripts/build_web.sh                                # builds with .env injected
cd bb_app/build/web && vercel deploy --prod --yes    # ships to bargainbyte-csun.vercel.app
```

Or — fully automated — every push to `main` triggers [`.github/workflows/deploy-vercel.yml`](.github/workflows/deploy-vercel.yml), which builds the web bundle in CI and deploys to the same alias. Required GitHub repo secrets:

| Secret | Where to get it |
| --- | --- |
| `VERCEL_TOKEN` | https://vercel.com/account/tokens |
| `SUPABASE_URL`, `SUPABASE_ANON_KEY` | Supabase project → Settings → API |
| `COHERE_API_KEY` | https://dashboard.cohere.com/api-keys |
| `GROQ_API_KEY` | https://console.groq.com/keys |
| `PINECONE_API_KEY` | https://app.pinecone.io |
| `GOOGLE_MAPS_API_KEY`, `OCR_SPACE_API_KEY` | optional |

Render is wired through the [`render.yaml`](render.yaml) infrastructure-as-code blueprint at the repo root — connect the repo at <https://dashboard.render.com/blueprints> and set the same five env vars in the dashboard. Both hosts serve the exact same compiled bundle; only the env vars differ.

> Tip: the live demo seeds itself from `SampleData.deals` on first visit when the Supabase `deals` table is empty, so even a brand-new project has data on screen within a second.

---

## Quick start (60 seconds)

```bash
# 1. Clone & enter the repo
git clone https://github.com/haroldflint63/BargainBite-v2.git
cd BargainBite-v2

# 2. Configure secrets
cp .env.example .env
$EDITOR .env                       # add Cohere / Google Maps / DB keys

# 3. Run (auto-injects .env via --dart-define)
./scripts/run.sh chrome            # or: ./scripts/run.sh macos
```

That's it. The app boots with seeded sample data even if the database and API keys are missing — every external dependency degrades gracefully.

---

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                     Flutter (mobile / web / desktop)            │
│                                                                 │
│   UI ── Provider state ── Services ── Database / HTTP layer     │
│                                ↓                                │
│            ┌───────────────────┼────────────────────┐           │
│            ↓                   ↓                    ↓           │
│      AppConfig            AI Chatbot            Postgres CRUD   │
│  (--dart-define)        (Cohere v2 + retry +    (graceful       │
│                          rule-based fallback)    fallback to    │
│                                                  sample data)   │
└─────────────────────────────────────────────────────────────────┘
                                ↓ optional
                    ┌───────────────────────┐
                    │  Spring Boot backend  │  (planned REST API)
                    │  + PostgreSQL         │
                    └───────────────────────┘
```

All secrets are injected at build time via `--dart-define` — **no API keys are ever committed**. See [`lib/config/app_config.dart`](bb_app/lib/config/app_config.dart) for the canonical list of supported environment variables.

---

## Features

| | |
|---|---|
| 🔎 **Real-time search** | Filter 30+ menu items across 6 CSUN dining locations by name, category, price, and stock |
| 🗺️ **Map view** | Google Maps-powered map with directions and store metadata |
| 🤖 **AI assistant** | Cohere `command-r-plus`-backed chatbot with weather-aware recommendations and a deterministic offline fallback |
| 💰 **Crowdsourced pricing** | Submit price changes; community votes drive trending deals |
| 🥗 **Nutrition insights** | Calories / protein / fat / carbs surfaced inline |
| 🌦️ **Weather-aware** | Suggests cold drinks on hot days, ramen on cold ones |
| 📦 **Offline-first** | App is fully usable with no DB, no API keys, no network |

---

## Tech stack

- **Flutter 3.27+ / Dart 3.6+** — single codebase for iOS, Android, web, and macOS
- **Provider** for state management
- **Cohere v2 Chat API** (`command-r-plus-08-2024`) for the AI assistant, with retry + exponential backoff and a rule-based fallback responder
- **PostgreSQL** for canonical data (Spring Boot REST scaffolding included for the future server tier)
- **Google Maps Flutter** for geo features
- **`flutter_lints` + custom strict rules** in [`bb_app/analysis_options.yaml`](bb_app/analysis_options.yaml)
- **GitHub Actions CI** runs `flutter analyze` and `flutter test` on every PR

---

## Project layout

```
.
├── bb_app/                      # Flutter app (primary)
│   ├── lib/
│   │   ├── config/app_config.dart   # type-safe env config (--dart-define)
│   │   ├── services/                # Cohere AI, weather, nutrition, images
│   │   ├── database/                # Postgres CRUD layer (graceful fallback)
│   │   ├── models/                  # data models
│   │   └── widgets/                 # reusable UI
│   └── test/                    # unit tests (run via `flutter test`)
├── backend-*.java               # Spring Boot scaffolding (entities, repos)
├── scripts/run.sh               # dev launcher that wires .env → --dart-define
├── populate_food_items.sql      # seed data for Postgres
├── .env.example                 # copy to .env and fill in
└── .github/workflows/ci.yml     # CI pipeline
```

---

## Development

```bash
cd bb_app
flutter pub get
flutter analyze            # static analysis (CI gate)
flutter test               # unit tests
flutter run -d chrome      # or macos / ios / android
```

### Configuration via environment

All secrets live in `.env` (gitignored). The dev launcher forwards them as `--dart-define` so they become compile-time constants accessible via [`AppConfig`](bb_app/lib/config/app_config.dart):

| Variable | Required | Purpose |
|---|---|---|
| `COHERE_API_KEY` | optional | Enables the LLM-backed chatbot. Without it, the rule-based responder is used. |
| `COHERE_MODEL` | optional | Defaults to `command-r-plus-08-2024`. |
| `GOOGLE_MAPS_API_KEY` | optional | Enables Google Maps tiles. |
| `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD` | optional | Postgres connection. App falls back to seeded sample data if absent. |

### Production builds

```bash
flutter build web    --release --dart-define-from-file=.env
flutter build apk    --release --dart-define-from-file=.env
flutter build macos  --release --dart-define-from-file=.env
```

---

## Testing

```bash
cd bb_app && flutter test
```

The chatbot service ships with a `MockClient`-driven unit-test suite in [`bb_app/test/services/ai_chatbot_service_test.dart`](bb_app/test/services/ai_chatbot_service_test.dart) covering the LLM success path, retry/backoff, fallback behavior, and history bookkeeping.

---

## Security

- ✅ No credentials are committed to the repo. `.env`, `*.credentials`, and `*_secrets.*` are in [.gitignore](.gitignore).
- ✅ All API keys are injected at build time via `--dart-define`.
- ✅ Network failures are caught and logged with `dart:developer` — never swallowed silently.
- ✅ Postgres connection failure degrades to sample data; UI never crashes.

See [SECURITY_COMPLIANCE.md](SECURITY_COMPLIANCE.md) for the full review.

---

## License

MIT — see [LICENSE](LICENSE) (if present) or treat as MIT until specified otherwise.

---

## Original setup notes



## Features

- **Real-Time Food Deals:** Display the latest food deals available in the user's area
- **Search and Filter Options:** Filter deals based on price, proximity, and cuisine type
- **User Contributions:** Add and rate deals, fostering a collaborative platform
- **Map Integration:** Visual map to locate food deals with directions
- **Favorites:** Save favorite deals for future reference
- **Professional UI:** Modern, polished interface with Material Design 3

## Technology Stack

- **Frontend:** Flutter/Dart for cross-platform compatibility (iOS and Android)
- **Backend:** PostgreSQL database
- **Maps Integration:** Google Maps API
- **UI Framework:** Material Design 3 with custom theming

## Installation

### Prerequisites

- Flutter SDK installed on your system
- PostgreSQL database (local or cloud)
- Google Maps API key (free tier available)
- Xcode (for iOS development) or Android Studio (for Android)

### Steps

1. **Clone the repository:**
   ```bash
   git clone https://github.com/your-repo/BargainBite-6.git
   cd BargainBite-6
   ```

2. **Configure credentials** (REQUIRED):
   - Follow instructions in [CONFIG_TEMPLATE.md](CONFIG_TEMPLATE.md)
   - Add Google Maps API key to iOS and Android config
   - Update database credentials in Dart files

3. **Install dependencies:**
   ```bash
   cd bb_app
   flutter pub get
   ```

4. **Set up database:**
   - Create PostgreSQL database
   - Run schema (see `Database Schema` file)
   - Populate with sample data:
     ```bash
     # Update credentials in run_population_script.sh first
     ./run_population_script.sh
     ```

5. **Run the app:**
   ```bash
   flutter run
   ```

## 📚 Documentation

- **[CONFIG_TEMPLATE.md](CONFIG_TEMPLATE.md)** - Complete configuration guide (START HERE)
- **[QUICK_START.md](QUICK_START.md)** - Quick start guide
- **[DATABASE_SETUP.md](DATABASE_SETUP.md)** - Database setup instructions
- **[SECURITY_COMPLIANCE.md](SECURITY_COMPLIANCE.md)** - Security & copyright compliance
- **[STATUS_REPORT.md](STATUS_REPORT.md)** - Current status and features

## 🔒 Security & Privacy

- ✅ No hardcoded API keys or passwords
- ✅ All credentials use placeholders
- ✅ Enhanced .gitignore protection
- ✅ No copyrighted content
- ✅ Generic sample data only

**Users must configure their own credentials before running.**

## 📱 Features Implemented

✅ Professional UI across all pages  
✅ Real-time food search with filters  
✅ Interactive campus map  
✅ Price submission system  
✅ Nutritional information display  
✅ Category filtering (Burgers, Pizza, Salads, etc.)  
✅ Featured deals carousel  
✅ Stats dashboard  
✅ Sample data (15 food items) loaded immediately  

## 🚀 Quick Start After Configuration

Create an application.properties file in the src/main/resources directory.

Add the following:

spring.datasource.url=your_azure_sql_database_url
spring.datasource.username=your_username
spring.datasource.password=your_password
azure.maps.api.key=your_azure_maps_api_key
server.port=8080

Build the backend application:

./mvnw clean package

Deploy the application to Azure App Service:

Follow Azure's documentation to deploy a Spring Boot application to Azure App Service.

Start the backend locally (optional):

java -jar target/bargainbite-6-0.0.1-SNAPSHOT.jar

Set up the frontend environment (React Native) and integrate it with the backend.

Contribution Guidelines

We welcome contributions from the community! To contribute:

Fork the repository.

Create a new branch for your feature or fix:

git checkout -b feature-name

Commit your changes and push to your branch:

git commit -m "Add your message here"
git push origin feature-name

Open a pull request detailing your changes.

License

This project is licensed under the MIT License. See the LICENSE file for more details.

