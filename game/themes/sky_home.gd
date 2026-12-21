extends RefCounted

const L = preload("res://locale.gd")
const Sea = preload("res://themes/sea_motion.gd")
const Boat = preload("res://themes/voyage_art.gd")
const Motion = preload("res://themes/home_motion.gd")
const Ink := Color("103254")
const Blue := Color("105ec5")
const Gold := Color("ffcd66")
const White := Color.WHITE
const Paper := Color("fffaf0")
var h
var c: Dictionary
var height: int
var today: String
var model
var id: String
var saved: bool
var animate: bool
var layout: int
var extra: int
var grade: String
var grid: String
var timer: String
var done: bool

func _init(host) -> void:
	h = host
	c = h.colors
	height = int(h.panel.size.y)
	extra = height-1280
	today = h.growth.today
	done = h.data.days.has(today)

func prepare(sample, key: String, resume: bool, update: bool) -> void:
	model = sample
	id = key
	saved = resume
	animate = update and h.growth.p.effects and not h.preview
	grade = L.t(h.LEVELS[model.n-3])
	grid = "%d × %d" % [model.n,model.n]
	timer = h.time_text(model.state.time) if saved and h.data.timer else ""

func draw_home(sample, key: String, resume: bool, update: bool) -> void:
	prepare(sample,key,resume,update)
	layout = h.data.home_layout
	match layout:
		0: express()
		1: sail()
		2: glider()
		3: journal()
		4: lagoon()
		5: orbit()
		6: cafe()
		7: handheld()
	header([White,Ink,White,Ink,Ink,White,Color("543624"),Color("273541")][layout])

func scene(file: String,depth: int,fill: Color,water: int) -> void:
	h.backdrop.home_scene(file,depth,fill)
	if not file: return
	var motion := Sea.new()
	motion.size = h.panel.size
	motion.moving = h.growth.p.effects
	motion.scene = layout
	motion.horizon = water
	motion.scene_height = depth
	h.panel.add_child(motion)

func caption(txt: String,x: int,y: int,w: int,ht: int,fs: int,color: Color,align:=HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l: Label = h.label(txt,y,ht,fs,x,w)
	l.add_theme_color_override("font_color",color)
	l.add_theme_color_override("font_outline_color",color)
	l.horizontal_alignment = align
	return l

func paint(b: Button,fg: Color,bg:=Color.TRANSPARENT,r:=24,border:=Color.TRANSPARENT) -> void:
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
		b.add_theme_color_override(state,fg)
	# Preserve icon padding when drawing a different button shape.
	var normal: StyleBoxFlat = b.get_theme_stylebox("normal").duplicate()
	normal.bg_color = bg
	normal.shadow_size = 0
	normal.set_corner_radius_all(r)
	normal.set_border_width_all(2 if border.a else 0)
	normal.border_color = border
	var pressed := normal.duplicate()
	pressed.bg_color = bg.lerp(fg,0.13)
	for state in ["normal","hover"]: b.add_theme_stylebox_override(state,normal)
	for state in ["pressed","hover_pressed"]: b.add_theme_stylebox_override(state,pressed)
	if b.icon: h.tint_icon(b,fg)

func header(ink: Color) -> void:
	var light := ink==White
	var cycle = h.flat(L.t("布局 %d/%d") % [layout+1,h.HOME_COUNT],32,27,165,66,h.switch_layout,"swap",24,26)
	paint(cycle,ink,Color("0c477c",0.42) if light else Color(White,0.67),33,Color(ink,0.36 if light else 0.14))
	for i in 3:
		var b = h.flat("",420+i*93,16,90,88,[h.open_themes,h.hub.profile,h.settings][i],["palette","trophy","settings"][i],26,40)
		b.accessibility_name = L.t(["主题馆","成就中心","游戏设置"][i])
		paint(b,ink)

func brand(x: int,y: int,w: int,light:=false,tint:=Color.TRANSPARENT) -> void:
	if L.english:
		caption("SumSkies",x,y-5,w,int(w*0.31),int(w*0.21),tint if tint.a else (White if light else Ink))
	else:
		var mark = h.picture("art/wordmark_white.webp" if light or tint.a else "art/wordmark.webp",x,y,w,w*0.293)
		if tint.a: mark.modulate = tint

func preview(x: int,y: int,side: int,pad:=0,r:=25) -> void:
	if pad: h.sheet(x-pad,y-pad,side+pad*2,side+pad*2,r,17,White)
	var tile = h.board_preview(model,id,x,y,side)
	if animate:
		var tween = tile.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(tile,"position:x",float(x),0.23).from(x+14.0)
		tween.tween_property(tile,"modulate:a",1.0,0.2).from(0.1)

func start_button(x: int,y: int,w: int,ht: int,bg: Color,fg: Color,r: int,fs:=36) -> void:
	var b = h.btn("继续游戏" if saved else "开始游戏",x,y,w,h.start.bind(id),ht,true,fs)
	h.icon(b,"play",38)
	paint(b,fg,bg,r)
	b.add_theme_color_override("font_outline_color",fg)
	var box = b.get_theme_stylebox("normal")
	box.shadow_size = 12
	box.shadow_color = Color(bg.darkened(0.52),0.22)
	box.shadow_offset = Vector2(0,7)
	box.border_width_bottom = 5
	box.border_color = bg.darkened(0.15)
	if h.growth.p.effects:
		b.pivot_offset = b.size*0.5
		b.button_down.connect(func(): b.scale = Vector2.ONE*0.975)
		b.button_up.connect(func(): b.scale = Vector2.ONE)

func shuffle(x: int,y: int,w: int,fg: Color,bg:=Color.TRANSPARENT) -> void:
	var b = h.flat("换一题",x,y,w,76,h.swap,"swap",27,32)
	paint(b,fg,bg,38)

func level_button(i: int,x: int,y: int,w: int,ht: int,txt: String,fs:=27) -> Button:
	var b = h.flat(txt,x,y,w,ht,h.set_level.bind(i+1),"",fs)
	b.set_meta("level",i+1)
	b.accessibility_name = L.t(h.LEVELS[i+1])
	return b

func strip(y: int,compact:=false) -> void:
	var w := 100 if compact else 106
	var x := 360-w*3
	h.sheet(x-6,y-6,w*6+12,92,29,0,c.peer)
	for i in 6:
		var active: bool = model.n==i+4
		var b := level_button(i,x+i*w,y,w,80,h.LEVELS[i+1])
		paint(b,c.onkey if active else c.ink,c.key if active else Color.TRANSPARENT,23)
		if not active and h.saved_for(i+4):
			h.sheet(x+i*w+w/2-4,y+65,8,8,4,0,c.key)

func links(y: int,fg: Color) -> void:
	var daily = h.flat("每日挑战",37,y,316,86,h.hub.open_daily,"check" if done else "date",28,35)
	var starter = h.flat("新手练习",367,y,316,86,h.beginner,"grid",28,34)
	paint(daily,fg)
	paint(starter,fg)
	h.sheet(359,y+27,2,32,1,0,Color(fg,0.33))
	if not done: h.sheet(274 if not L.english else 259,y+19,11,11,6,0,Color("ff9e36"))
	if h.saved_for(3): h.sheet(607,y+19,11,11,6,0,Color("3db9ed"))

func express() -> void:
	var top := 560+roundi(extra*0.50)
	var bottom := height-146
	var navy := Color("0b375a")
	scene("express",top+85,navy,top-51)
	brand(135,113+extra/10,450,true)
	h.sheet(34,top,652,bottom-top,38,22,White)
	var side := mini(309,bottom-top-309)
	var cy := (top+bottom-258)/2
	preview(216-side/2,cy-side/2,side)
	caption(grade,380,cy-125,275,85,50,Ink)
	caption(grid+("   ·   "+timer if timer else ""),362,cy-40,308,71,29,Blue)
	shuffle(402,cy+49,230,Ink,c.peer)
	strip(bottom-256,true)
	for i in 29: h.sheet(70+20*i,bottom-152,11,3,1,0,c.edge)
	for x in [20,671]: h.sheet(x,bottom-165,29,29,15,0,navy)
	start_button(64,bottom-125,592,98,Blue,White,28)
	links(height-114,White)

func sail() -> void:
	var side := mini(520,359+roundi(extra*0.58))
	var cy := 535+roundi(extra*0.55)
	scene("harbour",height,c.bg,roundi(height*0.21))
	brand(56,133+extra/10,359)
	var boat := Boat.new()
	boat.moving = h.growth.p.effects
	boat.size = Vector2(263,215)
	boat.position = Vector2(435,roundi(height*0.225)-164)
	h.panel.add_child(boat)
	var frame := side+43
	var paper = h.sheet(360-frame/2,cy-frame/2,frame,frame,33,14,Color("9adaee"))
	paper.pivot_offset = paper.size/2
	paper.rotation = -0.075
	preview(360-side/2,cy-side/2,side,21,31)
	var y := height-530
	var info := grade+"   ·   "+grid+("   ·   "+timer if timer else "")
	caption(info,37,y,405,76,28,Ink)
	shuffle(457,y,211,Blue,Color(White,0.88))
	strip(height-411)
	start_button(51,height-272,618,109,Color("0769c2"),White,55)
	links(height-121,Ink)

func glider() -> void:
	var top := 568+extra/2
	var floor_y := height-325
	scene("glider",top+39,Color("154994"),top-98)
	brand(140,119+extra/10,440,true)
	var cy := (top+floor_y)/2
	var side := 266+extra/10
	preview(187-side/2,cy-side/2-34,side,14,22)
	shuffle(59,cy+side/2-11,254,White)
	var ht := mini(131,(floor_y-top-30)/3)
	for i in 6:
		var x := 365+i%2*163
		var y := cy-(3*ht+28)/2+i/2*(ht+14)
		var active: bool = model.n==i+4
		var fg := Ink if active else White
		var b := level_button(i,x,y,149,ht,"")
		paint(b,fg,White if active else Color("0c3576",0.52),24,Color(White,0.45))
		caption(h.LEVELS[i+1],x,y+ht/2-46,149,53,31,fg)
		caption("%d × %d" % [i+4,i+4],x,y+ht/2+4,149,43,23,Blue if active else Color("c4e4ff"))
		if not active and h.saved_for(i+4): h.sheet(x+125,y+14,10,10,5,0,Gold)
	if timer:
		h.sheet(117,cy-side/2-100,140,44,22,0,Color("0c3678",0.92))
		caption(timer,117,cy-side/2-101,140,44,25,White)
	start_button(42,height-258,636,106,Gold,Ink,53)
	links(height-119,White)

func journal() -> void:
	var ink := Color("123650")
	var rust := Color("b34922")
	scene("",0,Color("fffaf2"),0)
	brand(38,128,316)
	var practice = h.flat("新手练习",431,142,255,78,h.beginner,"grid",26,31)
	paint(practice,ink)
	var top := 245
	var depth := 318+extra/3
	var pic := TextureRect.new()
	pic.texture = load("res://themes/art/beacon.webp")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.size = Vector2(644,644)
	pic.position.y = -minf(68,435-depth)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := Control.new()
	frame.position = Vector2(38,top)
	frame.size = Vector2(644,depth)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_contents = true
	h.panel.add_child(frame)
	frame.add_child(pic)
	var lamp := Sea.new()
	lamp.size = pic.size
	lamp.position = pic.position
	lamp.scene = layout
	lamp.moving = h.growth.p.effects
	frame.add_child(lamp)
	var calendar = h.flat("",38,top,644,depth,h.hub.open_daily)
	calendar.accessibility_name = L.t("挑战日历")
	var date := "%02d / %02d" % [int(today.substr(5,2)),int(today.right(2))]
	caption(date,75,top+17,310,50,29,White,HORIZONTAL_ALIGNMENT_LEFT)
	caption("每日挑战",71,top+58,230,78,46,White,HORIZONTAL_ALIGNMENT_LEFT)
	var arrow_x := 215 if L.english else 303
	h.sheet(arrow_x,top+70,55,55,28,0,Paper)
	var arrow = h.picture("icons/left.svg",arrow_x+10,top+80,35,35)
	arrow.flip_h = true
	arrow.modulate = ink
	var y := top+depth
	var month := today.left(7)
	var tally := "%d / %d" % [h.growth.p.months.get(month,0),h.growth.month_size(month)]
	caption("今日已完成" if done else "本月完成",40,y+2,270,78,25,ink,HORIZONTAL_ALIGNMENT_LEFT)
	caption(tally,400,y+2,276,78,28,rust,HORIZONTAL_ALIGNMENT_RIGHT)
	h.sheet(38,y+81,644,2,0,0,Color(ink,0.32))
	var bottom := height-180
	var cy := (y+83+bottom)/2
	var row := mini(88,(bottom-y-106)/6)
	for i in 6:
		var active: bool = model.n==i+4
		var by := cy+(i-3)*row
		var b := level_button(i,38,by,251,row-3,"")
		var fg := White if active else ink
		paint(b,fg,ink if active else Color.TRANSPARENT,12)
		caption(h.LEVELS[i+1],57,by,133,row-3,27,fg,HORIZONTAL_ALIGNMENT_LEFT)
		caption("%d×%d" % [i+4,i+4],184,by,86,row-3,23,fg,HORIZONTAL_ALIGNMENT_RIGHT)
		if not active and h.saved_for(i+4): h.sheet(44,by+row/2-6,8,8,4,0,rust)
	var side := mini(354,row*6-52)
	preview(500-side/2,cy-side/2-(20 if timer else 0),side)
	if timer: caption(timer,325,cy+side/2-13,350,58,26,rust)
	h.sheet(38,bottom+4,644,2,0,0,Color(ink,0.32))
	shuffle(30,height-130,207,ink)
	start_button(243,height-145,439,105,ink,White,16,34)

func lagoon() -> void:
	var night := Color("0a2d43")
	var sun := Color("ffcb7d")
	var water := 681+extra/2
	scene("lagoon",water+47,night,water-154)
	brand(172,132+extra/8,376)
	var y := height-560-extra/3
	for i in 6:
		var active: bool = model.n==i+4
		var x := 48+i*104
		var b := level_button(i,x,y,104,123,"")
		paint(b,White)
		if i<5: h.sheet(x+52,y+28,105,3,1,0,Color("65909f"))
		if active:
			h.sheet(x+27,y+5,50,50,25,0,Color("654939"))
			h.sheet(x+32,y+10,40,40,20,0,sun)
			h.picture("icons/star.svg",x+39,y+17,26,26).modulate = night
		else:
			h.sheet(x+41,y+19,22,22,11,0,Color("75a2b3"))
			h.sheet(x+46,y+24,12,12,6,0,night)
		caption(h.LEVELS[i+1],x,y+52,104,60,28 if not L.english else 24,sun if active else Color("e4f7ff"))
		if not active and h.saved_for(i+4): h.sheet(x+48,y+104,8,8,4,0,sun)
	var cy := (y+127+height-149)/2
	var side := mini(264,height-324-y)
	h.sheet(47,cy-side/2-13,side+26,side+26,24,0,Paper)
	preview(60,cy-side/2,side)
	caption(grid,360,cy-139,309,68,44,White)
	if timer:
		caption(timer,369,cy-69,118,66,25,sun)
		shuffle(495,cy-74,164,White)
	else: shuffle(407,cy-74,214,White)
	start_button(365,cy+31,308,98,sun,night,49,33)
	h.sheet(52,height-139,616,2,0,0,Color(White,0.21))
	links(height-116,White)

func orbit() -> void:
	const Yellow := Color("ffe592")
	const Ice := Color("d6e1ff")
	const Navy := Color("171d4a")
	h.backdrop.home_scene("cosmos",height,Color("0f1131"))
	brand(169,111+extra/8,382,true)
	var cy := 515+extra/2
	var dy := 191+extra/5
	var sky := Motion.new()
	sky.moving = h.growth.p.effects and not h.preview
	sky.center = Vector2(360,cy)
	sky.size = h.panel.size
	sky.active = model.n-4
	for i in 6:
		var radius := 270 if i in [2,3] else 250
		sky.planets.append(Vector2(360+radius*(1 if i%2 else -1),cy+dy*(i/2-1)))
	h.panel.add_child(sky)
	var atlas = load("res://themes/art/planets.webp")
	for i in 6:
		var pos := sky.planets[i]
		var active: bool = sky.active==i
		var b := level_button(i,int(pos.x)-82,int(pos.y)-72,164,190,"")
		paint(b,White,Color.TRANSPARENT,46)
		var tex := AtlasTexture.new()
		tex.atlas = atlas
		tex.region = Rect2(i%3*240,i/3*240,240,240)
		var side := 124 if active else 105
		var globe := TextureRect.new()
		globe.texture = tex
		globe.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		globe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		globe.size = Vector2.ONE*side
		globe.position = pos-globe.size/2
		h.panel.add_child(globe)
		var py := int(pos.y)+70
		if active: h.sheet(pos.x-68,py-3,136,50,25,0,Yellow)
		var label := caption(h.LEVELS[i+1],int(pos.x)-76,py-4,152,51,28,Navy if active else White)
		if not active:
			label.add_theme_constant_override("outline_size",5)
			label.add_theme_color_override("font_outline_color",Color("272359",0.87))
			if h.saved_for(i+4): h.sheet(pos.x+48,py+12,10,10,5,0,Yellow)

	var side := 286+extra/6
	var top := cy-side/2-32
	if h.orbit_preview:
		preview(360-side/2,top,side,13,25)
	else:
		h.home_board = Rect2(360-side/2,top,side,side)
		var size := 346+extra/5
		var astro = h.picture("art/stargazer.webp",360-size/2,cy-size/2-37,size,size)
		var touch = h.flat("",360-side/2,top,side,side,h.flip_orbit)
		touch.accessibility_name = L.t("看题面")
		if sky.moving:
			var bob = astro.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			bob.tween_property(astro,"position:y",astro.position.y-10,2.2)
			bob.tween_property(astro,"position:y",astro.position.y,2.2)
	var reveal = h.flat("看星球" if h.orbit_preview else "看题面",267,cy+147+extra/9,186,69,h.flip_orbit,"grid" if not h.orbit_preview else "star",26,32)
	paint(reveal,White,Color("17193e",0.72),35,Color(Ice,0.52))
	var stars := 0
	for key in h.growth.p.stars:
		if int(key[0])==model.n: stars += h.growth.p.stars[key]
	var y := height-440-extra/8
	caption(grade+"  ·  "+grid+("   "+timer if timer else ""),44,y,632,76,42,White)
	var score := L.t("星星收集")+"    %d / %d" % [stars,3*h.pools[model.n].size()]
	caption(score,200,y+78,320,54,26,Yellow)
	var row := height-273
	shuffle(44,row+12,191,Ice,Color("31365e"))
	start_button(253,row,423,104,Yellow,Navy,52)
	links(height-119,White)

func cafe() -> void:
	const Cream := Color("fff4db")
	const Brown := Color("573927")
	const Pine := Color("255648")
	const Muted := Color("82593a")
	h.backdrop.home_scene("",0,Cream)
	var top := 193+extra/6
	h.picture("art/catnap.webp",0,top,720,400)
	brand(44,121+extra/12,297,false,Pine)
	var practice = h.flat("新手练习",455,130+extra/12,227,74,h.beginner,"grid",26,31)
	paint(practice,Pine,Color("e2ead2"),37)
	var nap := Motion.new()
	nap.moving = h.growth.p.effects and not h.preview
	nap.position = Vector2(0,top)
	nap.size = Vector2(720,400)
	h.panel.add_child(nap)
	var cat = h.flat("",180,top+39,359,278,nap.pet)
	cat.accessibility_name = L.t("摸摸小猫")
	paint(cat,Brown)
	cat.get_theme_stylebox("pressed").bg_color = Color.TRANSPARENT
	var y := 578+extra/3
	h.sheet(34,y+7,652,226,35,0,Color("e6cd9f"))
	h.sheet(34,y,652,226,35,0,Color("fffdf5"))
	var book = h.flat("",34,y,652,86,h.hub.open_daily)
	book.accessibility_name = L.t("挑战日历")
	caption("每日挑战",60,y+9,248,68,33,Brown,HORIZONTAL_ALIGNMENT_LEFT)
	var month := today.left(7)
	var count := "%d / %d" % [h.growth.p.months.get(month,0),h.growth.month_size(month)]
	caption(L.t("本月完成")+"  "+count,297,y+12,306,62,25,Muted,HORIZONTAL_ALIGNMENT_RIGHT)
	var more = h.picture("icons/left.svg",614,y+28,32,32)
	more.flip_h = true
	more.modulate = Muted
	for i in 7:
		var date: String = h.growth.shift(today,i-6)
		var weekday := (int(Time.get_datetime_dict_from_datetime_string(date,true).weekday)+6)%7
		var complete: bool = h.data.days.has(date)
		var daily: String = h.daily_id(date)
		var x := 51+89*i
		var b = h.flat("",x,y+85,83,120,h.start.bind(daily))
		b.accessibility_name = L.t("每日挑战")+" "+date
		b.set_meta("challenge",date)
		var fill := Pine if date==today else (Color("e0ecd7") if complete else Color("f8eed9"))
		paint(b,Pine,fill,28)
		var ink := White if date==today else Brown
		var day := L.t("今日") if date==today else L.t("一二三四五六日")[weekday]
		caption(day,x,y+91,83,43,22,ink)
		caption(date.right(2),x,y+129,83,55,33,ink)
		if complete:
			h.picture("icons/check.svg",x+29,y+178,25,25).modulate = Cream if date==today else Pine
		elif h.data.games.has(daily): h.sheet(x+36,y+184,11,11,6,0,Color("de763f"))

	var bottom := height-38
	var tabs := y+257+extra/7
	for i in 6:
		var x := 33+110*i
		var active: bool = model.n==i+4
		var b := level_button(i,x,tabs,104,79,h.LEVELS[i+1])
		paint(b,White if active else Brown,Pine if active else Color.TRANSPARENT,39)
		if not active and h.saved_for(i+4): h.sheet(x+47,tabs+65,10,10,5,0,Muted)
	var cy := (tabs+95+bottom)/2
	var side := mini(292,bottom-tabs-149)
	h.sheet(189-side/2-14,cy-side/2-14,side+28,side+28,25,10,White)
	preview(189-side/2,cy-side/2,side)
	var info := grid+("   ·   "+timer if timer else "")
	caption(info,347,cy-144,339,77,34,Brown)
	shuffle(403,cy-64,227,Pine,Color("e2ead2"))
	start_button(360,cy+40,318,99,Pine,White,43,33)

func key_art(b: Button, file: String, depth: int) -> void:
	var cap := TextureRect.new()
	cap.texture = load("res://themes/art/"+file+".webp")
	cap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.size = b.size
	b.add_child(cap)
	paint(b,Ink)
	b.add_theme_stylebox_override("disabled",StyleBoxEmpty.new())
	b.get_theme_stylebox("pressed").bg_color = Color.TRANSPARENT
	if not h.growth.p.effects: return
	b.button_down.connect(func(): b.position.y += depth)
	b.button_up.connect(func(): b.position.y -= depth)

func handheld() -> void:
	const InkBlue := Color("253341")
	const InkGreen := Color("173d34")
	const Milk := Color("fff9e5")
	h.backdrop.home_scene("arcade_shell",height,Color("f4a531"))
	var name_y := 116+extra/12
	brand(43,name_y,275,false,InkBlue)
	for i in 3:
		var stripe = h.sheet(337+i*21,name_y+20,15,46,4,0,[Color("ef5740"),Color("f7f3d6"),Color("23796e")][i])
		stripe.rotation = 0.35
	var sound = h.flat("",470,name_y-1,215,84,h.home_sound)
	sound.accessibility_name = L.t("关闭音效" if h.data.sound else "开启音效")
	caption("输入音效",474,name_y,112,82,24,InkBlue)
	h.sheet(598,name_y+17,84,48,24,0,Color("875928"))
	h.sheet(600,name_y+19,80,45,23,0,Color("1a564b") if h.data.sound else Color("3d4445"))
	h.sheet(602+(36 if h.data.sound else 0),name_y+20,41,41,21,0,Milk)
	var top := 202+extra/9
	var depth := 470+extra/2
	h.picture("art/arcade_bezel.webp",35,top,650,depth)
	var cy := top+depth/2
	var side := mini(352,depth-124)
	var lcd = h.board_preview(model,id,262-side/2,cy-side/2,side)
	# Keep the handheld's monochrome palette local to the LCD.
	lcd.skin = c.duplicate()
	lcd.skin.merge({"card":Color("c8dea1"),"ink":InkGreen,"line":InkGreen,"frame":Color("71936d"),"digit":Color("32654b")},true)
	var split := 461
	for i in 23: h.sheet(split,cy-158+i*14,3,7,0,0,Color("74946a"))
	caption(grade,split,cy-169,174,60,36,InkGreen)
	caption(grid,split,cy-110,174,52,32,InkGreen)
	h.sheet(488,cy-45,121,3,0,0,Color("70936e"))
	if h.data.timer:
		var best := INF
		for key in h.data.wins:
			if key.count("/")==1 and int(key[0])==model.n: best = minf(best,h.data.wins[key])
		caption(timer if timer else "00:00",split,cy-35,174,71,35,InkGreen)
		caption("最快用时",split,cy+56,174,42,24,InkGreen)
		caption(h.time_text(best) if best!=INF else "--:--",split,cy+97,174,61,32,InkGreen)
	else:
		caption("本档完成",split,cy+3,174,62,24,InkGreen)
		caption(str(h.growth.p.stats.get("size"+str(model.n),0)),split,cy+68,174,81,45,InkGreen)
	var keys_y := top+depth+18+extra/12
	for i in 6:
		var active: bool = model.n==i+4
		var x := 30+i*110
		var b := level_button(i,x,keys_y,110,111,"")
		key_art(b,"arcade_selected" if active else "arcade_switch",4)
		caption(h.LEVELS[i+1],x,keys_y+15,110,72,27,Milk if active else InkBlue).reparent(b)
		if not active and h.saved_for(i+4): h.sheet(x+50,keys_y+78,10,10,5,0,Color("bd3c1e"))
	var controls := (keys_y+124+height-173)/2
	for i in 2:
		var x := 32+i*174
		var b = h.flat("",x,controls-109,177,177,h.previous_preview if not i else h.swap)
		b.accessibility_name = L.t("换一题" if i else "上一题")
		key_art(b,"arcade_key",6)
		var glyph = h.picture("icons/swap.svg" if i else "icons/undo.svg",x+59,controls-57,59,59)
		glyph.reparent(b)
		var unavailable: bool = not i and h.preview_history.get(model.n,[]).is_empty()
		b.disabled = unavailable
		if unavailable: glyph.modulate = Color("a2b0b6")
		caption(b.accessibility_name,x,controls+66,177,57,27,InkBlue)
	var go = h.flat("",407,controls-130,258,258,h.start.bind(id))
	go.accessibility_name = L.t("继续游戏" if saved else "开始游戏")
	key_art(go,"arcade_start",7)
	h.picture("icons/play.svg",500,controls-80,74,74).reparent(go)
	caption(go.accessibility_name,435,controls-6,202,61,32,White).reparent(go)
	var footer := height-147
	for i in 2:
		var x := 42+i*398
		h.sheet(x-4,footer-3,246,93,47,0,Color("a4661a"))
		h.sheet(x,footer+6,238,82,41,0,Color("4f5350"))
		var b = h.flat("新手练习" if i else "每日挑战",x,footer,238,81,h.beginner if i else h.hub.open_daily,"grid" if i else "date",26,30)
		paint(b,Milk,InkBlue,41,Color("43535d"))
		if (i and h.saved_for(3)) or (not i and not done): h.sheet(x+202,footer+17,11,11,6,0,Color("ffbd32"))

func draw_classic(sample,key: String,resume: bool,update: bool) -> void:
	prepare(sample,key,resume,update)
	h.flat("",18,20,86,84,h.open_themes,"palette",25,40)
	h.flat("",512,20,88,84,h.hub.profile,"trophy",25,40)
	h.flat("",608,20,88,84,h.settings,"settings",25,40)
	var u := height/844.0
	h.label("SumSkies" if L.english else "晴格漫游",int(100*u)-54,108,int(40*u))
	var side := roundi(225*u)
	var x := (720-side)/2
	var y := roundi(295*u-side/2)
	h.sheet(x-19,y-19,side+38,side+38,31,21)
	preview(x,y,side)
	h.label(grid+("   ·   "+timer if timer else ""),roundi(465*u)-40,80,29,64,342)
	shuffle(397,roundi(465*u)-38,250,c.ink)
	strip(roundi(542*u)-40)
	var b = h.btn("继续游戏" if saved else "开始游戏",55,roundi(605*u),610,h.start.bind(id),100,true,36)
	h.icon(b,"play",38)
	links(roundi(777*u)-43,c.ink)
