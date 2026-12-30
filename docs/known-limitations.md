# Known limitations

The limits that matter most, in one place. Each line links to the page with the details. If you only read one, read the first section.

## Before you rely on it

- **It cannot promise that food is free of an allergen.** It compares listed ingredients. Brands differ, and kitchens share tools. [Equipment and food rules](equipment-matching.md)
- **Campus prices are examples, and opening hours are estimates.** CSUN publishes neither as data. Only "open now" comes from the university's app. [Data dictionary](data-dictionary.md#places-to-eat)
- **Shade and routes are estimates.** They do not show closures, slopes, doors or safety, and "Avoid steps" does not mean accessible. [Walking routes](geospatial-routing.md#limits)
- **It is not a warning system.** Weather alerts appear only while the app is open. [Weather](weather-integration.md#limits)
- **Nutrition and cost are calculated, not measured.** No recipe had a formal kitchen test. [Recipe classification](recipe-classification.md#limits)

## Not proven yet

- **No real students have used it.** The ranking learned from simulated choices, and the test questions were written by the developer. Good scores here do not show that the suggestions are good. [Model card](model-card.md), [Evaluation](evaluation.md)
- **No load test.** The free plans of the AI services are used up long before the site is. [Deployment](deployment.md#growing)
- **No accessibility review by people who use assistive technology.** [Accessibility](accessibility.md)
- **Two ways to host it were never used for real.** The AWS definition is only tested against an imitation, and the container is meant for local use. [Deployment](deployment.md)

## Technical limits

- **The first visit is slow on a slow connection**, about 18 seconds on an imitated phone, because Flutter downloads 3.4 MB before it can draw, and 4.2 MB on an iPhone. [Benchmarks](benchmarks.md#opening-the-app)
- **The assistant runs out after 100 to 150 questions a day**, for all students together. The free plan allows 100 requests for each of three models, and a question takes two or three. After that the app answers from its own data, and the line below the answer says "From the app, not AI." [Deployment](deployment.md#growing)
- **An answer can be wrong without a number in it.** The checks find wrong prices, times and promises, not every wrong statement. [AI guardrails](ai-guardrails.md#what-the-checks-miss)
- **Data stays in one browser.** Only classes have a copy on the server, and even they cannot move to a second device, because there is no login. [Privacy](privacy.md)
- **Search by meaning covers our 100 recipes only.** Recipes from TheMealDB are found by name. [Recipe search](rag-pipeline.md#limits)
- **The search box can misread "no" or "without"**, for example when the food after it has a typo. The line under the number of recipes says what was left out. [Recipe search](rag-pipeline.md#requests-that-rule-something-out)
- **Request limits are approximate**, because each copy of the server counts for itself. [Deployment](deployment.md#growing)
- **Nobody is told when something breaks in a browser.** There is no error reporting service. [Observability](observability.md#what-cannot-be-seen)
- **English only**, and not tested in Firefox or on a real phone. [Testing](testing-strategy.md#not-tested)

## Left out on purpose

| Not included | Reason |
|---|---|
| Accounts with a password | Nothing in the app needs to know who a student is |
| Ordering or paying | No campus place offers a way in for other apps |
| A list of trending recipes | It would need numbers about users. There are none |
| Captions or chapters of videos | They belong to the video makers, and guessed timestamps would mislead |
| Live prices from stores | No free source allows it for this use |
| Notifications | They need a server that knows the student's schedule |
