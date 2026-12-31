# 5. Routes and shade in the browser

**Status:** Accepted on December 29, 2026.

## Context

A walk between two buildings should take footpaths, avoid steps if asked, and prefer shade when the sun is strong. Shade changes every few minutes and depends on the sun, the buildings and the trees.

## Decision

Ship the campus as one file, made from OpenStreetMap, and do everything on the device: an A* search over 5,886 path segments, and a shade grid for the chosen time. No position leaves the device.

## Alternatives considered

| Option | Why not |
|---|---|
| A routing service such as OSRM, Valhalla or Google | None knows about shade. Each would learn where a student is |
| PostGIS with pgRouting | Right for many cities. For one campus it adds a request, a server and its failures |
| Straight lines | Simple, but too short wherever a building is in the way, and class starts on time |

## Consequences

- A route takes less than a millisecond, and works without a connection.
- The student's location is never sent.
- The app downloads 341 KB, once.
- The map is a copy. A closed path is unknown until somebody runs the script again.

**When to change this:** with several campuses, or with closures that change during the day. Then PostGIS would hold the network, and the shade could still be worked out on the device.

## Validation

The shortest routes are compared with a table made by a separate program in Python. `routing_eval_test.dart` runs all 2,046 walks: see [Walking routes](../geospatial-routing.md#results-on-the-whole-campus).
