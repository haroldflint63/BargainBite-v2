"""Train and compare ways to rank meals, and export the one the app uses.

    python tools/ml/train.py <weather.json> <sunlight.json> [--mlflow DIR]

The weather and sunlight are real: a year of hourly values for the campus from
Open-Meteo. The students and their choices are SYNTHETIC. They come from the
`Student` rules below, because BargainByte has no users to learn from. The
scores show whether a method can recover those rules. They say nothing about
how well it would predict real students.
"""
import json
import re
import sys
from datetime import datetime
from pathlib import Path

import numpy as np
from sklearn.ensemble import HistGradientBoostingClassifier
from sklearn.linear_model import LogisticRegression

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
sys.path.insert(0, str(ROOT / "tools/recipes"))
import build as recipes_build  # noqa: E402

SEED = 20261229
STUDENTS, MEALS_EACH, OPTIONS = 600, 12, 12

# Keep SHIPPED and `features()` the same as lib/v2/recommend/features.dart.
# test/ranking_model_test.dart checks them against each other.
FEATURES = [
    "price", "protein", "energy", "time", "walk", "bad_weather_walk", "sunny_hot_walk",
    "warm_meal_when_cold", "cold_meal_when_hot", "saved", "eaten_lately", "cooked",
    "protein_goal", "price_goal",
]
WEATHER = ["bad_weather_walk", "sunny_hot_walk", "warm_meal_when_cold", "cold_meal_when_hot"]
SATELLITE = ["sunny_hot_walk"]
# The satellite feature did not improve the ranking (see report.json), so the
# app does without it.
SHIPPED = [name for name in FEATURES if name not in SATELLITE]


def clip(x, low, high):
    return max(low, min(high, x))


def features(o, s):
    """Numbers that describe option `o` in situation `s`."""
    price = clip(o["price"] / max(s["meal_budget"], 1), 0, 3)
    protein = min(o["protein"], 60) / 25
    walk = o["walk"] / 10
    return [
        price, protein, min(o["calories"], 1000) / 600,
        clip(o["minutes"] / max(s["minutes_free"], 5), 0, 2),
        walk, walk * s["bad_weather"],
        walk * s["direct_sun"] / 800 * clip((s["feels_like"] - 75) / 20, 0, 1),
        (o["warm"] is True) * clip((60 - s["feels_like"]) / 20, 0, 1),
        (o["warm"] is False) * clip((s["feels_like"] - 80) / 20, 0, 1),
        float(o["saved"]), min(o["eaten_lately"], 3) / 3, float(o["cooked"]),
        protein * (s["goal"] == "highProtein"), price * (s["goal"] == "cheapest"),
    ]


class Student:
    """A made-up student. The curved parts keep a linear model from being exact."""

    def __init__(self, rng):
        self.goal = rng.choice(["balanced", "cheapest", "highProtein"])
        self.price = rng.normal(1.6, .4)
        self.protein = rng.normal(.7, .25)
        self.walk = rng.normal(.8, .3)
        self.heat = rng.normal(1.4, .4)
        self.cook = rng.normal(.2, .8)

    def utility(self, f):
        f = dict(zip(FEATURES, f))
        return (-self.price * f["price"] - 1.2 * max(f["price"] - 1, 0) ** 2
                + self.protein * np.sqrt(f["protein"]) * 1.4 + .3 * f["energy"]
                - .5 * f["time"] - 2.5 * max(f["time"] - 1, 0)
                - self.walk * f["walk"] - 1.3 * f["bad_weather_walk"]
                - self.heat * f["sunny_hot_walk"] + .7 * f["warm_meal_when_cold"]
                + .7 * f["cold_meal_when_hot"] + .9 * f["saved"] - 1.1 * f["eaten_lately"]
                + self.cook * f["cooked"] + .8 * f["protein_goal"] - .9 * f["price_goal"])


def load_options():
    recipes, *_ = recipes_build.load_catalog()
    heat = {"microwave", "kettle", "stovetop", "oven", "airFryer", "riceCooker"}
    options = [dict(id=r["id"], price=r["cents"] / 100, protein=r["nutrition"]["protein"],
                    calories=r["nutrition"]["kcal"],
                    minutes=r["prep"] + r["cook"] + (r["passive"] if r["passive"] < 240 else 0),
                    warm=any(heat & set(g) for g in r["required"]), cooked=True, meals=r["meals"])
               for r in recipes]
    # The app's example menu items. Whether they are served warm is not listed.
    text = (ROOT / "bb_app/lib/v2/data/sample_data.dart").read_text()
    for block in text.split("    Deal(")[1:]:
        number = lambda name: float(re.search(rf"\b{name}: ([\d.]+)", block)[1])
        options.append(dict(id=re.search(r"id: '(\w+)'", block)[1], price=number("price"),
                            protein=number("proteinGrams"), calories=number("calories"),
                            minutes=10, warm=None, cooked=False, meals=None))
    return options


def load_weather(weather_path, sun_path):
    weather = json.loads(Path(weather_path).read_text())["hourly"]
    sun = json.loads(Path(sun_path).read_text())["hourly"]
    direct = dict(zip(sun["time"], sun["direct_radiation"]))
    hours = []
    for t, feels, rain, wind in zip(weather["time"], weather["apparent_temperature"],
                                    weather["precipitation"], weather["wind_speed_10m"]):
        hour = datetime.fromisoformat(t).hour
        if 7 <= hour <= 20 and direct.get(t) is not None and feels is not None:
            hours.append(dict(hour=hour, feels_like=feels, direct_sun=direct[t],
                              bad_weather=max(float(rain >= .2), clip((feels - 90) / 13, 0, 1),
                                              clip((45 - feels) / 15, 0, 1))))
    return hours


def simulate(rng, options, weather):
    """Rows of (features, chosen) for each student and each meal."""
    x, y, student_of, prices, walks = [], [], [], [], []
    for n in range(STUDENTS):
        student = Student(rng)
        saved = set(rng.choice(len(options), 8, replace=False))
        eaten = {}
        for _ in range(MEALS_EACH):
            w = weather[rng.integers(len(weather))]
            meal = "breakfast" if w["hour"] < 11 else "lunch" if w["hour"] < 15 else "snack" if w["hour"] < 17 else "dinner"
            s = dict(w, goal=student.goal, meal_budget=rng.uniform(2.5, 9),
                     minutes_free=float(rng.choice([20, 30, 45, 60, 90, 180])))
            pool = [i for i, o in enumerate(options) if o["meals"] is None or meal in o["meals"]]
            rows = []
            for i in rng.choice(pool, OPTIONS, replace=False):
                o = options[i]
                rows.append((i, features(dict(o, walk=rng.integers(1, 21), saved=i in saved,
                                              eaten_lately=eaten.get(i, 0)), s)))
            f = np.array([r[1] for r in rows])
            noisy = np.array([student.utility(r) for r in f]) + rng.gumbel(size=OPTIONS)
            pick = int(noisy.argmax())
            eaten[rows[pick][0]] = eaten.get(rows[pick][0], 0) + 1
            x.append(f)
            y.append(pick)
            student_of.append(n)
            prices.append([options[r[0]]["price"] for r in rows])
            walks.append(f[:, FEATURES.index("walk")])
    return np.array(x), np.array(y), np.array(student_of), np.array(prices), np.array(walks)


def fit_choice_model(x, y, l2=1e-3, steps=400):
    """A conditional logit: P(option) = softmax(weights * features)."""
    w = np.zeros(x.shape[2])
    m = v = np.zeros_like(w)
    chosen = x[np.arange(len(y)), y]
    for t in range(1, steps + 1):
        p = np.exp((s := x @ w) - s.max(1, keepdims=True))
        p /= p.sum(1, keepdims=True)
        g = (np.einsum("ij,ijk->ik", p, x) - chosen).mean(0) + l2 * w
        m, v = .9 * m + .1 * g, .999 * v + .001 * g * g
        w = w - .05 * (m / (1 - .9 ** t)) / (np.sqrt(v / (1 - .999 ** t)) + 1e-8)
    return w


def hits(scores, y):
    """Top-1 hit, top-3 hit and reciprocal rank, for each meal."""
    rank = (scores > scores[np.arange(len(y)), y][:, None]).sum(1) + 1
    return np.stack([rank == 1, rank <= 3, 1 / rank], 1).astype(float)


def summary(h, students, rng):
    """Means, with a 95% interval for top-1 from resampling whole students."""
    ids = np.unique(students)
    by = np.array([h[students == i, 0].mean() for i in ids])
    boot = [by[rng.integers(len(by), size=len(by))].mean() for _ in range(1000)]
    low, high = np.percentile(boot, [2.5, 97.5])
    return dict(top1=round(h[:, 0].mean(), 3), top1_low=round(low, 3), top1_high=round(high, 3),
                top3=round(h[:, 1].mean(), 3), mrr=round(h[:, 2].mean(), 3))


def main():
    rng = np.random.default_rng(SEED)
    options, weather = load_options(), load_weather(sys.argv[1], sys.argv[2])
    x, y, who, prices, walks = simulate(rng, options, weather)
    test = who >= STUDENTS * .8  # Students the models have never seen.
    xt, yt, xs, ys, ws = x[~test], y[~test], x[test], y[test], who[test]
    flat = xt.reshape(-1, len(FEATURES))
    label = (np.arange(OPTIONS) == yt[:, None]).astype(int).ravel()
    col = {name: i for i, name in enumerate(FEATURES)}

    def columns(names):
        return [col[name] for name in names]

    def choice_model(names):
        keep = columns(names)
        return xs[:, :, keep] @ fit_choice_model(xt[:, :, keep], yt)

    shipped = columns(SHIPPED)
    weights = fit_choice_model(xt[:, :, shipped], yt)
    trees = HistGradientBoostingClassifier(max_iter=150, learning_rate=.06, random_state=SEED).fit(flat, label)
    logit = LogisticRegression(max_iter=500).fit(flat, label)
    import lightgbm as lgb
    ranker = lgb.LGBMRanker(n_estimators=150, learning_rate=.06, num_leaves=15, random_state=SEED,
                            deterministic=True, force_row_wise=True, verbose=-1)
    ranker.fit(flat, label, group=[OPTIONS] * len(yt))
    predict = lambda f: f(xs.reshape(-1, len(FEATURES))).reshape(len(ys), OPTIONS)

    scores = {
        "Random order": rng.random(xs.shape[:2]),
        "Cheapest first": -prices[test],
        "Nearest first": -walks[test],
        "Old planner formula": (xs[:, :, col["protein"]] * 2.5 - prices[test]
                                - xs[:, :, col["time"]] * 2),
        "Logistic regression": predict(lambda f: logit.decision_function(f)),
        "Gradient boosting": predict(lambda f: trees.predict_proba(f)[:, 1]),
        "LightGBM ranker": predict(ranker.predict),
        "Choice model (in the app)": xs[:, :, shipped] @ weights,
        "Choice model with satellite sunlight": choice_model(FEATURES),
        "Choice model without weather": choice_model([n for n in FEATURES if n not in WEATHER]),
    }
    results = {name: summary(hits(s, ys), ws, rng) for name, s in scores.items()}
    # The satellite feature is zero on most days, so also look only at hot, sunny ones.
    hot = xs[:, :, col["sunny_hot_walk"]].max(1) > .15
    hot_results = {name: summary(hits(scores[name][hot], ys[hot]), ws[hot], rng)
                   for name in ("Choice model (in the app)", "Choice model with satellite sunlight")}

    import shap
    sample = xs.reshape(-1, len(FEATURES))[:3000]
    importance = np.abs(shap.TreeExplainer(ranker).shap_values(sample)).mean(0)

    baseline = flat.mean(0)[shipped]
    report = dict(
        data="Synthetic students and choices, with real campus weather",
        seed=SEED, train_choices=len(yt), test_choices=len(ys), test_students=int(len(set(ws))),
        options_per_choice=OPTIONS, hot_sunny_test_choices=int(hot.sum()),
        results=results, hot_sunny_results=hot_results,
        shap_mean_abs={k: round(float(v), 3) for k, v in zip(FEATURES, importance)},
        weights={k: round(float(v), 4) for k, v in zip(SHIPPED, weights)})
    (HERE / "report.json").write_text(json.dumps(report, indent=1) + "\n")

    dart = ["// Generated by tools/ml/train.py. Do not edit by hand.",
            "// Fitted to synthetic choices. See docs/model-card.md.", "// dart format off", "",
            "/// Weight of each feature, and its average in the training data.",
            "const rankingWeights = <String, ({double weight, double mean})>{"]
    dart += [f"  '{n}': (weight: {w:.4f}, mean: {b:.4f})," for n, w, b in zip(SHIPPED, weights, baseline)]
    (ROOT / "bb_app/lib/v2/recommend/ranking_weights.g.dart").write_text("\n".join(dart + ["};", ""]))

    # Cases for the Dart test, so both languages compute the same features.
    cases = []
    for _ in range(40):
        o = dict(options[rng.integers(len(options))], walk=int(rng.integers(0, 21)),
                 saved=bool(rng.random() < .3), eaten_lately=int(rng.integers(0, 5)))
        s = dict(weather[rng.integers(len(weather))], goal=str(rng.choice(["balanced", "cheapest", "highProtein"])),
                 meal_budget=round(rng.uniform(.5, 9), 2), minutes_free=int(rng.choice([0, 20, 45, 180])))
        f = [features(o, s)[i] for i in shipped]
        cases.append(dict(option={k: o[k] for k in ("price", "protein", "calories", "minutes", "warm", "cooked",
                                                    "walk", "saved", "eaten_lately")},
                          situation=s, features=[round(v, 6) for v in f],
                          score=round(float(np.dot(f, np.round(weights, 4))), 5)))
    out = ROOT / "bb_app/test/fixtures/ranking_cases.json"
    out.parent.mkdir(exist_ok=True)
    out.write_text(json.dumps(dict(features=SHIPPED, cases=cases)) + "\n")

    if "--mlflow" in sys.argv:
        import mlflow
        mlflow.set_tracking_uri("sqlite:///" + str(Path(sys.argv[sys.argv.index("--mlflow") + 1]).resolve() / "mlflow.db"))
        mlflow.set_experiment("meal-ranking")
        for name, r in results.items():
            with mlflow.start_run(run_name=name):
                mlflow.log_params(dict(method=name, seed=SEED, train_choices=len(yt), data="synthetic"))
                mlflow.log_metrics(r)
    for name, r in list(results.items()) + [("HOT " + k, v) for k, v in hot_results.items()]:
        print(f"{name:45} top1 {r['top1']:.3f} ({r['top1_low']:.3f}-{r['top1_high']:.3f}) top3 {r['top3']:.3f} mrr {r['mrr']:.3f}")
    print("hot choices", hot.sum(), "| weights", report["weights"])


if __name__ == "__main__":
    main()
