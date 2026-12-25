"""Build or verify the offline media inventory. No imports, exports or Git required."""
from __future__ import annotations

import argparse
import csv
import hashlib
import re
import struct
import sys
from dataclasses import dataclass
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "game"
OUTPUT = ROOT / "docs/assets/inventory.csv"
# Default to including new formats. Only engine metadata, ordinary source code,
# config/data and plain-text notices are excluded. Shaders stay in the inventory.
NON_MEDIA = {".gd", ".uid", ".import", ".txt", ".json", ".godot", ".cfg", ".tscn"}
THEMES = {
    "cafe": "猫咪午后", "orbit": "星际漫游", "handheld": "口袋掌机",
    "abyss": "深海奇旅", "south": "烟雨江南", "north": "塞北长歌", "arcana": "魔法学院",
}
SHARED = "共用"
ART = "game/themes/art/"
JOURNEYS = ART + "journeys/"
FONTS = "game/themes/fonts/"
NO_NOTICE = "未见单独授权记录"
VERIFY_WORK = "核对创作记录、权利归属及外来输入"
THEME_ART = {
    "cafe": {"cafe_book", "reader", "sprig", "catnap", "cafe_hours"},
    "orbit": {"cosmos", "planets", "stargazer"},
    "handheld": {"pocket", "arcade_bezel", "arcade_key", "arcade_selected",
                 "arcade_shell", "arcade_start", "arcade_switch"},
}
HORIZON = set("palette trophy settings clock down back left swap star date".split())
MATCH = set("pause wand erase grid check undo redo pen bulb lock cross".split())
FIELDS = ("path", "sha256", "theme", "kind", "source", "license", "license_file",
          "evidence", "status", "follow_up", "sources_sha256")


@dataclass(frozen=True)
class Record:
    theme: str
    kind: str
    source: str
    evidence: str
    status: str
    follow_up: str = VERIFY_WORK
    license: str = NO_NOTICE
    license_file: str = ""


def digest(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def font_record(path: str, stem: str, data: bytes) -> Record:
    # Read the Windows English records from the TrueType name table. The
    # copyright line and OFL text must match the notice in this repository.
    table_count = struct.unpack_from(">H", data, 4)[0]
    offsets = {tag: off for tag, _, off, _ in struct.iter_unpack(
        ">4sIII", data[12:12 + table_count * 16])}
    start = offsets[b"name"]
    _, count, storage = struct.unpack_from(">3H", data, start)
    names = {}
    records = data[start + 6:start + 6 + count * 12]
    for platform, _, lang, key, length, offset in struct.iter_unpack(">6H", records):
        if platform == 3 and lang == 0x409 and key in (0, 4, 5, 13):
            pos = start + storage + offset
            names[key] = data[pos:pos + length].decode("utf-16-be")
    notice = FONTS + ("mashanzheng" if stem == "brush" else stem) + "-OFL.txt"
    text = (ROOT / notice).read_text(encoding="utf-8-sig")
    if ("SIL Open Font License, Version 1.1" not in names[13] or
            "SIL OPEN FONT LICENSE Version 1.1" not in text or
            names[0].replace(" ", "") != text.splitlines()[0].replace(" ", "")):
        raise ValueError(f"Font metadata and local notice do not agree for {path}")
    detail = f"TTF name 4/5 · {names[4]} · {names[5]} · name 0/13 与许可文件对应"
    return Record(SHARED, "字体", path, detail, "有许可文本",
                  "保留版权及许可文本，核对所用版本和子集处理记录",
                  "SIL OFL 1.1", notice)


def editable(theme: str, kind: str, path: str, detail: str) -> Record:
    return Record(theme, kind, path, detail, "有可编辑源稿")


def generated(theme: str, kind: str, script: str, detail: str) -> Record:
    return Record(theme, kind, script, detail, "可定位生成脚本")


def describe(file: Path, path: str, data: bytes) -> Record:
    stem, ext = file.stem, file.suffix.lower()
    folder = path.rsplit("/", 1)[0] + "/"
    if path == FONTS + "punctuation.ttf":
        return generated(SHARED, "字体", "tools/punctuation.py", "程序绘制中文顿号及句号，供数字和坐标混排使用")
    if folder == FONTS and ext == ".ttf":
        return font_record(path, stem, data)
    if folder == "game/themes/insignia/" and ext == ".svg":
        notice = folder + "LICENSE.txt"
        header = data.splitlines()[0].decode("utf-8-sig")
        if (header != "<!-- @license lucide-static v0.468.0 - ISC -->" or
                "Lucide Contributors" not in (ROOT / notice).read_text(encoding="utf-8-sig")):
            raise ValueError(f"Verify the icon source and its notice for {path}")
        return Record(SHARED, "勋章与导航图标", path, "SVG 文件头 · lucide-static v0.468.0 · ISC",
                      "有许可文本", "保留版权和许可声明，核对 Feather 部分的署名及随包文本",
                      "ISC，声明提及 Feather（MIT）", notice)
    if folder == "game/themes/icons/" and ext == ".svg":
        theme = THEMES["cafe"] if stem == "paw" else SHARED
        if stem in HORIZON | MATCH:
            group = "horizon" if stem in HORIZON else "match"
            detail = f"本地界面样稿 {group} 的同名路径可还原 SVG，见清单说明"
        else:
            detail = "仅见独立 SVG，未匹配到已核对的界面样稿路径"
        return Record(theme, "功能图标", path, detail, "有可编辑源稿",
                      "核对图标绘制记录或原库及版本，不沿用勋章目录的许可")
    if path == "game/icon.svg":
        return editable(SHARED, "桌面图标母版", path, "内含 base 与 motif 图层")
    if folder == "game/launcher/" and ext == ".png" and stem in {"mono", "foreground", "background", "legacy"}:
        base = "artwork/mono.svg" if stem == "mono" else "game/icon.svg"
        return generated(SHARED, "启动图标", "tools/icons.py|" + base, f"render / layer 输出 {file.name}")
    if folder == "game/music/" and ext == ".ogg":
        key, _, part = stem.partition("_")
        if key == "north" and part in {"night","home","wind","water","fire"}:
            kind = "背景音乐" if part in {"night","home"} else "环境音"
            return generated(THEMES[key], kind, "tools/compose_prairie.py|tools/compose.py",
                             f"独立合成 {part}，未使用录音或采样")
        if key == "south" and part == "whisper":
            return generated(THEMES[key], "背景音乐", "tools/compose_whisper.py|tools/compose_south.py|tools/compose.py",
                             f"枕水轻吟 · 原创乐谱与程序合成，未用录音或采样 · {part}")
        if key in THEMES and part in {"chords", "melody", "night_chords", "night_melody", "rain", "water"}:
            if key == "south":
                if part in {"rain", "water"}:
                    return generated(THEMES[key], "环境音", "tools/compose_south.py", f"shore / render 合成 {part}")
                return generated(THEMES[key], "背景音乐", "tools/compose_south.py|tools/compose.py",
                                 f"piece / render / store 输出 {part}")
            if part in {"chords", "melody"}:
                return generated(THEMES[key], "背景音乐", "tools/compose.py", f"render({key}) 输出 {part}")
    if folder == ART:
        if file.name in {"wordmark.webp", "wordmark_white.webp"}:
            return generated(SHARED, "标题字标", "tools/wordmark.py", "logo 绘制笔画，可用 --check 比对像素")
        for key, items in THEME_ART.items():
            if stem not in items:
                continue
            if ext == ".svg":
                return editable(THEMES[key], "主题插图", path, "SVG 路径和填色可编辑")
            if file.name == "cafe_hours.webp":
                return generated(THEMES[key], "时段透明叠层", "tools/cafe_hours.py",
                                 "render 绘制四帧透明图，可用 --check 比对像素")
            if ext == ".webp":
                return Record(THEMES[key], "主题位图", "", "仓库有成图，历史线索见清单说明",
                              "上游来源待核实", "补原稿、绘制或生成记录、素材取得途径和可使用范围")
    if folder == ART + "seasons/" and ext == ".webp":
        if stem == "nap":
            return Record(THEMES["cafe"], "裁剪插图", "tools/season_art.py|" + ART + "catnap.webp",
                          "对猫咪底图应用轮廓蒙版，单独导出透明图", "上游来源待核实",
                          "随 catnap.webp 核对底图来源及改编依据")
        match = re.fullmatch(r"(land|lcd|orbit)(0[1-9]|1[0-3])", stem)
        if match:
            group, number = match.groups()
            key = {"land": "cafe", "lcd": "handheld", "orbit": "orbit"}[group]
            func = "space" if group == "orbit" else "valley"
            return generated(THEMES[key], "年度场景" if number == "13" else "月度场景",
                             "tools/season_art.py", f"{func} / save 输出 {group}{number}")
    if folder == JOURNEYS:
        if ext == ".svg":
            if stem in {"south", "north", "abyss", "arcana"}:
                return editable(THEMES[stem], "主题角色", path, "SVG 角色图稿")
            if stem in {"south_seal", "barge", "skiff", "fish_lantern"}:
                return editable(THEMES["south"], "江南印章与景物", path, "SVG 印章或景物图稿")
        if file.name == "north_pony.webp":
            return generated(THEMES["north"], "角色分层", "tools/pony.py|" + JOURNEYS + "north.svg",
                             "从小马的 SVG 图稿分层渲染")
        if file.name in {"north_mini.webp", "north_mini_night.webp"}:
            return generated(THEMES["north"], "月景缩略图集", "tools/prairie.py",
                             "thumbnails 拼接同版本 1 至 12 月的山河图")
        if file.name == "calligraphy.webp":
            return Record(THEMES["south"], "卷首字标", "tools/jiangnan.py",
                          "wordmark 使用 Ma Shan Zheng 2.003 完整字库，复核记录见清单说明",
                          "可定位生成脚本", "保留完整字库版本及来源记录，游戏内子集不足以重绘",
                          "输入字体为 SIL OFL 1.1", FONTS + "mashanzheng-OFL.txt")
        if file.name in {"south_mini.webp", "south_mini_night.webp"}:
            return generated(THEMES["south"], "月景缩略图集", "tools/jiangnan.py",
                             "thumbnails 拼接同版本 1 至 12 月的场景图")
        match = re.fullmatch(r"(south|north|abyss|arcana)([1-9]|1[0-3])(_night)?\.webp", file.name)
        if match:
            key, number, night = match.groups()
            kind = "年度场景" if number == "13" else "月度场景"
            if key == "north":
                return generated(THEMES[key], kind, "tools/prairie.py", f"paint({number}, {bool(night)}) 原创程序绘景")
            if key == "south":
                return generated(THEMES[key], kind, "tools/jiangnan.py",
                                 f"paint({number}, {bool(night)}) 绘制昼夜版本")
            if not night:
                detail = f"paint({key}, {number})"
                return generated(THEMES[key], kind, "tools/vistas.py", detail)
    if folder == "game/progression/souvenirs/" and ext in {".svg", ".gdshader"}:
        kind = "藏品着色器" if ext == ".gdshader" else "藏品插图"
        return editable(THEMES["south"], kind, path, "藏品绘制或染色源文件")
    return Record("待分类", "待分类", "", "扫描发现，尚无对应规则", "上游来源待核实",
                  "补充主题、用途、来源和许可证据")


def inventory() -> list[dict[str, str]]:
    if not GAME.is_dir():
        raise ValueError("Missing game/ directory")
    files = sorted(p for p in GAME.rglob("*") if p.is_file() and ".godot" not in p.parts
                   and p.suffix.lower() not in NON_MEDIA)
    rows = []
    for file in files:
        if not file.resolve().is_relative_to(GAME.resolve()):
            raise ValueError(f"Unexpected path outside game/: {file}")
        path = file.relative_to(ROOT).as_posix()
        data = file.read_bytes()
        if not data:
            raise ValueError(f"Empty media file: {path}")
        record = describe(file, path, data)
        # Hash the attached drawing/score scripts, source artwork and notices
        # as well as the output. The media file itself is already fingerprinted.
        hashes = []
        for related in [*record.source.split("|"), record.license_file]:
            if related and related != path:
                content = (ROOT / related).read_bytes()
                if not content:
                    raise ValueError(f"Empty evidence file: {related}")
                if related.endswith((".py", ".txt", ".svg")):
                    content = content.replace(b"\r\n", b"\n")
                hashes.append(digest(content))
        rows.append(dict(path=path, sha256=digest(data), **vars(record), sources_sha256="|".join(hashes)))
    return rows


def verify(rows: list[dict[str, str]]) -> bool:
    with OUTPUT.open(encoding="utf-8-sig", newline="") as stream:
        reader = csv.DictReader(stream, strict=True)
        if reader.fieldnames != list(FIELDS):
            raise ValueError("Unexpected inventory header")
        old = {}
        for row in reader:
            if row["path"] in old:
                raise ValueError(f"Duplicate entry: {row['path']}")
            old[row["path"]] = row
    issues = []
    for current in rows:
        path = current["path"]
        prior = old.pop(path, None)
        if prior is None:
            issues.append(f"unlisted: {path}")
            continue
        # Git may check text assets out with LF or CRLF. Accept either complete
        # representation, without overlooking changes to any actual SVG paths.
        if prior["sha256"] != current["sha256"] and path.endswith((".svg", ".gdshader")):
            lf = (ROOT / path).read_bytes().replace(b"\r\n", b"\n")
            if prior["sha256"] in {digest(lf), digest(lf.replace(b"\n", b"\r\n"))}:
                prior["sha256"] = current["sha256"]
        if prior != current:
            fields = ", ".join(k for k in FIELDS if prior.get(k) != current[k])
            issues.append(f"outdated: {path} ({fields})")
    issues.extend(f"removed: {path}" for path in old)
    if issues:
        print("\n".join(issues), file=sys.stderr)
        return False
    return True


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="compare with inventory.csv without writing")
    args = parser.parse_args()
    try:
        rows = inventory()
        if args.check:
            if not verify(rows):
                return 1
        else:
            OUTPUT.parent.mkdir(exist_ok=True, parents=True)
            with OUTPUT.open("w", encoding="utf-8-sig", newline="") as stream:
                writer = csv.DictWriter(stream, FIELDS, lineterminator="\n")
                writer.writeheader()
                writer.writerows(rows)
        print(f"{'PASS' if args.check else 'Updated'} docs/assets/inventory.csv ({len(rows)} files)")
        print("Upstream evidence pending:", sum(row["status"] == "上游来源待核实" for row in rows))
        return 0
    except (OSError, ValueError, KeyError, csv.Error, struct.error) as error:
        print(f"Asset inventory error: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
