"""Run focused checks or explicitly rebuild the puzzle index, never both implicitly."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
ENGINE = os.environ.get("GODOT_BIN", r"E:\DevTools\Godot\Godot_v4.8-stable_win64_console.exe")
JIANGNAN_TESTS = ("jiangnan", "south_audio", "south_keepsakes", "river_swim", "screen_edges")
SUITES = {
    "prairie": ("prairie", "themes", "screen_edges"),
    "ui": ("prairie", "experience", "teaching", "region_bubble", "dev", "backup_files", "play", "themes", "collectibles", "showcase", "sky", "hub", "credits", *JIANGNAN_TESTS),
    "jiangnan": JIANGNAN_TESTS,
    "hints": ("single_moves", "trial_hints", "notes", "lessons", "hint_text", "hint_board", "play", "growth"),
    "growth": ("growth", "hub", "lessons"),
    "rules": ("round", "reasoner"),
}
MARKERS = {
    "prairie": "PASS Prairie scenes, album, touch, trail and audio isolation",
    "teaching": "PASS Teaching controls",
    "region_bubble": "PASS region bubble",
    "experience": "PASS in-game guide", "dev": "DEV & backups OK", "play": "PASS bilingual play", "themes": "PASS themes", "sky": "PASS fixed levels",
    "notes": "PASS Protected notes", "single_moves": "PASS Single moves",
    "showcase": "PASS Snapshots",
    "collectibles": "PASS Collectibles",
    "hub": "PASS hub", "growth": "PASS 100 achievements", "round": "PASS 5300",
    "lessons": "PASS 32 bilingual lessons", "reasoner": "PASS reordered play 5300",
    "hint_text": "PASS Hint text", "hint_board": "PASS Hint coordinates",
    "trial_hints": "PASS Trial hints", "backup_files": "PASS Backup files",
    "jiangnan": "PASS Jiangnan scroll",
    "credits": "PASS Credits",
    "river_swim": "PASS River swim",
    "screen_edges": "PASS Safe edges and artwork proportions",
    "south_audio": "PASS Jiangnan score, ambient loops, settings, time and playback",
    "south_keepsakes": "PASS Jiangnan journal and four keepsake families",
}
RULES = ("game/bank.json", "game/round.gd", "game/reasoner.gd", "game/locale.gd")
INDEX = ("game/order.json", "game/data/skills.json", "build/quality.json",
         "build/ratings.json", "build/traces.jsonl")


def fingerprint(files):
    return {name: hashlib.sha256((ROOT / name).read_bytes()).hexdigest()
            if (ROOT / name).is_file() else None for name in files}


def run(script, marker):
    proc = subprocess.run([ENGINE, "--headless", "--path", "game", "--script", "../" + script,
                           "--quit-after", "300"], cwd=ROOT, timeout=300, capture_output=True)
    output = (proc.stdout + proc.stderr).decode("utf8", errors="replace")
    if proc.returncode or "ERROR:" in output or marker not in output:
        raise SystemExit(output or f"{script} failed without output")
    print(script, "passed", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("suite", nargs="?", choices=["all", *SUITES, "reindex"], default="all")
    parser.add_argument("--force", action="store_true", help="Ignore matching local verification records")
    args = parser.parse_args()
    BUILD.mkdir(exist_ok=True)
    if args.suite in ("all", "ui"):
        subprocess.run([sys.executable, str(ROOT/"tools/asset_inventory.py"), "--check"], check=True)
    log = BUILD / "verification.json"
    cache = json.loads(log.read_text(encoding="utf8")) if log.exists() else {}
    version = subprocess.check_output([ENGINE, "--version"], text=True).strip()
    tests = ["reindex"] if args.suite == "reindex" else (
        list(MARKERS) if args.suite == "all" else SUITES[args.suite])
    for name in tests:
        if name == "reindex":
            files = [*RULES, "tools/rate.gd", "tools/rank.py", *INDEX]
        elif name in SUITES["rules"]:
            files = [*RULES, "game/order.json", f"tests/test_{name}.gd"]
        else:
            files = [str(p.relative_to(ROOT)) for p in (ROOT/"game").rglob("*")
                     if p.is_file() and ".godot" not in p.parts and p.suffix not in (".import", ".uid")]
            files.append(f"tests/test_{name}.gd")
        prev = cache.get(name, {})
        before = fingerprint(files)
        if (not args.force and prev.get("engine") == version and prev.get("inputs") == before
                and None not in before.values()):
            print(name, "unchanged, reusing pass", flush=True)
            continue
        if name == "reindex":
            run("tools/rate.gd", "8-5 {")
            subprocess.run([sys.executable, "tools/rank.py"], cwd=ROOT, check=True)
            before = fingerprint(files)
        else:
            run(f"tests/test_{name}.gd", MARKERS[name])
        cache[name] = {"engine": version, "inputs": before, "passed": int(time.time())}
        tmp = log.with_suffix(".tmp")
        tmp.write_text(json.dumps(cache, indent=2), encoding="utf8")
        tmp.replace(log)


if __name__ == "__main__":
    main()
