"""Tests for the campus map: the geometry, and the files the app ships."""

import importlib.util
import json
import math
import re
import unittest
from pathlib import Path

# Loaded by path, because tools/recipes has a build.py too.
_spec = importlib.util.spec_from_file_location("campus_build", Path(__file__).with_name("build.py"))
campus = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(campus)

LIBRARY = (34.2400, -118.5293)


def on_a_sphere(a, b):
    """Haversine distance in meters."""
    (lat1, lng1), (lat2, lng2) = ((math.radians(v) for v in p) for p in (a, b))
    h = math.sin((lat2 - lat1) / 2) ** 2 + math.cos(lat1) * math.cos(lat2) * math.sin((lng2 - lng1) / 2) ** 2
    return 2 * 6_371_000 * math.asin(math.sqrt(h))


class Geometry(unittest.TestCase):
    def test_flat_distances_are_good_enough_for_campus(self):
        for corner in [(34.2510, -118.5293), (34.2400, -118.5210), (34.2335, -118.5345)]:
            true = on_a_sphere(LIBRARY, corner)
            self.assertLess(abs(campus.meters(LIBRARY, corner) - true) / true, 0.005)

    def test_an_outline_split_in_two_is_joined(self):
        def way(*points):
            return {"role": "outer", "geometry": [{"lat": a, "lon": b} for a, b in points]}

        # The second half runs the other way round, as it often does.
        halves = [way((0, 0), (0, 1), (1, 1)), way((0, 0), (1, 0), (1, 1))]
        ring = campus.outline({"type": "relation", "members": halves})
        self.assertEqual(ring[0], ring[-1])
        self.assertEqual(set(ring), {(0, 0), (0, 1), (1, 1), (1, 0)})

    def test_heights_say_if_they_were_measured(self):
        self.assertEqual(campus.height({"height": "12.5 m"}), (12.5, True))
        self.assertEqual(campus.height({"building:levels": "4"}), (4 * campus.METERS_PER_LEVEL, False))
        self.assertEqual(campus.height({}), (campus.METERS_PER_LEVEL, False))

    def test_shortest_way_is_not_the_one_with_fewest_turns(self):
        edges = [[(1, 10), (2, 3)], [(0, 10), (2, 4)], [(0, 3), (1, 4)], []]
        self.assertEqual(campus.dijkstra(edges, 0), {0: 0, 1: 7, 2: 3})


class ShippedMap(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.map = json.loads((campus.APP / "assets/campus/campus.json").read_text())
        flat = cls.map["nodes"]
        cls.nodes = [(cls.map["origin"][0] + a / 1e6, cls.map["origin"][1] + b / 1e6)
                     for a, b in zip(flat[::2], flat[1::2])]
        flat = cls.map["edges"]
        cls.edges = list(zip(flat[::4], flat[1::4], flat[2::4], flat[3::4]))

    def test_every_path_is_near_campus(self):
        for point in self.nodes:
            self.assertLess(campus.meters(point, LIBRARY), 2500)

    def test_every_point_can_be_reached(self):
        near = [[] for _ in self.nodes]
        for a, b, *_ in self.edges:
            length = campus.meters(self.nodes[a], self.nodes[b])
            near[a].append((b, length))
            near[b].append((a, length))
        self.assertEqual(len(campus.dijkstra(near, 0)), len(self.nodes))

    def test_stairs_are_never_marked_as_accessible(self):
        stairs = [e for e in self.edges if e[2] == 1]
        self.assertTrue(stairs)
        self.assertEqual({wheelchair for *_, wheelchair in stairs}, {2})

    def test_walking_times_are_the_same_both_ways(self):
        dart = (campus.APP / "lib/v2/data/campus_walks.g.dart").read_text()
        stops = re.findall(r"'([^']+)'", re.search(r"walkingStops = <String>\[(.+?)\];", dart, re.S)[1])
        table = dart.split("walkingMinutes = <List<int>>")[1].split(";")[0]
        minutes = json.loads(re.sub(r",\s*\]", "]", table))
        self.assertEqual(len(minutes), len(stops))
        for i, row in enumerate(minutes):
            self.assertEqual(len(row), len(stops))
            self.assertEqual(row[i], 0)
            for j, value in enumerate(row):
                self.assertEqual(value, minutes[j][i], f"{stops[i]} to {stops[j]}")
                self.assertLessEqual(value, 45)


if __name__ == "__main__":
    unittest.main()
