"""Run both game tests and rebuild the difficulty index using the client rules."""
import os
from pathlib import Path
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
(root/"build").mkdir(exist_ok=True)
engine = os.environ.get("GODOT_BIN",r"E:\DevTools\Godot\Godot_v4.8-stable_win64_console.exe")
for script, marker in [("tests/test_round.gd","PASS 5300"),
                       ("tests/test_growth.gd","PASS 100 achievements"),
                       ("tests/test_hub.gd","PASS hub"),
                       ("tests/test_play.gd","PASS bilingual play"),
                       ("tests/test_themes.gd","PASS themes"),
                       ("tests/test_sky.gd","PASS fixed levels"),
                       ("tests/test_reasoner.gd","PASS reordered play 5300"),
                       ("tools/rate.gd","8-5 {")]:
    run = subprocess.run([engine,"--headless","--path","game","--script","../"+script,
                          "--quit-after","180" if script.endswith(("test_hub.gd","test_themes.gd","test_sky.gd")) else "2"], cwd=root,timeout=180, capture_output=True)
    output = (run.stdout + run.stderr).decode("utf8",errors="replace")
    if run.returncode or "ERROR:" in output or marker not in output:
        print(output)
        sys.exit(1)
    print(script,"passed",flush=True)
subprocess.run([sys.executable,"tools/rank.py"],cwd=root,check=True)
