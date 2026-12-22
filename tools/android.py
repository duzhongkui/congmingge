"""Export a local test APK from a disposable project. Never rewrite authoring files."""
import gzip
import json
import os
import re
import shutil
import subprocess
import tempfile
from datetime import datetime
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
project allowed line_name location update_level
show_hint apply_hint close_hint set_level move_number
toggle_pen number_down number_release number_up input_digit confirm_reset daily_id
update_clock""".split()
names = {key:f"_cg{i:03x}" for i,key in enumerate(symbols)}
tokens = re.compile(r'"(?:[^"\\]|\\.)*"|#[^\n]*|\b[A-Za-z_]\w*\b')


def run(*args):
    proc = subprocess.run([ENGINE,"--headless","--path",str(stage),*args],
                          stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=240)
    log = proc.stdout.decode("utf8",errors="replace")
    if proc.returncode or "ERROR:" in log or ("--script" in args and "PASS " not in log and "DEV & backups OK" not in log):
        (BUILD/"android-error.log").write_text(log,encoding="utf8")
        raise SystemExit(log[-6000:] if "ERROR:" not in log else log[max(0,log.index("ERROR:")-800):][:3000])


BUILD.mkdir(exist_ok=True)
with tempfile.TemporaryDirectory(dir=BUILD, prefix="export-") as folder:
    stage = Path(folder)
    for f in SRC.rglob("*"):
        if not f.is_file() or ".godot" in f.parts or f.name=="bank.json":
            continue
        if f.suffix not in {".gd",".godot",".tscn",".svg",".json",".webp",".ttf",".txt",".ogg",".png"} and f.name!="export_presets.cfg":
            continue
        dest = stage/f.relative_to(SRC)
        dest.parent.mkdir(parents=True,exist_ok=True)
        if f.suffix==".gd":
            code = f.read_text(encoding="utf8")
            dest.write_text(tokens.sub(lambda m: names.get(m[0],m[0]),code),encoding="utf8")
        else:
            shutil.copyfile(f,dest)
            # Keep illustrated backgrounds near their WebP source size in Android exports.
            if f.suffix==".webp" and f.parent.name=="journeys":
                options = f.with_suffix(".webp.import").read_text(encoding="utf8")
                options = options.replace("compress/mode=0","compress/mode=1").replace(
                    "compress/lossy_quality=0.7","compress/lossy_quality=0.92")
                dest.with_suffix(".webp.import").write_text(options,encoding="utf8")
    grids = stage/"data/grids"
    grids.mkdir()
    bank = json.loads((SRC/"bank.json").read_text(encoding="utf8"))
    for group, rows in bank.items():
        raw = json.dumps(rows,ensure_ascii=False,separators=(",",":")).encode()
        (grids/(group+".bin")).write_bytes(gzip.compress(raw,mtime=0))
    run("--import")
    # Exercise the same bilingual play tests on the renamed code and packed grids.
    for name in ("play", "lessons", "dev"):
        test = (ROOT/f"tests/test_{name}.gd").read_text(encoding="utf8")
        script = stage/f"smoke_{name}.gd"
        script.write_text(tokens.sub(lambda m:names.get(m[0],m[0]),test),encoding="utf8")
        run("--script",f"res://{script.name}","--quit-after","300")
        script.unlink()
    # Publish only the verified build, so a failed export keeps the last working APK.
    draft = stage.parent / (stage.name + ".apk")
    run("--export-debug","Android",str(draft))
    with ZipFile(draft) as archive:
        files = archive.namelist()
        assert not any(f.endswith((".gd",".py","bank.json")) or "/smoke_" in f for f in files)
        for entry in ("hints/coach.gdc","hints/lesson.gdc","hints/lab.gdc","data/lessons.json"):
            assert "assets/"+entry in files, entry
        for entry in ("reasoner.gdc","dev/center.gdc","ui/victory.gdc","music/player.gdc","progression/calendar.gdc","progression/rewards.gdc","dev/rewards.gdc","themes/journey.gdc","themes/insignia/LICENSE.txt",
                      "themes/fonts/fredoka-OFL.txt","themes/fonts/spacemono-OFL.txt"):
            assert "assets/"+entry in files, entry
        for theme in ("cafe","orbit","handheld","south","north","abyss","arcana"):
            for stem in ("chords","melody"):
                assert any(f"/{theme}_{stem}.ogg-" in name and name.endswith(".oggvorbisstr") for name in files)
        assert "res/mipmap-anydpi-v26/icon.xml" in files
        for suffix in ("","_foreground","_background","_monochrome"):
            assert "res/mipmap-xxxhdpi-v4/icon"+suffix+".webp" in files
        for group, rows in bank.items():
            blob = archive.read("assets/data/grids/"+group+".bin")
            assert json.loads(gzip.decompress(blob)) == rows
    signer = Path(os.environ["ANDROID_HOME"]) / "build-tools/36.1.0/apksigner.bat"
    subprocess.run([str(signer), "verify", "--verbose", str(draft)], check=True)
    target = APK
    try:
        draft.replace(target)
    except PermissionError:
        # Another application may have the previous artifact open on Windows.
        target = BUILD / datetime.now().strftime("congmingge-%Y%m%d-%H%M%S-debug.apk")
        draft.rename(target)
    idsig = draft.with_suffix(".apk.idsig")
    if idsig.is_file():
        idsig.replace(target.with_suffix(".apk.idsig"))
    print("APK", target)
print("Verified compiled scripts, theme audio, launcher icons and",len(bank),"compressed puzzle groups")
