# 3. Search recipes by meaning only

**Status:** Accepted on December 29, 2026.

## Context

Students search for needs, not for recipe names: "something warm without a stove". The first search needed every word to appear in the recipe and found 35% of the right recipes in a test. The usual advice is a hybrid search, which merges keywords and vectors, followed by a reranker.

## Decision

Order recipes by the similarity of their vectors alone. Keywords (BM25) take over only when the server cannot be reached.

## Alternatives considered

All were built and measured on the same 40 requests:

| Option | Right recipes in the first five |
|---|---|
| Every word must match | 35% |
| Keywords with BM25 | 52% |
| Vectors | **86%** |
| Vectors and keywords, merged by rank | 82% |
| Merged, then sorted by a reranker | 80% |

## Consequences

- Fewer parts than a hybrid search, and one request to one provider.
- Exact names still work, because a recipe is closest to its own name.
- The 40 requests were written by the developer, and the method was chosen on them. Real requests will do somewhat worse, and a new comparison is needed when there are any.
- Rules on diet and equipment run after the search, in code. Closeness never overrides them.
- Vectors ignore words such as "no". [ADR 12](0012-read-exclusions-in-code.md) deals with that.

## Validation

`bb_app/evals/search_eval_test.dart` repeats the comparison. The current numbers are in [Recipe search](../rag-pipeline.md#what-was-tried).
