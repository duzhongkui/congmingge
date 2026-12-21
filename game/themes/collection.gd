extends RefCounted

const L = preload("res://locale.gd")
const IDS := ["sky","night","forest","paper","ink","sakura","galaxy","gold","chalk","wood"]
const OLD := ["sky","forest","galaxy","ink","gold"]
const META := {
	"sky":["海风晴空","Sea Breeze","乘上开往海边的列车","A train ride along the coast","",0,24,523.25],
	"night":["月夜","Midnight","月下行舟，安静一局","A quiet crossing by moonlight","",0,22,329.63],
	"forest":["森林","Forest","松涛与林间微光","A trail through the evergreens","level",10,32,392.0],
	"paper":["羊皮纸","Parchment","在旧地图上留下笔迹","Trace a route in blue ink","unique",50,10,440.0],
	"ink":["水墨","Ink Wash","远山近墨，落子成画","Brushwork among misty peaks","streak",30,8,293.66],
	"sakura":["樱花","Sakura","花开山麓，春风入格","A spring breeze in the foothills","active",15,36,659.25],
	"galaxy":["星河","Galaxy","循着星光寻找答案","Follow the stars to a solution","level",20,28,493.88],
	"gold":["黑金","Royal Gold","以星光铸成桂冠","A crown forged from stars","stars",10000,12,587.33],
	"chalk":["黑板","Chalkboard","重温粉笔落在黑板上的声音","Back to the classroom","unique",10,9,349.23],
	"wood":["木质","Woodcraft","细看一圈圈木纹","A puzzle carved in warm wood","perfect",30,16,261.63]
}
# Background, panel, text, primary, player digits, selection, peers, cage, error, ornament.
const PALETTES := {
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
const DARK := ["night","galaxy","gold","chalk"]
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
	p.merge({"owned":{"sky":true,"night":true},"system_theme":false})
	owned = p.owned
	if p.skin in IDS: owned[p.skin] = true
	else: p.skin = "sky"
	unlock()
	use(current())

func current() -> String:
	if not growth.p.system_theme: return growth.p.skin
	if DisplayServer.is_dark_mode_supported():
		return "night" if DisplayServer.is_dark_mode() else "sky"
	return growth.p.skin

func amount(k: String) -> int:
	var metric: String = META[k][4]
	if metric == "level": return growth.level
	return growth.p.stats.get(metric,0)

func unlock() -> void:
	for k in IDS:
		if not owned.has(k) and amount(k)>=META[k][5]:
			owned[k] = true
			growth.notices.append(("Theme unlocked · " if L.english else "主题解锁 · ")+title(k))

static func title(k: String) -> String:
	return META[k][1 if L.english else 0]

static func description(k: String) -> String:
	return META[k][3 if L.english else 2]

func condition(k: String) -> String:
	var values := {"level":["玩家等级","Level"],"unique":["不同题目","Puzzles"],"streak":["连续天数","Day streak"],"active":["活跃天数","Days played"],"stars":["收集星星","Stars"],"perfect":["三星通关","Perfect"]}
	if owned.has(k): return "Unlocked" if L.english else "已解锁"
	return "%s  %d / %d" % [values[META[k][4]][int(L.english)],amount(k),META[k][5]]

func apply(k: String) -> bool:
	if not owned.has(k) or not k in IDS: return false
	growth.p.skin = k
	growth.p.system_theme = false
	use(k)
	return true

func use(k: String) -> void:
	if id==k: return
	id = k
	c = palette(k)
	growth.data.dark = c.dark

static func palette(k: String) -> Dictionary:
	var parts := str(PALETTES[k]).split(" ")
	var names := ["bg","card","ink","key","digit","sel","peer","line","error","pop"]
	var p := {"id":k,"dark":k in DARK,"radius":META[k][6]}
	for i in names.size(): p[names[i]] = Color(parts[i])
	p.onkey = Color("#142136") if p.dark else Color.WHITE
	p.edge = p.card.lerp(p.line,0.19)
	p.soft = p.ink.lerp(p.card,0.12 if k=="sky" else 0.24)
	p.note = p.ink.lerp(p.card,0.13)
	p.frame = p.line.lerp(p.card,0.54)
	return p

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
		if p.id=="sky":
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
	pressed.bg_color = bg.lerp(p.ink,0.1)
	pressed.shadow_size = 0
	var disabled := box(p.bg.lerp(p.line,0.09),p.radius)
	for state in ["normal","hover"]: b.add_theme_stylebox_override(state,normal)
	for state in ["pressed","hover_pressed"]: b.add_theme_stylebox_override(state,pressed)
	b.add_theme_stylebox_override("disabled",disabled)
	b.add_theme_color_override("font_disabled_color",p.ink.lerp(p.bg,0.42))
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
		b.add_theme_color_override(state,p.onkey if active else p.ink)

