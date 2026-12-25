extends Control
## A 720 x 450 pasture. The same transforms are used at every viewer zoom.
const PARTS = preload("res://themes/art/journeys/north_pony.webp")
const FEET := Vector2(149,220)
var month: int
var night: bool
var strength: float
var clock := 0.0
var elapsed := 0.0
var x := 524.0
var target := x
var direction := 1.0
var tapped := -10.0
var taps := 0
var herd := -10.0
var tracks: Array[Vector2] = []
var in_viewer := false

func _init(state: Dictionary,speed: float) -> void:
	month = state.scene
	night = state.night
	strength = speed
	if month in [4,10,12]: x = 470
	if month in [3,6,11,13]: x = 573
	target = x
	mouse_filter = MOUSE_FILTER_IGNORE

func _ready() -> void:
	set_process(strength>0)

func touch(event: InputEvent) -> void:
	if strength<=0 or not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
	var pos: Vector2 = event.position/size*Vector2(720,450)
	taps = taps+1 if clock-tapped<1.5 else 1
	tapped = clock
	if taps>=3:
		herd = clock
		taps = 0
	if absf(pos.x-x)<66 and pos.y>283:
		target = x
	elif pos.y>=270:
		var left := 83.0 if month not in [3,6,11,12] else 346.0
		if month==12: left = 334
		target = clampf(pos.x,left,558 if month==12 else 628)
		direction = 1 if target<x else -1

func _process(dt: float) -> void:
	elapsed += dt
	if elapsed<0.033: return
	clock += elapsed
	x = move_toward(x,target,elapsed*137*strength)
	if month in [1,2,12] and x!=target and (tracks.is_empty() or absf(x-tracks.back().x)>23):
		tracks.append(Vector2(x,clock))
		if tracks.size()>14: tracks.pop_front()
	elapsed = 0
	queue_redraw()

func _draw() -> void:
	var scale_factor := size.x/720
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*scale_factor)
	var t := clock*strength
	for i in (36 if night else 0):
		var star := Vector2(fposmod(i*197.3,720),24+i*37%94)
		draw_circle(star,0.9+0.7*sin(i+t*1.7),Color("ffefc4",0.82))
	if month in [1,2,4,10,12]:
		for i in 38:
			var p := Vector2(fposmod(34*i+t*12+sin(t+i)*20,720),fposmod(79*i+t*(14+i%19),450))
			if month==12 and (p.x<98 or p.x>617 or p.y>398): continue
			if month in [4,10]:
				draw_line(p,p+Vector2.from_angle(t+i)*5,Color("ffc3c2" if month==4 else "ffc85d"),3.4,true)
			else: draw_circle(p,0.9+i%3*.64,Color("fffce8",.86))
	elif month in [3,6,8,9,11]:
		for i in 20:
			var p := Vector2(311+fposmod(47*i+t*8,113),269+i*7%41)
			if month==3: p = Vector2(174+i*3,248+i%4*4)
			if month==9: p = Vector2(377+i*4,316-i%4*3)
			draw_line(p,p+Vector2(5,0),Color("ffe1a8",.33+.32*sin(t*1.8+i)),1.6)
	elif month==7:
		for i in 86:
			var p := Vector2(i*47%720,397+i*23%54)
			draw_line(p,p+Vector2(7*sin(t*2+p.x*.018),-7-i%9),Color("ffe78c",.51),1.7,true)
	for i in tracks.size():
		var mark := tracks[i]
		draw_arc(Vector2(mark.x,395+4*(i%2)),4,.1,3,10,Color("385978",.44*clampf(1-(clock-mark.y)/6,0,1)),2,true)
	var run := clock-herd
	if run<5.8:
		for i in 5:
			var at := Vector2(772+81*i-216*run,372+6*i+sin(2.6*i+run)*5)
			if at.x< -60 or at.x>780 or (month==12 and (at.x<102 or at.x>617)): continue
			pony(at,.18+.011*i,1,run*15+i,true,true)
	var walk := not is_equal_approx(x,target)
	# Step uphill on the left, clear of the scene title.
	var rise := 0.0 if in_viewer else 1.0-smoothstep(294,379,x)
	pony(Vector2(x,398-rise*31),.55-rise*.10,direction,t*12,walk,false)
	draw_set_transform(Vector2.ZERO)

func pony(at: Vector2,s: float,facing: float,phase: float,walking: bool,small: bool) -> void:
	var unit := size.x/720
	var stride := sin(phase) if walking else 0.0
	var wave := sin(clock*strength*2.4)
	var pulse := sin(PI*clampf((clock-tapped)/.75,0,1))
	var graze := 0.0 if walking or clock-tapped<3 else smoothstep(.71,1,sin(clock*strength*.76))
	draw_set_transform(at*unit,0,Vector2(106,13)*s*unit)
	draw_circle(Vector2.ZERO,1,Color("192537",.38))
	var base := Transform2D(0,Vector2(facing,1)*unit*s,0,(at-Vector2(0,absf(stride)*4))*unit)
	var tone := Color("c1c9ed") if night else Color.WHITE
	if small: tone = tone.lerp(Color("63505a"),.48)
	var head := -.52*graze+.13*pulse+.023*wave
	var blink := fposmod(clock*strength,4.8)>4.62
	for i in 9:
		var joint := Vector2(120,122)
		var angle := 0.0
		match i:
			0:
				joint = Vector2(225,110)
				angle = -.13*wave-.29*pulse
			1,5:
				joint = Vector2(127,151)
				angle = stride*(.43 if i==1 else -.43)
			2,4:
				joint = Vector2(204,147)
				angle = stride*(-.41 if i==2 else .41)
			6,8: angle = head
			7:
				joint = Vector2(104,143)
				angle = -.16*wave+stride*.33
		draw_set_transform_matrix(base.translated_local(joint-FEET).rotated_local(angle).translated_local(-joint))
		if i==8 and blink:
			for a in [Vector2(44,84),Vector2(96,86)]: draw_arc(a,7,.1,3,10,Color("482330"),3,true)
		else:
			draw_texture_rect_region(PARTS,Rect2(0,0,300,240),Rect2(i%3*400,i/3*320,400,320),tone)
		if i!=6 or small: continue
		var ribbon := Color("cb452e" if month in [1,2,12] else ("db8a28" if month in [9,10,11] else "268790"))
		draw_polyline([Vector2(149,108),Vector2(135,132),Vector2(116,146),Vector2(95,151)],ribbon,10,true)
		if month in [1,2,12]:
			draw_polyline([Vector2(148,110),Vector2(168,125),Vector2(196,118+7*wave)],ribbon,12,true)
			for j in 4: draw_circle(Vector2(193+j,114+j*3+7*wave),3.4,Color("fff4d1"))
		if month in [3,4,5]:
			for j in 5: draw_circle(Vector2(122,51)+Vector2.from_angle(j*TAU/5)*8,6.4,Color("ffe4d8"))
			draw_circle(Vector2(122,51),5,Color("e98c36"))
		if month in [1,2,12] and not walking:
			for j in 4:
				var f := fposmod(clock*strength*.55+j*.1,1)
				draw_circle(Vector2(17-f*59,112-45*f),6+12*f,Color("f3faff",.24*(1-f)))
