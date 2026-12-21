"""Rank verified traces within a size. Never rewrite puzzle IDs or the bank."""
import collections
import hashlib
import json
from pathlib import Path

root = Path(__file__).resolve().parents[1]
bank = json.loads((root / "game/bank.json").read_text(encoding="utf8"))
ratings = json.loads((root / "build/ratings.json").read_text(encoding="utf8"))
index = {}
quality = {}
rows = collections.defaultdict(list)
layouts = {}


def layout_key(n, cages):
    """Group rotations and reflections by cage boundaries, ignoring clue values."""
    variants = []
    for swap in (True,False):
        for flip_r in (True,False):
            for flip_c in (True,False):
                def transform(i):
                    r,c = divmod(i,n)
                    if swap: r,c = c,r
                    return (n-1-r if flip_r else r)*n + (n-1-c if flip_c else c)
                variants.append(sorted(sorted(transform(i) for i in cells) for _,cells in cages))
    return hashlib.sha256(str(min(variants)).encode()).hexdigest()[:16]


for group, puzzles in bank.items():
    size, previous = map(int,group.split("-"))
    for i, (solution, cages) in enumerate(puzzles):
        key = f"{group}/{i}"
        layouts[key] = layout_key(size,cages)
        peak, effort, counts, stuck = ratings[key]
        if stuck:
            raise ValueError(f"{key} requires an unproved step, review before publishing")
        direct = counts.get("line_single",0)
        steps = sum(counts.values())
        repetitive = direct / steps >= .8
        quality[key] = {"no_assumption":peak < 4,"repetitive":repetitive,
                        "rules":counts,"peak":peak,"effort":effort}
        score = (peak, effort, -direct, sum(len(c)**2 for _,c in cages))
        rows[size].append((score,key,previous))
assert len(quality) == len(ratings)
for n, entries in sorted(rows.items()):
    entries.sort()
    for j, (_,key,previous) in enumerate(entries):
        level = previous if n >= 7 else j*5//len(entries)
        quality[key].update(level=level,changed_by=level-previous)
        index.setdefault(f"{n}-{level}",[]).append(key)
    print(n,collections.Counter(item[0][0] for item in entries))
index["assumptions"] = [k for k,q in quality.items() if not q["no_assumption"]]
# Compact equivalents and prefer more varied solving paths during quick play.
layout_ids = {}
index["layouts"] = {k:layout_ids.setdefault(v,len(layout_ids)) for k,v in layouts.items()}
index["repetitive"] = {k:True for k,q in quality.items() if q["repetitive"]}
index["practice"] = [k for k,q in quality.items() if 2 <= q["peak"] <= 3 and not q["repetitive"]]
# Stable per-puzzle technique labels and variety-aware browsing. Keep historical level IDs intact.
techniques = {key: list(q["rules"]) for key,q in quality.items()}
(root/"game/data/skills.json").write_text(json.dumps(techniques,separators=(",",":")),encoding="utf8")
print("assumptions",len(index["assumptions"]),"practice",len(index["practice"]))
(root/"build/quality.json").write_text(json.dumps(quality,indent=1),encoding="utf8")
(root/"game/order.json").write_text(json.dumps(index),encoding="utf8")

