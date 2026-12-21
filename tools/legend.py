"""Append missing large grids without touching historical puzzle IDs."""
import json
from generate import bank, make, rng, score


def large_grids(n, seed, rejected):
    rng.seed(seed)
    rows = []
    layouts = set()
    while len(rows) < 100 + len(rejected):
        puzzle = make(n, rng.randrange(1, 4))
        cages = puzzle[1]
        shape = tuple(tuple(cells) for _, cells in cages)
        if shape in layouts or not n-4 <= sum(len(c) == 1 for _, c in cages) <= n+1:
            continue
        if score(n, puzzle) is None:
            continue
        layouts.add(shape)
        rows.append(puzzle)
        if len(rows) % 10 == 0:
            print(len(rows), flush=True)
    # The client could not prove these candidates within its hint budget.
    return [row for i, row in enumerate(rows) if i not in rejected]


if __name__ == "__main__":
    groups = json.loads(bank.read_text(encoding="utf8"))
    for n, key, seed, rejected in [(7,"7-4",704,()), (8,"8-5",805,()), (9,"9-5",905,(21,42))]:
        if key not in groups:
            groups[key] = large_grids(n,seed,rejected)
    bank.write_text(json.dumps(groups, ensure_ascii=False, separators=(",", ":")), encoding="utf8")
