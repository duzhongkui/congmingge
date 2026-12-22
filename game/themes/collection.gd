extends RefCounted

const L = preload("res://locale.gd")
const HOMES := {"orbit":5,"cafe":6,"handheld":7}
const BANNERS := {"cafe":"catnap","orbit":"cosmos","handheld":"arcade_shell"}
const IDS := ["cafe","orbit","handheld","sky","night","forest","paper","ink","sakura","galaxy","gold","chalk","wood"]
const OLD := ["sky","forest","galaxy","ink","gold"]
const META := {
	"cafe":["猫咪午后","Catnap","陪小猫解一题吧","A puzzle while the cat naps","",0,29,392.0],
	"orbit":["星际漫游","Star Voyage","选一颗星球，开始今天的航程","Pick a planet and set sail","",0,24,659.25],
	"handheld":["口袋掌机","Pocket Arcade","按下红键，开一局","Press red to play","",0,16,329.63],
	"sky":["海风晴空","Sea Breeze","搭上开往海边的列车","A train ride along the coast","",0,24,523.25],
	"night":["月夜","Midnight","月下行舟，安静一局","A quiet crossing by moonlight","",0,22,329.63],
	"forest":["森林","Forest","松涛与林间微光","A trail through the evergreens","level",10,32,392.0],
	"paper":["羊皮纸","Parchment","在旧地图上留下笔迹","Trace a route in blue ink","level",18,10,440.0],
	"ink":["水墨","Ink Wash","远山近墨，落子成画","Brushwork among misty peaks","level",40,8,293.66],
	"sakura":["樱花","Sakura","花开山麓，春风入格","A spring breeze in the foothills","level",25,36,659.25],
	"galaxy":["星河","Galaxy","循着星光寻找答案","Follow the stars to a solution","level",20,28,493.88],
	"gold":["黑金","Royal Gold","以星光铸成桂冠","A crown forged from stars","level",80,12,587.33],
	"chalk":["黑板","Chalkboard","重温粉笔落在黑板上的声音","Back to the classroom","level",8,9,349.23],
	"wood":["木质","Woodcraft","细看一圈圈木纹","A puzzle carved in warm wood","level",30,16,261.63]
}
# Background, panel, text, primary, player digits, selection, peers, cage, error, ornament.
const PALETTES := {
	"cafe":"fff4db fffdf4 543624 25594b 006e5c ffd28c faeccd 835b3d b32e28 d36a2f",
	"orbit":"111631 202849 f1f5ff ffe392 87dffe 465583 303c68 b6c6f3 ff8086 ffe292",
	"handheld":"ffcf61 fff8de 213440 253b48 106049 b1cf93 e2edba 355040 a72d27 b83623",
	"sky":"f2faff ffffff 103254 105fc8 0956b8 c3dafb e9f1fc 274768 c02b32 f59c24",
	"night":"101827 1d293d e3edff 95bcff b3d1ff 324c73 25354d b3c5de ff9caa f8d79a",
	"forest":"e5f0e6 f8fcf5 183e33 14654d 0a6241 b6dfc6 dfefe3 274a3a aa2931 e8a92c",
	"paper":"ebdcbf f8efd8 493522 825328 234a79 e9d09c f3e4c7 654a32 a22426 b65135",
	"ink":"eeefe9 fbfaf2 222d2a a33028 184c43 cadcd4 e6ede5 34423d b0211e b2382e",
	"sakura":"fbeef2 fffbfc 542a42 a83664 8d2452 f2c6dc fae7ef 774057 aa1a28 d5608a",
	"galaxy":"10112e 1c2047 f1efff bdb4ff c4d3ff 39457d 282f5e b9bdf0 ff9ab2 d5afff",
	"gold":"151517 242325 f8eddd eac576 f7d38a 544124 342f29 d7b776 ff9f94 f8ce7d",
	"chalk":"123a34 204d42 f5f7e7 f8d589 ffe499 39655c 28594e d4e6cd ffb0a5 f4da7d",
	"wood":"e7c294 f6dab5 442814 81411e 623313 e4b77d f5cfa3 693e21 a0202d b96227"
}
const DARK := ["orbit","night","galaxy","gold","chalk"]
# Keep each theme's accent and hue when the display switches at dusk.
const AFTER_DARK := {
	"orbit":"0a0e22 151d38 e4edff f5d786 8cdbfc 374574 253058 b1bfea ff949c f5d786",
	"night":"080e19 151f32 dce6f8 93baff abcaff 2b4268 1b2b43 b2c3da ff97a8 e9c788",
	"galaxy":"0e0c21 181634 eeeaff bdb4ff b8cbff 353966 242044 b9bdf0 ff9ab2 d5afff",
	"gold":"101012 1b1a1e f8eddd eac576 f7d38a 4d391e 302921 d7b776 ff9f94 f8ce7d",
	"chalk":"0f2624 183931 f5f7e7 f8d589 ffe499 31554b 24453d d4e6cd ffb0a5 f4da7d",
	"cafe":"211d1b 302924 f8ebd4 99d1b1 8ce1bf 68452d 493b31 b9a586 ff9d8e ffc680",
	"handheld":"17222a 263640 e7f4ed fdd070 bce1a3 3f6056 304d4a a2b9a4 ff988b ffd470",
	"sky":"0e2036 192f48 ecf5ff 9acbff a1d3ff 30537d 253f61 a9c6e5 ffaba8 ffd598",
	"forest":"10231f 1f372e e4f4e7 94dcac b1e8c9 3a6352 27483a 9ab9a5 ff9d91 fad075",
	"paper":"292320 3b322c f7ead1 f1c38c abd4fc 675338 504233 c4af8b ffa39e ffb877",
	"ink":"161d1f 273232 ecefe9 ffa296 a1daca 465e59 384b48 afc3bb ff9389 e88a74",
	"sakura":"291d2c 3a293d fde7ed ffaecf f5bdd8 6e4360 513549 d2a4bc ff9488 ffadb9",
	"wood":"281e1b 3b2d26 f8e4cd eaba88 f7c99b 684633 51392d b79a86 ff9b86 f3bb8a"
}
# Paper, given, entered, clue, note, cage, grid, selection, neighbor, error.
const BOARD := {
	"cafe":"fffdf6 342e28 006e5c 554c43 696e70 897c6d dad5cb ffe9bd fbf3e3 b12d29",
	"orbit":"f6f9ff 1d2942 2158ac 414f68 606c7c 75839d d0d9ea ffe8ac e6eef9 b12d42",
	"handheld":"e0edc5 20372c 03534a 394f3c 515f50 627b5d b5cba2 fde9a4 d2e4af a82b29"
}
const OLD_GOALS := {"chalk":["unique",10],"paper":["unique",50],"sakura":["active",15],
	"wood":["perfect",30],"ink":["streak",30],"gold":["stars",10000]}
var growth
var owned: Dictionary
var id := ""
var c := {}


func _init(g) -> void:
	growth = g
	var p: Dictionary = g.p
	if not p.has("skin"):
		p.skin = OLD[clampi(int(p.get("theme",0)),0,4)]
		if p.skin=="sky" and g.data.dark: p.skin="night"
	if p.get("system_theme",false):
		g.data.appearance = 2
	p.erase("system_theme")
	p.merge({"owned":{},"new_themes":{}})
	owned = p.owned
	for k in IDS:
		if not META[k][4]: owned[k] = true
	# Some early saves stored achievements but not their unlocked skins.
	if not p.has("level_themes"):
		for k in OLD_GOALS:
			if p.stats.get(OLD_GOALS[k][0],0)>=OLD_GOALS[k][1]: owned[k] = true
		p.level_themes = true
	if p.skin=="sky" and g.data.get("home_layout",0) in HOMES.values():
		p.skin = HOMES.find_key(g.data.home_layout)
	if p.skin in HOMES: g.data.home_layout = HOMES[p.skin]
	if p.skin in IDS: owned[p.skin] = true
	else: p.skin = "sky"
	unlock()
	use(current())

func current() -> String:
	return growth.p.skin

func amount(_k: String) -> int:
	return growth.level

func unlock() -> void:
	for k in IDS:
		if not owned.has(k) and growth.level>=META[k][5]:
			owned[k] = true
			growth.p.new_themes[k] = true
			growth.notices.append(L.say("主题解锁 · ","Theme unlocked · ")+title(k))

static func title(k: String) -> String:
	return META[k][1 if L.english else 0]

static func description(k: String) -> String:
	return META[k][3 if L.english else 2]

func condition(k: String) -> String:
	if owned.has(k): return L.say("已解锁","Unlocked")
	var level: int = META[k][5]
	var to_go := maxi(0,growth.required_xp(level)-int(growth.p.xp))
	return L.say("Lv.%d 解锁 · 还差 %d 经验","Unlock at Lv.%d · %d XP to go") % [level,to_go]

func apply(k: String) -> bool:
	if not owned.has(k) or not k in IDS: return false
	if k in HOMES: growth.data.home_layout = HOMES[k]
	elif k=="sky": growth.data.home_layout = growth.data.get("coast_layout",0)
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
	p.soft = p.ink.lerp(p.card,0.12 if k=="sky" else 0.24)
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
		if p.id=="orbit": b.dark = false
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
	var border: Color = p.key if p.id in ["gold","paper","wood","chalk"] else p.edge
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
		if p.id=="sky" and not p.night:
			normal.border_color = Color("abcff4")
			if active:
				normal.border_width_bottom = 4
				normal.border_color = p.key.darkened(0.17)
				normal.shadow_size = 13
			elif b.size.y>=90:
				normal.bg_color.a = 0.75
		if p.id=="wood":
			normal.border_color = bg.darkened(0.27)
			normal.border_width_bottom = 7
		if p.id=="galaxy" and active:
			normal.shadow_color = Color(p.key,0.32)
			normal.shadow_offset = Vector2.ZERO
			normal.shadow_size = 12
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
