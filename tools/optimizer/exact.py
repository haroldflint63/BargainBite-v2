"""Solve the budget planner's test cases exactly, with OR-Tools CP-SAT.

    cd bb_app
    WRITE_PROBLEMS=/tmp/problems.json flutter test test/budget_planner_test.dart
    python ../tools/optimizer/exact.py /tmp/problems.json

The app plans in the browser with a fast search that has no guarantee. This
gives the lowest possible bill for the same cases, so a test can measure the gap.
"""

import json
import sys
from pathlib import Path

from ortools.sat.python import cp_model

OUT = Path(__file__).resolve().parents[2] / "bb_app/test/fixtures/budget_exact.json"
SCALE = 100  # grams to whole hundredths of a gram
SECONDS = 25


def solve(p):
    m = cp_model.CpModel()
    pick = {(i, meal): m.new_int_var(0, p["days"], "")
            for i, r in enumerate(p["recipes"]) for meal in p["meals"] if meal in r["meals"]}
    for meal in p["meals"]:
        m.add(sum(v for (_, at), v in pick.items() if at == meal) == p["days"])
    need, protein, calories = [[] for _ in p["foods"]], [], []
    for i, r in enumerate(p["recipes"]):
        count = sum(v for (j, _), v in pick.items() if j == i)
        m.add(count <= p["repeats"])
        batches = m.new_int_var(0, p["repeats"], "")
        m.add(batches * r["servings"] >= count)
        protein.append(count * r["protein"])
        calories.append(count * r["calories"])
        for food, grams in r["uses"]:
            need[food].append(batches * round(grams * SCALE))
    m.add(sum(protein) >= p["protein"])
    m.add(sum(calories) >= p["calories"])
    bill = []
    for (grams, cents), parts in zip(p["foods"], need):
        packs = m.new_int_var(0, 200, "")
        # The app forgives a hundredth of a gram, so this does too.
        m.add(packs * round(grams * SCALE) >= sum(parts) - 1)
        bill.append(packs * round(cents))
    m.minimize(sum(bill))
    solver = cp_model.CpSolver()
    solver.parameters.max_time_in_seconds = SECONDS
    solver.parameters.num_workers = 4
    status = solver.solve(m)
    if status == cp_model.INFEASIBLE:
        return {"cents": None, "proven": True}
    return {"cents": round(solver.best_objective_bound if status != cp_model.OPTIMAL else solver.objective_value),
            "best_found": round(solver.objective_value), "proven": status == cp_model.OPTIMAL}


if __name__ == "__main__":
    problems = json.loads(Path(sys.argv[1]).read_text())
    results = {}
    for name, problem in problems.items():
        results[name] = solve(problem)
        print(name, results[name], flush=True)
    out = Path(sys.argv[2]) if len(sys.argv) > 2 else OUT
    out.write_text(json.dumps(results, indent=1) + "\n")
