extends RefCounted

const L = preload("res://locale.gd")
const IDS := ["cafe","handheld","north","arcana","abyss","orbit","south"]
const HOMES := {"cafe":0,"handheld":1,"north":2,"arcana":3,"abyss":4,"orbit":5,"south":6}
const JOURNEYS := ["abyss","south","north","arcana"]
const BANNERS := {"cafe":"catnap","orbit":"cosmos","handheld":"arcade_shell","abyss":"journeys/abyss6","south":"journeys/south2_night","north":"journeys/north7","arcana":"journeys/arcana4"}
const RETIRED := ["sky","night","forest","paper","ink","sakura","galaxy","gold","chalk","wood"]
const META := {
	"cafe":["猫咪午后","Catnap","陪小猫解一题吧","A puzzle while the cat naps","",0,29,392.0],
	"orbit":["星际漫游","Star Voyage","选一颗星球，开始今天的航程","Pick a planet and set sail","level",16,24,659.25],
	"handheld":["口袋掌机","Pocket Arcade","按下红键，开一局","Press red to play","first",1,16,329.63],
	"abyss":["深海奇旅","Reef Voyage","潜入珊瑚与水母的世界","Dive into a luminous reef","level",12,32,523.25],
	"south":["烟雨江南","Misty Waters","烟波画桥，落子成诗","A quiet bridge among the blossoms","level",20,20,293.66],
	"north":["塞北长歌","Prairie Song","踏过草原，望遍山河","Across the hills and grasslands","level",6,26,220.0],
	"arcana":["魔法学院","Magic Academy","翻开星光下的魔法书","Open a spellbook by moonlight","level",9,19,493.88]
}
# Background, panel, text, primary, player digits, selection, peers, cage, error, ornament.
const PALETTES := {
	"cafe":"fff4db fffdf4 543624 25594b 006e5c ffd28c faeccd 835b3d b32e28 d36a2f",
	"orbit":"111631 202849 f1f5ff ffe392 87dffe 465583 303c68 b6c6f3 ff8086 ffe292",
	"handheld":"ffcf61 fff8de 213440 253b48 106049 b1cf93 e2edba 355040 a72d27 b83623",
	"abyss":"d9f7fa f8ffff 123b57 04647b 086084 9eecea c3f0ee 366d81 b52939 e7783f",
	"south":"fbf4e7 fffdf5 203f38 265e52 176552 ffd4b4 e1f0df 526f64 b93631 c64436",
	"north":"f6f0e2 fffaf0 20394a 1c516e 1d6484 ffd579 e0eced 576c78 b43529 a84825",
	"arcana":"211637 342448 fff3d8 ffdb89 e0c5ff 5f4b82 493766 af96d0 ff9b96 fbbb68"
}
const DARK := ["orbit","arcana"]
const AFTER_DARK := {
	"orbit":"0a0e22 151d38 e4edff f5d786 8cdbfc 374574 253058 b1bfea ff949c f5d786",
	"cafe":"211d1b 302924 f8ebd4 99d1b1 8ce1bf 68452d 493b31 b9a586 ff9d8e ffc680",
	"handheld":"17222a 263640 e7f4ed fdd070 bce1a3 3f6056 304d4a a2b9a4 ff988b ffd470",
	"abyss":"071e30 123446 e6ffff 70e8e1 81e1ff 365c72 224b5b 8fbbbe ff9c98 ffca81",
	"south":"13252a 203838 f5f0dc 9fdbbb 99ead9 654737 30514d 86afa1 ff9f90 f1bb76",
	"north":"0e2237 18344a fff6df f6cf80 91e4cf 465842 274c5c 83aebf ffaba3 f3af71",
	"arcana":"180f2a 291c41 fff3df ffdd90 e2bffd 5c497b 3b2e57 a795c2 ff9eaa fccc83"
}
# Paper, given, entered, clue, note, cage, grid, selection, neighbor, error.
const BOARD := {
	"cafe":"fffdf6 342e28 006e5c 554c43 696e70 897c6d dad5cb ffe9bd fbf3e3 b12d29",
	"orbit":"f6f9ff 1d2942 2158ac 414f68 606c7c 75839d d0d9ea ffe8ac e6eef9 b12d42",
	"handheld":"e0edc5 20372c 03534a 394f3c 515f50 627b5d b5cba2 fde9a4 d2e4af a82b29",
	"abyss":"f4ffff 19334b 005f8c 204959 436574 738b90 cde3e8 9be7ed d5f7f4 b22732",
	"south":"fffef9 243835 006956 3c5049 586c65 687872 d8ded9 ffdfb3 eaf2ee b22e29",
	"north":"fffcf4 282e38 155b80 384353 526070 777e82 dedbd1 fcd580 e5eff0 a52d26",
	"arcana":"fff5dd 332140 693482 4a334a 64536b 897987 e0d3c0 ffd275 f6e6d5 a21927"
}
var growth
var owned: Dictionary
var id := ""
var c := {}


func _init(g) -> void:
	growth = g
	var p: Dictionary = g.p
	if p.get("system_theme",false): g.data.appearance = 2
	p.erase("system_theme")
	p.merge({"owned":{},"new_themes":{},"skin":"cafe"})
	owned = p.owned
	for key in RETIRED:
		owned.erase(key)
		p.new_themes.erase(key)
	if p.skin not in IDS:
		p.skin = "cafe"
	owned.cafe = true
	# Backfill eligibility without replaying historical rewards on load.
	unlock(false)
	if not owned.has(p.skin): p.skin = "cafe"
	g.data.home_layout = HOMES[p.skin]
	g.data.erase("coast_layout")
	use(current())

func current() -> String:
	return growth.p.skin

func amount(_k: String) -> int:
	return growth.level

func eligible(k: String) -> bool:
	if k=="handheld": return growth.data.completed>0 or not growth.p.stars.is_empty() or not growth.data.wins.is_empty()
	return growth.level>=META[k][5]

func next_theme() -> String:
	for k in IDS:
		if not owned.has(k): return k
	return ""

func progress(k: String) -> float:
	if owned.has(k): return 1.0
	if k=="handheld": return 0.0
	return clampf(float(growth.p.xp)/growth.required_xp(META[k][5]),0.0,1.0)

func near(k: String) -> bool:
	return k!="handheld" and k!="" and growth.level+1==META[k][5]

func unlock(notify:=true) -> void:
	for k in IDS:
		if not owned.has(k) and eligible(k):
			owned[k] = true
			if not notify: continue
			growth.p.new_themes[k] = true
			growth.p.pending_collect.append(k)
			growth.notices.append(L.say("主题解锁 · ","Theme unlocked · ")+title(k))

static func title(k: String) -> String:
	return META.get(k,META.cafe)[1 if L.english else 0]

static func description(k: String) -> String:
	return META[k][3 if L.english else 2]

func condition(k: String) -> String:
	if owned.has(k): return L.say("已解锁","Unlocked")
	if k=="handheld": return L.say("首次通关任意一题解锁","Solve your first puzzle to unlock")
	var level: int = META[k][5]
	var to_go := maxi(0,growth.required_xp(level)-int(growth.p.xp))
	return L.say("Lv.%d 解锁 · 还差 %d 经验","Unlock at Lv.%d · %d XP to go") % [level,to_go]

func apply(k: String) -> bool:
	if not owned.has(k) or not k in IDS: return false
	growth.seen_collectible(k)
	growth.data.home_layout = HOMES[k]
	growth.p.skin = k
	use(k)
	return true

func use(k: String) -> void:
	id = k
	c = palette(k,growth.data.get("appearance",0))
	growth.data.dark = c.dark

static func palette(k: String,appearance:=0) -> Dictionary:
	var night := appearance==1 or (appearance==2 and DisplayServer.is_dark_mode_supported() and DisplayServer.is_dark_mode())
	var parts := str(AFTER_DARK.get(k,PALETTES[k]) if night else PALETTES[k]).split(" ")
	var names := ["bg","card","ink","key","digit","sel","peer","line","error","pop"]
	var p := {"id":k,"dark":night or k in DARK,"night":night,"radius":META[k][6]}
	for i in names.size(): p[names[i]] = Color(parts[i])
	p.onkey = Color("#142136") if p.dark else Color.WHITE
	p.edge = p.card.lerp(p.line,0.19)
	p.soft = p.ink.lerp(p.card,0.24)
	p.note = p.ink.lerp(p.card,0.24)
	p.clue = p.ink.lerp(p.card,0.10)
	p.frame = p.line.lerp(p.card,0.54)
	if k in HOMES: p.antialias_grid = true
	return p

static func board_colors(p: Dictionary) -> Dictionary:
	var b := p.duplicate()
	if not p.night and BOARD.has(p.id):
		var values := str(BOARD[p.id]).split(" ")
		var keys := ["card","ink","digit","clue","note","line","frame","sel","peer","error"]
		for i in keys.size(): b[keys[i]] = Color(values[i])
		b.dark = false
	else:
		b.clue = p.ink.lerp(p.card,0.14)
		b.note = p.ink.lerp(p.card,0.30 if p.dark else 0.27)
		b.line = p.line.lerp(p.card,0.23 if p.dark else 0.29)
		b.frame = b.line.lerp(p.card,0.70)
		b.sel = p.sel.lerp(p.card,0.10 if p.dark else 0.26)
	return b

static func box(color: Color, radius: int, line:=Color.TRANSPARENT, weight:=0) -> StyleBoxFlat:
	var shape := StyleBoxFlat.new()
	shape.bg_color = color
	shape.set_corner_radius_all(radius)
	shape.set_border_width_all(weight)
	shape.border_color = line
	return shape

static func style(p: Dictionary, b: Button, active: bool, quiet: bool) -> void:
	var bg: Color = p.key if active else p.card
	var border: Color = p.edge
	var normal := box(bg,p.radius,border,0 if active else 2)
	if quiet:
		normal.bg_color = Color.TRANSPARENT
		normal.set_border_width_all(0)
	else:
		normal.shadow_color = Color(p.ink if not p.dark else Color.BLACK,0.09 if not p.dark else 0.21)
		normal.shadow_size = 7
		normal.shadow_offset = Vector2(0,5)
		if p.id in HOMES:
			normal.shadow_size = 0
			normal.border_color = bg.darkened(0.17) if active else p.edge
			normal.border_width_bottom = 7 if p.id=="handheld" else 4
			if p.id=="handheld" and not active: normal.border_color = Color("b28541")
	var pressed := normal.duplicate()
	pressed.bg_color = Color(p.ink,0.08) if quiet else bg.lerp(p.ink,0.1)
	pressed.shadow_size = 0
	if p.id=="handheld" and not quiet:
		pressed.border_width_top = 5
		pressed.border_width_bottom = 2
		pressed.border_color = bg.darkened(0.24)
	var disabled := box(p.bg.lerp(p.line,0.09),p.radius)
	for state in ["normal","hover"]: b.add_theme_stylebox_override(state,normal)
	for state in ["pressed","hover_pressed"]: b.add_theme_stylebox_override(state,pressed)
	b.add_theme_stylebox_override("disabled",disabled)
	b.add_theme_color_override("font_disabled_color",p.ink.lerp(p.bg,0.42))
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
		b.add_theme_color_override(state,p.onkey if active else p.ink)
