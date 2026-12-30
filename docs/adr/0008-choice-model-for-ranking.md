# 8. A linear choice model for the ranking

**Status:** Accepted on December 29, 2026.

## Context

"Recommended for you" has to order what is left after the hard limits. The first version used a formula with weights that somebody had guessed. There are no users, so there is no data about what students choose.

## Decision

Use a conditional logit model: 13 weights, trained on simulated students, running in the browser. "More like this" and "Less like this" move six of the weights a little, on the device only.

The app says that the weights come from made-up choices.

## Alternatives considered

| Option | First guess is right, on simulated students |
|---|---|
| Nearest first, one line of code | 20.6% |
| Gradient boosting | 20.8% |
| LightGBM ranker | 20.8% |
| Choice model | **22.1%** |
| Logistic regression | 22.4% |

The intervals of all five overlap, so accuracy did not decide. Three other points did:

- Its parts are the exact reasons for a suggestion, so "Why recommended?" does not need a second method that guesses them.
- It is one small file, and works offline.
- It learns from what was offered and not chosen, which is the data that a real version would collect.

Collaborative filtering was not possible: it needs many users.

## Consequences

- The whole path from data to app exists and can be repeated, with synthetic data.
- Nobody may claim that the suggestions are good for real students. That has not been measured.
- A linear model cannot learn combinations by itself. "Warm food when it is cold" had to be written as its own feature.

## Validation

Tests split by student, intervals from resampling students, and a check that Python and Dart compute the same score: see [Machine learning](../machine-learning.md).
