"""Tests for the exact solver that checks the app's budget planner."""

import json
import unittest
from itertools import product

import exact

# Three dishes from three foods, two dinners. Small enough to try everything.
PROBLEM = {
    "days": 2,
    "meals": ["dinner"],
    "repeats": 2,
    "protein": 30,
    "calories": 0,
    "recipes": [
        {"meals": ["dinner"], "servings": 1, "protein": 20, "calories": 400, "uses": [[0, 100.0]]},
        {"meals": ["dinner"], "servings": 2, "protein": 15, "calories": 500, "uses": [[1, 300.0]]},
        {"meals": ["dinner"], "servings": 1, "protein": 5, "calories": 300, "uses": [[2, 50.0]]},
    ],
    # Grams in a package, and its price in cents.
    "foods": [[150.0, 300], [250.0, 210], [500.0, 90]],
}


def by_trying_everything(p):
    best = None
    for counts in product(range(p["repeats"] + 1), repeat=len(p["recipes"])):
        dishes = list(zip(counts, p["recipes"]))
        if sum(counts) != p["days"] or sum(n * r["protein"] for n, r in dishes) < p["protein"]:
            continue
        bill = 0
        for food, (grams, cents) in enumerate(p["foods"]):
            need = sum(-(-n // r["servings"]) * g for n, r in dishes for f, g in r["uses"] if f == food)
            bill += -(-need // grams) * cents
        best = bill if best is None else min(best, bill)
    return best


class ExactSolver(unittest.TestCase):
    def test_matches_trying_everything(self):
        for protein in (0, 20, 30, 40):
            problem = {**PROBLEM, "protein": protein}
            answer = exact.solve(problem)
            self.assertTrue(answer["proven"])
            self.assertEqual(answer["cents"], by_trying_everything(problem), f"{protein} g")

    def test_says_when_there_is_no_plan(self):
        self.assertEqual(exact.solve({**PROBLEM, "protein": 500}), {"cents": None, "proven": True})

    def test_the_saved_answers_are_proven(self):
        for name, answer in json.loads(exact.OUT.read_text()).items():
            self.assertTrue(answer["proven"], name)


if __name__ == "__main__":
    unittest.main()
