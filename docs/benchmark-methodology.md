# How the benchmarks are made

[Benchmarks](benchmarks.md) lists the numbers. This page explains how the speed and size of the app were measured, why it was done that way, and what the numbers cannot tell you. How models and searches are scored is in [Evaluation](evaluation.md).

## Rules

1. **A script measures, never a person with a stopwatch.** It writes a JSON file to `bb_app/evals/results`, with the date and the conditions.
2. **Another script copies the numbers into the documents.** CI fails when a document and a file disagree.
3. **The median and the slowest run are both reported.** An average hides slow runs.
4. **Warm up first.** The first round is thrown away, because it includes work that happens once.
5. **Only our own code is measured.** The speed of a weather service says nothing about this app.
6. **The conditions stand next to the number.** "0.4 seconds" means nothing without the computer and the connection.

## Opening the app

```bash
./scripts/build_web.sh
node scripts/measure_page_load.mjs
```

The script opens Home in Chrome, five times for each device, each time with a new and empty browser profile. Then it opens Home again in the same profile, for the second visit.

| Choice | Reason |
|---|---|
| The time ends when Flutter has drawn Home, not at the first pixel | A loading bar is not the app |
| A small server in between slows the connection down | Chrome's own limits do not reach the service worker, which downloads most files |
| 1.6 Mbit/s with 150 ms delay, and a processor 4 times slower | The values that Lighthouse calls "slow 4G" on a mid-range phone |
| All other hosts are blocked | Photos and weather load later and vary from run to run |

The script counts the bytes that pass through that server, after compression.

## Routes and shade

```bash
cd bb_app && flutter test evals/routing_eval_test.dart
```

It takes every building and every place to eat, at 9 AM, noon and 4 PM on September 15, 2026, in the sunlight of a clear day. That is every walk the app can suggest, not a sample. The times are from the Dart virtual machine. In a browser the same code is compiled to JavaScript, and is likely to be slower.

## Grocery planner

The time is measured for each generated request, in the same Dart virtual machine. The plan holds up the page while it is worked out, so the slowest time matters more than the median.

## Assistant

The time runs from the question to the checked answer, including every tool and every call to the model. Waiting for the free plan's limits is left out, because it depends on what ran before.

## What the numbers cannot tell you

- **One computer.** Everything ran on one Apple M2 laptop. Compare numbers with each other, not with those of other projects.
- **An imitated phone is not a phone.** Real ones differ in graphics, memory and heat.
- **No distance to a server.** The files came from the same computer. The live site adds the way to the nearest Vercel location.
- **Few runs.** Five runs show a change of a third. They do not show one of 5%.
- **No visitors.** Nothing here says how the site behaves with many people at once.

## Before you publish a new number

1. Close other programs, and connect the power supply. A laptop on battery slows down.
2. Run the script twice. If the medians differ by more than a tenth, find out why.
3. Commit the JSON file together with the change that caused the difference.
