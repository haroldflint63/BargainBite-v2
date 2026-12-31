# 1. Flutter for a public website

**Status:** Accepted. Chosen by the class project in February 2025 for a phone app, and confirmed for the website on December 29, 2026.

## Context

BargainByte began as a phone app of a university course, written in Flutter. It is now a website that students open from a link. For a website, the first visit, search engines and accessibility matter more than they do for an app from a store.

Flutter does not build a normal web page. It downloads a drawing engine and paints every pixel itself.

## Decision

Keep Flutter, and work on its weak points for the web one by one:

- Each recipe also has its own plain HTML page with a title, a description and structured data for search engines.
- `web/accessibility.js` corrects what Flutter's hidden page for screen readers gets wrong.
- An own service worker makes every visit after the first one fast: see [decision 11](0011-own-service-worker.md).

## Alternatives considered

| Option | Why not |
|---|---|
| Rewrite in React or a similar framework | It would load several times faster. But about 150 files and their tests would have to be written again, and students would see nothing new |
| Flutter compiled to WebAssembly | Tried. The download shrank from 3.18 to 2.85 MB, but the app did not start within two minutes in our test |
| Flutter's own hosting of the drawing engine | Faster for some visitors, but every visit would contact Google |

## Consequences

- One language for the app, the rules and their tests.
- The first visit on a slow phone takes about 18 seconds. The engine alone is 2 MB of the 3.4 MB.
- Pinch zoom does not work, and links are announced as buttons.
- A new public website with the same goals should not start with Flutter.

## Validation

`scripts/measure_page_load.mjs` measures the first and the second visit: see [Benchmarks](../benchmarks.md#opening-the-app). `e2e/performance.spec.mjs` fails if the first download grows beyond 3.6 MB in Chrome or 4.4 MB in WebKit. axe checks every page in CI.
