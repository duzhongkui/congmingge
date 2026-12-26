"""Verify live game edits against CP-SAT and flag hard-to-explain paths."""
import argparse
import collections
import concurrent.futures
import hashlib
import json
from pathlib import Path
import subprocess
import tempfile

from verify import ENGINE, ROOT, BUILD
from verify_solutions import puzzles, verified

REPORT = BUILD / "hint-audit.json"
SOURCES = ("game/reasoner.gd", "game/round.gd", "game/hints/next_move.gd",
           "tools/hint_paths.gd", "tools/hint_audit.py")


def evaluate(key, moves, done, solution):
    counts = collections.Counter()
    chain = longest = splits = effort = bounds = bridges = trials = 0
    for index, (kind, cell, result, changes, cases, sources, nodes, bound, bridge) in enumerate(moves):
        counts[kind] += 1
        if result:
            if solution[cell] != result:
                raise ValueError(f"{key} step {index+1}: invalid placement {cell}={result}")
            chain = 0
        elif kind in ("correct", "review_notes", "clean_notes"):
            raise ValueError(f"{key} step {index+1}: unexpected correction {kind}")
        elif kind != "complete_notes":
            for pos, removed in changes.items():
                if solution[int(pos)] in removed:
                    raise ValueError(f"{key} step {index+1}: removed solution at {pos}")
            chain += 1
            longest = max(chain, longest)
        bounds += bound
        bridges += bridge
        splits += bool(cases)
        trials += nodes
        effort += 1 + (0 if result else min(sources, 9)) + 3*nodes

    # Heuristic review flags, never a basis for unlocking or relabeling a puzzle.
    flags = []
    if not done:
        flags.append("stalled")
    if splits:
        flags.append("branches")
    if longest >= 6:
        flags.append("long_chain")
    return dict(finished=done, moves=len(moves), rules=dict(counts), max_eliminations=longest,
                splits=splits, trials=trials, bounds=bounds, bridges=bridges,
                effort=effort, flags=flags)


def run_batch(keys):
    with tempfile.TemporaryDirectory(dir=BUILD) as folder:
        source = Path(folder) / "ids.json"
        result = Path(folder) / "paths.jsonl"
        source.write_text(json.dumps(keys), encoding="utf8")
        proc = subprocess.run([ENGINE, "--headless", "--path", "game", "--script",
                               "../tools/hint_paths.gd", "--", str(source), str(result)],
                              cwd=ROOT, timeout=300, capture_output=True)
        log = (proc.stdout + proc.stderr).decode("utf8", errors="replace")
        if proc.returncode or "ERROR:" in log or "PASS paths" not in log:
            raise RuntimeError(log[:2200])
        rows = [json.loads(line) for line in result.read_text(encoding="utf8").splitlines()]
        if [r[0] for r in rows] != keys:
            raise ValueError("Incomplete hint trace")
        return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("keys", nargs="*", help="Optional puzzle IDs, default all")
    parser.add_argument("--jobs", type=int, default=4)
    args = parser.parse_args()
    bank = puzzles()
    keys = args.keys or list(bank)
    missing = set(keys) - bank.keys()
    if missing:
        parser.error(f"Unknown puzzle IDs: {sorted(missing)}")
    solutions = verified({key: bank[key] for key in keys})
    version = hashlib.sha256(subprocess.check_output([ENGINE, "--version"]))
    for path in SOURCES:
        version.update((ROOT / path).read_bytes())
    version = version.hexdigest()
    cache = json.loads(REPORT.read_text()) if REPORT.exists() else {}
    signatures = {k: hashlib.sha256(json.dumps([version, bank[k]]).encode()).hexdigest() for k in bank}
    cache = {k: item for k, item in cache.items() if signatures.get(k) == item["signature"]}
    pending = [key for key in keys if key not in cache]
    print(f"Paths: {len(pending)} new, {len(keys)-len(pending)} cached", flush=True)
    if pending:
        groups = [pending[i:i+50] for i in range(0, len(pending), 50)]
        with concurrent.futures.ThreadPoolExecutor(max_workers=args.jobs) as pool:
            futures = [pool.submit(run_batch, batch) for batch in groups]
            for index, future in enumerate(concurrent.futures.as_completed(futures), 1):
                for k, moves, done in future.result():
                    cache[k] = dict(signature=signatures[k], **evaluate(k, moves, done, solutions[k]))
                if index % 8 == 0 or index == len(groups):
                    tmp = REPORT.with_suffix(".tmp")
                    tmp.write_text(json.dumps(cache, sort_keys=True, indent=1), encoding="utf8")
                    tmp.replace(REPORT)
                    print(f"Checked {index}/{len(groups)} batches", flush=True)
    stats = collections.Counter(flag for k in keys for flag in cache[k]["flags"])
    print(len(keys), "puzzles,", sum(cache[k]["moves"] for k in keys), "hints,", dict(stats))
    stalled = [k for k in keys if not cache[k]["finished"]]
    if stalled:
        raise SystemExit("Incomplete paths: " + ", ".join(stalled))


if __name__ == "__main__":
    main()
