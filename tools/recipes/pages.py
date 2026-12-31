"""Write a web page for every recipe into the built site.

    python tools/recipes/pages.py bb_app/build/web

The app draws to a canvas, so link previews and search engines only see the page
that loads it. Each recipe gets a copy of that page with its own title, photo,
ingredients and steps. The app then opens the recipe as usual.

All pages also name their release. web/service_worker.js uses it to keep the
files of one release together. And the security policy in vercel.json gets the
fingerprint of each script inside the pages, so that browsers run no other one.
"""

import base64
import hashlib
import json
import re
import sys
from html import escape
from pathlib import Path

import build

SITE = "https://bargainbyte-csun.vercel.app"


def replace(page, pattern, text):
    """Replace the only match of `pattern`. Fail when the page no longer has it."""
    page, count = re.subn(pattern, lambda _: text, page, flags=re.S)
    if count != 1:
        raise SystemExit(f"Found {count} matches for {pattern!r}, expected 1")
    return page


def grams(value):
    return f"{value} g"


def structured_data(recipe, url, image, credit):
    nutrition = recipe["nutrition"]
    data = {
        "@context": "https://schema.org",
        "@type": "Recipe",
        "name": recipe["name"],
        "description": recipe["summary"],
        "url": url,
        "author": {"@type": "Organization", "name": "BargainByte"},
        "recipeYield": f"{recipe['servings']} serving{'s' if recipe['servings'] > 1 else ''}",
        "prepTime": f"PT{recipe['prep']}M",
        "cookTime": f"PT{recipe['cook']}M",
        "totalTime": f"PT{total_minutes(recipe)}M",
        "recipeIngredient": [i["text"] for i in recipe["ingredients"]],
        "recipeInstructions": [{"@type": "HowToStep", "text": s["text"]} for s in recipe["steps"]],
        "estimatedCost": {"@type": "MonetaryAmount", "currency": "USD", "value": cost(recipe)},
        "nutrition": {
            "@type": "NutritionInformation",
            "servingSize": "1 serving",
            "calories": f"{nutrition['kcal']} calories",
            "proteinContent": grams(nutrition["protein"]),
            "carbohydrateContent": grams(nutrition["carbs"]),
            "fatContent": grams(nutrition["fat"]),
            "fiberContent": grams(nutrition["fiber"]),
            "sodiumContent": f"{nutrition['sodium']} mg",
        },
    }
    diets = [d for d in ("vegan", "vegetarian") if recipe[d]]
    if diets:
        data["suitableForDiet"] = [f"https://schema.org/{d.title()}Diet" for d in diets]
    if image:
        data["image"] = {"@type": "ImageObject", "url": image,
                         "caption": "A similar dish", "creditText": credit}
    # "<" could end the script element early.
    return json.dumps(data, ensure_ascii=False).replace("<", "\\u003c")


def total_minutes(recipe):
    return recipe["prep"] + recipe["cook"] + recipe["passive"]


def cost(recipe):
    return f"{recipe['cents'] / 100:.2f}"


def body(recipe):
    def items(texts):
        return "".join(f"<li>{escape(t)}</li>" for t in texts)

    labels = [a.replace("treenuts", "tree nuts") for a in recipe["allergens"]]
    contains = f"Contains: {', '.join(labels)}." if labels else "No major allergen in the listed ingredients."
    return f"""<main id="loading">
    <h1>{escape(recipe["name"])}</h1>
    <p>{escape(recipe["summary"])}</p>
    <p>About ${cost(recipe)} a serving, {total_minutes(recipe)} minutes,
      {recipe["nutrition"]["kcal"]} calories, {recipe["nutrition"]["protein"]} g protein.</p>
    <div class="bar" role="progressbar" aria-label="Loading BargainByte"></div>
    <h2>Ingredients</h2>
    <ul>{items(i["text"] for i in recipe["ingredients"])}</ul>
    <p>{contains} Read the labels if you have an allergy.</p>
    <h2>Steps</h2>
    <ol>{items(s["text"] for s in recipe["steps"])}</ol>
  </main>"""


def recipe_page(index, recipe, photo):
    url = f"{SITE}/recipes/{recipe['id']}"
    title = f"{recipe['name']} | BargainByte"
    about = f"{recipe['summary']} About ${cost(recipe)} a serving, {total_minutes(recipe)} minutes."
    image = f"{SITE}/assets/{photo['src']}" if photo else None

    page = replace(index, r"(?<=<title>).*?(?=</title>)", escape(title))
    page = replace(page, r'(?<=<link rel="canonical" href=")[^"]*', url)
    tags = {
        'name="description"': about,
        'property="og:type"': "article",
        'property="og:url"': url,
        'property="og:title"': recipe["name"],
        'property="og:description"': about,
    }
    if photo:
        tags |= {
            'property="og:image"': image,
            'property="og:image:width"': "640",
            'property="og:image:height"': "400",
            'property="og:image:alt"': f"A similar dish. Photo: {photo['credit']}",
        }
    for tag, value in tags.items():
        page = replace(page, rf'(?<=<meta {tag} content=")[^"]*', escape(value))
    page = replace(page, r'(?<=<script type="application/ld\+json">).*?(?=</script>)',
                   structured_data(recipe, url, image, photo.get("credit")))
    return replace(page, r'<main id="loading">.*?</main>', body(recipe))


def sitemap(recipes):
    pages = [f"{SITE}/", *(f"{SITE}/recipes/{r['id']}" for r in recipes)]
    urls = "\n".join(f"  <url><loc>{p}</loc></url>" for p in pages)
    return ('<?xml version="1.0" encoding="UTF-8"?>\n'
            f'<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n{urls}\n</urlset>\n')


def allow_scripts(policy, page):
    """Let the security policy run the scripts that are written inside `page`."""
    fingerprints = [
        base64.b64encode(hashlib.sha256(script.encode()).digest()).decode()
        for script in re.findall(r"<script>(.*?)</script>", page, flags=re.S)
    ]
    return replace(policy, r"(?<=script-src 'self' 'wasm-unsafe-eval')[^;]*",
                   "".join(f" 'sha256-{f}'" for f in fingerprints))


def release_name(site):
    """Changes when a file of the app changes. The pages themselves do not count."""
    digest = hashlib.sha256()
    for path in sorted(p for p in site.rglob("*") if p.is_file() and p.name != "index.html"):
        digest.update(path.relative_to(site).as_posix().encode())
        digest.update(path.read_bytes())
    return digest.hexdigest()[:12]


def main(site):
    recipes, _ = build.load_catalog()
    photos = build.read_json("photos.json")
    index = (site / "index.html").read_text(encoding="utf-8")
    settings = site / "vercel.json"
    settings.write_text(allow_scripts(settings.read_text(encoding="utf-8"), index), encoding="utf-8")
    index = replace(index, r'(?<=<meta name="release" content=")[^"]*', release_name(site))
    (site / "index.html").write_text(index, encoding="utf-8")
    for recipe in recipes:
        folder = site / "recipes" / recipe["id"]
        folder.mkdir(parents=True, exist_ok=True)
        page = recipe_page(index, recipe, photos.get(recipe["id"], {}))
        (folder / "index.html").write_text(page, encoding="utf-8")
    (site / "sitemap.xml").write_text(sitemap(recipes), encoding="utf-8")
    print(f"{len(recipes)} recipe pages")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    main(Path(sys.argv[1]))
