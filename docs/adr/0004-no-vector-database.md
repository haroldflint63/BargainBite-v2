# 4. No vector database

**Status:** Accepted on December 29, 2026.

## Context

Search by meaning compares the vector of a request with the vectors of all recipes. Vector databases do this quickly for millions of entries. BargainByte has 100 recipes, and they change only with a release.

## Decision

Keep the vectors in a file next to the server function: 1,024 numbers for each recipe, one byte each, about 100 KB in all. Compare a request with every one of them. A hash in the file proves that it belongs to the current recipes.

Pinecone is still used, but only to turn text into vectors.

## Alternatives considered

| Option | Why not now |
|---|---|
| pgvector in our PostgreSQL | The best next step. Today it would make search depend on a database that the app otherwise does not need |
| A Pinecone index | A second place to update and a second request, for no gain in quality |
| Vectors in the browser | Would save the comparison on the server, but the request still has to become a vector there |

## Consequences

- The comparison is exact and takes well under a millisecond. An approximate index could only make the results worse.
- Recipes and vectors are released together, so they cannot disagree.
- Each new recipe needs a new build of the index.

**When to change this:** with some 10,000 recipes the file would be 10 MB, too large to load with a function. The same is true when recipes are added while the app runs, or when students add their own. Then pgvector can search and apply the access rules in one query.

## Validation

`api_test/search.test.mjs` fails when the index does not match the recipes or the model, and checks that each recipe finds itself first.
