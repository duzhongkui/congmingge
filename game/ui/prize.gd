extends Control

const Kit = preload("res://themes/collection.gd")
const L = preload("res://locale.gd")
const PAW = preload("res://themes/icons/paw.svg")
const CAT = preload("res://themes/art/reader.svg")
const ASTRO = preload("res://themes/art/stargazer.webp")
const SPARKLE = preload("res://themes/icons/star.svg")

var landscape: Texture2D
var mascot: Texture2D
var palette: Dictionary
var result: Dictionary
var time := 3.0
var comet := false
var finale := false
var coronation := false
var more := false
var special := false
var boost := 1.0

const RIVER_SEAL = preload("res://themes/art/journeys/south_seal.svg")
var river_night := false

func _init(skin: Dictionary, earned: Dictionary,river: Dictionary={}) -> void:
	palette = skin
	if skin.id in Kit.JOURNEYS:
		landscape = load(river.get("texture","res://themes/art/"+Kit.BANNERS[skin.id]+".webp"))
		river_night = river.get("night",false)
		mascot = load("res://themes/art/journeys/"+skin.id+".svg")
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

func hero(center: Vector2,land: float) -> void:
	var fg: Color = palette.key
	var at := center+Vector2(0,75*(1-land)-14*sin(land*PI))
	var gold := Color("ffb137")
	for j in 14:
		draw_circle(center,37+j*8,Color(gold,0.022))
	for j in 22:
		var a := j*TAU/22.0+0.22*land
		var v := Vector2.from_angle(a)
		var len := 110+19*sin(j*17.0)
		draw_colored_polygon([center+v*57,center+v.rotated(0.044)*len,center+v.rotated(-0.044)*len],Color(gold,0.22 if special else 0.12))
	match palette.id:
		"cafe":
			var swing := sin(PI*smoothstep(0.91,1.50,time))
			var corner := at-Vector2(139,88)
			draw_set_transform(corner,0,Vector2(1.16,1.16))
			draw_texture_rect_region(CAT,Rect2(0,0,151,150),Rect2(0,0,302,300))
			draw_texture_rect_region(CAT,Rect2(151,24,89,126),Rect2(302,48,178,252))
			for x in [59,112]:
				if time<0.92: continue
				draw_circle(Vector2(x,65),9,Color("56291c"))
				draw_circle(Vector2(x-2,63),3,Color.WHITE)
			var paw := Vector2(122+21*swing,103-40*swing)
			draw_line(Vector2(123,102),paw,Color("f99f39"),27,true)
			draw_circle(paw,16,Color("ad562b"))
			draw_circle(paw,14,Color("fff3ce"))
			draw_texture_rect(PAW,Rect2(paw-Vector2.ONE*11,Vector2.ONE*22),false,Color("ec7951"))
			draw_set_transform(Vector2.ZERO)
			var stamp := smoothstep(1.22,1.52,time)
			if stamp:
				var pos := center+Vector2(144,44)
				draw_set_transform(pos,-0.24,Vector2.ONE*(1.0+0.56*sin(PI*stamp)))
				draw_circle(Vector2.ZERO,43,Color("fff1c9"))
				draw_arc(Vector2.ZERO,39,0,TAU,64,Color("cb5124"),4,true)
				draw_texture_rect(PAW,Rect2(-25,-25,50,50),false,Color("d35325"))
				draw_set_transform(Vector2.ZERO)
		"orbit":
			var path := PackedVector2Array()
			for i in 81:
				var a := TAU*i/80
				path.append(center+Vector2(225*cos(a),54*sin(a)).rotated(-0.24))
			draw_polyline(path,Color(fg,0.42),2,true)
			for j in 3:
				var planet := path[(j*31+int(time*8))%80]
				draw_circle(planet,13+j*3,[Color("66dcef"),Color("fa8a61"),gold][j])
				draw_circle(planet-Vector2(3,4),6,Color(Color.WHITE,0.36))
			draw_texture_rect(ASTRO,Rect2(at-Vector2(102,102),Vector2.ONE*204),false)
		"handheld":
			box(Rect2(at-Vector2(176,83),Vector2(352,178)),Color("98482c"),29)
			box(Rect2(at-Vector2(176,94),Vector2(352,177)),Color("ffba34"),29)
			box(Rect2(at-Vector2(157,79),Vector2(314,147)),Color("233b46"),20)
			box(Rect2(at-Vector2(147,69),Vector2(294,127)),Color("d6ed96"),11)
			var ink := Color("184231")
			draw_texture_rect(preload("res://themes/icons/trophy.svg"),Rect2(at-Vector2(34,62),Vector2(68,63)),false,ink)
			draw_string(get_theme_default_font(),at+Vector2(-140,38),"PERFECT" if result.stars==3 else "CLEAR!",1,280,31,ink)
			for j in 10:
				var x := (190+15*(j%3))*(1 if j%2 else -1)
				draw_rect(Rect2(at+Vector2(x,72-15*j),Vector2.ONE*10),fg)
		"north","abyss","arcana":
			var kind: String = palette.id
			draw_texture_rect_region(landscape,Rect2(69,at.y-71,582,144),Rect2(0,201,1080,267),Color(1,1,1,0.82))
			if kind=="arcana":
				for i in 2: draw_arc(at,98+i*9,time,time+TAU,64,Color("ffdb70"),3,true)
			if kind=="north":
				at.x += (1-land)*241
				for i in 8:
					var drop := Vector2(-96-11*i,74-40*sin(time+i))
					draw_circle(at+drop,4,Color("fffeda"))
			if kind=="abyss":
				for i in 14:
					var bubble := at+Vector2(165*sin(i*3.7),79-fposmod(31*i+time*49,158))
					draw_circle(bubble,4+i%6,Color("dafdff"),false,2,true)
			draw_texture_rect(mascot,Rect2(at-Vector2(127,102),Vector2(254,204)),false)
		_:
			draw_texture_rect(preload("res://themes/icons/trophy.svg"),Rect2(at-Vector2.ONE*99,Vector2.ONE*198),false,fg)
			for side in [-1,1]:
				for j in 8:
					var pt := center+Vector2(side*(99+47*sin(PI*j/10.0)),92-21*j)
					var v := Vector2(side*14,-11)
					draw_line(pt-v,pt+v,gold,11,true)

func burst(center: Vector2) -> void:
	var f := clampf((time-1.17)/1.55,0,1)
	if f<=0 or f>=1: return
	var total := 54 if more else 33 if special or result.stars==3 else 14
	for i in total:
		var a := i*2.39996
		var dist := 110+(146+31*(i%4))*f
		var at := center+Vector2.from_angle(a)*Vector2(dist,dist*0.59)+Vector2.DOWN*66*f*f
		var tint: Color = [palette.digit,palette.pop,Color("ffbf33"),Color("ff8e6c")][i%4]
		tint.a = minf(1.0,sin(PI*f)*boost)
		draw_set_transform(at,f*(i%7+1))
		if palette.id=="handheld" or (more and i%2):
			draw_rect(Rect2(-6,-6,12,12 if palette.id=="handheld" else 20),tint)
		else:
			draw_texture_rect(PAW if palette.id=="cafe" and i%3==0 else SPARKLE,Rect2(-12,-12,24,24),false,tint)
	draw_set_transform(Vector2.ZERO)

func flourish(center: Vector2) -> void:
	if finale:
		for side in [-1,1]:
			for i in 9:
				var a: float = side*(0.55+i*0.255)
				var pt := center+Vector2(sin(a)*292,-cos(a)*102)
				var f := smoothstep(0.93+i*0.064,1.28+i*0.064,time)
				draw_set_transform(pt,side*0.2+0.45*sin(time*4-i),Vector2.ONE*maxf(0.001,f))
				box(Rect2(-9,-9,18,18),Color("ffd05e"),4)
				box(Rect2(-6,-6,12,12),Color("cf7146"),3)
		draw_set_transform(Vector2.ZERO)
	if coronation:
		var f := smoothstep(1.51,1.89,time)
		var pt := center+Vector2(206,-64-53*(1-f))
		var size := 80*(f+sin(f*PI)*0.37)
		draw_circle(pt,0.62*size,Color("593562"))
		draw_circle(pt,0.62*size,Color("ffd278"),false,4,true)
		draw_texture_rect(preload("res://themes/insignia/crown.svg"),Rect2(pt-Vector2.ONE*size/2,Vector2.ONE*size),false,Color("ffda68"))
	if comet:
		for j in 3:
			var f := clampf((time-0.94-j*0.26)/0.49,0,1)
			if f<=0 or f>=1 or not [true,result.clean,result.independent][j]: continue
			var a := Vector2(638,143+j*32)
			var b := Vector2(192+j*168,411)
			for i in 14:
				var t := maxf(0,f-0.016*i)
				var pt := a.lerp(b,t)-Vector2.DOWN*64*sin(t*PI)
				draw_circle(pt,(15-i)*0.62,Color("ffb733",1-i/14.0))
				if i==0: draw_texture_rect(SPARKLE,Rect2(pt-Vector2.ONE*19,Vector2.ONE*38),false,Color("fff0c1"))

func _draw() -> void:
	var center := Vector2(360,239)
	if palette.id=="north":
		if not result.has("month"): prairie_finish()
	elif palette.id=="south":
		if not result.has("month"): scroll_painting(center)
		silk_thread()
	else:
		if not result.has("month"): hero(center,smoothstep(0.76,1.26,time))
		burst(center)
	flourish(center)
	var flags := [true,result.clean,result.independent]
	for i in 3:
		var start := 1.30+0.26*i
		var phase := clampf((time-start)/0.26,0,1)
		var at := Vector2(192+i*168,411 if i==1 else 420)
		var radius := 62.0 if i==1 else 52.0
		if result.stars==3: radius *= 1.0+0.09*boost*sin(PI*smoothstep(2.08,2.42,time))
		if flags[i] and phase>0:
			if phase<1:
				draw_arc(at,radius*(1+phase*0.55),0,TAU,54,Color("ffc954",1.0-phase),6,true)
			if result.clean:
				for j in 4:
					var a := j*PI/2+time*1.8
					var pt := at+Vector2.from_angle(a)*radius*1.11
					draw_texture_rect(SPARKLE,Rect2(pt-Vector2(7,7),Vector2(14,14)),false,Color("ffba31"))
		if palette.id in ["south","north"]: gold_star(at,radius,flags[i] and phase>0,phase)
		else: star(at,radius,flags[i] and phase>0,phase)

# A silk-mounted handscroll. Both edges reveal the painting in place, so
# neither the bridge nor the terrapin is ever stretched as the paper opens.
func scroll_painting(center: Vector2) -> void:
	var opened := smoothstep(0.95,1.52,time)
	var half := lerpf(85,292,opened)
	var brass := Color("dcb369")
	var sea := Color("23665e")
	var sheet := Rect2(360-half,144,half*2,190)
	box(Rect2(sheet.position+Vector2(0,5),sheet.size),Color("553827",0.18),4)
	draw_rect(sheet,sea)
	for top in [146,324]:
		draw_line(Vector2(sheet.position.x,top),Vector2(sheet.end.x,top),brass,1.6)
		for i in range(-20,21):
			var x := 360+i*14
			if absf(x-360)+6>half: continue
			var pt := Vector2(x,top+4)
			draw_polyline([pt-Vector2(6,0),pt+Vector2(0,-2),pt+Vector2(6,0),pt+Vector2(0,2),pt-Vector2(6,0)],Color("edcf8c",0.6),0.9,true)
	var extent := half-7
	var paper := Rect2(360-extent,155,extent*2,168)
	draw_rect(paper,Color("f7eaca"))
	var dim := landscape.get_size()
	var crop := Vector2(dim.x*extent/285.0,dim.x*168/570.0)
	var src := Rect2(Vector2((dim.x-crop.x)*0.5,(dim.y-crop.y)*0.58),crop)
	draw_texture_rect_region(landscape,paper,src,Color(1,1,1,smoothstep(1.0,1.39,time)))
	draw_rect(paper,Color("f4d89d"),false,2.3)
	for side in [-1,1]:
		var x: float = 360+side*half
		# A shifting highlight on the turned wooden roller.
		for j in 8:
			draw_rect(Rect2(x+side*(7+j*1.8)-1.1,149,2.2,182),Color("785335",0.17-j*0.02))
		box(Rect2(x-9,134,18,210),Color("512e25"),4)
		box(Rect2(x-6,134,8,210),Color("a96736"),3)
		draw_rect(Rect2(x-4+2*sin(opened*TAU),135,2,208),Color("f5cc83"))
		for y in [143,322]:
			box(Rect2(x-12,y,24,13),Color("945324"),3)
			box(Rect2(x-11,y+1,22,10),brass,3)
			draw_rect(Rect2(x-5,y+1,6,10),Color("ffebaf"))
			draw_rect(Rect2(x+6,y+1,3,10),Color("bb803f"))
	var rise := smoothstep(1.17,1.5,time)
	if rise>0:
		var pos := Vector2(164,259+35*(1-rise))
		var nod := sin(PI*rise)
		for i in 3:
			if [true,result.clean,result.independent][i]:
				nod += sin(PI*smoothstep(1.30+i*0.26,1.56+i*0.26,time))*0.44
		draw_set_transform(pos,0,Vector2(1,0.13))
		draw_circle(Vector2(0,398),56,Color("133a36",0.37*rise),true,-1,true)
		draw_set_transform(pos-Vector2.DOWN*10*nod*boost,-0.06*nod,Vector2(-1,1))
		draw_texture_rect(mascot,Rect2(-82,-66,164,132),false,Color(Color("dbf1ef") if river_night else Color.WHITE,rise))
		draw_set_transform(Vector2.ZERO)
	# Stamp after the last earned star, including the solo-only two-star case.
	var impact := 1.56+(0.52 if result.independent else 0.26 if result.clean else 0.0)
	var fall := smoothstep(impact-0.19,impact,time)
	if fall>0:
		var spot := center+Vector2(208,-35*(1-fall))
		var drop := 1+(1-fall)*0.83
		draw_set_transform(spot,-0.076-(1.0-fall)*0.17,Vector2.ONE*drop)
		box(Rect2(-38,-38,76,76),Color("fff1cf",fall),6)
		draw_texture_rect(RIVER_SEAL,Rect2(-39,-39,78,78),false,Color(Color.WHITE,fall))
		draw_set_transform(Vector2.ZERO)
		var f := smoothstep(impact,impact+0.59,time)
		if f>0 and f<1:
			for i in (27 if more else 14):
				var ray := Vector2.from_angle(i*2.3999)
				var pt := spot+ray*(45+(20+8*(i%5))*f)+Vector2.DOWN*15*f*f
				draw_circle(pt,1+i%3,Color("fcd17d",sin(PI*f)),true,-1,true)

func silk_thread() -> void:
	var cord := PackedVector2Array()
	for i in 81:
		var f := i/80.0
		cord.append(Vector2(73+574*f,414+9*sin(TAU*2*f)+3*cos(TAU*6*f)))
	draw_polyline(cord,Color("b38441",0.67),2,true)
	for end in [cord[0],cord[-1]]:
		draw_circle(end,7,Color("c28f47"),true,-1,true)
		draw_circle(end,4,Color("ffe7a4"),true,-1,true)
	# Each earned star carries a speck of gold from the river onto the cord.
	for i in 3:
		if not [true,result.clean,result.independent][i]: continue
		var f := clampf((time-1.12-0.26*i)/0.37,0,1)
		if f<=0 or f>=1: continue
		for j in 14:
			var v := maxf(0,f-j*0.026)
			var p := Vector2(191,282).lerp(Vector2(192+168*i,414),v)
			p += Vector2(35*sin(v*PI),-51*sin(v*PI))
			draw_circle(p,7-0.4*j,Color("ffe485",(1-j/14.0)*sin(PI*f)),true,-1,true)

func gold_star(at: Vector2,radius: float,lit: bool,phase: float) -> void:
	var r := radius*(0.78+0.125*boost*sin(PI*phase))
	var edge := PackedVector2Array()
	for i in 10:
		edge.append(at+Vector2.from_angle(i*PI/5-PI/2)*r*(0.51 if i%2 else 1))
	edge.append(edge[0])
	var mount: Color = Color("a1692d") if lit else palette.edge
	draw_polyline(edge,mount,7,true)
	if lit:
		var tones := ["fff3ad","f5b342","ffd964","db8d28","ffd567","e09630","ffe687","ecac42","fff4ba","ffdb78"]
		for j in 10:
			draw_colored_polygon([at,edge[j],edge[j+1]],Color(tones[j]))
		draw_polyline(edge,Color("ffecae"),2,true)
		draw_texture_rect(SPARKLE,Rect2(at-Vector2.ONE*8,Vector2.ONE*16),false,Color("fff8d8"))
	else:
		draw_colored_polygon(edge,palette.card)
		draw_polyline(edge,palette.soft,2,true)

func prairie_finish() -> void:
	var open := smoothstep(.73,1.31,time)
	var half := 284*open
	if half<1: return
	var paper := Rect2(360-half,151,half*2,174)
	box(paper.grow(10),Color("714329"),11)
	draw_texture_rect_region(landscape,paper,Rect2(540-540*open,192,1080*open,331))
	for y in [146,330]: draw_dashed_line(Vector2(360-half,y),Vector2(360+half,y),Color("ffd687"),1.6,8)
	var move := smoothstep(.85,1.7,time)
	var x := 527-322*move
	if move>0:
		var width := 86+100*move
		var tint := Color("cdd6fe") if river_night else Color.WHITE
		for j in 6:
			var a := smoothstep(1.1+.07*j,1.32+.07*j,time)
			draw_arc(Vector2(484-34*j,298+8*(j%2)),6,2.44,7.02,15,Color("ffde91",a),3,true)
		draw_texture_rect(mascot,Rect2(x-width/2,320-width*.8-absf(sin(move*PI*4))*10,width,width*.8),false,Color(tint,move))
	var stamp := smoothstep(1.85,2.28,time)
	if stamp>0:
		var p := Vector2(568,236-30*(1-stamp))
		draw_circle(p,47*stamp,Color("16374f"))
		draw_circle(p,43*stamp,Color("eab35e"),false,3,true)
		draw_arc(p,24*stamp,2.46,6.96,38,Color("ffdd89"),10*stamp,true)
		for j in 7: draw_circle(p+Vector2.from_angle(2.59+j*.69)*24*stamp,2*stamp,Color("91461c"))
