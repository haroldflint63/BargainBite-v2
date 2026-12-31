"""Copy the USDA and BLS figures the recipes need into small tracked files.

Run once when an ingredient is added:

    python tools/recipes/extract_sources.py path/to/sr_legacy_csv_folder

The USDA folder is the unzipped "SR Legacy" CSV download from
https://fdc.nal.usda.gov/download-datasets (public domain). Prices come from the
BLS public API, which needs no key.
"""

import csv
import json
import sys
from pathlib import Path

import requests

from build import HERE, load_foods

NUTRIENTS = {"1008": "kcal", "1003": "protein", "1004": "fat", "1005": "carbs",
             "1079": "fiber", "1093": "sodium"}


def nutrition(folder, foods):
    wanted = {food["fdc"]: key for key, food in foods.items()}
    found = {key: {"per_100g": {}} for key in foods}
    with open(folder / "food.csv", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            if key := wanted.get(row["fdc_id"]):
                found[key].update(fdc_id=int(row["fdc_id"]), usda_name=row["description"])
    with open(folder / "food_nutrient.csv", encoding="utf-8") as f:
        for row in csv.DictReader(f):
            key = wanted.get(row["fdc_id"])
            if key and row["nutrient_id"] in NUTRIENTS:
                found[key]["per_100g"][NUTRIENTS[row["nutrient_id"]]] = float(row["amount"])
    return found


def prices(foods, year):
    series = sorted({f["bls"] for f in foods.values() if f["bls"]})
    body = {"seriesid": series, "startyear": str(year), "endyear": str(year)}
    reply = requests.post("https://api.bls.gov/publicAPI/v2/timeseries/data/",
                          json=body, timeout=60).json()
    if reply["status"] != "REQUEST_SUCCEEDED":
        raise SystemExit(f"BLS: {reply['message']}")
    out = {}
    for s in reply["Results"]["series"]:
        # The newest month comes first. "-" means BLS published no figure.
        latest = next((d for d in s["data"] if d["value"] != "-"), None)
        if latest:
            out[s["seriesID"]] = {"usd": float(latest["value"]),
                                  "month": f"{latest['year']}-{latest['period'][1:]}"}
    return out


if __name__ == "__main__":
    foods = load_foods()
    usda = nutrition(Path(sys.argv[1]), foods)
    missing = [k for k, v in usda.items() if "fdc_id" not in v]
    if missing:
        raise SystemExit(f"Not in the USDA download: {missing}")
    (HERE / "usda_nutrition.json").write_text(json.dumps(usda, indent=1, sort_keys=True) + "\n")
    (HERE / "bls_prices.json").write_text(json.dumps(prices(foods, 2026), indent=1) + "\n")
