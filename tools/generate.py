"""Generate a deterministic, unique-solution puzzle bank. Python 3.11+."""
import itertools
import json
import math
import random
from functools import cache
from pathlib import Path

rng = random.Random(318)
bank = Path(__file__).resolve().parents[1] / "game" / "bank.json"


def clues(v):
    if len(v) == 1:
        return {str(v[0]): True}
    ops = [str(sum(v)) + "+", str(math.prod(v)) + "×"]
    if len(v) == 2:
        a, b = sorted(v)
        ops.append(str(b-a) + "−")
        if b % a == 0:
            ops.append(str(b//a) + "÷")
    return ops


def make(n, level):
    def perm():
        return rng.sample(range(n), n)
    rows, cols, nums = perm(), perm(), perm()
    sol = [nums[(r+c) % n]+1 for r in rows for c in cols]
    free = set(range(n*n))
    cages = []
    while free:
        cells = [min(free)]
        free.remove(cells[0])
        length = rng.choices([1, 2, 3], [20-level*5, 65, 5+level*10])[0]
        while len(cells) < length:
            near = sorted({j for i in cells for j in [i-1,i+1,i-n,i+n]
                           if j in free and (i//n == j//n or i%n == j%n)})
            if not near:
                break
            cells.append(rng.choice(near))
            free.remove(cells[-1])
        cells.sort()
        choices = list(clues([sol[i] for i in cells]))
        if n >= 7:
            choices = [c for c in choices if not c.endswith("×")
                       or (len(cells) == 2 and int(c[:-1]) <= 48)]
        cages.append([rng.choice(choices), cells])
    return [sol, cages]


@cache
def options(n, length, clue, pairs):
    return [v for v in itertools.product(range(1,n+1), repeat=length)
            if clue in clues(v) and all(v[a] != v[b] for a,b in pairs)]


def score(n, puzzle):
    sol, cages = puzzle
    groups = []
    for clue, cells in cages:
        pairs = tuple((a,b) for a,i in enumerate(cells) for b,j in enumerate(cells[:a])
                      if i//n == j//n or i%n == j%n)
        opts = options(n,len(cells),clue,pairs)
        assert tuple(sol[i] for i in cells) in opts
        groups.append((cells, opts))
    rows, cols = [0]*n, [0]*n
    visits = 0

    def count(todo):
        nonlocal visits
        visits += 1
        if visits > 500:
            return 2  # reject expensive puzzles even if they might be unique
        if not todo:
            return 1
        best, choices = None, None
        for k in todo:
            cells, opts = groups[k]
            masks = [rows[i//n] | cols[i%n] for i in cells]
            viable = [v for v in opts if all(not m & (1 << d) for m,d in zip(masks,v))]
            if not viable:
                return 0
            if choices is None or len(viable) < len(choices):
                best, choices = k, viable
                if len(choices) == 1:
                    break
        cells = groups[best][0]
        total = 0
        for v in choices:
            for i,d in zip(cells,v):
                rows[i//n] |= 1 << d
                cols[i%n] |= 1 << d
            total += count(todo - {best})
            for i,d in zip(cells,v):
                rows[i//n] ^= 1 << d
                cols[i%n] ^= 1 << d
            if total >= 2:
                break
        return total

    if count(set(range(len(groups)))) == 1:
        return (sum(len(c)*math.log2(len(o)) for c,o in groups)
                + 4*math.log2(visits-len(groups)))


if __name__ == "__main__":
    result = {}
    for n, size in [(3,500),(4,1500),(5,1500),(6,1500)]:
        unique = {}
        while len(unique) < size:
            p = make(n,rng.randrange(5))
            key = str(p[1])
            if key in unique or sum(len(c)==1 for _,c in p[1]) > n:
                continue
            rating = score(n,p)
            if rating is not None:
                unique[key] = (rating,p)
        ranked = [p for _,p in sorted(unique.values(),key=lambda x:x[0])]
        for level in range(5):
            part = ranked[level*size//5:(level+1)*size//5]
            rng.shuffle(part)
            result[f"{n}-{level}"] = part
        print(n,size,flush=True)
    bank.write_text(json.dumps(result,ensure_ascii=False,separators=(',',':')),encoding="utf8")

