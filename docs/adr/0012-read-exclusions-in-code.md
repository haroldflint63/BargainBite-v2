# 12. Read "no" and "without" in code

**Status:** Accepted on December 30, 2026.

## Context

[ADR 3](0003-search-by-meaning.md) orders recipes by the similarity of vectors. A vector says what a text is about, and "no peanuts" is about peanuts. The first five results for it were five peanut dishes.

A test with 20 requests of this kind, such as "soup without a stove" and "dairy-free breakfast", showed how common that is: 68 of the first 100 results broke the request. A search that offers peanuts to someone who typed "no peanuts" is worse than one that finds nothing.

## Decision

Split the request before the search. `SearchRequest` takes out the part that rules something out and turns it into the same rules that the filters use. Only the rest is compared by meaning. The page says what was left out, so that a misunderstanding is visible.

## Alternatives considered

| Option | Why not |
|---|---|
| Ask a language model to rewrite the request | Another call and a longer wait for every search, a daily limit, and nothing without a connection |
| Subtract the vector of what is ruled out | It moves the results away from a topic. It does not guarantee that none is left |
| Tell students to use the filters | They type "no oven" into a search box anyway. The assistant's searches had the same problem |
| Remove these words and say nothing | A student would not notice when it went wrong |

## Consequences

- Works at once and without a connection, for the search box and the assistant.
- The word lists need care. They know English, eight appliances, nine allergens and the foods in the recipes. A typo in the ruled out word is not noticed.
- Words that are not understood are compared by meaning, as before.
- "Only a kettle" is taken literally and leaves out recipes that also need a fridge.

## Validation

`search_request_test.dart` checks 80 requests: the 20 above, which were written before the code, and 60 that a language model wrote afterwards. The first version read 56 of those 60 correctly. The four misses were then fixed. [Recipe search](../rag-pipeline.md#requests-that-rule-something-out) has the numbers.
