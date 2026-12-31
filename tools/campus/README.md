# Campus map

`build.py` turns an OpenStreetMap extract into two files:

- `bb_app/assets/campus/campus.json`: paths, buildings and trees, for the map, walking routes and shade.
- `bb_app/lib/v2/data/campus_walks.g.dart`: buildings, and the walking time between every pair of stops.

Run this in the root folder of the repository to get new map data and rebuild both:

```bash
curl -A "campus-map-build/1.0" --data-urlencode "data@tools/campus/extract.overpassql" \
  https://overpass-api.de/api/interpreter -o extract.json
python tools/campus/build.py extract.json
dart format bb_app/lib/v2/data/campus_walks.g.dart
python -m unittest discover -s tools/campus
```

`extract.overpassql` is the query for the Overpass API. `venues.json` holds the 22 dining locations on CSUN's own list.

Walking times follow mapped paths at 80 meters a minute. A building height comes from OpenStreetMap when it is tagged there. The rest are estimates, and the file marks them. [Walking routes and shade](../../docs/geospatial-routing.md) explains how the app uses the map.

Map data © OpenStreetMap contributors, available under the [Open Database License](https://www.openstreetmap.org/copyright).
