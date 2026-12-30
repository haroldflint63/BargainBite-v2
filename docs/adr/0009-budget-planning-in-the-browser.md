# 9. Plan groceries in the browser

**Status:** Accepted on December 29, 2026.

## Context

A plan for several days should cost as little as possible at the store. Stores sell whole packages, so dishes that share ingredients are cheaper together. This is an integer program. Exact solvers are large programs that run on a server and can take many seconds.

## Decision

Search with simulated annealing on the device: 12 starts with 15,000 steps each, and a fixed seed. Use an exact solver only during development, to measure how close the result comes.

## Alternatives considered

| Option | Why not |
|---|---|
| OR-Tools on the server | Proves the best plan, but needs a Python server that costs money and can fail |
| A solver compiled for the browser | A few megabytes more to download, for a page that not everyone opens |
| Take the cheapest recipes | Ignores packages. The bill is much higher |
| Ask the language model | It cannot add up a bill reliably, and nobody could check that the plan is the cheapest |

## Consequences

- A plan takes about 50 ms, works offline and costs nothing.
- It is not proven to be the cheapest. The page says "lowest bill found".
- If no plan fits the budget, the app cannot prove it. It offers the cheapest plan that it found instead.
- The page stands still while it plans. With more recipes the search would have to move to a worker.

## Validation

19 generated requests were solved exactly, and the planner found the same bill for all of them. Every test run repeats 12 other cases, which must stay within 3%: see [Grocery planning](../budget-optimization.md#how-good-the-plans-are).
