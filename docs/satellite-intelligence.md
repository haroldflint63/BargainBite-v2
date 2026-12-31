# Satellite data

BargainByte uses satellites for four things: how much sun reaches campus, pictures of the clouds, a map of plants, and the times when a camera can next see campus. All of it is public data. The project has no connection to any satellite, and it has no agreement with an operator.

## What comes from where

| On the page | Satellite | Delivered by | How old | Detail |
|---|---|---|---|---|
| Sunlight on campus | GOES (NOAA) | [Open-Meteo](https://open-meteo.com/en/docs/satellite-radiation-api) | About 1 to 2 hours | One value for about 2 km, every hour |
| Clouds from space | GOES-West (NOAA) | [NASA GIBS](https://nasa-gibs.github.io/gibs-api-docs/) | About 1 hour | Southern California, every 30 minutes |
| Plant life on campus | Sentinel-2 (ESA) | [Earth Search](https://element84.com/earth-search/) on AWS | One clear day: December 15, 2026 | 10 m squares |
| Where the satellites are | Sentinel-2, Landsat 8 and 9 | [CelesTrak](https://celestrak.org/NORAD/documentation/gp-data-formats.php) | Orbits from today or up to 14 days old | Predicted, not observed |

```mermaid
flowchart LR
    subgraph sources["External services"]
        GOES["Open-Meteo<br>sunlight"]
        GIBS["NASA GIBS<br>cloud pictures"]
        S2["Earth Search<br>Sentinel-2 scene"]
        CT["CelesTrak<br>orbits"]
    end
    subgraph build["Run by a developer"]
        NDVI["tools/satellite/ndvi.py"]
        FIX["tools/satellite/orbit_fixture.py"]
    end
    subgraph app["In the browser"]
        FILES[("Files in the app<br>plant map, saved orbits")]
        STORE[("Saved copies<br>12 h, orbits 7 days")]
        SHADE["Shadiest route"]
        PAGE["Campus Intelligence"]
        LAB["Satellite lab"]
    end
    S2 --> NDVI --> FILES
    CT --> FIX --> FILES
    GOES --> STORE
    CT --> STORE
    STORE --> SHADE
    STORE --> PAGE
    STORE --> LAB
    GIBS --> PAGE
    FILES --> PAGE
    FILES -. "if CelesTrak is down" .-> LAB
```

## Sunlight

The satellite measures light that clouds and the ground reflect. Open-Meteo turns that into the sunlight that reaches the ground, in watts per square meter, as an average for each hour. The app draws today's hours next to the forecast and yesterday.

Hours that the satellite has not seen yet arrive empty. The app leaves them empty and never fills them with a guess.

The split between direct and scattered light is calculated, not measured. It matters, because shade blocks the direct part and only some of the scattered part. [Walking routes](geospatial-routing.md) use both.

## Cloud pictures

`lib/v2/services/satellite_images.dart` asks NASA for the newest picture of the last three hours. A picture that is not published yet comes back plain black, so the app skips files under 12 KB. "Play 4 hours" loads eight more pictures, and only when the student presses it.

## Plant map

Healthy leaves absorb red light and reflect near-infrared light. The normalized difference vegetation index (NDVI) compares the two:

```text
NDVI = (near-infrared - red) / (near-infrared + red)
```

It goes from -1 to 1. Water is below zero, pavement near zero, and dense plants above 0.4 or so.

Sentinel-2 passes every few days and is often clouded over, so a live map would mostly show old data. Instead, a script makes one map from one clear scene, and the app ships the result:

```bash
python tools/satellite/ndvi.py                        # the clearest scene of the last 60 days
python tools/satellite/ndvi.py S2A_11SLT_20261215_0_L2A   # the scene in the app
```

The script does five things:

1. It finds scenes with less than 30% cloud and reads only the part over campus.
2. It converts the stored numbers to reflectance. New scenes add 1,000 to each value, and some copies have already removed it. The script checks which kind it has, because a wrong offset shifts every NDVI value.
3. It leaves out pixels that ESA marks as cloud, shadow, snow or bad, and refuses a scene with less than 90% clear pixels over campus.
4. It stops with an error if any NDVI value is outside -1 to 1.
5. It writes `ndvi.png` and `ndvi.json` with the scene's name, date, area and averages.

In the current map all 24,381 pixels are clear, the mean NDVI is 0.33, and 38% of the area is at 0.4 or more. NDVI shows where it is green, not where there is shade: a lawn is very green and gives none.

## When a camera can see campus

The Satellite lab, linked from "Under the hood", predicts daylight passes of three Sentinel-2 and two Landsat satellites for the next ten days.

- `lib/v2/satellite/orbit.dart` is the near-Earth part of SGP4, the standard model for published orbits, written in Dart. A test compares it with the reference code at 25 positions, up to ten days ahead. All agree to within one meter.
- That is agreement with the model, not with the real satellite. Real positions drift from the prediction by kilometers after some days, so the app makes no prediction from orbits older than 14 days.
- `imagingPasses` steps through time in two-minute steps, finds each closest approach, and keeps those within half a picture's width of campus while the sun is up.

The same page counts Amazon Leo satellites above campus and measures the visitor's own connection. It shows the two next to each other to make one point: **a satellite overhead does not mean that there is service.** The page lists availability on campus as unknown, because no public source states it.

## What was tried and left out

- **Sunlight in the food ranking.** Adding it changed the share of right guesses from 22.1% to 22.2% on simulated students. That is no real difference, so the ranking does not use it. See [Machine learning](machine-learning.md).
- **Ground temperature from satellites.** Public products have pixels of 1 km, or pass only every few days. Neither says much about a walk across campus today.
- **A 3D globe.** It would add a large library and answer no question that the flat map does not.

## Tests

```bash
python -m unittest discover -s tools/satellite    # NDVI, band offsets, the shipped map
cd bb_app && flutter test test/orbit_test.dart test/conditions_test.dart test/campus_screen_test.dart
```

## Credits

Contains modified Copernicus Sentinel data 2026. GOES images from NOAA through NASA GIBS. World map: NASA Blue Marble. Sunlight and forecasts by Open-Meteo, CC BY 4.0.
