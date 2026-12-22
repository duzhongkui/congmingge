"""Build a stable achievement catalogue. Keep existing metric/target keys permanent."""
import json
from pathlib import Path

out = []
categories = "初入格界 解题达人 棋盘征服 难度挑战 逻辑大师 完美主义 速度挑战 持之以恒 每日挑战 隐藏成就".split()


def add(c, name, metric, goal, desc, weight, clue=""):
    out.append(dict(id=f"{metric}_{goal}", name=name, category=categories[c], metric=metric,
                    target=goal, description=desc, weight=weight, secret=clue))


def series(c, metric, names, goals, desc, weights):
    for name, goal, weight in zip(names.split(), goals, weights, strict=True):
        add(c,name,metric,goal,desc.format(goal),weight)


for i,(name,metric,desc) in enumerate(zip(
    "初识聪明格 落笔成数 初战告捷 好记性不如烂笔头 悬崖勒马 虚心求教 举一反三 精打细算 牛刀小试 渐入佳境".split(),
    "lesson digit unique note undo hint reveal combo diff2 unique".split(),
    "完成第一局游戏 首次正确填数 首次解题 手动记录候选数 撤销一个错误数字 查看推理过程 完成三级提示 查看区域组合 完成普通题 完成10道不同题目".split())):
    add(0,name,metric,10 if i==9 else 1,desc,1)
series(1,"unique","小试身手 数字学徒 解题新秀 百里挑一 熟能生巧 游刃有余 解题能手 千锤百炼 数字专家 思维大师 登峰造极 格界传说",
       [5,20,50,100,200,300,500,1000,1500,2000,3000,5000],"完成{}道不同题目",[1,3,6,9,13,16,20,26,30,32,39,55])
for n in range(3,7):
    for j,goal in enumerate([1,50 if n==3 else 100,500 if n==3 else 1500]):
        add(2,f"{n}阶"+["启程","精通","征服者"][j],f"size{n}",goal,f"完成{goal}道不同的{n}×{n}题目",[2,10,31+n][j])
for i,level in enumerate("入门 简单 普通 困难 专家".split()):
    goals = [[20],[50],[50],[1,50],[1,10,50,100]][i]
    series(3,f"diff{i}",["轻松上手","基础扎实","得心应手","迎难而上 越战越勇","初窥门径 攻坚克难 逻辑专家 硬核玩家"][i],
           goals,"完成{}道不同的"+level+"题",[i*3+3+j*6 for j in range(len(goals))])
add(3,"无所畏惧","expert_sizes",4,"困难、专家、大师和传奇各完成10道不同题目",27)
for i,(name,skill) in enumerate(zip("唯一选择 独一无二 成双成对 隐藏的搭档 三足鼎立 锁定目标 心中有数 奇偶之间 环环相扣 反证大师".split(),
                                    "唯一候选 唯一位置 裸数对 隐性数对 三数组合 区域锁定 行列总和 奇偶性 跨区域推理 假设反证".split())):
    add(4,name,f"skill{i}",1,"查看"+skill+"推理步骤，或无辅助解出标有此技巧的题目",4+i)
series(4,"practice","学以致用 逻辑宗师",[30,324],"无辅助完成{}道不同的推理精选",[23,43])
add(5,"一气呵成","clean",1,"首次零错误通关",2)
add(5,"独立思考","solo",1,"首次无辅助通关",2)
series(5,"perfect","完美开局 稳扎稳打 精益求精 一丝不苟 完美主义者",[1,10,50,100,500],"三星通关{}道不同题目",[3,9,15,22,34])
series(5,"chain","连战连捷 滴水不漏",[5,10],"连续三星通关{}道不同题目",[15,24])
add(5,"无懈可击","expert_perfect",10,"三星通关10道不同专家题",27)
for i,(name,seconds) in enumerate(zip("争分夺秒 电光火石 思维敏捷 快如闪电 高速运转 神速解题 分秒必争 极速大师".split(),[60,30,120,60,240,120,480,240])):
    n=3+i//2
    add(6,name,f"speed{n}x{seconds}",1,f"首次挑战{n}×{n}，无辅助在{seconds}秒内解出",7+i*3)
series(7,"active","明日再会 初成习惯 乐在其中 坚持不懈 四季相伴",[2,7,30,100,365],"累计{}天完成游戏",[2,6,14,24,41])
series(7,"streak","三日之约 每周一练 半月坚持 月月精进 百日成长",[3,7,15,30,100],"连续{}天完成游戏",[4,10,17,24,40])
series(8,"daily","今日挑战 七日探索 日积月累 百日挑战 年度挑战者",[1,7,30,100,365],"完成{}天每日挑战（可补做）",[1,7,14,26,42])
series(8,"daily_chain","今日完美 完美一周",[1,7],"连续{}天三星完成当日挑战",[6,29])
series(8,"cups","月度冠军 三冠王 十二冠王",[1,3,12],"取得{}个月的钻石杯",[21,32,49])
for name,metric,goal,desc,clue,w in [
    ("神秘数字","unique",666,"完成666道不同题目","一个有趣的数字",25),
    ("数字浪漫","may",1,"5月20日通关","特别的日子",12),
    ("从头再来","retry",3,"一局重开至少3次后通关","坚持总有收获",8),
    ("逆转乾坤","errors",10,"带着至少10次错误通关","永不放弃",7),
    ("心算高手","mental",1,"无笔记无辅助完成7×7专家题","相信自己的大脑",32),
    ("大满贯","badges",99,"解锁其余99枚勋章","集齐所有荣誉",60)]:
    add(9,name,metric,goal,desc,w,clue)
assert len(out)==len({a["id"] for a in out})==100
# Keep IDs, XP and rarity stable for old titles, medals and profile pins.
for a in out:
    if a["metric"] in {"size3", "diff0", "speed3x30", "speed3x60"}:
        a["archived"] = True
    if a["id"] == "unique_5000":
        a.update(target=4000, description="完成4000道不同题目")
    if a["id"] == "badges_99":
        a.update(target=93, description="解锁其余93枚常规勋章")
assert sum(not a.get("archived") for a in out) == 94
for i,a in enumerate(sorted(out,key=lambda a:a["weight"])):
    r=sum(i>=t for t in [35,60,80,95])
    a.pop("weight")
    a.update(rarity=r,xp=[10,25,50,100,300][r])
# Extra collections are optional. Old badge ranks and the Grand Slam stay unchanged.
out += [
    dict(id="horizons_3", name="山河万里", category=categories[9], metric="horizons",target=3,
         description="在烟雨江南和塞北长歌中各通关 3 道不同题目",secret="向南听雨，向北追风",rarity=4,xp=300),
    dict(id="summit_100", name="巅峰桂冠", category=categories[5], metric="summit",target=100,
         description="达到 100 级，永久收藏满级徽章",secret="",rarity=4,xp=0)
]
symbols = """book-open pencil flag notebook-pen undo-2 lightbulb network calculator pen-tool sprout
footprints graduation-cap sparkles gem hammer feather pickaxe anvil brain-circuit pyramid mountain castle
grid-3x3 table-2 badge layout-grid panels-top-left shield grid-2x2 grid-2x2-check boxes columns-3 panel-top grid-2x2-plus
leaf anchor hand-heart swords shield-check key-round axe telescope gamepad-2 sword
fingerprint diamond copy scan-eye triangle crosshair binary divide link-2 ban book-check orbit
wind brain star layers badge-check microscope diamond-plus flame droplet shield-plus
clock zap rabbit bolt gauge rocket timer timer-reset
sunrise coffee smile tree-pine trees calendar-days calendar-check moon calendar-range tree-deciduous
sun map scroll-text route globe sun-medium sparkle trophy medal crown
dices heart rotate-ccw repeat-2 infinity award mountains jewel""".split()
assert len(symbols)==len(out)
for item,symbol in zip(out,symbols):
    item["symbol"]=symbol
path=Path(__file__).resolve().parents[1]/"game/data/achievements.json"
path.write_text(json.dumps(out,indent=2,ensure_ascii=False),encoding="utf8")
