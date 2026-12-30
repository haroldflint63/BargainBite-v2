"""Tests for the catalog rules and the recipe pages.

    python -m unittest discover -s tools/recipes
"""

import copy
import json
import re
import tempfile
import unittest
from pathlib import Path

import build
import pages

INDEX = build.ROOT / "bb_app/web/index.html"


class CatalogRules(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.recipes, cls.foods = build.load_catalog()
        cls.by_id = {r["id"]: r for r in cls.recipes}
        cls.usda = build.read_json("usda_nutrition.json")

    def recipe(self, name):
        return copy.deepcopy(self.by_id[name])

    def test_cooked_meat_needs_a_safe_temperature(self):
        recipe = self.recipe("af_salmon")
        for step in recipe["steps"]:
            step["text"] = step["text"].replace("145°F", "hot")
        with self.assertRaisesRegex(build.RecipeError, "145°F"):
            build.check(recipe, self.foods)

    def test_every_ingredient_is_used(self):
        recipe = self.recipe("mw_edamame_rice")
        recipe["ingredients"].append({"text": "1 egg", "food": "egg", "grams": 50, "optional": True})
        with self.assertRaisesRegex(build.RecipeError, "no step uses '1 egg'"):
            build.check(recipe, self.foods)

    def test_a_tool_named_in_a_step_must_be_listed(self):
        recipe = self.recipe("trail_mix")
        recipe["steps"][0]["text"] = "Toast the nuts in the oven."
        with self.assertRaisesRegex(build.RecipeError, "oven is not listed"):
            build.check(recipe, self.foods)

    def test_labels_count_optional_ingredients(self):
        recipe = self.recipe("mw_edamame_rice")
        self.assertTrue(recipe["vegan"])
        recipe["ingredients"].append({"text": "cheddar", "food": "cheddar", "grams": 28, "optional": True})
        build.complete(recipe, self.foods, self.usda)
        self.assertFalse(recipe["vegan"])
        self.assertTrue(recipe["vegetarian"])
        self.assertIn("milk", recipe["allergens"])

    def test_optional_ingredients_are_not_in_cost_or_nutrition(self):
        recipe = self.recipe("mw_edamame_rice")
        before = recipe["cents"], recipe["nutrition"]
        recipe["ingredients"].append({"text": "cheddar", "food": "cheddar", "grams": 28, "optional": True})
        build.complete(recipe, self.foods, self.usda)
        self.assertEqual(before, (recipe["cents"], recipe["nutrition"]))

    def test_category_follows_the_easiest_choice_of_equipment(self):
        def category(*required):
            return build.category({"required": required, "ingredients": []}, self.foods)

        self.assertEqual(category(), "noAppliances")
        self.assertEqual(category(["microwave"]), "dormMicrowave")
        self.assertEqual(category(["stovetop", "microwave"]), "dormMicrowave")
        self.assertEqual(category(["oven", "airFryer"]), "sharedKitchen")
        self.assertEqual(category(["microwave"], ["oven"]), "fullKitchen")

    def test_photos_and_videos_belong_to_a_recipe_and_have_a_source(self):
        photos, videos = build.read_json("photos.json"), build.read_json("videos.json")
        self.assertLessEqual(photos.keys() | videos.keys(), self.by_id.keys())
        for photo in photos.values():
            self.assertTrue((build.ROOT / "bb_app" / photo["src"]).is_file(), photo["src"])
            self.assertRegex(photo["credit"], r"(CC0|CC BY(-SA)? \d\.\d( DE)?|Public domain), cropped$")
            self.assertRegex(photo["page"], r"^https://(commons\.wikimedia\.org|www\.flickr\.com)/")


class RecipePages(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.recipes, _ = build.load_catalog()
        cls.photos = build.read_json("photos.json")
        cls.index = INDEX.read_text(encoding="utf-8")

    def page(self, recipe):
        return pages.recipe_page(self.index, recipe, self.photos.get(recipe["id"], {}))

    def test_every_recipe_page_describes_its_recipe(self):
        for recipe in self.recipes:
            page = self.page(recipe)
            data = json.loads(re.search(r'ld\+json">(.*?)</script>', page, re.S)[1])
            self.assertEqual(data["name"], recipe["name"])
            self.assertEqual(len(data["recipeInstructions"]), len(recipe["steps"]))
            self.assertEqual("image" in data, recipe["id"] in self.photos)
            self.assertIn(f'href="{pages.SITE}/recipes/{recipe["id"]}"', page)

    def test_recipe_text_cannot_add_markup(self):
        recipe = {**self.recipes[0], "name": 'Fish & "Chips" </script><b>'}
        page = self.page(recipe)
        self.assertNotIn("<b>", page)
        self.assertIn("Fish &amp; &quot;Chips&quot;", page)

    def test_the_release_changes_with_a_file_but_not_with_a_page(self):
        with tempfile.TemporaryDirectory() as folder:
            site = Path(folder)
            (site / "index.html").write_text("a page")
            (site / "main.dart.js").write_text("one")
            first = pages.release_name(site)
            (site / "index.html").write_text("another page")
            self.assertEqual(pages.release_name(site), first)
            (site / "main.dart.js").write_text("two")
            self.assertNotEqual(pages.release_name(site), first)

    def test_a_changed_index_page_stops_the_build(self):
        with self.assertRaises(SystemExit):
            pages.recipe_page(self.index.replace("og:title", "og:name"), self.recipes[0], {})

    def test_security_policy_allows_the_scripts_of_a_page_and_no_other(self):
        source = (build.ROOT / "bb_app/web/vercel.json").read_text()
        policy = pages.allow_scripts(source, self.index)
        # Known answer: the SHA-256 of "alert(1)", as browsers calculate it.
        known = pages.allow_scripts(source, "<script>alert(1)</script>")
        self.assertIn("'sha256-bhHHL3z2vDgxUt0W3dWQOrprscmda2Y5pLsLg4GF+pI='", known)
        scripts = self.index.count("<script>")
        self.assertEqual(policy.count("'sha256-"), scripts)
        self.assertGreater(scripts, 0)
        self.assertNotIn("'unsafe-inline'", policy.split("script-src")[1].split(";")[0])
        self.assertEqual(pages.allow_scripts(policy, self.index), policy)


if __name__ == "__main__":
    unittest.main()
