extends Control

var moving := true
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
	set_process(moving)

func _process(delta: float) -> void:
	seconds += delta
	if seconds-previous>=1.0/24:
		previous = seconds
		queue_redraw()

func _draw() -> void:
	if planets.is_empty(): cafe()
	else: cosmos()

func pet() -> void:
	if moving: petted = seconds

func cosmos() -> void:
	var radius := center.x-planets[2].x
	var depth := center.y-planets[0].y
	var path := PackedVector2Array()
	for i in 121:
		var a := TAU*i/120
		path.append(center+Vector2(radius*cos(a),depth*1.49*sin(a)))
	for i in range(0,120,2):
		draw_line(path[i],path[i+1],Color("dedcff",0.35),2,true)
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
			draw_circle(p+Vector2(-6,0),8,col,true,-1,true)
			draw_circle(p+Vector2(6,0),8,col,true,-1,true)
			draw_colored_polygon([p+Vector2(-13,4),p+Vector2(13,4),p+Vector2(0,17)],col)
	else:
		for i in 2:
			var t := fmod(seconds*0.45+i*0.5+0.12,1.0)
			var z := sleep_at+Vector2(t*38,-t*40)
			var r := 6+t*7
			var v := Vector2(r,0).rotated(-0.21+sin(t*PI)*0.19)
			var u := v.rotated(PI/2)
			draw_polyline([z-v-u,z+v-u,z-v+u,z+v+u],Color("73472d",0.4+0.57*sin(t*PI)),3.8,true)
