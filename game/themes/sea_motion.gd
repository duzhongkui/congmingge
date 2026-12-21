extends Control

# Foreground reflections and distant birds. The artwork stays still behind the game.
var moving := true
var scene := 0
var horizon := 0.0
var scene_height := 0
var elapsed := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process(moving)

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed < 1.0/24: return
	elapsed = 0.0
	queue_redraw()

func glint(p: Vector2, r: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(p+Vector2.from_angle(i*PI/4)*(r if i%2==0 else r*0.27))
	draw_colored_polygon(points,color)

func light(p: Vector2, power: float) -> void:
	for r in [29,20,12,7]:
		draw_circle(p,r,Color(1.0,0.82,0.37,power*3/r),true,-1,true)
	glint(p,11*power,Color(1,1,0.9,power))

func _draw() -> void:
	var t := Time.get_ticks_msec()/1000.0 if moving else 0.0
	if scene==3:
		light(Vector2(474,129),0.25+0.72*pow(maxf(0,cos(2.4*t)),5))
		return
	if scene==0:
		var power := 0.5+0.32*cos(t*2.1)
		for x in [49,83]: light(Vector2(x,scene_height*0.777),power)
	for i in 14:
		var phase := 1.65*t+i*2.39
		var x := float((i*137)%688)+16
		if scene in [2,4]: x = 240+x/3
		var p := Vector2(x+sin(phase)*5,horizon+i*13%49)
		var glow := pow(maxf(0,cos(phase)),3)
		draw_line(p-Vector2(8,0),p+Vector2(8,0),Color(1,1,1,0.15+0.5*glow),1.8,true)
		if glow>0.1: glint(p,10*glow,Color(1,1,1,glow))
	if scene==2:
		for i in 6:
			glint(Vector2(58+(i*251)%600,135+(i*109)%185),5.5+3*sin(t*1.6+i),Color("ffeaad"))
		return
	for i in 3:
		var x := fposmod(690+i*47-t*13,860.0)-70
		if scene==1: x = 403+x*0.44
		var p := Vector2(x,size.y*(0.238 if scene!=1 else 0.082)+i*16+6*sin(t+i))
		var wing := 5+3*sin(t*2.1+i)
		var path := PackedVector2Array([p+Vector2(-12,-wing),p+Vector2(-5,-3),p,p+Vector2(5,-3),p+Vector2(12,-wing)])
		draw_polyline(path,Color("174d77",0.72),2.4,true)
