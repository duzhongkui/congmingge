extends Control
## The painting, animated details and pet all use the same 720 × 450 plane.
const BARGE = preload("res://themes/art/journeys/barge.svg")
const SKIFF = preload("res://themes/art/journeys/skiff.svg")
const FISH = preload("res://themes/art/journeys/fish_lantern.svg")
const CANVAS := Vector2(720,450)
const BARGE_WIDTH := 188.0
const SKIFF_WIDTH := 173.0
# Waterline at left, middle and right, in the same order as the paintings
# in tools/jiangnan.py. The July lotus pond and November garden have no boats.
const LANES := [
	Vector3.ZERO, Vector3(291,213,268), Vector3(324,264,324),
	Vector3(286,248,262), Vector3(241,243,287), Vector3(288,220,292),
	Vector3(282,252,248), Vector3(233,223,233), Vector3(249,227,246),
	Vector3(275,258,252), Vector3(278,274,293), Vector3(276,276,276),
	Vector3(272,253,274), Vector3(265,251,274),
]
# Start x, horizontal velocity and relative size. The ferry, rain skiff
# and winter boat stay within a smaller reach clear of the pier and screens.
const ROUTES := [
	Vector3.ZERO, Vector3(447,-8,0.65), Vector3(254,10,1),
	Vector3(286,4,0.81), Vector3(462,-9,0.82), Vector3(366,7,0.65),
	Vector3(377,6,0.63), Vector3.ZERO, Vector3(157,11,0.71),
	Vector3(233,-7,0.69), Vector3(201,8,0.67), Vector3.ZERO,
	Vector3(354,4,0.58), Vector3(393,9,0.91),
]
var scene: Dictionary
var strength: float
var time := 0.0
var pending := 0.0
var month: int

func _init(state: Dictionary,amount: float) -> void:
	scene = state
	month = state.scene
	strength = amount
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	set_process(strength>0)

func _process(dt: float) -> void:
	pending += dt
	if pending<1.0/30: return
	time += pending*strength
	pending = 0.0
	queue_redraw()

static func channel(x: float,m: int) -> float:
	var lane: Vector3 = LANES[m]
	var edge := clampf((x-360)/360,-1,1)
	# A high stone quay on both sides of the February market.
	var t := edge*edge if m==2 else absf(edge)
	return lerpf(lane.y,lane.x if edge<0 else lane.z,t)

static func hull_limit(x: float,m: int,radius:=0.0) -> float:
	# The widest ship can approach from either side. All midpoints are
	# minima or lie on the slope, so the endpoints bound the whole interval.
	var reach := BARGE_WIDTH*0.5+radius
	return maxf(channel(x-reach,m),channel(x+reach,m))+8

static func water_at(point: Vector2,m: int) -> bool:
	if point.x<0 or point.x>720 or point.y>450 or point.y<hull_limit(point.x,m): return false
	match m:
		3: return point.x>209 or point.y>302
		6: return point.x>35 and (point.x>191 or point.y>275)
		7: return point.x>240 and point.x<612
		12:
			# Lattice, kettle and tea table.
			if point.x<64 or point.x>656 or (point.x<202 and point.y>=285): return false
			return point.y<=310+0.40*point.x
	return true

func position_on_river() -> Vector2:
	var route: Vector3 = ROUTES[month]
	if not route.z: return Vector2(-200,0)
	var x := fposmod(time*route.y+route.x+122,964)-122
	match month:
		3: x = route.x+73*(1-cos(time*route.y/73))
		6: x = route.x+108*sin(time*route.y/108)
		12: x = route.x+125*sin(time*route.y/125)
	return Vector2(x,channel(x,month)+sin(time*0.85)*1.7)

func draw_craft(warm: Color) -> void:
	var route: Vector3 = ROUTES[month]
	if not route.z: return
	var decorated: bool = month in [2,13] or (scene.night and month in [4,5,8,9])
	var ship := BARGE if decorated else SKIFF
	var craft := position_on_river()
	var distance := 1.0
	if month in [1,5]:
		distance = 0.72+0.34*absf(craft.x-360)/360
	var span := (BARGE_WIDTH if decorated else SKIFF_WIDTH)*route.z*distance
	var depth := span*ship.get_height()/float(ship.get_width())
	var tint := Color("ffebcf") if scene.night else Color.WHITE
	var unit := size/CANVAS
	draw_set_transform(craft*unit,0,Vector2(signf(route.y),1)*unit.x)
	# Broken reflection in widening horizontal strips, and a shallower wake
	# when the ferry rests against the landing.
	for i in 17:
		var sy := ship.get_height()*(0.90-i*0.05)
		var dx := (2+i*0.41)*sin(time*2.1+i*7.13)
		var slice := Rect2(0,sy,ship.get_width(),ship.get_height()*0.05)
		draw_texture_rect_region(ship,Rect2(-span*0.5+dx,i*2.3*route.z,span,2.5*route.z),slice,Color(tint,0.47-i*0.026))
	for i in 8:
		var at := Vector2(-span*0.35-3*i+sin(time+i)*4,2+i*0.85)
		draw_line(at,at+Vector2(13+3*i,-1),Color(warm,0.44-i*0.05),1.3,true)
	draw_texture_rect(ship,Rect2(-span/2,-depth*0.93,span,depth),false,tint)
	draw_set_transform(Vector2.ZERO,0,unit)

func glimmer(point: Vector2,radius: float,hue: Color,alpha: float) -> void:
	for i in 3:
		draw_circle(point,radius*(5-i),Color(hue,alpha*(0.04+i*0.035)))
	draw_circle(point,radius,Color(hue,alpha))

func rain(warm: Color) -> void:
	var downpour := month==6
	for i in (64 if downpour else 23):
		var at := Vector2(fposmod(i*153.8-time*33,720),fposmod(i*48.7+time*219,448))
		if downpour and (at.x<35 or at.y<28+76*pow(1-at.x/720,2)): continue
		draw_line(at,at+Vector2(-2,12),Color(0.93,1,1,0.39),1.1,true)
	for i in 10:
		var p := Vector2(26+i*73,321+i%3*31)
		if not water_at(p,month): continue
		var phase := fposmod(time*0.64+i*0.73,1)
		draw_set_transform(p*size/CANVAS,0,size/CANVAS*Vector2(1,0.26))
		draw_arc(Vector2.ZERO,4+phase*20,0,TAU,26,Color(warm,0.6-phase*0.6),2.5,true)
	draw_set_transform(Vector2.ZERO,0,size/CANVAS)
	if downpour:
		for i in 8:
			var x := (7+29*(32+i))*0.5625
			var y := 28+76*pow(1.0-x/720,2)
			var phase := fposmod(time*0.73+i*0.49,1)
			var drop := Vector2(x-2,y+phase*phase*275)
			draw_line(drop,drop+Vector2(0,4+phase*8),Color("efffff",0.73),1.8,true)

func flutter() -> void:
	var snow := month in [1,12]
	var hue := Color.WHITE
	match month:
		4: hue = Color("ffbed0")
		5: hue = Color("d8b5fb")
		10: hue = Color("ff8042")
		11: hue = Color("ffcb42")
	var speed := 12.0 if snow else 19.0
	for i in 26:
		var x := fposmod(i*93.6+time*speed+14*sin(i+time),720)
		var y := fposmod(i*47.3+time*(speed+i%13),452)
		var p := Vector2(x,y)
		if month==12 and (x<64 or x>656 or y<44 or (x<202 and y>276) or y>309+0.4*x): continue
		if snow:
			draw_circle(p,1+i%3*0.61,Color(hue,0.72))
		else:
			var tip := Vector2.from_angle(i+time*1.5)*3.7
			var wing := tip.orthogonal()*(0.57+0.25*cos(i+time*2.2))
			var tint := Color(hue,0.82)
			if month==11:
				draw_line(p-tip,p,tint,1.2,true)
				draw_colored_polygon([p-tip*0.29,p+wing*1.65+tip*0.41,p+tip+wing,p+tip*0.58,p+tip-wing,p-wing*1.65+tip*0.41],tint)
			else:
				draw_colored_polygon([p-tip,p-wing,p+tip,p+wing],tint)
	if month==12:
		# Steam from the kettle spout, inside the window.
		for i in 3:
			var strand := PackedVector2Array()
			for j in 18:
				var t := j/17.0
				strand.append(Vector2(190+i*4+sin(t*6-time*1.48+i)*t*10,310-t*(48+8*sin(time+i))))
			draw_polyline(strand,Color("fff8e3",0.33),2.6,true)

func pond() -> void:
	if scene.night:
		for i in 20:
			var x := 84+61*sin(i*3.3+time*0.35)+68*sin(i+time*0.52)
			var y := 215+36*sin(i*1.84+time*0.46)+58*cos(i*3.2)
			var at := Vector2(x if i%3 else 710-x*0.49,y)
			glimmer(at,2.3,Color("f7ff89"),0.46+0.41*sin(time*1.5+i))
	else:
		for i in 2:
			var x := (153 if i==0 else 552)+50*sin(time*0.57+i)
			var y := (173 if i==0 else 203)+14*sin(1.7*time+i)+6*sin(2.4*time)
			var at := Vector2(x,y)
			var flap := 0.5+0.47*sin(time*18+i)
			for side in [-1,1]:
				for v in [-1,1]:
					var end := at+Vector2(side*(18+v*2),flap*v*7)
					draw_line(at,end,Color("fffade",0.87),3.4,true)
					draw_line(at,end,Color("aacac0"),0.8,true)
			draw_line(at+Vector2(0,-3),at+Vector2(2,15),Color("c1472f"),2.6,true)
			draw_circle(at,2.4,Color("963332"))

func birds() -> void:
	if scene.night: return
	for i in (3 if month==3 else 6):
		var x := fposmod(time*21+433-21*i,895)-53
		var y := (184 if month==3 else 90)+9*sin(i*0.94+time*0.75)+i*3
		var wing := Vector2(9,5*sin(time*3.8+i)-3)
		draw_polyline([Vector2(x-wing.x,y+wing.y),Vector2(x,y),Vector2(x,y)+wing],Color("f9f7e4"),1.9,true)

func festival() -> void:
	for i in (3 if scene.festival=="lantern" else 1):
		var at := Vector2(fposmod(179+i*94+time*13,920)-91,122+i*13+sin(time+i)*5)
		draw_texture_rect(FISH,Rect2(at,Vector2(74,44)),false)
	if scene.night or scene.festival=="spring":
		for i in 8:
			var t := fposmod(time*0.046+i*0.37,1)
			var at := Vector2(170+i*50+8*sin(time*0.4+i),172-t*151)
			var opacity := sin(PI*t)
			draw_rect(Rect2(at-Vector2(3,5),Vector2(6,9)),Color("ff7841",opacity))
			glimmer(at+Vector2.DOWN,2,Color("ffe395"),opacity)

func _draw() -> void:
	var warm := Color("ffdb83") if scene.night else Color("fffbe1")
	draw_set_transform(Vector2.ZERO,0,size/CANVAS)
	for i in 45:
		var x := fposmod(149.2*i+5*sin(i+time),713)
		var y := 303+i%10*13+sin(time*1.4+i)*1.6
		if not water_at(Vector2(x,y),month): continue
		var pulse := 0.5+0.5*sin(2*time+i*1.1)
		draw_line(Vector2(x,y),Vector2(x+1+pulse*13,y),Color(warm,pulse*0.45),1.2,true)
	draw_craft(warm)
	match month:
		2,13: festival()
		3,8: birds()
		7: pond()
		9:
			for i in 6:
				var p := Vector2(227+61*i,467+i*23)*0.5625
				glimmer(p,2.8,Color("ffe4a1"),0.65+0.32*sin(i+time*1.7))
			if scene.festival=="moon":
				for i in 22:
					var a := time*0.19+TAU*i/22
					var p := Vector2(456,106)+Vector2.from_angle(a)*(65+3*sin(i+time))
					glimmer(p,1.5,Color("ffeeab"),0.55+0.26*sin(i+time))
		1,4,5,10,11,12: flutter()
	if scene.rain: rain(warm)
	draw_set_transform(Vector2.ZERO)
