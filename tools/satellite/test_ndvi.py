"""Tests for the vegetation layer. None of them downloads anything."""

import json
import unittest
from datetime import datetime
from unittest import mock

import numpy as np
from PIL import Image

import ndvi


class Vegetation(unittest.TestCase):
    def test_known_surfaces(self):
        red = np.array([[0.04, 0.20, 0.06]])
        nir = np.array([[0.46, 0.25, 0.02]])
        plants, soil, water = ndvi.vegetation(red, nir, np.full((1, 3), True))[0]
        self.assertAlmostEqual(plants, 0.84)
        self.assertAlmostEqual(soil, 1 / 9)
        self.assertAlmostEqual(water, -0.5)

    def test_hidden_ground_has_no_value(self):
        values = ndvi.vegetation(np.array([[0.1, 0.1]]), np.array([[0.3, 0.3]]), np.array([[True, False]]))
        self.assertAlmostEqual(values[0, 0], 0.5)
        self.assertTrue(np.isnan(values[0, 1]))

    def test_impossible_reflectance_is_refused(self):
        with self.assertRaisesRegex(ValueError, "out of range"):
            ndvi.vegetation(np.array([[-0.2]]), np.array([[0.4]]), np.array([[True]]))


class BandScale(unittest.TestCase):
    """New Sentinel-2 scenes add 1000 to each value. Taking it off twice, or not at all, shifts NDVI."""

    def reflectance(self, raw, already_applied):
        item = {
            "assets": {"red": {"href": "x", "raster:bands": [{"scale": 0.0001, "offset": -0.1}]}},
            "properties": {"earthsearch:boa_offset_applied": already_applied},
        }
        with mock.patch.object(ndvi, "read", return_value=np.array([[raw, 0]])):
            return ndvi.scaled(item, "red")

    def test_offset_is_applied_exactly_once(self):
        self.assertAlmostEqual(self.reflectance(1500, False)[0, 0], 0.05)
        self.assertAlmostEqual(self.reflectance(500, True)[0, 0], 0.05)

    def test_missing_pixels_stay_missing(self):
        self.assertTrue(np.isnan(self.reflectance(1500, False)[0, 1]))


class SavedLayer(unittest.TestCase):
    """What the app ships."""

    def setUp(self):
        self.about = json.loads((ndvi.OUT / "ndvi.json").read_text())

    def test_it_says_what_it_shows(self):
        self.assertTrue(self.about["scene"].startswith("S2"))
        self.assertLess(datetime.fromisoformat(self.about["observed"]).year, 2100)
        self.assertGreaterEqual(self.about["clear_share"], 0.9)
        self.assertTrue(-1 <= self.about["mean"] <= 1)
        self.assertTrue(0 <= self.about["green_share"] <= 1)

    def test_it_covers_campus(self):
        west, south, east, north = self.about["box"]
        library = (34.2400, -118.5293)
        self.assertTrue(south < library[0] < north and west < library[1] < east)

    def test_the_picture_has_one_value_for_every_clear_pixel(self):
        alpha = np.array(Image.open(ndvi.OUT / "ndvi.png"))[::3, ::3, 3]
        self.assertEqual(int((alpha > 0).sum()), self.about["pixels"])


if __name__ == "__main__":
    unittest.main()
