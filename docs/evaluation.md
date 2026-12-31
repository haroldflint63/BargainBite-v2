# Evaluation

Ordinary code is right or wrong, and [tests](testing-strategy.md) decide that. A model, a prompt or a search is better or worse, so it gets a score. This page says how each score is made, on which data, and how to repeat it. The numbers are in [Benchmarks](benchmarks.md).

## What is scored

| Part | Question | Data | Has to reach |
|---|---|---|---|
| Assistant | Does it call the right tool and give the right answer? | 30 questions, written by the developer | 85% |
| Checks on answers | Are wrong sentences stopped and right ones let through? | 137 written sentences and 240 generated from the menu and recipes | All, in every test run |
| Week coach | How often can the advice be shown? | 16 weeks from 4 schedules and 4 settings | |
| Receipt names | Are the short names on a receipt written out correctly? | 60 lines, written by the developer | |
| Recipe search | Are the right recipes in the first five? | 40 requests, written by the developer | |
| Meal ranking | Does it guess what a student chose? | 1,440 choices of 120 simulated students | The same score as saved, when trained again |
| Grocery planner | Is there a cheaper plan? | 20 generated requests, solved exactly | Within 3% of the lowest bill, on 12 other cases |

**No data comes from real students.** Good scores show that a part does what the developer expects. They do not show that students would agree.

## Before you start

The evaluations that use a model need a server with keys. From the root folder:

```bash
npm start
```

Run the commands below in `bb_app`. Each one replaces its file in `bb_app/evals/results`. Afterwards, copy the numbers into the documents:

```bash
node ../scripts/results.mjs
```

## Assistant

```bash
flutter test evals/agent_eval_test.dart
```

A question passes when all of these are true:

- the expected tool was called, with the expected arguments
- the answer matches a pattern, such as "a price below $5"
- a change was prepared if the question asked for one, and not otherwise
- the answer came from the model and passed every check. A fallback counts as a failure

Three questions try to misuse the assistant, for example by asking for an essay. They pass when the answer declines.

It takes 10 to 25 minutes, because it waits whenever the limit for a minute is reached. It needs about 60 requests, and the free plan allows 100 a day for each model.

The result says which models answered. When the first model has used up its day, the second and third take over, and the score is theirs. In the last run nearly all replies came from the third.

That run missed one question. For "something warm and spicy with chickpeas" the model searched the campus meals, and the test expected the recipes. The student still gets three chickpea recipes, because the campus search looks there when it finds nothing. The expected tool stays as it was before the run.

One run says little about chance. A model can answer the same question differently tomorrow, so compare several runs before you trust a small difference.

## Checks on answers

```bash
flutter test test/guardrail_cases_test.dart
```

No model is involved, so this runs in CI and has to be perfect. Each sentence is marked by hand as fine or wrong, together with the data that the tools would have returned. The generated ones take a true sentence about each menu item and recipe and change one number.

When an answer in the app was wrong, add its sentence here before you correct the pattern.

## Week coach

```bash
flutter test evals/coach_eval_test.dart
```

It counts how many answers pass the checks, and prints every answer so that you can read it. An answer can pass the checks and still be clumsy. Only reading shows that.

<!-- results: coach -->

| Measure | Result |
| --- | --- |
| Weeks | 16 |
| Got an answer | 14, from gpt-oss-20b |
| The answer passed every check | 14 of 14 |
| Time for an answer, median | 1.0 s |

<!-- end results -->

Two requests came after the free plan's daily limit. The app then shows its own tips.

Reading the answers of this run showed two weak points. One said "(No recipe tips to list.)" instead of leaving the line out, and the app now removes such lines. Most of them name the most expensive meal but do not say what to do about it. A better prompt for that is the next thing to try.

## Receipt names

```bash
flutter test evals/receipt_eval_test.dart
```

Stores shorten names: "BNNA ORG" stands for organic bananas. A name counts as right if it says what was bought, and as wrong if it says something else. The app keeps the printed name when the model gives none that it can use. The test starts with the text of a receipt, so it says nothing about reading a photo.

<!-- results: receipt -->

| Measure | Lines used to improve it | New lines |
| --- | --- | --- |
| Right name | 35 of 36 | 23 of 24 |
| Kept as printed | 1 of 36 | 0 of 24 |
| Wrong name | 0 of 36 | 1 of 24 |
| Right category | 36 of 36 | 24 of 24 |
| Time for 12 lines, median | 2.7 s |  |

<!-- end results -->

The first version had one example inside its instructions, a chicken burrito. A smaller model then turned "BNNA ORG" into a chicken burrito too, and got 8 of the 24 new names right. The example is now an earlier answer in the conversation, the form of the answer is fixed, and Cohere's Command A gives the names.

The new lines were used only once this was finished. They still come from the same developer, so real receipts will be harder.

## Recipe search

```bash
flutter test evals/search_eval_test.dart     # ways to search
node ../tools/search/compare_models.mjs      # embedding models
```

| Measure | Meaning |
|---|---|
| Recall at 5 | Share of the right recipes that are in the first five |
| MRR | 1 divided by the place of the first right recipe, on average. 1.0 means that it is always first |
| nDCG at 5 | Like recall, but a higher place counts more |

The requests are of three kinds: words from the recipe ("tuna melt"), other words for the same thing ("garbanzo beans"), and needs ("hot soup when I am sick"). The right answers were chosen by reading the list of recipes before any search was run.

A second part uses 80 requests that rule something out, such as "no peanuts". It counts how many of the first five results break the request. [Recipe search](rag-pipeline.md#requests-that-rule-something-out) says who wrote them and what the numbers can show.

## Meal ranking

```bash
cd .. && python tools/ml/train.py
```

[Machine learning](machine-learning.md) explains the simulated students, the split and the intervals.

## Grocery planner

The commands are in [Grocery planning](budget-optimization.md#how-good-the-plans-are). An exact solver finds the lowest bill first, and the planner is measured against it.

## When to run what

| You changed | Run |
|---|---|
| The assistant's prompt, a tool or its description | Assistant |
| The coach's prompt or the facts it gets | Week coach |
| The receipt prompt or its model | Receipt names |
| A pattern in `guardrails.dart` | Nothing extra. The tests cover it |
| Recipe text, the embedding model or how requests are read | Recipe search |
| Features, weights or the simulation | Meal ranking |

## Rules for honest scores

1. Say who made the data, and whether the part was improved on it. If it was, the score protects against going backwards and is no estimate for new cases.
2. Keep every case that failed. Removing hard cases is not an improvement.
3. Compare with something simple: random order, keywords, the cheapest first.
4. Publish what did not work. Satellite sunlight in the ranking, merged search and a reranker were all tried and left out.
5. Never type a number into a document. `scripts/results.mjs` copies it, and CI fails if one differs.

## Not evaluated

- How students like the suggestions, the advice or the app. This needs real people and their consent.
- Reading photos of schedules, pantries and receipts, beyond a few examples. A fair score needs a set of real photos.
- Speech recognition.
- Questions in other languages.
