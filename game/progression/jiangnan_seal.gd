extends Control
## Hand-stamped dates and miniature scenic seals. Coordinates use a 100-unit
## block so the same mark works on a calendar, a scroll or a large print.

enum { DAY, MILESTONE, EDITION }
const RED := Color("b33427")
const RICE := Color("fff5d7")
const GOLD := Color("c89d5d")
const L = preload("res://locale.gd")

var kind: int
var number: int
var year: int
var earned: bool

static func edition_mark(y: int, month: int, active: bool) -> Control:
	var mark := new()
	mark.kind = EDITION
	mark.number = month
	mark.earned = active
	mark.year = y
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return mark

static func place(parent: Control, style: int, value: int, x: float, y: float, side: float, active:=true, edition:=0) -> Control:
	var mark := new()
	mark.kind = style
	mark.number = value
	mark.earned = active
	mark.year = edition
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.position = Vector2(x,y)
	mark.size = Vector2.ONE*side
	mark.pivot_offset = mark.size/2
	mark.rotation = deg_to_rad([-5.0,2.0,-1.0,4.0,-3.0][(value+edition)%5]) if active else 0
	parent.add_child(mark)
	return mark

static func milestone_title(i: int) -> String:
	return [L.say("泛舟","Skiff"),L.say("过桥","Bridge"),L.say("登楼","Pagoda"),L.say("赏月","Moon")][i-1]

func _draw() -> void:
	var unit := size.x/100
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*unit)
	var pigment := RED.lerp(Color("d24b32"),float(number%3)*0.19)
	var bg := pigment if earned else Color("e1d7b9")
	var fg := RICE if earned else Color("837556")
	var edge := GOLD if kind==EDITION and earned else fg
	var shape := PackedVector2Array([Vector2(6,3),Vector2(37,2),Vector2(80,3),Vector2(95,2),Vector2(98,7),Vector2(97,45),Vector2(98,92),Vector2(95,97),Vector2(61,97),Vector2(7,98),Vector2(3,94),Vector2(2,47),Vector2(3,8)])
	draw_colored_polygon(shape,bg)
	shape.append(shape[0])
	draw_polyline(shape,bg.darkened(0.07),2,true)
	draw_rect(Rect2(8,8,84,84),edge,false,2.8,true)
	# Fine worn spots on the raised edge without obscuring the day number.
	for j in 20:
		var v := Vector2(4+posmod(13*j+number*7,92),4+(j%3)*2)
		var pt := Vector2(50,50)+(v-Vector2(50,50)).rotated((j%4)*PI/2)
		draw_circle(pt,1.2,Color(fg,0.61),true,-1,true)
	if kind==DAY:
		if number:
			draw_string(get_theme_default_font(),Vector2(6,69),str(number),HORIZONTAL_ALIGNMENT_CENTER,88,57,fg)
		else:
			draw_polyline([Vector2(23,48),Vector2(41,66),Vector2(78,28)],fg,9,true)
		return
	if kind==MILESTONE:
		motif(number,fg)
		waves(73,fg)
		return
	# The small format favours a legible month over the edition year.
	var pattern: int = 3 if not number else [3,2,1,2,3,2,1,1,4,3,2,3][number-1]
	motif(pattern,fg)
	draw_line(Vector2(13,62),Vector2(87,62),edge,2.6,true)
	var title := str(year) if number==0 else "%02d" % number
	if size.x>=142 and number>0: title = "%d·%02d" % [year,number]
	draw_string(get_theme_default_font(),Vector2(9,85),title,HORIZONTAL_ALIGNMENT_CENTER,82,19 if title.length()>4 else 23,fg)

func waves(y: int,ink: Color) -> void:
	for i in 3:
		var x := 21+i*9
		draw_line(Vector2(x,y+i*5),Vector2(80-i*7,y+i*5),ink,2.6,true)

func motif(index: int,ink: Color) -> void:
	match index:
		1:
			draw_polyline([Vector2(15,44),Vector2(24,52),Vector2(71,52),Vector2(85,42)],ink,5,true)
			draw_arc(Vector2(50,49),17,PI,TAU,30,ink,5,true)
			draw_line(Vector2(60,50),Vector2(75,26),ink,3,true)
			draw_circle(Vector2(26,24),7,ink,true,-1,true)
		2:
			draw_arc(Vector2(50,62),30,PI+0.17,TAU-0.17,40,ink,5,true)
			draw_arc(Vector2(50,62),18,PI+0.26,TAU-0.26,40,ink,4,true)
			for i in 5:
				var direction := Vector2.from_angle(PI+0.36+i*0.60)
				draw_line(Vector2(50,62)+direction*28,Vector2(50,62)+direction*38,ink,4,true)
			draw_circle(Vector2(68,20),6,ink,true,-1,true)
		3:
			draw_line(Vector2(50,13),Vector2(50,25),ink,3,true)
			for i in 3:
				var y := 17+i*14
				var w := 17+i*6
				draw_colored_polygon([Vector2(50,y),Vector2(50+w,y+9),Vector2(50-w,y+9)],ink)
				for dir in [-1,1]:
					var x: int = 50+dir*(w-10)
					draw_line(Vector2(x,y+6),Vector2(x,y+14),ink,4,true)
			draw_line(Vector2(20,58),Vector2(80,58),ink,3,true)
		4:
			draw_circle(Vector2(50,31),15,ink,true,-1,true)
			draw_polyline([Vector2(13,53),Vector2(30,41),Vector2(51,53),Vector2(70,45),Vector2(87,53)],ink,3.5,true)
			draw_line(Vector2(22,57),Vector2(76,57),ink,2.6,true)
