extends Control
## Edition 1. Never reorder these tables. Future editions must branch by year.
const METALS := ["ffcf71","ceeaf1","f1a190","c2de96","e9c1ff","edac67"]
const GEMS := ["1d75bc","dd4857","078570","e89e15","356f99","863bb0","e9714c","2eacb5"]
const ENAMEL := ["3878a8","bd4437","428742","bc548e","147768","496bb6","077ca9","ac650d","987125","bf582d","887432","246d70"]
const ART := ["crown","snowflake","lamp-ceiling","sprout","flower-2","flower","cloud-rain","waves","sun","wheat","leaf","tree-deciduous","tree-pine"]
var year: int
var month: int
var earned: bool
var symbol: Texture2D
var edition: Array

static func design(y: int) -> Array:
	# 7919 is coprime to 8*6*12*8*5. Each tuple occurs once in 23040 years.
	var v := posmod((y-1970)*7919,23040)
	return [v%8,v/8%6,v/48%12,v/576%8,v/4608%5]

func _init(y: int,m: int,lit: bool) -> void:
	year = y
	month = m
	earned = lit
	edition = design(year)
	symbol = load("res://themes/insignia/"+ART[month]+".svg")
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var s := size.x/144
	draw_set_transform(Vector2.ONE*72*s,0,Vector2.ONE*s)
	var edge := Color(METALS[edition[1]]) if earned else Color("b4c3cc")
	var ink := Color(ENAMEL[month-1]) if month else Color("352761")
	var jewel := Color(GEMS[edition[3]]) if earned else Color("9ba9b1")
	if not earned: ink = ink.lerp(Color("a4b1bd"),0.66)
	var n: int = [60,6,8,10,24,16,12,36][edition[0]]
	for i in 3:
		var points := PackedVector2Array()
		for j in n:
			var r := float([69,66,59][i])
			if edition[0]>=4 and j%2: r *= 0.89
			points.append(Vector2.from_angle(j*TAU/n-PI/2)*r+Vector2.DOWN*(3 if i==0 else 0))
		draw_colored_polygon(points,[edge.darkened(.37),edge,ink.darkened(.24)][i])
		if i==1:
			points.append(points[0])
			draw_polyline(points,edge.lightened(.67),2,true)
	draw_circle(Vector2.ZERO,43,ink,true,-1,true)
	draw_arc(Vector2.ZERO,44,0,TAU,72,edge,2,true)
	var count: int = 12+edition[2]*2
	for i in count:
		var dir := Vector2.from_angle(i*TAU/count)
		draw_line(dir*47,dir.rotated(0.034 if edition[2]%2 else 0.0)*51,edge,2.5,true)
	for i in 4:
		var pos := Vector2.from_angle(i*PI/2)*52
		draw_circle(pos,6,edge)
		draw_circle(pos,4,jewel)
		draw_circle(pos-Vector2.ONE,1.6,Color.WHITE)
	draw_texture_rect(symbol,Rect2(-25,-31,50,50),false,Color.WHITE if month else edge)
	var w: int = 45+edition[4]*2
	var y: int = 30+edition[4]
	draw_colored_polygon([Vector2(-w,y-10),Vector2(w,y-10),Vector2(w-4,y),Vector2(w,y+13),Vector2(-w,y+13),Vector2(4-w,y)],edge)
	var title := "%04d · %02d" % [year,month] if month and size.x>102 else ("%02d" % month if month else str(year))
	draw_string(get_theme_default_font(),Vector2(-w,y+8),title,1,2*w,18 if title.length()>4 else 22,Color("203044"))
