# 10. Satellite data that needs no account

**Status:** Accepted on December 29, 2026.

## Context

The project wanted satellite data that changes something for a student, and is honest about what a satellite can see. A key in a web page is public, and a paid account is out of reach.

## Decision

Use four public sources, each for what its resolution allows:

| Source | Used for |
|---|---|
| Open-Meteo, from NOAA's GOES | Sunlight in the last hours, which decides whether a detour for shade is worth it |
| NASA GIBS, from GOES-West | Pictures of the clouds |
| Sentinel-2, from Earth Search on AWS | A plant map, made once from a clear day |
| CelesTrak | Orbits, for the engineering page |

The browser asks the first two and CelesTrak directly. The plant map is made by a script and shipped with the app.

## Alternatives considered

| Option | Why not |
|---|---|
| Copernicus Data Space, Google Earth Engine | Need an account and a key, so also a server in between. The same Sentinel-2 data is on AWS without one |
| Commercial pictures with less than 1 m per pixel | Cost money, and no feature needs them |
| Ground temperature from Landsat or MODIS | Landsat shows 100 m per pixel about once a week, MODIS 1 km per pixel each day. Neither says much about one path |
| A new plant map every day | Clouds hide campus on many days, and plants change slowly |

## Consequences

- No key, no cost, and nothing to protect.
- Each source can change or stop without notice. Every one has a fallback, and the page names what is missing.
- Open-Meteo allows free use only for non-commercial projects.
- The sources see the visitor's network address. [Privacy](../privacy.md#what-other-websites-can-see) lists them.
- The page must say what each number stands for. A value for 2 km is not a value for a path.

## Validation

`conditions_test.dart` checks missing hours, old copies and broken sources. The effect of satellite sunlight on the food ranking was measured, found to be too small, and left out: see [Machine learning](../machine-learning.md#what-did-not-work-satellite-sunlight).
