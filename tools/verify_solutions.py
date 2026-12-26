"""Independent, offline uniqueness check for the arithmetic Latin squares."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from pathlib import Path

import ortools
from ortools.sat.python import cp_model

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
CACHE = BUILD / "cp-solutions.json"


def puzzles():
    bank = json.loads((ROOT / "game/bank.json").read_text(encoding="utf8"))
    return {f"{group}/{i}": (int(group.split("-")[0]), answer, cages)
            for group, rows in bank.items() for i, (answer, cages) in enumerate(rows)}


def solve(n, cages):
    """Construct the model without the answer, notes, or any game solver code."""
    model = cp_model.CpModel()
    cells = [model.new_int_var(1, n, f"cell{i}") for i in range(n*n)]
    for i in range(n):
        model.add_all_different(cells[i*n:(i+1)*n])
        model.add_all_different(cells[i::n])
    if sorted(i for _, group in cages for i in group) != list(range(n*n)):
        raise ValueError("invalid cage coverage")
    for clue, group in cages:
        variables = [cells[i] for i in group]
        if len(group) == 1:
            model.add(variables[0] == int(clue))
            continue
        target, op = int(clue[:-1]), clue[-1]
        if op == "+":
            model.add(sum(variables) == target)
        elif op == "×":
            model.add_multiplication_equality(target, variables)
        elif op == "−" and len(group) == 2:
            model.add_abs_equality(target, variables[0] - variables[1])
        elif op == "÷" and len(group) == 2:
            # Exact quotient, in either order. Integer division could round down.
            pairs = [(a, b) for a in range(1, n+1) for b in range(1, n+1)
                     if max(a, b) == target * min(a, b)]
            model.add_allowed_assignments(variables, pairs)
        else:
            raise ValueError(f"unsupported cage {clue} {group}")

    solver = cp_model.CpSolver()
    solver.parameters.num_workers = 1
    solver.parameters.max_time_in_seconds = 15
    status = solver.solve(model)
    if status not in (cp_model.OPTIMAL, cp_model.FEASIBLE):
        raise ValueError(f"no solution established ({status.name})")
    first = [solver.value(x) for x in cells]
    model.add_forbidden_assignments(cells, [first])
    status = solver.solve(model)
    if status in (cp_model.OPTIMAL, cp_model.FEASIBLE):
        raise ValueError("multiple solutions")
    if status != cp_model.INFEASIBLE:
        raise ValueError(f"uniqueness not established ({status.name})")
    return first


def verified(bank, workers=4):
    BUILD.mkdir(exist_ok=True)
    cache = json.loads(CACHE.read_text()) if CACHE.exists() else {}
    version = hashlib.sha256(Path(__file__).read_bytes() + ortools.__version__.encode()).hexdigest()
    pending = {}
    for key, (n, answer, cages) in bank.items():
        signature = hashlib.sha256(json.dumps([version, n, cages]).encode()).hexdigest()
        if cache.get(key, {}).get("signature") != signature:
            pending[key] = signature

    def check(key):
        n, _, cages = bank[key]
        try:
            return key, solve(n, cages)
        except ValueError as error:
            raise ValueError(f"{key}: {error}") from error

    def checkpoint():
        tmp = CACHE.with_suffix(".tmp")
        tmp.write_text(json.dumps(cache, separators=(",", ":")), encoding="utf8")
        tmp.replace(CACHE)

    print(f"CP-SAT: {len(pending)} new, {len(bank)-len(pending)} cached", flush=True)
    if pending:
        with ThreadPoolExecutor(max_workers=workers) as pool:
            for count, (key, digits) in enumerate(pool.map(check, pending), 1):
                cache[key] = {"signature": pending[key], "digits": digits}
                if count % 500 == 0:
                    checkpoint()
                    print(f"Verified {count}/{len(pending)}", flush=True)
        checkpoint()
    for key, (_, answer, _) in bank.items():
        if cache[key]["digits"] != answer:
            raise ValueError(f"{key}: independent solution differs from bank")
    return {key: cache[key]["digits"] for key in bank}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("keys", nargs="*", help="Puzzle IDs, default all")
    args = parser.parse_args()
    bank = puzzles()
    results = verified({k: bank[k] for k in args.keys} if args.keys else bank)
    print(f"PASS {len(results)} unique solutions match the bank")
