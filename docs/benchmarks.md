# Benchmarks

Measured results, copied from `bb_app/evals/results` by a script. None of them comes from real students or from live traffic. [How the benchmarks are made](benchmark-methodology.md) and [Evaluation](evaluation.md) explain the methods and their weak points.

## Overview

<!-- results: summary -->

| What | Result | Measured on |
| --- | --- | --- |
| Recipe search by meaning | 86% of the right recipes are in the first five, against 52% with keywords | 40 requests written by the developer |
| Assistant | 29 of 30 questions passed, median 1.6 s | Questions written by the developer, one run each. qwen3.8-27b gave 61 of the 63 replies |
| Checks on AI answers | 377 of 377 cases handled correctly | 137 written and 240 generated sentences. The checks were tuned on them |
| Grocery planner | Lowest possible bill in 19 of 19 plans, median 53 ms | 20 generated requests, compared with an exact solver |
| Meal ranking | First guess right 22.1% of the time. Nearest first gets 20.6%, random order 8.1% | 1,440 choices of simulated students |
| Home page, desktop | 0.4 s on the first visit, then 0.4 s | Laptop, files from the same computer |
| Home page, slow phone | 18.5 s on the first visit, then 2.2 s | Imitated: slower processor and 1.6 Mbit/s |

<!-- end results -->

## Opening the app

<!-- results: page_load -->

| Device | First visit | Downloaded | Later visits | Downloaded again |
| --- | --- | --- | --- | --- |
| Desktop, no limits | 0.4 s | 3.4 MB | 0.4 s | Nothing |
| Phone: processor 4 times slower, 1.6 Mbit/s, 150 ms delay | 18.5 s | 3.2 MB | 2.2 s | Nothing |

<!-- end results -->

Measured on an Apple M2 laptop with files from the same computer, five runs each. The slow phone is imitated.

The first visit on a slow connection is the weakest number of the project. Flutter draws the page itself and has to download its drawing engine and the whole app first, about 3.4 MB. A bar shows the progress. The photos of the suggested recipes follow once the page is there, about 0.3 MB. From the second visit on, nothing is downloaded again until there is a new release. [ADR 1](adr/0001-flutter-for-the-web.md) weighs this cost.

Safari needs a larger drawing engine: a first visit in its engine, WebKit, downloads 4.2 MB. Browser tests keep the first download below 3.6 MB in Chrome and below 4.4 MB in WebKit.

## Details by subject

| Subject | Table |
|---|---|
| Ways to search recipes, and embedding models | [Recipe search](rag-pipeline.md#what-was-tried) |
| Ways to rank meals, with intervals | [Machine learning](machine-learning.md#what-was-compared) |
| Advice for the week | [Evaluation](evaluation.md#week-coach) |
| Short names on receipts | [Evaluation](evaluation.md#receipt-names) |
| Sentences that the checks stopped or let through | [AI guardrails](ai-guardrails.md#what-was-measured) |
| Lowest bill, and time to plan | [Grocery planning](budget-optimization.md#how-good-the-plans-are) |
| Routes on the whole campus | [Walking routes](geospatial-routing.md#results-on-the-whole-campus) |
| Satellite orbits against a reference program | [Satellite data](satellite-intelligence.md#when-a-camera-can-see-campus) |
