# Weather, alerts and air quality

Weather changes what a student wants to eat and how far they want to walk for it. This page lists where BargainByte gets its conditions, how old they can be, and what they change in the app. [Satellite data](satellite-intelligence.md) has a page of its own.

## Sources

None of these needs an account or a key, so the browser asks them directly. All describe one point in the middle of campus (34.24, -118.53). The student's own location is never sent.

| What | Source | Read again when older than | Saved copy used for up to |
|---|---|---|---|
| Forecast for today, by hour | [Open-Meteo](https://open-meteo.com/en/docs) | 10 minutes | Not saved |
| Weather alerts | [National Weather Service](https://www.weather.gov/documentation/services-web-api) | 2 minutes | 1 hour |
| Air quality | [Open-Meteo](https://open-meteo.com/en/docs/air-quality-api), from the European CAMS model | 10 minutes | 12 hours |
| Sunlight seen by satellite | [Open-Meteo](https://open-meteo.com/en/docs/satellite-radiation-api), from NOAA satellites | 10 minutes | 12 hours |
| Which dining places are open | CSUN's app, through our server | 10 minutes | 30 minutes |

CSUN's page cannot be read from another website, so `GET /api/campus/dining` reads it on the server and keeps the answer for ten minutes for everybody.

## When the app reads them

- When the app opens.
- Every ten minutes while its tab is visible.
- When a hidden tab becomes visible again and the last reading is more than ten minutes old.
- With the Refresh button on Campus Intelligence.

A forecast from yesterday is never shown as today's. `bb_app/test/left_open_test.dart` covers a page that stays open overnight and one in a hidden tab.

## What a number is called

Every value on Campus Intelligence carries one label, so nothing looks more certain than it is.

| Label | Meaning |
|---|---|
| Recent observation | Somebody or something measured it |
| Forecast | A computer model expects it. Air quality is in this group |
| Cached | The source did not answer, so this is the saved copy |
| Historical | One day in the past, such as the plant-life map |
| Estimated | Our own calculation |
| Unavailable | There is no value |

## From numbers to advice

`OutdoorAdvice` in `lib/v2/planner/outdoor_advice.dart` turns one hour into "Good for walking", "Take care outside" or "Best to stay inside", with the reasons:

| Condition | Take care | Stay inside |
|---|---|---|
| Feels like | 90°F or more, or 40°F or less | 103°F or more |
| UV index | 6 or more | 11 or more |
| Air quality index | More than 100 | More than 150 |
| Chance of rain | 50% or more | |
| Weather alert | Any | Severe or extreme, unless it is only a watch |

The limits for heat, UV and air are those of the National Weather Service and the EPA. The ones for cold and rain are our own.

An alert counts only from its start to its end. The Weather Service often sends one a day ahead, so **Home** names an alert that begins within 24 hours, and each alert card shows both times. If a time is missing, the alert counts.

Alerts are shown in the Weather Service's own words with a link to the official page. BargainByte does not shorten or rewrite them.

## What the weather changes

| Where | Effect |
|---|---|
| Home, "For the weather", and Recipes, "Good for today" | Rain at 50% or more, or below 60°F: warm meals. Above 80°F: food that needs no heat |
| Suggestions | Warm meals move up when it is cold, cold ones when it is hot, and long walks down in rain, heat or cold. See [Recommendations](recommendation-engine.md) |
| Map | The advice for the chosen hour, and sunlight for the shadiest route. See [Walking routes](geospatial-routing.md) |
| Assistant | The tool `get_conditions` returns the same values and the same advice |

If the forecast is missing, the suggestions ignore the weather and the app says so.

## When a source fails

`lib/v2/services/open_data.dart` handles every source in the table except the forecast:

1. A request may take 8 seconds. A busy or broken server gets one more try after a second.
2. After a failure the source is left alone for a minute.
3. A saved copy that is not too old is shown as "Cached". Otherwise the value is missing, and its place on the page says so.
4. An answer in an unexpected format counts as a failure.

Each source is on its own: when one fails, the others still appear. The forecast has the same time limit, but no second try and no saved copy.

## Limits

- **This is not a warning system.** The app sends no notifications. A student sees an alert only when the app is open.
- The forecast is for the air above a grid cell, not for a thermometer on campus. Pavement in the sun is much hotter.
- The air quality model has cells about 45 km wide here. Smoke or dust near campus can be missing from it.
- CSUN's page has no agreed format. If it changes, the app falls back to estimated hours and labels them as such.
- Open-Meteo is free for non-commercial use with a daily request limit. A commercial version of this app would need a paid plan.
