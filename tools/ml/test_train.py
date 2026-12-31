"""Tests for the ranking model. They train the shipped one again, which only
needs NumPy, and compare it with the app."""

import json
import re
import unittest

import numpy as np

import train

WEIGHTS = train.ROOT / "bb_app/lib/v2/recommend/ranking_weights.g.dart"
RESULTS = train.ROOT / "bb_app/evals/results/ranking.json"


class ShippedModel(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        rng = np.random.default_rng(train.SEED)
        x, cls.y, cls.students, *_ = train.simulate(rng, train.load_options(), train.load_weather())
        x = x[:, :, [train.FEATURES.index(name) for name in train.SHIPPED]]
        cls.test = train.held_out(cls.students)
        cls.weights = train.fit_choice_model(x[~cls.test], cls.y[~cls.test])
        cls.hits = train.hits(x[cls.test] @ cls.weights, cls.y[cls.test]).mean(0)
        cls.results = json.loads(RESULTS.read_text())

    def test_training_again_gives_the_weights_in_the_app(self):
        shipped = dict(re.findall(r"'(\w+)': (-?[\d.]+)", WEIGHTS.read_text()))
        self.assertEqual(list(shipped), train.SHIPPED)
        for name, weight in zip(train.SHIPPED, self.weights):
            self.assertAlmostEqual(float(shipped[name]), weight, places=3, msg=name)

    def test_it_scores_what_the_results_page_says(self):
        published = self.results["results"]["Choice model (in the app)"]
        for score, name in zip(self.hits, ("top1", "top3", "mrr")):
            self.assertAlmostEqual(score, published[name], places=3, msg=name)

    def test_no_student_is_in_both_sets(self):
        self.assertFalse(set(self.students[self.test]) & set(self.students[~self.test]))
        self.assertEqual(self.test.sum(), self.results["test_choices"])

    def test_weights_point_the_sensible_way(self):
        weight = dict(zip(train.SHIPPED, self.weights))
        for name in ("price", "walk", "bad_weather_walk", "eaten_lately", "price_goal"):
            self.assertLess(weight[name], 0, name)
        for name in ("protein", "saved", "protein_goal"):
            self.assertGreater(weight[name], 0, name)


class Scores(unittest.TestCase):
    def test_rank_of_the_chosen_option(self):
        scores = np.array([[3.0, 2, 1, 0], [0, 1, 2, 3]])
        self.assertEqual(train.hits(scores, np.array([0, 2])).tolist(), [[1, 1, 1], [0, 1, 0.5]])

    def test_the_interval_is_for_students_not_choices(self):
        # Two students who are always right and never right leave no certainty,
        # however many choices each of them made.
        hits = np.repeat([[1.0, 1, 1], [0, 0, 0]], 500, axis=0)
        result = train.summary(hits, np.repeat([1, 2], 500), np.random.default_rng(1))
        self.assertEqual((result["top1"], result["top1_low"], result["top1_high"]), (0.5, 0, 1))


if __name__ == "__main__":
    unittest.main()
