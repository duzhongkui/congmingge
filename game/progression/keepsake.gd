extends Control
## Every existing achievement belongs to one cabinet drawer. The bronze
## charm carries the original insignia, so rank and identity remain visible.

const L = preload("res://locale.gd")
const ART := [
	preload("res://progression/souvenirs/jade.svg"),
	preload("res://progression/souvenirs/folding_fan.svg"),
	preload("res://progression/souvenirs/silk_fan.svg"),
	preload("res://progression/souvenirs/sachet.svg")
]
const FAMILIES := {
	"初入格界":0, "持之以恒":0, "解题达人":1, "逻辑大师":1, "棋盘征服":2,
	"速度挑战":2, "完美主义":2, "难度挑战":3, "每日挑战":3, "隐藏成就":3
}
const TITLES := [["玉佩","Jade"],["折扇","Folding fan"],["团扇","Silk fan"],["香囊","Sachet"]]
const LONG := [["湖心玉佩","Lake jade pendant"],["烟波折扇","Misty hills fan"],["荷风团扇","Lotus silk fan"],["藕花香囊","Lotus sachet"]]
const PALETTE := ["7e6a52","236953","255a7e","804565","ac4e27"]
const DYES := ["379570","4290b1","8576a7","b16161","62805e"]
static var glazes := {}

var index: int
var lit: bool
var rank: int
var charm: Texture2D

static func family(a: Dictionary) -> int:
	return FAMILIES.get(a.category,0)

static func title(f: int,long_name:=false) -> String:
	return (LONG if long_name else TITLES)[f][int(L.english)]

static func place(h, f: int,x: int,y: int,side: int,got:=true,a: Dictionary={}) -> Control:
	var art := new()
	art.index = f
	art.lit = got
	art.size = Vector2.ONE*side
	art.position = Vector2(x,y)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if a:
		art.rank = int(a.rarity)
		var glyph: String = {"mountains":"mountain","jewel":"crown"}.get(a.symbol,a.symbol)
		art.charm = load("res://themes/insignia/"+glyph+".svg")
		# The mark determines its glaze on every visit, without new save data.
		var tint := posmod(glyph.hash(),DYES.size()+1)
		if got and tint<DYES.size():
			if not glazes.has(tint):
				var glaze := ShaderMaterial.new()
				glaze.shader = preload("res://progression/souvenirs/dye.gdshader")
				glaze.set_shader_parameter("dye",Color(DYES[tint]))
				glazes[tint] = glaze
			art.material = glazes[tint]
	h.panel.add_child(art)
	return art

func _draw() -> void:
	var color := Color.WHITE if lit else Color("8c978f",0.60)
	draw_texture_rect(ART[index],Rect2(Vector2.ZERO,size),false,color)
	if not charm: return
	var center := size*Vector2(0.82,0.80)
	var r := size.x*0.166
	var gold := Color("daa85a") if lit else Color("a29b87")
	var pigment := Color(PALETTE[rank]) if lit else Color("60736d")
	draw_circle(center+Vector2.DOWN*r*0.13,r,gold.darkened(0.28),true,-1,true)
	draw_circle(center,r,gold,true,-1,true)
	draw_circle(center,r*0.85,pigment,true,-1,true)
	draw_arc(center,r*0.90,0,PI,20,Color("fff1b9"),r*0.08,true)
	draw_texture_rect(charm,Rect2(center-Vector2.ONE*r*0.57,Vector2.ONE*r*1.14),false,Color("fff1c4"))
	if rank>=3:
		var tip := center+Vector2(0.63,-0.66)*r
		var arm := 0.53*r
		draw_colored_polygon([tip+Vector2.UP*arm,tip+Vector2(2,-2),tip+Vector2.RIGHT*arm,tip+Vector2(2,2),tip+Vector2.DOWN*arm,tip+Vector2(-2,2),tip+Vector2.LEFT*arm,tip+Vector2(-2,-2)],Color("fff0ad"))
