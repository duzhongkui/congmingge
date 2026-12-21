"""Export a local test APK from a disposable project. Never rewrite authoring files."""
import gzip
import json
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
SRC = ROOT / "game"
ENGINE = os.environ["ENGINE"]
APK = BUILD / "congmingge-debug.apk"

# Only private logic, never Godot callbacks, signals, data keys or engine methods.
symbols = """enumerate_cage candidates conflicts auto_notes explain get_puzzle
mark award_techniques task_rewards count_month run_length observe settle
_generate hidden_single propagate subset line_math contradiction smallest probe joint
project allowed line_name location position_by_id update_level
show_hint apply_hint close_hint set_size_choice set_level move_number group_id
toggle_pen number_down number_release number_up input_digit confirm_reset daily_id
lesson_answer update_clock""".split()
names = {key:f"_cg{i:03x}" for i,key in enumerate(symbols)}
tokens = re.compile(r'"(?:[^"\\]|\\.)*"|#[^\n]*|\b[A-Za-z_]\w*\b')


def run(*args):
    proc = subprocess.run([ENGINE,"--headless","--path",str(stage),*args],
                          stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=240)
    log = proc.stdout.decode("utf8",errors="replace")
    if proc.returncode or "ERROR:" in log or ("--script" in args and "PASS bilingual play" not in log):
        raise SystemExit(log[-6000:] if "ERROR:" not in log else log[log.index("ERROR:"):][:2400])


BUILD.mkdir(exist_ok=True)
with tempfile.TemporaryDirectory(dir=BUILD, prefix="export-") as folder:
    stage = Path(folder)
    for f in SRC.rglob("*"):
        if not f.is_file() or ".godot" in f.parts or f.name=="bank.json":
            continue
        if f.suffix not in {".gd",".godot",".tscn",".svg",".json",".webp",".ttf",".txt"} and f.name!="export_presets.cfg":
            continue
        dest = stage/f.relative_to(SRC)
        dest.parent.mkdir(parents=True,exist_ok=True)
        if f.suffix==".gd":
            code = f.read_text(encoding="utf8")
            dest.write_text(tokens.sub(lambda m: names.get(m[0],m[0]),code),encoding="utf8")
        else:
            shutil.copyfile(f,dest)
    grids = stage/"data/grids"
    grids.mkdir()
    bank = json.loads((SRC/"bank.json").read_text(encoding="utf8"))
    for group, rows in bank.items():
        raw = json.dumps(rows,ensure_ascii=False,separators=(",",":")).encode()
        (grids/(group+".bin")).write_bytes(gzip.compress(raw,mtime=0))
    run("--import")
    # Exercise the same bilingual play tests on the renamed code and packed grids.
    test = (ROOT/"tests/test_play.gd").read_text(encoding="utf8")
    (stage/"smoke.gd").write_text(tokens.sub(lambda m:names.get(m[0],m[0]),test),encoding="utf8")
    run("--script","res://smoke.gd","--quit-after","60")
    (stage/"smoke.gd").unlink()
    run("--export-debug","Android",str(APK))
    with ZipFile(APK) as archive:
        files = archive.namelist()
        assert not any(f.endswith((".gd",".py","bank.json","smoke.gdc")) for f in files)
        assert "assets/reasoner.gdc" in files
        for group, rows in bank.items():
            blob = archive.read("assets/data/grids/"+group+".bin")
            assert json.loads(gzip.decompress(blob)) == rows
print("Verified compiled scripts and",len(bank),"compressed puzzle groups")
