"""Refresh DEV starting points for the paths flagged by hint_audit.py."""
import json
import collections

from hint_audit import BUILD, REPORT, ROOT, evaluate, puzzles, run_batch, verified

DEST = ROOT / "game/data/hint_cases.json"


def starting_points(moves):
    start = longest = count = 0
    split = None
    for i, (kind, _, digit, _, choices, *_) in enumerate(moves):
        if digit:
            count = 0
        elif kind != "complete_notes":
            count += 1
            if count > longest:
                start, longest = i-count+1, count
        if choices and split is None:
            split = i
    return [start, longest, split]


def main():
    report = json.loads(REPORT.read_text(encoding="utf8"))
    bank = puzzles()
    if report.keys() != bank.keys() or not all(v["finished"] for v in report.values()):
        raise SystemExit("First complete tools/hint_audit.py for this bank")
    keys = sorted((k for k, v in report.items() if v["flags"]),
                  key=lambda k: (-report[k]["splits"], -report[k]["max_eliminations"], k))
    # Keep the bulk audit compact. Replay just the flagged puzzles to locate
    # the first move of each run. The game will reconstruct it from the puzzle.
    answers = verified({k: bank[k] for k in keys})
    cases = {}
    for k, moves, done in run_batch(keys) if keys else []:
        observed = evaluate(k, moves, done, answers[k])
        if any(report[k][name] != value for name, value in observed.items()):
            raise SystemExit(f"Path changed at {k}. Run tools/hint_audit.py first.")
        cases[k] = starting_points(moves)
    lines = [f'  "{key}": {json.dumps(data)}' for key, data in cases.items()]
    DEST.write_text("{\n" + ",\n".join(lines) + "\n}\n", encoding="utf8")
    print(f"{len(cases)} DEV examples")
    stats = collections.Counter(f for item in report.values() for f in item["flags"])
    lines = [
        "# 提示路径检查", "",
        f"共 {len(report)} 道题，{sum(v['moves'] for v in report.values())} 步提示。"
        "从初始盘面补全自动笔记，按全盘推荐逐步执行。填数与删除候选均对照独立唯一解核对。",
        "",
        f"有 {stats['long_chain']} 道题连续排除至少 6 步，{stats['branches']} 道题需要分情况讨论。"
        "两类可能重叠。以下数字仅供检查提示体验，不影响游戏难度和解锁。",
        "",
        "在调试中心的「棋盘」页打开「长推理题目」，按题号跳至连续排除的起点。带有分支的题可直接跳到首次分支。",
        "",
        "| 题号 | 总步数 | 连续排除最长步数 | 起始步 | 首次分支 | 估计工作量 |",
        "| --- | ---: | ---: | ---: | ---: | ---: |",
    ]
    for k, (start, length, split) in cases.items():
        branch = "无" if split is None else str(split+1)
        lines.append(f"| {k} | {report[k]['moves']} | {length} | {start+1} | {branch} | {report[k]['effort']} |")
    lines += ["", "工作量按每步 1 分、排除涉及的来源格每格 1 分（最多 9 分）、反证搜索每个已记录的节点 3 分估算。"]
    (BUILD / "hint-audit.md").write_text("\n".join(lines)+"\n", encoding="utf8")


if __name__ == "__main__":
    main()
