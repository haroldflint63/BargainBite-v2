# Campus map

`build.py` turns an OpenStreetMap extract into two files:

- `bb_app/assets/campus/campus.json`: paths, buildings and trees, for the map, walking routes and shade.
- `bb_app/lib/v2/data/campus_walks.g.dart`: buildings, and the walking time between every pair of stops.

```bash
python tools/campus/build.py extract.json
```

`extract.json` is an Overpass API response for the campus. `venues.json` holds the 22 dining locations on CSUN's own list.

Walking times follow mapped paths at 80 meters a minute. A building height comes from OpenStreetMap when it is tagged there. The rest are estimates, and the file marks them.

Map data © OpenStreetMap contributors, available under the [Open Database License](https://www.openstreetmap.org/copyright).
