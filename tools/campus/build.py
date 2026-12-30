"""Build the bundled campus map: buildings, walking paths and trees.

    python tools/campus/build.py path/to/overpass.json

The input is an Overpass API extract (see tools/campus/README.md). Data is
(c) OpenStreetMap contributors, under the Open Database License.
"""

import heapq
import json
import math
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
APP = HERE.parent.parent / "bb_app"
ORIGIN = (34.2335, -118.5345)  # south-west corner
METERS_LAT = 110_922.0  # length of one degree here
METERS_LNG = 111_320.0 * math.cos(math.radians(34.24))
WALK_METERS_PER_MINUTE = 80  # 1.33 m/s, a common planning speed
METERS_PER_LEVEL = 3.5

# Dart name: (label, OpenStreetMap name, or coordinates when OSM has no name for it)
BUILDINGS = {
    "usu": ("University Student Union", "University Student Union"),
    "sierraCenter": ("Sierra Center", "Sierra Center"),
    "oviatt": ("University Library", "University Library"),
    "jacarandaHall": ("Jacaranda Hall", "Jacaranda Hall"),
    "manzanitaHall": ("Manzanita Hall", "Manzanita Hall"),
    "sequoiaHall": ("Sequoia Hall", "Sequoia Hall"),
    "redwoodHall": ("Redwood Hall", "Redwood Hall"),
    "bookstoreComplex": ("Campus Store Complex", "Campus Store Complex"),
    "housingNorth": ("Student Housing (north)", (34.24960, -118.52388)),
    "housingSouth": ("Student Housing (south)", "Bayberry Hall"),
    "studentRecCenter": ("Student Recreation Center", "Student Recreation Center"),
    "citrusHall": ("Citrus Hall", "Citrus Hall"),
    "liveOakHall": ("Live Oak Hall", "Live Oak Hall"),
    "eucalyptusHall": ("Eucalyptus Hall", "Eucalyptus Hall"),
    "magnoliaHall": ("Magnolia Hall", "Magnolia Hall"),
    "chaparralHall": ("Chaparral Hall", "Chaparral Hall"),
    "sierraHall": ("Sierra Hall", "Sierra Hall"),
    "sierraTower": ("Sierra Tower", "Sierra Tower"),
    "richfieldHall": ("Jerome Richfield Hall", "Jerome Richfield Hall"),
    "santaSusanaHall": ("Santa Susana Hall", "Santa Susana Hall"),
    "nordhoffHall": ("Nordhoff Hall", "Nordhoff Hall"),
    "cypressHall": ("Cypress Hall", "Cypress Hall"),
    "goodmanHall": ("Goodman Hall", "Goodman Hall"),
    "booksteinHall": ("Bookstein Hall", "Bookstein Hall"),
    "educationBuilding": ("Education Building", "Education Building"),
    "bayramianHall": ("Bayramian Hall", "Bayramian Hall"),
    "valeraHall": ("Valera Hall", "Valera Hall"),
    "sagebrushHall": ("Sagebrush Hall", "Sagebrush Hall"),
    "monterey": ("Monterey Hall", "Monterey Hall"),
    "artDesign": ("Art and Design Center", "Art and Design Center"),
    "solCenter": ("Sol Center", "Sol Center"),
}
WALKABLE = {"footway", "path", "pedestrian", "steps", "cycleway", "corridor", "service",
            "residential", "living_street", "unclassified", "tertiary", "secondary", "primary"}
KIND = {"steps": 1, "service": 2, "residential": 2, "unclassified": 2, "tertiary": 2,
        "secondary": 2, "primary": 2, "living_street": 2}


def meters(a, b):
    return math.hypot((a[0] - b[0]) * METERS_LAT, (a[1] - b[1]) * METERS_LNG)


def outline(element):
    """The outer ring. A building relation can split its outline across ways."""
    def points(geometry):
        return [(p["lat"], p["lon"]) for p in geometry]

    if element["type"] == "way":
        return points(element["geometry"])
    parts = [points(m["geometry"]) for m in element["members"]
             if m.get("role") == "outer" and "geometry" in m]
    if not parts:  # The outer way was deleted from OpenStreetMap, so use its extent.
        b = element["bounds"]
        s, n, w, e = b["minlat"], b["maxlat"], b["minlon"], b["maxlon"]
        return [(s, w), (s, e), (n, e), (n, w), (s, w)]
    rings = []
    while parts:
        ring = parts.pop()
        while ring[0] != ring[-1]:
            joined = next((q for q in parts if ring[-1] in (q[0], q[-1])), None)
            if not joined:
                break
            parts.remove(joined)
            ring = ring + (joined if joined[0] == ring[-1] else joined[::-1])[1:]
        rings.append(ring)
    return max(rings, key=len)


def middle(points):
    lats, lngs = [p[0] for p in points], [p[1] for p in points]
    return (min(lats) + max(lats)) / 2, (min(lngs) + max(lngs)) / 2


def height(tags):
    """Height in meters and whether OpenStreetMap measured it."""
    try:
        return float(tags["height"].split()[0]), True
    except (KeyError, ValueError):
        levels = tags.get("building:levels", "")
        return (float(levels) if levels.replace(".", "").isdigit() else 1) * METERS_PER_LEVEL, False


def dijkstra(edges, start):
    best, queue = {start: 0.0}, [(0.0, start)]
    while queue:
        d, n = heapq.heappop(queue)
        if d > best[n]:
            continue
        for m, length in edges[n]:
            if d + length < best.get(m, math.inf):
                best[m] = d + length
                heapq.heappush(queue, (best[m], m))
    return best


def main(source):
    data = json.loads(Path(source).read_text(encoding="utf-8"))
    index, nodes, ways, buildings, trees, named = {}, [], {}, [], [], {}

    def node(p):
        key = (round(p["lat"], 6), round(p["lon"], 6))
        if key not in index:
            index[key] = len(nodes)
            nodes.append(key)
        return index[key]

    for e in data["elements"]:
        tags = e.get("tags", {})
        if tags.get("natural") == "tree":
            trees.append((e["lat"], e["lon"]))
        elif "building" in tags:
            points = outline(e)
            if len(points) < 4:
                continue
            tall, measured = height(tags)
            name = tags.get("name")
            buildings.append((name, tall, measured, points))
            if name and (name not in named or len(points) > len(named[name])):
                named[name] = points
        elif tags.get("highway") in WALKABLE and tags.get("access") not in {"no", "private"} \
                and tags.get("foot") != "no" and "geometry" in e:
            kind = KIND.get(tags["highway"], 0)
            # Only a tagged path counts as accessible. Everything else is unknown.
            wheelchair = {"yes": 1, "designated": 1, "no": 2, "limited": 2}.get(tags.get("wheelchair"), 0)
            if kind == 1:
                wheelchair = 2
            ids = [node(p) for p in e["geometry"]]
            for a, b in zip(ids, ids[1:]):
                if a != b:
                    ways[min(a, b), max(a, b)] = (kind, wheelchair)

    edges = [[] for _ in nodes]
    for a, b in ways:
        length = meters(nodes[a], nodes[b])
        edges[a].append((b, length))
        edges[b].append((a, length))
    # Keep the one connected network. Stray paths would make a route impossible.
    network = max((set(dijkstra(edges, s)) for s in range(0, len(nodes), max(1, len(nodes) // 12))), key=len)
    renumber = {old: new for new, old in enumerate(sorted(network))}

    def pack(p):
        return [round((p[0] - ORIGIN[0]) * 1e6), round((p[1] - ORIGIN[1]) * 1e6)]

    def nearest(p):
        return min(network, key=lambda n: meters(nodes[n], p))

    places = {}
    for key, (label, where) in BUILDINGS.items():
        p = where if isinstance(where, tuple) else middle(named[where])
        places[key] = (label, p, nearest(p))
    out = {
        "source": "OpenStreetMap contributors, ODbL 1.0",
        "date": data["osm3s"]["timestamp_osm_base"][:10],
        "origin": ORIGIN,
        "nodes": [c for old in sorted(network) for c in pack(nodes[old])],
        # from, to, kind (0 path, 1 steps, 2 road), wheelchair (0 unknown, 1 yes, 2 no)
        "edges": [v for (a, b), t in ways.items() if a in network
                  for v in (renumber[a], renumber[b], *t)],
        "buildings": [{**({"n": name} if name else {}), "h": round(tall, 1),
                       **({} if measured else {"est": 1}),
                       "p": [c for p in points[:-1] for c in pack(p)]}
                      for name, tall, measured, points in buildings],
        "trees": [c for t in trees for c in pack(t)],
    }
    (APP / "assets/campus/campus.json").write_text(json.dumps(out, separators=(",", ":")))

    venues = json.loads((HERE / "venues.json").read_text())["venues"]
    stops = {**{k: v[2] for k, v in places.items()},
             **{v["id"]: nearest((v["lat"], v["lng"])) for v in venues}}
    names = list(stops)
    rows = []
    for a in names:
        reach = dijkstra(edges, stops[a])
        rows.append([0 if a == b else max(1, round(reach[stops[b]] / WALK_METERS_PER_MINUTE)) for b in names])
    dart = ["// Generated by tools/campus/build.py. Do not edit by hand.", "// dart format off", "",
            "enum CampusBuilding {"]
    dart += [f"  {k}('{label}', {p[0]:.5f}, {p[1]:.5f}){';' if k == list(places)[-1] else ','}"
             for k, (label, p, _) in places.items()]
    dart += ["", "  const CampusBuilding(this.label, this.lat, this.lng);", "  final String label;",
             "  final double lat;", "  final double lng;", "}", "",
             "/// Building names and venue ids, in the order [walkingMinutes] uses.",
             "const walkingStops = <String>[" + ", ".join(f"'{n}'" for n in names) + "];", "",
             "/// Minutes on foot along mapped paths, at 80 meters a minute.",
             "const walkingMinutes = <List<int>>["]
    dart += [f"  {row}," for row in rows] + ["];", ""]
    (APP / "lib/v2/data/campus_walks.g.dart").write_text("\n".join(dart))
    print(f"{len(network)} of {len(nodes)} path points, {len(out['edges']) // 4} segments, "
          f"{len(buildings)} buildings, {len(trees)} trees, {len(names)} stops")


if __name__ == "__main__":
    main(sys.argv[1])
