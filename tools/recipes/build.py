"""Build the recipe catalog that the app ships with.

    python tools/recipes/build.py          write the generated files
    python tools/recipes/build.py --check  fail if they are out of date

Authors write ingredients, weights and steps. This script works out nutrition,
cost, allergens, diet labels and equipment categories, and rejects a recipe that
breaks a food-safety or writing rule.
"""

import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
DART = ROOT / "bb_app/lib/v2/data/recipe_catalog.g.dart"
SEARCH_DOCS = HERE.parent.parent / "api/_recipe_docs.json"
UPDATED = "2026-12-29"

EQUIPMENT = {"fridge", "microwave", "kettle", "blender", "riceCooker", "airFryer",
             "stovetop", "oven"}
MEALS = {"breakfast", "lunch", "dinner", "snack", "dessert"}
NUTRIENTS = ("kcal", "protein", "carbs", "fat", "fiber", "sodium")

# Safe minimum temperatures from
# https://www.foodsafety.gov/food-safety-charts/safe-minimum-internal-temperatures
RAW_MEAT_TEMPERATURE = {"chicken_raw": "165°F", "ground_turkey": "165°F",
                        "ground_beef": "160°F", "salmon_raw": "145°F"}
COOKED_EGG = re.compile(r"no liquid egg|firm|160°F|no wet batter|hard-boiled")
BANNED = re.compile(r"\b(delicious|yummy|simply|easy|perfect|amazing|healthy|"
                    r"superfood|detox|guilt|burns? fat|boosts?|to taste)\b", re.I)
VERBLESS = re.compile(r"^(The|A|An|It|This|You|Your)\b")


class RecipeError(Exception):
    pass


def data_lines(path):
    for n, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        if line.strip() and not line.startswith("#"):
            yield n, line


def load_foods():
    foods = {}
    for n, line in data_lines(HERE / "foods.txt"):
        parts = [p.strip() for p in line.split("|")]
        if len(parts) != 9:
            raise RecipeError(f"foods.txt:{n}: expected 9 columns, found {len(parts)}")
        key, label, fdc, allergens, kind, cold, grams, usd, bls = parts
        series, _, unit = bls.partition(":")
        foods[key] = {"label": label, "fdc": fdc, "kind": kind, "cold": cold == "cold",
                      "allergens": [a for a in allergens.split(",") if a],
                      "pack_grams": float(grams), "pack_usd": float(usd),
                      "bls": series, "bls_grams": float(unit) if unit else None}
    return foods


def price_foods(foods):
    bls = json.loads((HERE / "bls_prices.json").read_text())
    for food in foods.values():
        published = bls.get(food["bls"])
        food["price_month"] = published["month"] if published else None
        if published:
            food["pack_usd"] = published["usd"] * food["pack_grams"] / food["bls_grams"]


def load_recipes():
    recipes = []
    for path in sorted(HERE.glob("recipes_*.txt")):
        for n, line in data_lines(path):
            where, mark, text = f"{path.name}:{n}", line[0], line[1:].strip()
            if mark == "@":
                f = text.split("|")
                if len(f) != 10:
                    raise RecipeError(f"{where}: expected 10 fields, found {len(f)}")
                equipment = [] if f[3] == "none" else f[3].split(",")
                recipes.append({
                    "id": f[0], "name": f[1], "meals": f[2].split(","),
                    "required": [e.split("/") for e in equipment if not e.endswith("?")],
                    "optional": [e[:-1] for e in equipment if e.endswith("?")],
                    "servings": int(f[4]), "prep": int(f[5]), "cook": int(f[6]),
                    "passive": int(f[7]), "cleanup": int(f[8]), "photo_query": f[9],
                    "ingredients": [], "steps": [], "where": where})
            elif mark == "+":
                f = text.split("|")
                recipes[-1]["ingredients"].append(
                    {"text": f[0], "food": f[1], "grams": float(f[2]), "optional": f[3:] == ["opt"]})
            elif mark == "-":
                m = re.fullmatch(r"(.*?)(?: \{(P?)(\d+)\})?", text)
                recipes[-1]["steps"].append(
                    {"text": m[1], "seconds": int(m[3] or 0), "passive": bool(m[2])})
            else:
                field = {"=": "summary", "~": "tip", "^": "swap"}.get(mark)
                if not field:
                    raise RecipeError(f"{where}: unknown line type {mark!r}")
                recipes[-1][field] = text
    return recipes


def category(recipe, foods):
    """The strictest kitchen a recipe needs. Alternatives count as the easier one."""
    dorm = {"fridge", "microwave", "kettle", "blender"}
    needs = set()
    for group in recipe["required"]:
        easy = [e for e in group if e in dorm] or [e for e in group if e in {"riceCooker", "airFryer"}]
        needs.add((easy or group)[0])
    if needs & {"stovetop", "oven"}:
        return "fullKitchen"
    if needs & {"riceCooker", "airFryer"}:
        return "sharedKitchen"
    if len(needs) > 1:
        return "dormBasic"
    if needs:
        return {"microwave": "dormMicrowave", "kettle": "dormKettle",
                "blender": "dormBlender", "fridge": "dormRefrigerated"}[needs.pop()]
    cold = any(foods[i["food"]]["cold"] for i in recipe["ingredients"])
    return "noCook" if cold else "noAppliances"


def check(recipe, foods):
    problems = []
    method = " ".join(s["text"] for s in recipe["steps"])
    keys = [i["food"] for i in recipe["ingredients"]]
    if unknown := [k for k in keys if k not in foods]:
        raise RecipeError(f"{recipe['where']} {recipe['id']}: unknown food {unknown}")
    if bad := {e for g in recipe["required"] for e in g} | set(recipe["optional"]) - EQUIPMENT:
        if bad - EQUIPMENT:
            problems.append(f"unknown equipment {bad - EQUIPMENT}")
    if set(recipe["meals"]) - MEALS:
        problems.append("unknown meal")
    for field in ("summary", "tip", "swap"):
        if field not in recipe:
            problems.append(f"no {field}")
    for food, temperature in RAW_MEAT_TEMPERATURE.items():
        if food in keys and temperature not in method:
            problems.append(f"{food} needs a {temperature} step")
    if "egg" in keys and not COOKED_EGG.search(method + recipe["ingredients"][keys.index("egg")]["text"]):
        problems.append("no step says when the egg is cooked")
    used = {e for g in recipe["required"] for e in g} | set(recipe["optional"])
    for word, tool in (("microwave", "microwave"), ("kettle", "kettle"), ("oven", "oven"),
                       ("skillet", "stovetop"), (" pot ", "stovetop"), ("blender", "blender"),
                       ("air fry", "airFryer"), ("refrigerate", "fridge")):
        named = re.sub(r"microwave-safe|microwave rice", "", method.lower())
        if word in named and tool not in used:
            problems.append(f"a step mentions {word.strip()} but {tool} is not listed")
    for text in [recipe["name"], recipe.get("summary", ""), recipe.get("tip", ""), method]:
        if m := BANNED.search(text):
            problems.append(f"vague word {m[0]!r}")
    for step in recipe["steps"]:
        if VERBLESS.match(step["text"]) or not step["text"].endswith("."):
            problems.append(f"step should start with an action and end with a period: {step['text']!r}")
        if len(step["text"]) > 170:
            problems.append(f"step is too long: {step['text']!r}")
    # Every ingredient must be used by a step.
    if "everything" not in method.lower():
        for i in recipe["ingredients"]:
            words = re.findall(r"[a-z]+", foods[i["food"]]["label"].lower())
            stems = [w.rstrip("s").removesuffix("e") for w in words if len(w) > 2]
            if not any(stem in method.lower() for stem in stems):
                problems.append(f"no step uses {i['text']!r}")
    timed = sum(s["seconds"] for s in recipe["steps"]) / 60
    if timed > recipe["prep"] + recipe["cook"] + recipe["passive"] + 1:
        problems.append(f"timers add up to {timed:.0f} minutes, more than the stated time")
    if problems:
        raise RecipeError(f"{recipe['where']} {recipe['id']}: " + "; ".join(problems))


def complete(recipe, foods, usda):
    """Add everything that is worked out from the ingredients."""
    counted = [i for i in recipe["ingredients"] if not i["optional"]]
    n = recipe["servings"]
    recipe["nutrition"] = {
        k: round(sum(usda[i["food"]]["per_100g"].get(k, 0) * i["grams"] for i in counted) / 100 / n)
        for k in NUTRIENTS}
    recipe["cents"] = round(100 / n * sum(
        foods[i["food"]]["pack_usd"] * i["grams"] / foods[i["food"]]["pack_grams"] for i in counted))
    used = [foods[i["food"]] for i in recipe["ingredients"]]
    kinds = {f["kind"] for f in used}
    # Optional ingredients still count here, so a label is never too generous.
    recipe["allergens"] = sorted({a for f in used for a in f["allergens"]})
    recipe["vegetarian"] = not kinds & {"meat", "fish"}
    recipe["vegan"] = kinds == {"plant"}
    recipe["cold"] = any(f["cold"] for f in used)
    recipe["category"] = category(recipe, foods)


def dart_string(text):
    return "'" + text.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$") + "'"


def dart_list(items):
    return "[" + ", ".join(items) + "]"


def to_dart(recipes, foods, photos, videos):
    s = dart_string
    out = ["// Generated by tools/recipes/build.py. Do not edit by hand.", "// dart format off",
           "import 'recipe.dart';", "", "const catalogFoods = <String, Food>{"]
    for key in sorted({i["food"] for r in recipes for i in r["ingredients"]}):
        f = foods[key]
        month = s(f["price_month"]) if f["price_month"] else "null"
        out.append(f"  '{key}': Food(id: '{key}', label: {s(f['label'])}, "
                   f"packGrams: {f['pack_grams']:g}, packCents: {round(f['pack_usd'] * 100)}, "
                   f"needsCold: {str(f['cold']).lower()}, priceMonth: {month}),")
    out += ["};", "", "const catalogRecipes = <Recipe>["]
    for r in recipes:
        n, photo, video = r["nutrition"], photos.get(r["id"], {}), videos.get(r["id"], {})
        groups = dart_list("[" + ", ".join(f"Equipment.{e}" for e in g) + "]" for g in r["required"])
        out += ["  Recipe(", f"    id: '{r['id']}',", f"    name: {s(r['name'])},",
                f"    summary: {s(r['summary'])},",
                f"    imageUrl: {s(photo.get('src', ''))},",
                f"    category: EquipmentCategory.{r['category']},",
                f"    requiredEquipment: {groups},",
                f"    optionalEquipment: {dart_list('Equipment.' + e for e in r['optional'])},",
                f"    servings: {r['servings']},", f"    prepMinutes: {r['prep']},",
                f"    cookMinutes: {r['cook']},", f"    passiveMinutes: {r['passive']},",
                f"    cleanupMinutes: {r['cleanup']},",
                f"    estimatedCost: {r['cents'] / 100:.2f},",
                f"    calories: {n['kcal']},", f"    proteinGrams: {n['protein']},",
                f"    carbGrams: {n['carbs']},", f"    fatGrams: {n['fat']},",
                f"    fiberGrams: {n['fiber']},", f"    sodiumMg: {n['sodium']},",
                f"    meals: {dart_list(s(m) for m in r['meals'])},",
                f"    allergens: {dart_list('Allergen.' + a for a in r['allergens'])},",
                f"    vegetarian: {str(r['vegetarian']).lower()},",
                f"    vegan: {str(r['vegan']).lower()},",
                f"    needsColdStorage: {str(r['cold']).lower()},", "    items: ["]
        out += [f"      RecipeIngredient({s(i['text'])}, foodId: '{i['food']}', grams: {i['grams']:g}"
                + (", optional: true" if i["optional"] else "") + ")," for i in r["ingredients"]]
        out += ["    ],", "    method: ["]
        out += [f"      RecipeStep({s(p['text'])}" + (f", seconds: {p['seconds']}" if p["seconds"] else "")
                + (", passive: true" if p["passive"] else "") + ")," for p in r["steps"]]
        out += ["    ],", f"    tip: {s(r['tip'])},", f"    swap: {s(r['swap'])},"]
        if video:
            out += [f"    videoUrl: {s(video['url'])},", f"    videoTitle: {s(video['title'])},",
                    f"    videoCreator: {s(video['creator'])},"]
        if photo.get("credit"):
            out += [f"    photoCredit: {s(photo['credit'])},", f"    photoPage: {s(photo['page'])},"]
        if r["id"] in DEALS:
            out.append(f"    dealId: '{DEALS[r['id']]}',")
        out += [f"    updated: '{UPDATED}',", "  ),"]
    return "\n".join(out + ["];", ""])


# The campus menu item each original recipe is compared with.
DEALS = {"r_protein_burrito": "mercado_burrito", "r_overnight_oats": "sierra_yogurt",
         "r_rice_bowl": "usu_rice_bowl", "r_mug_eggs": "mercado_eggs", "r_smoothie": "sierra_banana"}


def read_json(name):
    path = HERE / name
    return json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}


def load_catalog():
    foods, usda, recipes = load_foods(), read_json("usda_nutrition.json"), load_recipes()
    price_foods(foods)
    ids = [r["id"] for r in recipes]
    if len(ids) != len(set(ids)):
        raise RecipeError("two recipes share an id")
    errors = []
    for r in recipes:
        try:
            check(r, foods)
            complete(r, foods, usda)
        except RecipeError as e:
            errors.append(str(e))
    if errors:
        raise RecipeError("\n".join(errors))
    return recipes, foods


def search_text(recipe, foods):
    """What search by meaning reads. See tools/search."""
    tools = [" or ".join(re.sub("([A-Z])", r" \\1", e).lower() for e in g) for g in recipe["required"]]
    return (f"{recipe['name']}. {recipe['summary']} For {' or '.join(recipe['meals'])}. "
            f"Needs {' and '.join(tools) or 'no appliances'}. "
            f"Ingredients: {', '.join(dict.fromkeys(foods[i['food']]['label'].lower() for i in recipe['ingredients']))}.")


def layout_free(dart):
    """The code without what `dart format` changes."""
    return re.sub(r"[\s,]+", "", dart)


def main():
    recipes, foods = load_catalog()
    text = to_dart(recipes, foods, read_json("photos.json"), read_json("videos.json"))
    docs = json.dumps({r["id"]: search_text(r, foods) for r in recipes}, indent=1, ensure_ascii=False) + "\n"
    if "--check" in sys.argv:
        if not DART.exists() or layout_free(DART.read_text(encoding="utf-8")) != layout_free(text) \
                or SEARCH_DOCS.read_text(encoding="utf-8") != docs:
            raise SystemExit("The recipe catalog is out of date. Run tools/recipes/build.py.")
    else:
        DART.write_text(text, encoding="utf-8")
        SEARCH_DOCS.write_text(docs, encoding="utf-8")
    print(f"{len(recipes)} recipes, {len(foods)} foods")


if __name__ == "__main__":
    try:
        main()
    except RecipeError as e:
        raise SystemExit(str(e))
