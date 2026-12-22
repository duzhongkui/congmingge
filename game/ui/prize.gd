extends Control

const Kit = preload("res://themes/collection.gd")
const L = preload("res://locale.gd")
const PAW = preload("res://themes/icons/paw.svg")
const CAT = preload("res://themes/art/reader.svg")
const ASTRO = preload("res://themes/art/stargazer.webp")
const SPARKLE = preload("res://themes/icons/star.svg")

var palette: Dictionary
var result: Dictionary
var time := 1.8
var more := false
var special := false
var boost := 1.0

func _init(skin: Dictionary, earned: Dictionary) -> void:
	palette = skin
	result = earned
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(720,510)

func box(rect: Rect2,paint: Color,radius: int) -> void:
	draw_style_box(Kit.box(paint,radius),rect)

func star(origin: Vector2,r: float,active: bool,t: float) -> void:
	var pulse := 1.0+sin(t*PI)*0.17*boost
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(Vector2.from_angle(i*PI/5-PI/2)*r*(0.53 if i%2 else 1.0)*pulse)
	pts.append(pts[0])
	var gold := Color("ffbf38")
	var paper: Color = palette.card
	var line := Color("a9601a") if active else Color(palette.soft,0.56)
	draw_set_transform(origin+Vector2.DOWN*6)
	draw_colored_polygon(pts,line)
	draw_polyline(pts,line,9,true)
	draw_set_transform(origin)
	draw_colored_polygon(pts,gold if active else paper.lerp(palette.edge,0.58))
	draw_polyline(pts,line,6,true)
	if active:
		draw_polyline([pts[8]*0.73,pts[9]*0.73,pts[0]*0.73],Color("fff4b7"),5,true)
		draw_texture_rect(SPARKLE,Rect2(-8,-13,24,23),false,Color("fff6c5"))
	draw_set_transform(Vector2.ZERO)

func notebook(land: float,stamp: float) -> void:
	var c := palette
	var page := Color("fff2ce") if not c.dark else Color("4f4338")
	var edge := Color("c58744") if not c.dark else Color("ac8656")
	box(Rect2(59,95,602,276),edge,28)
	box(Rect2(59,87,602,275),Color("2a6757"),26)
	for i in 2:
		var x := 71+i*291
		box(Rect2(x,83,287,268),edge,20)
		box(Rect2(x,77,287,265),page,20)
		box(Rect2(x+5,74,277,259),page.lightened(0.06),18)
	for i in 7:
		draw_line(Vector2(386,127+i*30),Vector2(623,127+i*30),Color(edge,0.18),2,true)
	for i in 5:
		draw_circle(Vector2(348,113+i*48),6,edge)
		draw_circle(Vector2(372,113+i*48),6,edge)
		draw_line(Vector2(348,113+i*48),Vector2(372,113+i*48),Color("e3b565"),6,true)
	if special:
		draw_colored_polygon([Vector2(104,63),Vector2(145,63),Vector2(145,131),Vector2(125,116),Vector2(104,131)],Color("eea328"))
		draw_texture_rect(SPARKLE,Rect2(111,72,29,30),false,Color("fff2ad"))
	var hit := sin(stamp*PI)
	if c.id=="cafe":
		draw_texture_rect(CAT,Rect2(383,8+(1-land)*86+hit*16,234,146),false)
		if time<1.20 and time>0.85:
			draw_texture_rect(PAW,Rect2(458,113+hit*53,67,63),false,Color("ee8c39"))
	else:
		draw_texture_rect(preload("res://themes/icons/trophy.svg"),Rect2(437,50,123,116),false,c.key)
	if stamp>0:
		var ink := Color("ce6232" if not c.dark else "ffc06d",minf(stamp*3,1))
		draw_set_transform(Vector2(498,232),-0.18,Vector2.ONE*(1+(1-stamp)*0.82*boost))
		draw_arc(Vector2.ZERO,65,0,TAU,64,ink,4,true)
		draw_arc(Vector2.ZERO,56,0,TAU,64,ink,1.5,true)
		draw_texture_rect(PAW,Rect2(-24,-45,48,47),false,ink)
		var text := L.say("完成","DONE")
		if result.first_daily:
			text = result.key.get_slice("/",2).right(5).replace("-","/")
			draw_rect(Rect2(-55,12,110,28),page)
		draw_string(get_theme_default_font(),Vector2(-55,33),text,1,110,23,ink)
		draw_set_transform(Vector2.ZERO)

func voyage(land: float,stamp: float) -> void:
	var c := palette
	var here := Vector2(217,209)
	for i in 18:
		var point := Vector2(99+(i*167)%533,43+(i*89)%304)
		draw_circle(point,2+i%3,Color(c.pop,0.65))
	for i in 3:
		draw_arc(here,126+i*10,0,TAU,80,Color(c.digit,0.4-i*0.10),2,true)
	var path := [Vector2(307,287),Vector2(395,306),Vector2(545,267),Vector2(612,123)]
	for i in 3:
		var lit: bool = i<result.stars and time>=1.06+0.15*i
		draw_dashed_line(path[i],path[i+1],c.pop if lit else c.edge,4,8,true)
		draw_circle(path[i+1],8,c.pop if lit else c.soft)
	draw_texture_rect(ASTRO,Rect2(214+172*land,89-68*sin(land*PI),219,214),false)
	if special and stamp:
		draw_line(Vector2(609,127),Vector2(609,59),c.ink,4,true)
		draw_colored_polygon([Vector2(609,59),Vector2(657,72),Vector2(609,89)],c.pop)

func arcade(stamp: float) -> void:
	var shell := Color("263c49")
	var lcd := Color("c2dc99")
	box(Rect2(63,43,594,321),Color("925026"),42)
	box(Rect2(63,34,594,320),Color("ffbd3d"),42)
	box(Rect2(87,77,259,263),shell,20)
	box(Rect2(102,92,229,233),lcd,11)
	for i in 6:
		draw_rect(Rect2(413+i*28,90,14,34),shell)
	for i in 3:
		draw_circle(Vector2(436+i*54,151),11,Color("f74932") if i<result.stars and time>1.07+0.15*i else shell)
	var offset := (1-stamp)*55
	box(Rect2(398,191-offset,195,61),shell,12)
	box(Rect2(408,198-offset,175,42),lcd,6)
	draw_string(get_theme_default_font(),Vector2(411,229-offset),"CLEAR!",1,170,30,shell)
	if special:
		for i in 7:
			draw_rect(Rect2(423+i*22,294,14,15),shell if i%2 else Color("bf4228"))

func _draw() -> void:
	var land := smoothstep(0.65,1.05,time)
	var stamp := smoothstep(0.95,1.16,time)
	match palette.id:
		"orbit","galaxy": voyage(land,stamp)
		"handheld": arcade(stamp)
		_: notebook(land,stamp)
	for i in 3:
		var phase := clampf((time-1.05-0.14*i)/0.16,0,1)
		star(Vector2(216+i*144,419 if i!=1 else 390),57 if i!=1 else 72,i<result.stars and phase>0,phase)
	if more and time>1.04 and time<1.8:
		var travel := (time-1.04)/0.76
		for i in 40:
			var side := -1 if i%2 else 1
			var pos := Vector2(360+side*(170+i%3*18+travel*(65+i%7*20)),383)
			pos.y += 172*travel-(180+i%9*34)*sin(PI*travel)
			draw_set_transform(pos,travel*(3+i%6))
			var pigment: Color = [palette.digit,palette.pop,Color("fdad30"),Color("f67f6d")][i%4]
			draw_rect(Rect2(-5,-9,10,18),Color(pigment,sin(PI*travel)*boost))
		draw_set_transform(Vector2.ZERO)
	if time>1.06 and (more or result.stars==3 or special):
		for i in (36 if more else 12):
			var ang := i*2.4
			var t := minf(1,(time-1.06)*1.6)
			var pt := Vector2(360,233)+Vector2(cos(ang)*(292+t*45),sin(ang)*(157+t*42))
			if not more and absf(cos(ang))<0.68: continue
			draw_texture_rect(SPARKLE,Rect2(pt-Vector2.ONE*13,Vector2.ONE*(20+i%3*6)),false,Color(palette.pop,0.79))
