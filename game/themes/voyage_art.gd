extends Control

# A small coastal sloop. Coordinates are on a 220 × 180 canvas.
const NAVY := Color("12437e")
const BLUE := Color("157dd4")
const SKY := Color("78d4ff")
const ICE := Color("caefff")
const FOAM := Color("ffffff")
const CORAL := Color("ff6437")
const SUN := Color("ffbe38")

var moving := true:
	set(value):
		moving = value
		set_process(value)
		if not value:
			phase = 0.0
			queue_redraw()
var phase := 0.0
var elapsed := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(moving)

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed < 1.0/24: return
	phase += elapsed
	elapsed = 0.0
	queue_redraw()

func path(coords: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0,coords.size(),2):
		points.append(Vector2(coords[i],coords[i+1]))
	return points

func paint(color: Color, coords: Array) -> void:
	var points := path(coords)
	draw_colored_polygon(points,color)
	points.append(points[0])
	draw_polyline(points,color,0.65,true)

func stroke(color: Color, width: float, coords: Array) -> void:
	draw_polyline(path(coords),color,width,true)

func rig() -> void:
	stroke(Color("377cb2"),1.2,[43,130,103,23,184,125])
	stroke(NAVY,3.1,[102,9,111,126])
	stroke(SKY,1,[103,9,112,126])
	draw_circle(Vector2(102,8),2.6,SUN,true,-1,true)
	# The hoist is fixed to the mast while the pennant's free end flutters.
	var flap := 2.0*sin(phase*5)
	paint(CORAL,[101,11,94,10,84,13+flap,71,12+flap,83,20+flap,95,21,102,23])
	paint(Color("de4130"),[83,20+flap,94,15,95,21,102,23,95,22])
	stroke(NAVY,3.0,[42,109,110,114])
	# Mainsail and bands following its curve.
	paint(BLUE,[101,28,64,63,51,80,44,94,40,106,107,111])
	paint(SKY,[101,28,64,65,52,82,106,77])
	paint(FOAM,[101,28,84,48,71,68,64,83,62,92,64,95,106,92])
	paint(ICE,[101,28,92,48,86,70,85,86,106,79])
	paint(FOAM,[101,28,95,54,94,70,105,66])
	paint(ICE,[62,95,84,93,107,89,107,95,69,99,44,98,46,94])
	paint(Color("1359ae"),[65,108,107,110,107,98,96,102])
	paint(FOAM,[48,92,54,81,62,71,68,64,59,78,54,91])
	# Warm spinnaker, lit on the leading edge.
	paint(Color("dc4935"),[108,33,133,50,154,69,166,85,174,109,177,119,121,108,116,92])
	paint(CORAL,[108,33,129,47,148,62,165,81,173,97,177,117,149,108,132,95,121,75])
	paint(Color("ff9430"),[108,33,131,48,151,63,165,80,174,98,177,116,166,98,155,80,139,62])
	paint(SUN,[109,34,136,51,155,67,165,80,170,91,156,73,137,55])
	paint(Color("fff1d3"),[117,75,127,81,147,88,163,96,174,105,175,111,163,103,144,96,119,90])

func hull() -> void:
	# Guard rails, cabin and windscreen.
	stroke(NAVY,1.6,[146,128,146,119,186,114,182,125])
	stroke(NAVY,1.6,[44,134,44,120,64,121,65,132])
	paint(ICE,[64,131,79,117,125,115,141,128])
	paint(FOAM,[74,130,83,116,126,115,145,128])
	paint(NAVY,[85,119,102,119,104,126,78,126])
	paint(BLUE,[107,119,124,118,136,125,109,126])
	paint(SKY,[111,119,118,119,125,125,118,125])
	stroke(CORAL,2.3,[79,117,127,115])
	# The bow lifts out of the water at the right.
	paint(NAVY,[31,129,85,128,153,125,195,119,185,131,170,144,151,152,63,152,42,145])
	paint(FOAM,[30,128,87,128,148,125,195,119,184,130,147,138,93,141,40,140])
	paint(ICE,[31,129,126,130,99,134,87,140,40,140])
	stroke(BLUE,2,[33,131,95,132,145,129,190,123])
	paint(BLUE,[47,145,105,146,160,141,145,149,99,152,65,151])
	for x in [107,122,137]:
		draw_circle(Vector2(x,136-(x-107)*0.06),2.6,NAVY,true,-1,true)
	draw_arc(Vector2(62,135),7,0,TAU,32,FOAM,4,true)
	for i in 4:
		draw_arc(Vector2(62,135),7,i*PI/2-0.38,i*PI/2+0.38,8,CORAL,4,true)

func shine(x: float,y: float,r: float,color: Color) -> void:
	var s := r*(0.87+0.13*cos(3*phase+x))
	paint(color,[x,y-s,x+s*0.2,y-s*0.24,x+s*0.72,y,x+s*0.2,y+s*0.24,
		x,y+s,x-s*0.2,y+s*0.24,x-s*0.72,y,x-s*0.2,y-s*0.24])

func _draw() -> void:
	var unit := minf(size.x/220.0,size.y/180.0)
	if unit<=0: return
	var origin := size/2-Vector2(110,90)*unit
	var zoom := Vector2.ONE*unit
	draw_set_transform(origin,0,zoom)
	paint(Color("77def6",0.66),[10,152,42,147,102,144,188,145,214,150,178,155,145,159,66,158])
	var pivot := Vector2(110,147)
	var roll := 0.031*sin(phase*1.9)
	var bob := Vector2(0,1.6*sin(phase*2.5))
	draw_set_transform(origin+(pivot-pivot.rotated(roll)+bob)*unit,roll,zoom)
	rig()
	hull()
	draw_set_transform(origin,0,zoom)
	paint(Color("31b7e1"),[21,154,40,151,67,148,87,150,130,147,160,145,180,141,172,149,197,152,164,154,82,156])
	paint(FOAM,[9,151,27,145,42,146,34,142,53,143,67,149,97,151,62,152,41,149])
	paint(FOAM,[112,152,148,147,161,142,177,140,186,136,182,143,195,142,177,148,187,150,154,150,138,153])
	for i in 4:
		var x := 37.0+i*42%128+5.0*sin(phase*1.8+i)
		stroke(SKY if i%2 else BLUE,1.8,[x,158+4*i,x+16+i*4,158+4*i])
	draw_circle(Vector2(190,133),2.8,FOAM,true,-1,true)
	draw_circle(Vector2(25,139),2.1,FOAM,true,-1,true)
	shine(31,83,7,SUN)
	shine(189,76,10,FOAM)
	shine(180,59,5,SUN)
	shine(65,158,7,FOAM)
