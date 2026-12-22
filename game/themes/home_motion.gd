extends Control

const HOURS = preload("res://themes/art/cafe_hours.webp")
const PAW = preload("res://themes/icons/paw.svg")
const STAR = preload("res://themes/icons/star.svg")
# Index 2 is the original afternoon illustration.
enum { STRETCH, READ, NAP, WINDOW, LAMP }
var hour := -1
var task := NAP
var taps := 0
var month_day := ""
var moving := true
var strength := 1.0
var night := false
var backdrop := Color("fff4db")

static func routine(hour_of_day: int) -> int:
	if hour_of_day<5 or hour_of_day>=20: return LAMP
	if hour_of_day<8: return STRETCH
	if hour_of_day<12: return READ
	if hour_of_day<17: return NAP
	return WINDOW
var track_opacity := 0.35
var center := Vector2.ZERO
var planets := PackedVector2Array()
var active := 0
var seconds := 0.0
var previous := 0.0
var petted := -1.0
var steam := Vector2(106,212)
var sleep_at := Vector2(437,63)

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	if planets.is_empty():
		task = routine(hour if hour>=0 else Time.get_time_dict_from_system().hour)
	set_process(moving)

func _process(delta: float) -> void:
	seconds += delta*strength
	if seconds-previous>=1.0/24:
		previous = seconds
		queue_redraw()

func _draw() -> void:
	if planets.is_empty(): cafe()
	else: cosmos()

func pet() -> void:
	if not moving: return
	petted = seconds
	taps += 1

func cosmos() -> void:
	var radius := center.x-planets[2].x
	var depth := center.y-planets[0].y
	var path := PackedVector2Array()
	for i in 121:
		var a := TAU*i/120
		path.append(center+Vector2(radius*cos(a),depth*1.49*sin(a)))
	for i in range(0,120,2):
		draw_line(path[i],path[i+1],Color("dedcff",track_opacity),2,true)
	var p := planets[active]
	var glow := sin(seconds*3.0)
	for i in 7:
		draw_circle(p,65+i*3+glow,Color("ffdb86",0.032),true,-1,true)
	draw_arc(p,66+glow*2,0,TAU,70,Color("ffe791"),3.0,true)
	var spot := Vector2.from_angle(seconds*0.64)*float(66+glow*2)
	draw_circle(p+spot,5,Color("fff4bb"),true,-1,true)
	var travel := fmod(seconds,6.0)
	if travel>1.6: return
	var head := Vector2(815-travel*740,128+travel*365)
	for i in 16:
		var offset := Vector2(8,-4)
		draw_line(head+i*offset,head+(i+1)*offset,Color(0.87,0.94,1.0,0.70-i*0.043),3.0-i*0.16,true)
	draw_circle(head,3,Color.WHITE,true,-1,true)

func cafe() -> void:
	if task!=NAP:
		var row: int = [0,1,-1,2,3][task]
		draw_texture_rect_region(HOURS,Rect2(0,0,720,400),Rect2(0,600*row,1080,600))
	if task==WINDOW: draw_rect(Rect2(0,0,720,400),Color("fe944b",0.095))
	if night: draw_rect(Rect2(0,0,720,400),Color("241826",0.31))
	if night or task==LAMP:
		# Feather only the paper edges. The cat and the puzzle stay unshaded.
		for i in 36:
			var tint := Color(backdrop,1-i/36.0)
			draw_rect(Rect2(0,i,720,1),tint)
			draw_rect(Rect2(0,399-i,720,1),tint)
	if month_day in ["12-24","12-25","01-01","12-31","02-14","10-01"]:
		ribbons()
	for i in 3:
		var path := PackedVector2Array()
		var phase := seconds*2.6+i*1.1
		for j in 27:
			path.append(steam+Vector2((i-1)*16+6*sin(phase+j*0.24),-8-j*2.1))
		draw_polyline(path,Color(1.0,0.99,0.92,0.63+0.14*cos(phase)),4,true)
	if petted>=0 and seconds-petted<1.15:
		var t := (seconds-petted)/1.15
		for i in 3:
			var p := sleep_at+Vector2((i-1)*(24+32*t),39-74*t-17*(i%2))
			var col := Color("d95d3e",minf(1,(1-t)*3))
			if taps%3!=1:
				col = Color("387359" if taps%3==2 else "ffba25",col.a)
				draw_texture_rect(PAW if taps%3==2 else STAR,Rect2(p-Vector2.ONE*16,Vector2.ONE*32),false,col)
				continue
			draw_circle(p+Vector2(-6,0),8,col,true,-1,true)
			draw_circle(p+Vector2(6,0),8,col,true,-1,true)
			draw_colored_polygon([p+Vector2(-13,4),p+Vector2(13,4),p+Vector2(0,17)],col)
	elif task in [NAP,LAMP]:
		for i in 2:
			var t := fmod(seconds*0.45+i*0.5+0.12,1.0)
			var z := sleep_at+Vector2(t*38,-t*40)
			var r := 6+t*7
			var v := Vector2(r,0).rotated(-0.21+sin(t*PI)*0.19)
			var u := v.rotated(PI/2)
			draw_polyline([z-v-u,z+v-u,z-v+u,z+v+u],Color("ffe9bc" if night or task==LAMP else "73472d",0.4+0.57*sin(t*PI)),3.8,true)

func ribbons() -> void:
	var start := Vector2(489,8)
	for i in 9:
		var end := Vector2(514+i*24,8+22*sin(PI*(i+1)/9))
		draw_line(start,end,Color("91543a"),2,true)
		if i%2==0:
			draw_line(end,end+Vector2(0,10),Color("91543a"),2,true)
			draw_circle(end+Vector2(0,17),8,[Color("e1523b"),Color("ffd677"),Color("328069")][i%3],true,-1,true)
			draw_circle(end+Vector2(-3,14),2,Color.WHITE)
		start = end
