extends Control
## Each stage is painted independently of the character and the touch effects.
var kind: String
var month: int
var mist: Color
var pet: Texture2D
var clock := 0.0
var tap := -10.0
var target := Vector2.ZERO
var times := 0
var strength := 1.0
var legend := false
var wait := 0.0
var herd := -12.0

func _init(k: String,m: int,hour: int,night: bool,speed: float,final: bool) -> void:
	kind = k
	month = m
	strength = speed
	legend = final
	pet = load("res://themes/art/journeys/"+kind+".svg")
	mist = Color.TRANSPARENT
	if kind in ["south","north"]:
		if night or hour<5 or hour>=19: mist = Color("0b1644",0.43)
		elif hour<8: mist = Color("ffe9bf",0.24)
		elif hour>=16: mist = Color("ff7946",0.24)
	elif night: mist = Color("091633",0.3)
	set_process(speed>0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func touch(event: InputEvent) -> void:
	if strength<=0: return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		target = event.position/size*Vector2(720,450)
		times = times+1 if clock-tap<1.8 else 1
		tap = clock
		if times>=3: herd = clock
		queue_redraw()

func _process(dt: float) -> void:
	wait += dt
	if wait<0.033: return
	clock += wait
	wait = 0.0
	queue_redraw()

func bird(p: Vector2,s: float,c: Color) -> void:
	var wing := Vector2(16,9*sin(clock*4+p.x*0.01))*s
	draw_polyline([p+wing,p+Vector2(5,-3)*s,p,p+Vector2(-6,-4)*s,p+Vector2(-wing.x,wing.y)],c,2.5*s,true)

func _draw() -> void:
	var unit := size/Vector2(720,450)
	draw_set_transform(Vector2.ZERO,0,unit)
	draw_rect(Rect2(0,0,720,450),mist)
	var t := clock*strength
	var dt := clock-tap
	var pulse := sin(PI*clampf(dt/0.92,0,1))*strength
	var at := Vector2(481,315)
	if kind=="south" or kind=="north":
		var dark := mist.a>0.4
		var snow := month in [12,1,2]
		for i in 4:
			var b := Vector2(fposmod(140+51*i+t*23,810)-40,116+17*sin(t+i))
			bird(b,1.1 if i==0 else 0.61,Color("342e34") if kind=="north" and not snow else Color("fffef2"))
		for i in (45 if dark else 4):
			var point := Vector2(fposmod(73*i+t*4,750),25+posmod(i*41,136))
			draw_circle(point,1.4+sin(t+i)*0.65,Color("fffada",0.83))
		if kind=="south":
			for i in 24:
				var p := Vector2(fposmod(i*67+t*7,729),275+i%9*15)
				draw_line(p,p+Vector2.RIGHT*(10+7*sin(t+i)),Color(1,0.97,0.85,0.64),1.7,true)
			var x := fposmod(t*12+146,920)-100
			draw_colored_polygon([Vector2(x-46,320),Vector2(x+46,320),Vector2(x+27,330),Vector2(x-36,330)],Color("543638"))
			draw_arc(Vector2(x,320),22,PI,TAU,24,Color("9d6031"),13,true)
			if dark:
				for i in 8: draw_circle(Vector2(451+i*32,233+6*cos(i)),4,Color("ffcb67"))
			if target.y>233 and dt<2.6:
				var f := sin(PI*dt/2.6)
				at = at.lerp(target.clamp(Vector2(125,225),Vector2(602,348)),f*strength)
				draw_arc(target,24+dt*43,0,TAU,50,Color(1,1,1,1-dt/2.6),3,true)
		else:
			at.y += sin(t*2)*2
			if legend: at.y -= 12*absf(sin(2*t))
			if clock-herd<5:
				for i in 5:
					var q := Vector2(810-210*(clock-herd)+i*74,268+sin(12*t+i)*6+i*7)
					draw_texture_rect(pet,Rect2(q,Vector2(74,59)),false)
			if dark:
				for i in 11:
					draw_circle(Vector2(218+sin(4*t+i)*7,338-i*2-sin(5*t+i)*4),9-i*0.6,Color("ffae43",0.6))
		for i in 30:
			var p := Vector2(fposmod(i*108.3+sin(t+i)*24+t*9,720),fposmod(i*49.7+t*(15+i%11),452))
			if snow: draw_circle(p,1+i%3,Color("fffef0"))
			elif kind=="north":
				p.y = 380+i%7*10
				draw_line(p,p+Vector2(6*sin(2*t+i),-10),Color("ffd880"),2,true)
			else:
				draw_set_transform(p*unit,i+t,unit)
				var tint := Color("ffd1da") if month<6 else Color("b6dd79") if month<9 else Color("ffbe52")
				oval(Vector2.ZERO,Vector2(5,2.6),tint)
			draw_set_transform(Vector2.ZERO,0,unit)
	elif kind=="abyss":
		at = Vector2(370+35*sin(t*0.54),263+14*cos(t))
		for i in 38:
			var b := Vector2(fposmod(41*i+sin(t+i)*10,720),450-fposmod(73*i+t*22,454))
			draw_circle(b,2+i%10,Color("d2fffc",0.66),false,1.6,true)
		if dt<1.8 and dt>0.0:
			for i in 11:
				var jet := Vector2(-28+dt*(i-5)*18,-68+dt*(98*dt-181-i*3))
				draw_circle(at+jet,4+i%4,Color("e7fcff",1-dt/1.8))
		for i in 8:
			var b := Vector2(fposmod(81*i+t*29,820)-50,145+23*sin(3*i+t))
			var c := Color("ffdd75") if i%2 else Color("f6ae87")
			oval(b,Vector2(10,5),c)
			draw_colored_polygon([b-Vector2(7,0),b-Vector2(16,-5),b-Vector2(16,5)],c)
	else:
		at = Vector2(382,279+6*sin(t*1.5))
		for i in 38:
			var p := Vector2(fposmod(77*i+sin(t+i)*10,720),439-fposmod(79*i+t*12,440))
			draw_circle(p,1.7+1.3*sin(t*3+i),Color("ffd47c"))
		if dt<1.2 and dt>0.0:
			for i in 5:
				var a := target+Vector2.from_angle(i*TAU/5+dt)*(17+61*dt)
				var b := target+Vector2.from_angle((i+2)*TAU/5+dt)*(17+61*dt)
				draw_line(a,b,Color("ffed85",1-dt/1.2),3,true)
		draw_arc(at,133,t,t+TAU,80,Color("ffe983",0.36),2,true)
		for i in 10: draw_circle(at+Vector2.from_angle(t*.45+i*PI/5)*133,4,Color("ffed89"))
	var side := 272 if kind in ["arcana","abyss"] else 233
	var nod := maxf(0,sin(t*0.74-1.3))*0.07
	var turn := -pulse*0.18 if target.x<at.x else pulse*0.14
	if kind=="north" and legend: turn+=absf(sin(t*2))*0.13
	at.y -= pulse*32
	draw_set_transform(at*unit,turn+nod,unit)
	if kind!="abyss": oval(Vector2(1,side*0.34),Vector2(side*0.41,13),Color("162744",0.28))
	draw_texture_rect(pet,Rect2(-side*.5,-side*.4,side,side*.8),false)
	draw_set_transform(Vector2.ZERO,0,unit)
	if dt<1.25 and strength>0:
		for i in 16:
			var pos := target+Vector2.from_angle(i*2.4)*(21+i*5)*dt*2+Vector2.DOWN*dt*(130*dt-102)
			draw_circle(pos,3+i%4,Color(Color("ffafbf" if kind=="south" else "fff2a7"),1-dt/1.25))
	draw_set_transform(Vector2.ZERO)

func oval(center: Vector2,radii: Vector2,tint: Color) -> void:
	var points := PackedVector2Array()
	for i in 24: points.append(center+Vector2.from_angle(i*TAU/24)*radii)
	draw_colored_polygon(points,tint)
