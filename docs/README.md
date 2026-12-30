# Documentation

BargainByte helps students at California State University, Northridge eat well on a small budget. This page lists all of its documentation. For an overview of the project, read the [README](../README.md).

## Where to start

| You want to | Read |
|---|---|
| Use the app | [User guide](user-guide.md) |
| Run it on your computer | [Getting started](getting-started.md) |
| Change it | [Developer guide](developer-guide.md) |
| Judge the engineering | [Architecture](architecture.md), [Decisions](adr/README.md), then [Known limitations](known-limitations.md) |
| Check a number | [Benchmarks](benchmarks.md) and [Evaluation](evaluation.md) |

## Learn by doing

- [Getting started](getting-started.md): from nothing to a running app with a recipe that you changed.

## Get something done

- [User guide](user-guide.md): plan meals, find food, cook and track spending in the app.
- [Developer guide](developer-guide.md): add a recipe, a place, a tool, a page or a setting.
- [Deployment](deployment.md): put the app online, set the keys, and go back to an earlier version.
- [Troubleshooting](troubleshooting.md): what to check when something does not work.

## Look something up

- [API reference](api-reference.md), with an [OpenAPI file](openapi.yaml): every address, its limits and its errors.
- [Data dictionary](data-dictionary.md): every field of the campus, menu and recipe data.
- [Database](database-schema.md): tables, access rules and changes.
- [Benchmarks](benchmarks.md): all measured results.
- [Known limitations](known-limitations.md): what the app cannot do, and what is not proven.
- [Model card](model-card.md) and [dataset card](dataset-card.md): facts about the ranking model and its training data.
- [Content style guide](content-style-guide.md): words and rules for text in the app and in these pages.

## Understand how it works

### The whole system

- [Architecture](architecture.md): the parts, and what happens when one fails.
- [Architecture decisions](adr/README.md): twelve choices, with the alternatives.
- [Privacy](privacy.md): what is stored, where, and what leaves the device.
- [Observability](observability.md): what the server writes down, and what nobody can see.

### AI and machine learning

- [AI guardrails](ai-guardrails.md): how the assistant works, and how its answers are checked.
- [Recipe search and retrieval](rag-pipeline.md): search by meaning, and what was compared with it.
- [Recommendations](recommendation-engine.md): how one suggestion is made and explained.
- [Machine learning](machine-learning.md): how the ranking learned from simulated choices.
- [MLOps](mlops.md): from training to the app, and back.

### Food

- [Recipe classification](recipe-classification.md): how labels follow from ingredients and steps.
- [Equipment matching](equipment-matching.md): why a recipe fits a kitchen or does not.
- [Grocery planning on a budget](budget-optimization.md): how the lowest bill is searched for.
- [Cooking videos](video-integration.md): how videos were chosen, and what is not claimed about them.

### Campus, weather and satellites

- [Walking routes and shade](geospatial-routing.md): maps, paths and shadows.
- [Weather, alerts and air quality](weather-integration.md): sources, and what the app does with them.
- [Satellite data](satellite-intelligence.md): what each satellite can and cannot show.

### Quality

- [Testing](testing-strategy.md): what is tested, where, and what is not.
- [Evaluation](evaluation.md): how the AI features were measured.
- [How the benchmarks are made](benchmark-methodology.md): methods and their weak points.
- [Accessibility](accessibility.md): what was checked, and the known problems.

[Interview preparation](interview-preparation.md) explains the project's technical topics as questions and answers.
