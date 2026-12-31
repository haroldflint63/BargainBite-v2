# 11. An own service worker

**Status:** Accepted on December 30, 2026.

## Context

A service worker lets a website open without a connection. Flutter brings one, but it cost time here. On a slow connection, the first page waited four seconds for it, and the app was downloaded twice.

## Decision

Turn Flutter's worker off and use our own, about 100 lines in `web/service_worker.js`:

- It starts after the first page is shown, so it never delays that page.
- Each release has its own store, named after a hash of its files. Files of two releases never mix.
- The start page is stored last. Once it is there, so is everything that the app starts with. If a visit ends before that, the next one stores the rest.
- Pages come from the server first, because a new release starts with them. If the server does not answer in 4 seconds, the stored page is shown.
- All other files come from the store.
- It never touches the API or other websites.

## Alternatives considered

| Option | Why not |
|---|---|
| Keep Flutter's worker | It delays the first visit, which is already the slowest part |
| Workbox | Good for many rules. We need two, and a library would hide them |
| No worker | No use without a connection, and every visit would check each file with the server |

## Consequences

- After one visit, the app opens without a connection.
- On a desktop, the first visit became faster: Home shows after 0.41 instead of 0.69 seconds.
- A mistake in a service worker can lock visitors into an old version. That is why pages always come from the server first.
- The list of files to fetch early has to be kept up to date by hand.
- The first version did not store the start page last. After a connection lost at that moment, the app would have stayed on its loading screen. A browser test that failed now and then showed it.

## Validation

`e2e/offline.spec.mjs` opens the app without a connection, switches between two releases and cuts a visit short, in Chrome and in the engine of Safari. `scripts/measure_page_load.mjs` measures both visits.
