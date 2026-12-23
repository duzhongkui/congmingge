"""Archive media, sources, notices and project design evidence locally."""
from __future__ import annotations

import hashlib
import json
import subprocess
from datetime import datetime, timezone
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

if __package__:
    from . import asset_inventory
else:
    import asset_inventory

ROOT = Path(__file__).resolve().parents[1]


def collect() -> list[Path]:
    inventory = asset_inventory.inventory()
    if not asset_inventory.verify(inventory):
        raise ValueError("Review the differences in docs/assets/inventory.csv first.")
    files = {asset_inventory.OUTPUT, ROOT / "tools/archive_art.py", ROOT / "tools/asset_inventory.py"}
    for row in inventory:
        for key in ("path", "source", "license_file"):
            files.update(ROOT / name for name in row[key].split("|") if name)
    for glob in ("game/licenses/*.txt", "game/themes/*.gd", "game/music/*.gd",
                 "game/progression/jiangnan*.gd", "game/progression/keepsake.gd",
                 "game/ui/credits.gd", "game/ui/prize.gd", "game/ui/victory.gd",
                 "docs/assets/*.md", "docs/provenance/*.md", "docs/jiangnan.md",
                 "docs/three-themes.md", "docs/themes.md", "docs/stories/*.jpg",
                 "artwork/*.svg"):
        files.update(ROOT.glob(glob))
    for file in files:
        resolved = file.resolve(strict=True)
        if not resolved.is_relative_to(ROOT) or resolved.relative_to(ROOT).parts[0] not in (
                "game", "docs", "tools", "artwork"):
            raise ValueError(f"Refusing non-project source {file}")
    return sorted(files)


def archive() -> None:
    paths = collect()
    state = {"recorded_utc": datetime.now(timezone.utc).isoformat(), "files": {}}
    try:
        state["git_base"] = subprocess.check_output(
            ["git", "rev-parse", "HEAD"], cwd=ROOT, text=True, stderr=subprocess.DEVNULL).strip()
    except (subprocess.CalledProcessError, FileNotFoundError):
        state["git_base"] = None
    for path in paths:
        state["files"][path.relative_to(ROOT).as_posix()] = hashlib.sha256(path.read_bytes()).hexdigest()
    build = ROOT / "build"
    build.mkdir(exist_ok=True)
    digest = hashlib.sha256(json.dumps(state["files"], sort_keys=True).encode()).hexdigest()
    target = build / f"art-sources-{digest[:12]}.zip"
    if not target.exists():
        with ZipFile(target, "x", compression=ZIP_DEFLATED, compresslevel=4) as out:
            out.writestr("manifest.json", json.dumps(state, ensure_ascii=False, indent=2))
            for name in state["files"]:
                out.write(ROOT / name, name)
    with ZipFile(target) as saved:
        expected = json.loads(saved.read("manifest.json"))["files"]
        if expected != state["files"] or set(saved.namelist()) != set(expected) | {"manifest.json"}:
            raise ValueError("Archive contents differ from the source inventory.")
        for name, fingerprint in expected.items():
            if hashlib.sha256(saved.read(name)).hexdigest() != fingerprint:
                raise ValueError(f"Incorrect archived bytes for {name}")
    print(f"Verified {len(paths)} files in {target}")


if __name__ == "__main__":
    archive()
