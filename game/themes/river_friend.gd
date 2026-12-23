extends Control
## The home, album and catalog scale both the water and the character
## from one 720 × 450 plane, including pointer coordinates.

const PET = preload("res://themes/art/journeys/south.svg")
const River = preload("res://themes/river_scene.gd")
const CANVAS := River.CANVAS
# Perch centres on the near shore, paired with RiverScene.water_at().
# The dock is where the pet enters the open water beside its own rock.
const PERCHES := [
	Vector2.ZERO, Vector2(564,362), Vector2(523,377), Vector2(592,367),
	Vector2(552,376), Vector2(586,379), Vector2(514,362), Vector2(540,374),
	Vector2(573,365), Vector2(608,379), Vector2(527,371), Vector2(579,373),
	Vector2(546,375), Vector2(535,367),
]
var home: Vector2
var dock: Vector2

var month: int
var festival: String
var strength: float
var captioned: bool
var light := Color.WHITE
var elapsed := 0.0
var pending := 0.0
var at: Vector2
var source: Vector2
var destination: Vector2
var tap: Vector2
var since := 100.0
var duration := 0.0
var afloat := 0.0
var dive := 0.0
var lift := 0.0
var facing := 1.0
var return_at := 0.0
var return_duration := 0.0

func _init(m: int,hour: int,holiday: String,night: bool,amount: float,has_caption:=false) -> void:
	month = m
	home = PERCHES[m]
	dock = Vector2(maxf(437,home.x-124),350)
	at = home
	source = home
	destination = home
	tap = home
	festival = holiday
	captioned = has_caption
	strength = maxf(0,amount)
	if night or hour<5 or hour>=19: light = Color("bdcfe3")
	elif hour>=16 or hour<8: light = Color("ffedcf")
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	set_process(strength>0)

# Keep the whole silhouette in the near channel, including the lotus hat
# and both paddles. The left side of the rock is the only landing place.
# Both legs and any redirected stroke pass through these same bounds.
func swim_point(point: Vector2) -> Vector2:
	var x := point.x
	if x>=dock.x:
		return Vector2(x,lerpf(dock.y,home.y,smoothstep(dock.x,home.x,x)))
	var clearance := dock.x-x
	var far := River.hull_limit(x,month,64)+47
	var near := 350.0 if captioned else 402.0
	if month==12: near = minf(near,310+0.40*(x-66)-34)
	return Vector2(x,clampf(point.y,maxf(far,dock.y-clearance),minf(near,dock.y+clearance)))

func touch(event: InputEvent) -> void:
	if strength<=0 or not size.x or not size.y: return
	if event is InputEventMouseButton:
		if not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
	elif event is InputEventScreenTouch:
		if not event.pressed: return
	else: return
	var point: Vector2 = event.position/size*CANVAS
	if not River.water_at(point,month): return
	var left := 116.0
	match month:
		2: left = 278.0 if captioned else 116.0 # market quay
		3: left = 273.0 # pier
		6: left = 255.0 # granite landing
		7: left = 306.0 # lotus leaves
		12: left = 267.0 # kettle and lattice
	var petting := ((point-at)*size/CANVAS).length()<54*size.x/720
	source = at
	if petting: point = source+Vector2(125 if source.x<left+70 else -152,-13)
	point.x = clampf(point.x,left,dock.x-15)
	destination = swim_point(point)
	tap = destination
	duration = 0.30+source.distance_to(destination)/286.0
	return_duration = 0.38+destination.distance_to(home)/266.0
	return_at = duration+1.43
	since = 0
	queue_redraw()

func _process(delta: float) -> void:
	pending += delta
	if pending<1.0/30: return
	elapsed += pending
	since += pending
	var dt := pending
	pending = 0.0
	if since>=return_at+return_duration:
		at = home
		afloat = 0
		dive = 0
		lift = 0
		facing = 1
	else:
		var age := since-duration
		if since<return_at:
			at = swim_point(source.lerp(destination,smoothstep(0.0,duration,since)))
		else:
			at = swim_point(destination.lerp(home,smoothstep(return_at,return_at+return_duration,since)))
		afloat = 1-smoothstep(dock.x,home.x,at.x)
		# Reverse direction while submerged. Interrupting a dive or a head
		# lift continues from its current depth instead of popping upright.
		var heading := -1 if destination.x>source.x else 1
		if age>=0.56: heading = -1 if at.x<328 else 1
		var turning := heading!=facing
		var submerge := turning or (age>0.17 and age<0.77)
		dive = move_toward(dive,1 if submerge else 0,dt*3.6)
		if turning and dive>=1: facing = heading
		lift = move_toward(lift,1 if age>0.96 and age<1.34 else 0,dt*4.5)
	queue_redraw()

func oval(p: Vector2,r: Vector2,col: Color,angle:=0.0) -> void:
	var pts := PackedVector2Array()
	for i in 28: pts.append(p+(Vector2.from_angle(TAU*i/28)*r).rotated(angle))
	draw_colored_polygon(pts,col)

func ripple(p: Vector2,r: float,opacity: float) -> void:
	if opacity<=0: return
	for i in 3:
		var pts := PackedVector2Array()
		for j in 18:
			var a := TAU*i/3+j*0.091+elapsed*0.4
			pts.append(p+Vector2(cos(a),sin(a)*0.19)*r)
		draw_polyline(pts,Color("fff8ce",opacity),1.7,true)

func stone() -> void:
	draw_set_transform((home+Vector2(0,32))*size/CANVAS,0,Vector2.ONE*size.x/720)
	oval(Vector2(0,13),Vector2(90,10),Color("124744",0.31))
	oval(Vector2(1,5),Vector2(67,8),Color("fff5da",0.5))
	var rock := PackedVector2Array([Vector2(-74,6),Vector2(-65,-7),Vector2(-45,-13),Vector2(-1,-16),Vector2(38,-13),Vector2(63,-6),Vector2(73,4),Vector2(62,11),Vector2(27,14),Vector2(-29,14),Vector2(-65,11)])
	draw_colored_polygon(rock,Color("355559")*light)
	draw_colored_polygon([rock[0],rock[1],rock[2],rock[3],rock[4],rock[5],Vector2(45,1),Vector2(5,7),Vector2(-47,4)],Color("749387")*light)
	draw_polyline([rock[0],rock[1],rock[2],rock[3]],Color("d5ddbb")*light,2,true)
	oval(Vector2(52,4),Vector2(9,1.5),Color("dae8cd")*light,-0.29)
	for j in 2:
		var x := -50+102*j
		oval(Vector2(x,-4),Vector2(14,4),Color("658653")*light)
		for i in 3:
			var v := Vector2(3-6*j,-6).rotated(i*0.62-0.64)
			oval(Vector2(x,-5)-v,Vector2(8,3),Color("96ba6f")*light,v.angle())
	if month in [12,1,2]:
		oval(Vector2(53,-6),Vector2(14,4),Color("e0ece5")*light,0.16)
		oval(Vector2(-49,-6),Vector2(18,4),Color("fefde9")*light,-0.2)
	oval(Vector2(0,-3),Vector2(49,7),Color("112b2d",0.41*(1-afloat)))
	ripple(Vector2(0,10),77+7*sin(elapsed*1.3),0.52)

func flower(center: Vector2,r: float,col: Color) -> void:
	for i in 5:
		var a := TAU*i/5-PI/2
		var pt := center+Vector2.from_angle(a)*r*0.6
		oval(pt,Vector2(0.6,0.44)*r,col.darkened(0.22),a)
		oval(pt+Vector2.UP*r*0.1,Vector2(0.59,0.42)*r,col,a)
	oval(center,r*Vector2(0.35,0.32),Color("ffe588"))

func attire(t: float,line: float) -> void:
	if month in [12,1,2] and line>167:
		# Ends of the winter scarf behind the knot.
		var end := Vector2(193,141+5*sin(t*2.1))
		draw_polyline([Vector2(149,158),Vector2(171,150),end],Color("a63b2a"),14,true)
		draw_line(end-Vector2(4,-2),end+Vector2(1,5),Color("fdce80"),5,true)
		draw_polyline([Vector2(113,179),Vector2(139,169),Vector2(160,151),Vector2(169,125)],Color("a53628"),18,true)
		draw_polyline([Vector2(110,176),Vector2(139,166),Vector2(157,150),Vector2(166,124)],Color("ee6040"),12,true)
		oval(Vector2(153,157),Vector2(12,10),Color("f7804b"))
	elif month in [3,4,5]:
		flower(Vector2(94,37),19,Color("ffbac0")*light)
		flower(Vector2(121,40),10,Color("fff0d8")*light)
	elif month in [6,7,8]:
		var pt := Vector2(88,17)
		draw_line(Vector2(87,38),pt,Color("4b905e"),6,true)
		oval(pt,Vector2(51,15),Color("337d62")*light,0.11)
		oval(pt+Vector2.UP*5,Vector2(50,14),Color("99c766")*light,0.11)
		for i in 8:
			var v := Vector2.from_angle(i*TAU/8)*Vector2(43,12)
			draw_line(pt+Vector2.UP*5,pt+v.rotated(0.11)+Vector2.UP*5,Color("e1eda4",0.61),2,true)
		oval(Vector2(109,9),Vector2(5,3),Color("f2ffdf"))
	else:
		for i in 3: flower(Vector2(77+i*13,32+9*(i%2)),9,Color("ffba42")*light)
	if festival and line>138:
		var hang := Vector2(243+8*sin(2.6*t),113)
		draw_polyline([Vector2(213,71),Vector2(228,57),hang],Color("8a5634"),4,true)
		draw_line(hang,hang+Vector2.DOWN*33,Color("e65f23"),6,true)
		for i in 5: draw_circle(hang,21+i*4,Color("ffba4e",0.06))
		oval(hang,Vector2(21,20),Color("d9432a"))
		oval(hang,Vector2(14,19),Color("ff8336"))
		oval(hang,Vector2(8,19),Color("ffcb58"))
		for dy in [-19,19]:
			draw_line(hang+Vector2(-11,dy),hang+Vector2(11,dy),Color("763b22"),5,true)

func paddle(anchor: Vector2,t: float,front: bool) -> void:
	var v := Vector2.from_angle(1.61+0.67*sin(t))*29
	var ink := Color("409684" if front else "2c7f74")*light
	oval(anchor+v*0.71,Vector2(34,13),ink,v.angle())
	if front: oval(anchor+v*0.67,Vector2(31,11),Color("92d6a4")*light,v.angle())

func _draw() -> void:
	if not size.x or not size.y: return
	var unit := size/CANVAS
	var t := elapsed*strength
	var age := since-duration
	var stroke := t*10
	var depth := lerpf(1,0.81,afloat)
	var center := at*unit+Vector2.DOWN*32*(unit.y-unit.x)*(1-afloat)
	var s := unit.x*depth*0.401
	var water := center+Vector2(0,24*s)
	stone()
	draw_set_transform(Vector2.ZERO)
	if since<1.05: ripple(tap*unit,since*82,0.82*(1-since/1.05))
	if afloat:
		oval(water,Vector2(137,18)*s,Color("1c4546",0.35*afloat))
		for j in 2:
			var phase := fposmod(t+j*0.5,1.0)
			ripple(water+Vector2(24*s*facing,0),s*(100+87*phase),afloat*(1-phase)*0.67)
	if dive<0.99:
		var pitch := -sin(PI*dive)*0.17+sin(t*2.3)*0.022+lift*0.044
		var pivot := center+Vector2(0,(1.9*sin(2.3*t)+142.0*dive-8*lift)*s)
		var scale_xy := Vector2(s*facing,s)
		draw_set_transform(pivot-Vector2(150*s*facing,120*s).rotated(pitch*facing),pitch*facing,scale_xy)
		var line := lerpf(240.0,168.0,afloat)-dive*155+8*lift
		if afloat>0.61 and dive<0.07: paddle(Vector2(73,145),stroke+PI,false)
		draw_texture_rect_region(PET,Rect2(0,0,300,line),Rect2(0,0,600,line*2),light)
		if afloat>0.61 and dive<0.07: paddle(Vector2(144,149),stroke,true)
		if line>53: attire(t,line)
		if fposmod(t,4.73)>4.53 and line>146:
			for eye in [Vector2(43,113),Vector2(111,112)]:
				oval(eye,Vector2(15,17),Color("99d7ad")*light)
				draw_arc(eye+Vector2.UP*4,13,0.28,PI-0.28,16,Color("315f51"),4,true)
		draw_set_transform(Vector2.ZERO)
	if afloat:
		draw_line(water+Vector2(-101,24)*s,water+Vector2(53,24)*s,Color("fffad2",0.75*afloat*(1-dive)),1.9,true)
	if age>0.13 and age<1.68:
		for i in 9:
			var phase := clampf((age-0.14-i*0.09)/0.71,0,1)
			if phase<=0 or phase>=1: continue
			var bubble := water+Vector2(sin(i*2.3+phase)*32,-49*phase)
			var opacity := sin(phase*PI)
			draw_circle(bubble,3+i%4,Color("e3fffd",opacity),false,1.3,true)
			draw_circle(bubble-Vector2.ONE,1.4,Color("ffffeb",opacity),true,-1,true)
