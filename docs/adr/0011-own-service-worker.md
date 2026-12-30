# 11. An own service worker

**Status:** Accepted on December 30, 2026.

## Context

A service worker lets a website open without a connection. Flutter brings one, but it cost time here. On a slow connection, the first page waited four seconds for it, and the app was downloaded twice.

## Decision

Turn Flutter's worker off and use our own, about 80 lines in `web/service_worker.js`:

- It starts after the first page is shown, so it never delays that page.
- Each release has its own store, named after a hash of its files. Files of two releases never mix.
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

## Validation

`e2e/offline.spec.mjs` opens the app without a connection, and switches between two releases in a real browser. `scripts/measure_page_load.mjs` measures both visits.
