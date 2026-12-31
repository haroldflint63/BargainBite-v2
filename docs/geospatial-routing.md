# Walking routes and shade

The campus map finds four ways to walk from a building to a dining place: the fastest, the shortest, the one with the most shade, and one that avoids steps. Everything on this page runs in the browser, with no routing service and no database. The start is the building the student picked, and the student's own position is used only after pressing "Start routes from my location". It is not saved.

```mermaid
flowchart LR
    OSM["OpenStreetMap<br>extract"] --> BUILD["tools/campus/build.py"]
    BUILD --> MAP[("campus.json<br>paths, buildings, trees")]
    BUILD --> TABLE[("campus_walks.g.dart<br>minutes between 53 stops")]
    CLOCK["Date and time"] --> SUN["SunPosition"]
    SUN --> SHADE["ShadeGrid<br>3 m squares"]
    MAP --> SHADE
    SAT["Satellite sunlight,<br>or else the forecast"] --> COST
    SHADE --> COST["Cost of each segment"]
    MAP --> COST
    COST --> ASTAR["A* search"]
    ASTAR --> ROUTE["Route: minutes, shade,<br>stairs, checked share"]
    TABLE --> PLAN["Meal plan and suggestions"]
```

## The map

`tools/campus/build.py` turns an OpenStreetMap extract into a network of 5,050 points and 5,886 path segments, with 1,114 building outlines and 1,154 trees. [Its README](../tools/campus/README.md) has the commands. The script:

- leaves out paths marked as private or closed to people on foot
- keeps only the largest connected network, so that a stray path cannot make a route impossible
- records whether each building height was mapped (1,026 of them) or worked out from the number of floors (88)
- calculates the walking time between all 31 buildings and 22 dining places once, for the meal plan

Coordinates are stored as whole millionths of a degree from the south-west corner of campus and turned into meters on load. Over two kilometers the Earth is flat enough for that: a test compares the result with the distance on a sphere, and it is off by less than 0.5%.

## Four choices

`RouteFinder` in `lib/v2/campus/route_finder.dart` runs A* with a different cost for each choice:

| Choice | Cost of a segment |
|---|---|
| Fastest | Its length. Stairs count double, because people climb at half speed |
| Shortest | Its length |
| Most shade | Its length, times the sunlight that lands on the walker there. Stairs count double |
| Avoid steps | Like Fastest, without stairs and without paths marked as not wheelchair accessible |

Walking speed is 80 meters a minute. The straight-line distance to the goal guides the search. For the shade choice it is multiplied by the lowest cost a meter can have, so the estimate is never too high and the result is always the best one.

## Shade

`ShadeGrid` in `lib/v2/campus/shade.dart` works out the shadows for one moment:

1. `SunPosition` calculates where the sun is with NOAA's formulas.
2. Each building outline is moved away from the sun by its height divided by the tangent of the sun's height. The outline, the moved outline and everything between them is dark.
3. Trees are treated the same way. OpenStreetMap has no size for most of them, so each gets a crown 6 m wide and 8 m high.
4. The result is a grid of 3 m squares. Times within ten minutes share one.

The cost of walking in light then depends on three numbers: the direct sunlight *D*, the scattered sunlight *S*, and the share of the segment in shade *s*.

```text
sunlight on the walker = D × (1 - s) + S × (1 - 0.4 × s)     watts per square meter
```

Shade blocks all of the direct part and, by our assumption, 40% of the scattered part. *D* and *S* come from the [satellite reading](satellite-intelligence.md) when it is within 90 minutes of the walk. Otherwise they come from the forecast, and without either the app assumes a clear day. On an overcast day *D* is small, so a detour for shade stops being worth it. The page says which source it used.

## Results on the whole campus

Every building to every dining place at 9 AM, noon and 4 PM on a clear September day:

<!-- results: routing -->

| Measure | Result |
| --- | --- |
| Walks compared | 2,046 |
| The shadiest route differs from the fastest | 79% |
| Extra time when it differs, median | 0.7 minutes |
| Extra time when it differs, most | 9.3 minutes |
| Estimated sunlight avoided when it differs, median | 13% |
| Time to find one route, median | 0.15 ms |
| Time to work out all shadows, slowest | 37 ms |

<!-- end results -->

These compare our own estimates with each other. Nobody measured the shade on the ground. Repeat them with `flutter test evals/routing_eval_test.dart` in `bb_app`. They were measured on a laptop outside the browser.

## Limits

- **Shade is an estimate.** It leaves out clouds, hills, awnings and the shape of roofs. Trees are all the same size and never lose their leaves.
- **"Avoid steps" is not "accessible".** OpenStreetMap marks 292 of the 5,886 segments as wheelchair accessible and says nothing about most others. The page shows the checked share of each route and asks the student to check before relying on it.
- The map knows nothing about closures, construction, lighting or safety.
- The network is a copy from December 30, 2026. Changes on campus need a new build.
- Doors are not mapped. A route ends at the path point closest to the middle of the building.

## Why not PostGIS or a routing service

The whole network is 341 KB and a search takes less than a millisecond, so a database would only add a request and a server that can fail. A routing service would not know about shade. [ADR 5](adr/0005-routing-in-the-browser.md) says when that would change.

## Tests

`bb_app/test/campus_map_test.dart` checks the sun against astronomy, that shadows fall away from it and grow when it is low, that the shortest routes match the table made in Python, and that each choice is the best at what it promises for all dining places from two buildings. `tools/campus/test_campus.py` checks the geometry and the files the app ships.
