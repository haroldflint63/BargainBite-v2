# Architecture decisions

Each page records one decision that shaped BargainByte: what the situation was, what was chosen, what else was possible, and how we know that it works. Only decisions that were really made are here.

| | Decision | Status |
|---|---|---|
| 1 | [Flutter for a public website](0001-flutter-for-the-web.md) | Accepted, inherited |
| 2 | [Data on the device first, PostgreSQL as a copy](0002-data-on-the-device-first.md) | Accepted |
| 3 | [Search recipes by meaning only](0003-search-by-meaning.md) | Accepted |
| 4 | [No vector database](0004-no-vector-database.md) | Accepted |
| 5 | [Routes and shade in the browser](0005-routing-in-the-browser.md) | Accepted |
| 6 | [Equipment, diet and allergens as rules in code](0006-food-rules-in-code.md) | Accepted |
| 7 | [Check answers with code, not with a model](0007-deterministic-guardrails.md) | Accepted |
| 8 | [A linear choice model for the ranking](0008-choice-model-for-ranking.md) | Accepted |
| 9 | [Plan groceries in the browser](0009-budget-planning-in-the-browser.md) | Accepted |
| 10 | [Satellite data that needs no account](0010-satellite-data-without-an-account.md) | Accepted |
| 11 | [An own service worker](0011-own-service-worker.md) | Accepted |
| 12 | [Read "no" and "without" in code](0012-read-exclusions-in-code.md) | Accepted |

## Adding one

Copy the headings of an existing page and take the next number. Write it when the decision is made, not later. A decision that no longer holds keeps its page: change its status to "Replaced by" with a link to the new one.
