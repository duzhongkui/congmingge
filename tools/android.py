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

if __package__:
    from .verify import JIANGNAN_TESTS, MARKERS
else:
    from verify import JIANGNAN_TESTS, MARKERS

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
toggle_pen commit_notes toggle_notes input_digit confirm_reset daily_id
update_clock""".split()
names = {key:f"_cg{i:03x}" for i,key in enumerate(symbols)}
tokens = re.compile(r'"(?:[^"\\]|\\.)*"|#[^\n]*|\b[A-Za-z_]\w*\b')


def run(*args, marker=None):
    proc = subprocess.run([ENGINE,"--headless","--path",str(stage),*args],
                          stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=240)
    log = proc.stdout.decode("utf8",errors="replace")
    if proc.returncode or "ERROR:" in log or (marker and marker not in log):
        (BUILD/"android-error.log").write_text(log,encoding="utf8")
        raise SystemExit(log[-6000:] if "ERROR:" not in log else log[max(0,log.index("ERROR:")-800):][:3000])


def required_import(archive, source):
    """Follow the exported .import mapping to the actual Godot resource."""
    path = "assets/" + source + ".import"
    mapping = archive.read(path).decode("utf8")
    suffix = {".ogg": ".oggvorbisstr", ".ttf": ".fontdata"}.get(Path(source).suffix, ".ctex")
    prefix = ".godot/imported/" + Path(source).name + "-"
    targets = re.findall(r'^path(?:\.[\w.]+)?="res://([^"]+)"', mapping, re.MULTILINE)
    if not targets:
        raise ValueError(f"Missing import mapping for {source}")
    for target in targets:
        if not target.startswith(prefix) or not target.endswith(suffix):
            raise ValueError(f"Unexpected import mapping: {source} -> {target}")
        info = archive.getinfo("assets/" + target)
        if info.file_size == 0:
            raise ValueError(f"Empty imported resource for {source}")
    return targets


def check_jiangnan(archive):
    folder = "themes/art/journeys/"
    for month in range(1, 14):
        base = f"{folder}south{month}"
        day = required_import(archive, base + ".webp")
        night = required_import(archive, base + "_night.webp")
        # A second file name alone does not prove the night artwork is distinct.
        day_crc = {archive.getinfo("assets/" + target).CRC for target in day}
        if any(archive.getinfo("assets/" + target).CRC in day_crc for target in night):
            raise ValueError(f"Duplicated day and night artwork for {base}")
    for image in ("calligraphy","south_mini","south_mini_night"):
        required_import(archive, folder+image+".webp")
    for image in ("south", "south_seal", "barge", "skiff", "fish_lantern"):
        required_import(archive, f"{folder}{image}.svg")
    for image in ("jade", "folding_fan", "silk_fan", "sachet"):
        required_import(archive, f"progression/souvenirs/{image}.svg")
    assert any(path.startswith("assets/progression/souvenirs/dye.gdshader") for path in archive.namelist())
    for name in ("night_chords", "night_melody", "water", "rain",
                 "whisper"):
        required_import(archive, f"music/south_{name}.ogg")


def check_notices(archive):
    documents = ["licenses/Godot.txt", "licenses/Godot-thirdparty.txt", "licenses/Feather.txt",
                 "themes/insignia/LICENSE.txt"]
    documents.extend(f"themes/fonts/{name}-OFL.txt" for name in ("outfit","mashanzheng","fredoka","spacemono"))
    for entry in documents:
        original = (SRC/entry).read_bytes()
        if not original.strip() or archive.read("assets/"+entry) != original:
            raise ValueError(f"Missing or altered third-party notice: {entry}")


BUILD.mkdir(exist_ok=True)
with tempfile.TemporaryDirectory(dir=BUILD, prefix="export-") as folder:
    stage = Path(folder)
    for f in SRC.rglob("*"):
        if not f.is_file() or ".godot" in f.parts or f.name=="bank.json":
            continue
        if f.suffix not in {".gd",".godot",".tscn",".svg",".json",".webp",".ttf",".txt",".ogg",".png",".gdshader"} and f.name!="export_presets.cfg":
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
    # Keep the authoring project's user:// directory intact. Only the Android
    # fallback label changes, not the package id or the localized names.
    config = stage/"project.godot"
    settings = config.read_text(encoding="utf8")
    localized = re.search(r'^"zh":\s*"([^"]+)"', settings, re.M)
    if localized:
        settings = re.sub(r'^config/name="[^"]*"$',lambda _: 'config/name="'+localized[1]+'"',settings,flags=re.M)
        config.write_text(settings, encoding="utf8")
    grids = stage/"data/grids"
    grids.mkdir()
    bank = json.loads((SRC/"bank.json").read_text(encoding="utf8"))
    for group, rows in bank.items():
        raw = json.dumps(rows,ensure_ascii=False,separators=(",",":")).encode()
        (grids/(group+".bin")).write_bytes(gzip.compress(raw,mtime=0))
    run("--import")
    # Run the same checks on the staged, renamed scripts and packed grids.
    for name in ("prairie", "play", "teaching", "region_bubble", "notes", "single_moves", "trial_hints", "lessons", "hint_text", "hint_board", "showcase", "collectibles", "dev", "backup_files", "credits", *JIANGNAN_TESTS):
        test = (ROOT/f"tests/test_{name}.gd").read_text(encoding="utf8")
        script = stage/f"smoke_{name}.gd"
        script.write_text(tokens.sub(lambda m:names.get(m[0],m[0]),test),encoding="utf8")
        run("--script",f"res://{script.name}","--quit-after","300",marker=MARKERS[name])
        script.unlink()
    # Publish only the verified build, so a failed export keeps the last working APK.
    draft = stage.parent / (stage.name + ".apk")
    run("--export-debug","Android",str(draft))
    with ZipFile(draft) as archive:
        files = archive.namelist()
        assert not any(f.endswith((".gd",".py","bank.json")) or "/smoke_" in f for f in files)
        for entry in ("hints/coach.gdc","hints/trial.gdc","hints/trial_examples.gdc","hints/body.gdc","hints/next_move.gdc","hints/move_text.gdc","hints/cleanup_text.gdc","hints/lesson.gdc","hints/lab.gdc","data/lessons.json","data/hint_cases.json"):
            assert "assets/"+entry in files, entry
        for entry in ("reasoner.gdc","dev/center.gdc","dev/backups.gdc","dev/backup_files.gdc","ui/teaching.gdc","ui/region_bubble.gdc","ui/victory.gdc","music/player.gdc","progression/calendar.gdc","progression/rewards.gdc","dev/rewards.gdc","themes/journey.gdc",
                      "themes/arrival.gdc","themes/jiangnan.gdc","themes/river_scene.gdc","themes/river_home.gdc","themes/river_friend.gdc","themes/viewer.gdc","ui/snapshots.gdc","ui/preferences.gdc","ui/note_strip.gdc","ui/credits.gdc","ui/prize.gdc",
                      "progression/jiangnan_book.gdc","progression/jiangnan_seal.gdc","progression/keepsake.gdc","progression/honors.gdc"):
            assert "assets/"+entry in files, entry
        for theme in ("cafe","orbit","handheld","south","north","abyss","arcana"):
            for stem in ("chords","melody"):
                required_import(archive, f"music/{theme}_{stem}.ogg")
        required_import(archive, "themes/fonts/punctuation.ttf")
        check_jiangnan(archive)
        for name in ("prairie","prairie_scene","prairie_home"):
            assert f"assets/themes/{name}.gdc" in files
        for name in ("night","home","wind","water","fire"):
            required_import(archive, f"music/north_{name}.ogg")
        for name in ("pony","mini","mini_night"):
            required_import(archive, f"themes/art/journeys/north_{name}.webp")
        for number in range(1,14):
            base = f"themes/art/journeys/north{number}"
            day = required_import(archive,base+".webp")
            night = required_import(archive,base+"_night.webp")
            assert archive.getinfo("assets/"+day[0]).CRC != archive.getinfo("assets/"+night[0]).CRC
        check_notices(archive)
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
print("Verified compiled scripts, 8 license texts, Jiangnan and Prairie artwork, theme audio, launcher icons and",len(bank),"compressed puzzle groups")
