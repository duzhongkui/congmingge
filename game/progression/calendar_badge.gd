extends Control

# A dated seal. The outer enamel is the edition colour, the centre is the month.
const EDITIONS := ["2165af","8054b0","037c81","ad4b53","35558a","7c5e38"]
const SEASONS := ["a9ddff","c2befc","94e3b4","fdaac8","8fe1cd","87dafa","ffba77","ffc556","f59c73","f0bd87","bbabc9","83caea"]
var year: int
var month: int
var earned: bool

func _init(edition: int, index: int, complete: bool) -> void:
	year = edition
	month = index
	earned = complete
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var s := size.x/120
	draw_set_transform(Vector2.ONE*60*s,0,Vector2.ONE*s)
	var edge := Color(EDITIONS[year%EDITIONS.size()]) if earned else Color("617994")
	var accent := Color(SEASONS[month-1] if month else "ffcb59") if earned else Color("d6e1ec")
	var shape := PackedVector2Array()
	for i in 48:
		shape.append(Vector2.from_angle(i*TAU/48)*(59 if i%2 else 54))
	draw_colored_polygon(shape,accent)
	draw_circle(Vector2.ZERO,50,edge)
	draw_arc(Vector2.ZERO,46,0,TAU,64,accent,2,true)
	for i in 12:
		var p := Vector2.from_angle(i*TAU/12-PI/2)*39
		draw_circle(p,3 if i==month%12 else 1.3,accent)
	var font := get_theme_default_font()
	if month:
		draw_string(font,Vector2(-39,3),"%02d" % month,HORIZONTAL_ALIGNMENT_CENTER,78,36,Color.WHITE)
	else:
		var star := PackedVector2Array()
		for i in 10:
			star.append(Vector2(0,-1).rotated(i*PI/5)*(22 if i%2==0 else 11)+Vector2(0,-11))
		draw_colored_polygon(star,accent)
	draw_rect(Rect2(-48,10,96,25),accent)
	draw_string(font,Vector2(-45,30),str(year),HORIZONTAL_ALIGNMENT_CENTER,90,22,Color("112e50"))
