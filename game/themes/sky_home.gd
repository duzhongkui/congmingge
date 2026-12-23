extends RefCounted

const L = preload("res://locale.gd")
const Journey = preload("res://themes/journey.gd")
const Motion = preload("res://themes/home_motion.gd")
const Ink := Color("103254")
const White := Color.WHITE
var h
var c: Dictionary
var height: int
var today: String
var model
var id: String
var saved: bool
var animate: bool
var extra: int
var grade: String
var grid: String
var timer: String
var done: bool
var wallpaper: String
var moving: bool
var equipped := false

func _init(host) -> void:
	h = host
	c = h.colors
	height = int(h.panel.size.y)
	extra = height-1280
	today = h.growth.today
	done = h.data.days.has(today)
	moving = h.growth.p.effects and h.data.effects_strength>0 and not h.preview
	wallpaper = h.data.get("wallpaper","")
	if not h.growth.p.calendar_awards.has(wallpaper): wallpaper = ""

func prepare(sample, key: String, resume: bool, update: bool) -> void:
	model = sample
	id = key
	saved = resume
	animate = update and moving
	grade = L.t(h.LEVELS[model.n-3])
	grid = "%d × %d" % [model.n,model.n]
	timer = h.time_text(model.state.time) if saved and h.data.timer else ""

func draw_home(sample, key: String, resume: bool, update: bool) -> void:
	prepare(sample,key,resume,update)
	var worn: String = h.growth.p.title
	equipped = h.page=="home" and h.growth.p.earned.has(worn) and h.growth.by_id.has(worn)
	match c.id:
		"orbit": orbit()
		"cafe": cafe()
		"handheld": handheld()
		"south": preload("res://themes/river_home.gd").new(self).build()
		_: landscape()
	if equipped: growth_plate(h.growth.by_id[worn])
	header(White if c.dark else c.ink)

func panorama(depth: int,opacity: float,top:=0) -> void:
	var layer = h.hub.month_art(wallpaper,0,top,720,depth,c.id,true)
	layer.modulate.a = opacity
	layer.feather = true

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
	var title := L.say("我的题库","My puzzles")
	var cycle = h.flat(title,32,27,184,66,h.hub.open_library,"saved" if h.data.favorites else "bookmark",24,26)
	paint(cycle,ink,Color(c.card,0.82) if c.night else (Color("0c477c",0.42) if light else Color(White,0.67)),33,Color(ink,0.36 if light else 0.14))
	if h.page=="home":
		if saved:
			caption(L.t("已填 %s") % model.progress(),220,27,201,64,24,ink)
		elif h.return_game:
			var resume = h.flat("返回上局",218,26,200,68,h.restore_game,"undo",24,27)
			paint(resume,ink)
	for i in 3:
		var b = h.flat("",420+i*93,16,90,88,[h.open_themes,h.hub.profile,h.settings][i],["palette","trophy","settings"][i],26,40)
		if i==0: b.name = "ThemePalette"
		b.accessibility_name = L.t(["主题馆","成就中心","游戏设置"][i])
		paint(b,ink)

# Keep the navigation row independent of the currently equipped title.
func growth_plate(achievement: Dictionary) -> void:
	var y := 110 if c.id=="handheld" else 105
	if c.id in ["cafe","handheld","orbit"]: y += extra/12
	if c.id=="south": y += int(extra*0.18)
	var plate: Button = h.flat("",380,y,304,88,h.hub.levels)
	plate.name = "GrowthPlate"
	var radius: int = {"cafe":32,"north":18,"south":10,"handheld":12,"orbit":40,"arcana":16,"abyss":38}[c.id]
	var fill: Color = c.card.lerp(c.peer,0.46)
	var edge: Color = c.key
	match c.id:
		"cafe":
			fill = c.peer.lerp(c.card,0.22)
			edge = c.pop
		"handheld":
			fill = c.peer if c.night else Color("dcedb0")
		"north": edge = c.pop
		"south","arcana": edge = Color("c99855")
		"orbit": edge = c.digit
	paint(plate,c.ink,fill,radius,Color(edge,0.32 if c.dark else 0.23))
	var title: String = h.growth.title()
	var xp := "Lv.%d    %d EXP" % [h.growth.level,h.growth.p.xp]
	plate.accessibility_name = title+" · "+xp+" · "+L.t("等级奖励")
	var badge: Control = h.hub.medal(achievement,13,11,66)
	badge.name = "EquippedMedal"
	badge.reparent(plate,false)
	var name_label := caption(title,89,6,184,37,26,c.ink,HORIZONTAL_ALIGNMENT_LEFT)
	name_label.name = "EquippedTitle"
	h.victory.fit(name_label)
	name_label.reparent(plate,false)
	var level := caption(xp,90,40,185,28,20,c.key,HORIZONTAL_ALIGNMENT_LEFT)
	h.victory.fit(level)
	level.reparent(plate,false)
	var ratio: float = 1.0 if h.growth.level>=100 else float(h.growth.progress)/(50+20*h.growth.level)
	var track = h.sheet(90,71,177,5,3,0,Color(c.key,0.16))
	track.reparent(plate,false)
	if ratio>0:
		var bar = h.sheet(90,71,clampf(roundf(177*ratio),5,177),5,3,0,c.key)
		bar.reparent(plate,false)
	var arrow := caption("›",271,20,24,44,29,Color(c.key,0.8))
	arrow.reparent(plate,false)
	var fresh: bool = h.hub.pending_title==h.growth.p.title
	h.hub.pending_title = ""
	if not moving: return
	if fresh:
		badge.pivot_offset = badge.size*0.5
		var bounce := badge.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		bounce.tween_property(badge,"scale",Vector2.ONE,0.41).from(Vector2.ONE*(1.0-0.44*h.data.effects_strength))
	if achievement.rarity>=2:
		var light = h.picture("icons/star.svg",0,0,17,17)
		light.reparent(plate,false)
		light.modulate = Color("fff7c5",0.0)
		var shine = light.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		shine.tween_interval(6.0)
		shine.tween_property(light,"position",Vector2(57,14),0.78).from(Vector2(19,49))
		shine.parallel().tween_property(light,"modulate:a",0.86*h.data.effects_strength,0.32)
		shine.parallel().tween_property(light,"modulate:a",0.0,0.46).set_delay(0.32)

func brand(x: int,y: int,w: int,light:=false,tint:=Color.TRANSPARENT) -> void:
	if L.english:
		caption("SumSkies",x,y-5,w,int(w*0.31),int(w*0.21),tint if tint.a else (White if light else Ink))
	else:
		var mark = h.picture("art/wordmark_white.webp" if light or tint.a else "art/wordmark.webp",x,y,w,w*0.293)
		if tint.a: mark.modulate = tint

func preview(x: int,y: int,side: int,pad:=0,r:=25) -> Control:
	if pad: h.sheet(x-pad,y-pad,side+pad*2,side+pad*2,r,17,c.card if c.night else White)
	var tile = h.board_preview(model,id,x,y,side)
	if animate:
		var tween = tile.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(tile,"position:x",float(x),0.23).from(x+14.0)
		tween.tween_property(tile,"modulate:a",1.0,0.2).from(0.1)
	return tile

func start_button(x: int,y: int,w: int,ht: int,bg: Color,fg: Color,r: int,fs:=36,glyph:="play") -> Button:
	var b = h.btn("继续游戏" if saved else "开始游戏",x,y,w,h.start.bind(id),ht,true,fs)
	h.icon(b,glyph,38)
	paint(b,fg,bg,r)
	b.add_theme_color_override("font_outline_color",fg)
	var box = b.get_theme_stylebox("normal")
	box.shadow_size = 12
	box.shadow_color = Color(bg.darkened(0.52),0.22)
	box.shadow_offset = Vector2(0,7)
	box.border_width_bottom = 5
	box.border_color = bg.darkened(0.15)
	if moving:
		b.pivot_offset = b.size*0.5
		b.button_down.connect(func(): b.scale = Vector2.ONE*0.975)
		b.button_up.connect(func(): b.scale = Vector2.ONE)
	return b

func shuffle(x: int,y: int,w: int,fg: Color,bg:=Color.TRANSPARENT) -> void:
	var b = h.flat("换一题",x,y,w,76,h.swap,"swap",27,32)
	paint(b,fg,bg,38)

func level_button(i: int,x: int,y: int,w: int,ht: int,txt: String,fs:=27) -> Button:
	var b = h.flat(txt,x,y,w,ht,h.set_level.bind(i+1),"",fs)
	b.set_meta("level",i+1)
	b.accessibility_name = L.t(h.LEVELS[i+1])
	return b

func links(y: int,fg: Color) -> void:
	var daily = h.flat("每日挑战",141,y,438,86,h.hub.open_daily,"check" if done else "date",28,35)
	paint(daily,fg)
	if not done: h.sheet(449 if not L.english else 419,y+19,11,11,6,0,Color("ff9e36"))


func orbit() -> void:
	const Yellow := Color("ffe592")
	const Ice := Color("d6e1ff")
	const Navy := Color("171d4a")
	h.backdrop.home_scene("cosmos",height,Color("0f1131"))
	if wallpaper:
		panorama(504,0.89,89+extra/4)
		h.sheet(0,0,720,height,0,0,Color("0e1231",0.18))
	if equipped: brand(47,113+extra/12,283,true)
	else: brand(169,111+extra/8,382,true)
	var cy := 515+extra/2
	var dy := 191+extra/5
	var sky := Motion.new()
	sky.moving = moving
	sky.strength = h.data.effects_strength
	sky.center = Vector2(360,cy)
	sky.size = h.panel.size
	sky.active = model.n-4
	if wallpaper: sky.track_opacity = 0.23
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
		if wallpaper:
			var month := int(wallpaper.right(2)) if wallpaper.length()==7 else 0
			globe.modulate = Color.WHITE.lerp(Color.from_hsv(month/12.0,0.55,1.0),0.24)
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
	var y := height-440-extra/8
	caption(grade+"  ·  "+grid+("   "+timer if timer else ""),44,y,632,76,42,White)
	caption(("" if equipped else "Lv.%d    ·    " % h.growth.level)+h.hub.next_reward(),34,y+78,652,54,25,Yellow)
	var row := height-273
	shuffle(44,row+12,191,Ice,Color("31365e"))
	start_button(253,row,423,104,Yellow,Navy,52)
	links(height-119,White)

func cafe() -> void:
	var brown: Color = c.ink
	var pine: Color = c.key
	var muted: Color = c.soft
	h.backdrop.home_scene("",0,c.bg)
	var top := 193+extra/6
	if wallpaper:
		h.hub.month_art(wallpaper,0,top+7,720,354,"cafe",true)
		h.picture("art/seasons/nap.webp",0,top,720,400)
	else:
		h.picture("art/catnap.webp",0,top,720,400)
	var nap := Motion.new()
	nap.moving = moving
	nap.strength = h.data.effects_strength
	nap.night = c.night
	nap.month_day = today.right(5)
	nap.hour = 14 if wallpaper else (h.dev.hour if h.dev.active else -1)
	nap.backdrop = c.bg
	nap.position = Vector2(0,top)
	nap.size = Vector2(720,400)
	h.panel.add_child(nap)
	var cat = h.flat("",180,top+39,390,278,nap.pet)
	cat.accessibility_name = L.t("摸摸小猫")
	paint(cat,brown)
	cat.get_theme_stylebox("pressed").bg_color = Color.TRANSPARENT
	brand(44,116+extra/12,285,false,pine)
	if not equipped:
		var reward = h.flat("Lv.%d    %d EXP" % [h.growth.level,h.growth.p.xp],429,120+extra/12,254,66,h.hub.levels,"",24)
		paint(reward,pine,c.peer,33)
	var y := 578+extra/3
	daily_note(y)

	var tabs := y+261+extra/7
	for i in 6:
		var x := 33+110*i
		var active: bool = model.n==i+4
		var b := level_button(i,x,tabs,104,79,h.LEVELS[i+1])
		paint(b,c.onkey if active else brown,pine if active else Color.TRANSPARENT,39)
		if not active and h.saved_for(i+4): h.sheet(x+47,tabs+65,10,10,5,0,muted)
	cafe_book(tabs+79,pine,brown)

class Bookmark:
	extends Control
	func _draw() -> void:
		var w := size.x
		var h := size.y
		draw_colored_polygon([Vector2.ZERO,Vector2(w,0),Vector2(w,h),Vector2(w*0.5,h-8),Vector2(0,h)],Color("e77d39"))

func daily_text() -> String:
	var month := today.left(7)
	var n: int = h.growth.p.months.get(month,0)
	if n>=h.growth.month_size(month): return L.say("这幅画已收藏，去看看你的月徽章","Your new artwork and badge are ready")
	if done: return L.say("今天的爪印已盖好","Today's paw print is in the journal")
	var daily: String = h.daily_id(today)
	if h.data.games.has(daily):
		var tally: String = h.preview_model(daily).progress()
		var left := int(tally.get_slice("/",1))-int(tally.get_slice("/",0))
		return L.say("今天已填 %s 格 · 还差 %d 格","Today  %s cells filled  ·  %d to go") % [tally,left]
	if n in [6,13,20]:
		var trophy: String = L.t(h.hub.TROPHIES[(n+1)/7])
		return L.say("今天解开，就能拿到%s","Solve today's puzzle to earn %s") % trophy
	var side := int(daily[0])
	var size := "%d×%d" % [side,side]
	if n==0: return L.say("今天是 %s，来盖第一枚爪印","Today  %s  ·  Collect your first paw print") % size
	return L.say("今天是 %s，来盖第 %d 枚爪印","Today  %s  ·  Collect paw print #%d") % [size,n+1]

func daily_note(y: int) -> void:
	var brown: Color = c.ink
	var pine: Color = c.key
	var muted: Color = c.soft
	h.sheet(34,y+6,652,235,32,0,c.edge if c.night else Color("e6cd9f"))
	h.sheet(34,y,652,235,32,0,c.card)
	var book = h.flat("",34,y,652,102,h.hub.open_daily)
	book.accessibility_name = L.t("挑战日历")
	caption("每日挑战",60,y+7,216,50,31,brown,HORIZONTAL_ALIGNMENT_LEFT)
	var target: String = h.hub.goal(today.left(7))
	var fs := 23
	var font: Font = h.theme.default_font
	var width := ceili(font.get_string_size(target,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x)
	while width>286 and fs>18:
		fs-=1
		width = ceili(font.get_string_size(target,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x)
	h.picture("icons/trophy.svg",606-width-38,y+17,29,29).modulate = c.pop
	caption(target,298,y+7,310,50,fs,muted,HORIZONTAL_ALIGNMENT_RIGHT)
	var arrow = h.picture("icons/left.svg",624,y+15,32,32)
	arrow.flip_h = true
	arrow.modulate = muted
	caption(daily_text(),60,y+54,604,42,23,pine,HORIZONTAL_ALIGNMENT_LEFT)
	h.sheet(60,y+101,597,2,1,0,c.edge)
	for i in 7:
		var date: String = h.growth.shift(today,i-6)
		var weekday := (int(Time.get_datetime_dict_from_datetime_string(date,true).weekday)+6)%7
		var complete: bool = h.data.days.has(date)
		var x := 51+89*i
		var b = h.flat("",x,y+103,83,124,h.hub.day_detail.bind(date))
		b.accessibility_name = L.t("每日挑战")+" "+date
		b.set_meta("challenge",date)
		if date==today:
			h.sheet(x+2,y+103,79,120,20,0,Color("ffe8c2") if not c.night else Color("604127"))
			var mark := Bookmark.new()
			mark.size = Vector2(11,24)
			mark.position = Vector2(x+5,y+102)
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.panel.add_child(mark)
		var day := L.t("今日") if date==today else L.t("一二三四五六日")[weekday]
		caption(day,x+(6 if date==today else 0),y+109,83,35,19 if L.english else 21,muted)
		caption(date.right(2),x,y+139,83,46,31,brown)
		if complete:
			h.picture("icons/paw.svg",x+26,y+185,31,31).modulate = pine
		elif h.data.games.has(h.daily_id(date)): h.sheet(x+25,y+197,33,6,3,0,c.pop)

func cafe_book(top: int,pine: Color,brown: Color) -> void:
	var depth := mini(400,344+extra/3)
	var y := top+(height-top-depth)/2
	var book = h.picture("art/cafe_book.svg",0,y,720,depth)
	if c.night: book.modulate = Color("413734")
	# Match the page center and whiskers in the book's 720 × 400 viewBox.
	var scale_y := depth/400.0
	var cy := y+roundi(174*scale_y)
	var side := mini(282,roundi(340*scale_y)-34)
	var tile = preview(200-side/2,cy-side/2,side)
	if not c.night:
		tile.skin = h.Kit.board_colors(c).merged({"card":Color("fffcf1"),"ink":pine,
			"line":Color("998771"),"frame":Color("d5c8b2"),"fixed_bg":Color("ffebbe"),
			"digit":Color("bc5427")},true)

	var x := 391
	var width := 258
	var title_y := y+roundi(64*scale_y)
	if timer:
		caption(grid,x,title_y-42,width,47,35,brown)
		caption(timer,x,title_y+2,width,34,25,pine)
	else:
		caption(grid,x,title_y-39,width,78,46,brown)
	var start_y := cy+side/2-92
	var gap := 16+(depth-344)/5
	var change = h.flat("换一题",x,start_y-76-gap,width,76,h.swap,"swap",29,34)
	paint(change,pine,c.peer if c.night else Color("e2ead2"),38)
	var go := start_button(x,start_y,width,92,pine,c.onkey,46,33,"paw")
	go.get_theme_stylebox("normal").shadow_size = 0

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
	if not moving: return
	b.button_down.connect(func(): b.position.y += depth)
	b.button_up.connect(func(): b.position.y -= depth)

func handheld() -> void:
	const InkBlue := Color("253341")
	const InkGreen := Color("173d34")
	const Milk := Color("fff9e5")
	h.backdrop.home_scene("arcade_shell",height,Color("f4a531"))
	var name_y := 116+extra/12
	var panel_text: Color = c.ink if c.night else InkBlue
	brand(45 if equipped else 218,name_y,284,false,panel_text)
	for side in [] if equipped else [-1,1]:
		for i in 3:
			var stripe = h.sheet(360+side*(188+i*23),name_y+20,15,43,4,0,[Color("ef5740"),Color("f7f3d6"),Color("23796e")][i])
			stripe.rotation = 0.35
	var top := 202+extra/9
	var depth := 470+extra/2
	h.picture("art/arcade_bezel.webp",35,top,650,depth)
	var cy := top+depth/2
	var side := mini(352,depth-124)
	var lcd = h.board_preview(model,id,262-side/2,cy-side/2,side)
	# Keep the handheld's monochrome palette local to the LCD.
	lcd.skin = h.Kit.board_colors(c).duplicate()
	lcd.skin.merge({"card":Color("c8dea1"),"ink":InkGreen,"clue":InkGreen,"line":InkGreen,"frame":Color("71936d"),"digit":Color("32654b")},true)
	var split := 461
	for i in 23: h.sheet(split,cy-158+i*14,3,7,0,0,Color("74946a"))
	caption(grade,split,cy-169,174,60,36,InkGreen)
	caption(grid,split,cy-110,174,52,32,InkGreen)
	h.sheet(488,cy-45,121,3,0,0,Color("70936e"))
	if h.data.timer:
		caption(timer if timer else "00:00",split,cy-35,174,71,35,InkGreen)
	if wallpaper:
		h.hub.month_art(wallpaper,473,cy+(49 if h.data.timer else -10),153,102,"handheld",true)
	else:
		caption("本档完成",split,cy+(56 if h.data.timer else 3),174,44,24,InkGreen)
		caption(str(h.growth.p.stats.get("size"+str(model.n),0)),split,cy+(97 if h.data.timer else 60),174,64,36,InkGreen)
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
		caption(b.accessibility_name,x,controls+66,177,57,27,panel_text)
	var go = h.flat("",407,controls-130,258,258,h.start.bind(id))
	go.accessibility_name = L.t("继续游戏" if saved else "开始游戏")
	key_art(go,"arcade_start",7)
	h.picture("icons/play.svg",500,controls-80,74,74).reparent(go)
	caption(go.accessibility_name,435,controls-6,202,61,32,White).reparent(go)
	var footer := height-147
	var boot = h.flat("",288,footer-8,144,104,func(): pass)
	boot.accessibility_name = L.say("长按开机","Hold to power up")
	var hold := Timer.new()
	hold.wait_time = 0.66
	hold.one_shot = true
	boot.add_child(hold)
	boot.button_down.connect(hold.start)
	boot.button_up.connect(hold.stop)
	hold.timeout.connect(boot_sound.bind(boot))
	for i in 2:
		var x := 42+i*398
		h.sheet(x-4,footer-3,246,93,47,0,Color("a4661a"))
		h.sheet(x,footer+6,238,82,41,0,Color("4f5350"))
		var b = h.flat(L.say("等级奖励","Rewards") if i else "每日挑战",x,footer,238,81,h.hub.levels if i else h.hub.open_daily,"trophy" if i else "date",26,30)
		paint(b,Milk,InkBlue,41,Color("43535d"))
		if not i and not done: h.sheet(x+202,footer+17,11,11,6,0,Color("ffbd32"))

func boot_sound(button: Button) -> void:
	if h.data.sound:
		var sound := AudioStreamPlayer.new()
		sound.volume_db = linear_to_db(maxf(0.0001,h.data.sound_volume))
		sound.stream = h.tone([329.63,493.88,659.26,987.77,1318.51,987.77,1318.51],0.085,"handheld")
		button.add_child(sound)
		sound.finished.connect(sound.queue_free)
		sound.play()
	if moving:
		for i in 6:
			var light = h.sheet(312+i*17,button.position.y+13,9,57,4,0,Color("fff4bf"))
			light.self_modulate.a = 0
			var t = light.create_tween()
			t.tween_interval(i*0.05)
			t.tween_property(light,"self_modulate:a",0.95,0.08).from(0.0)
			t.tween_property(light,"self_modulate:a",0.0,0.3)
			t.tween_callback(light.queue_free)

func landscape() -> void:
	h.backdrop.home_scene("",0,c.bg)
	var arc: bool = c.id=="arcana"
	var sea: bool = c.id=="abyss"
	var north: bool = c.id=="north"
	var month := int(today.substr(5,2))
	var hour: int = h.dev.hour if h.dev.active and h.dev.hour>=0 else Time.get_time_dict_from_system().hour
	var stage := 430+extra/2
	var y := 146
	if h.dev.active and h.dev.season and not wallpaper: month = h.dev.season
	if wallpaper.length()==7: month = int(wallpaper.right(2))
	var period := wallpaper if wallpaper else "%s-%02d" % [today.left(4),month]
	var art = h.hub.month_art(period,0,y,720,stage,c.id,true)
	art.full = true
	art.light = 1.0
	if not wallpaper: art.variant = 0
	var pet := Journey.new(c.id,month,hour,c.night,h.data.effects_strength if moving else 0.0,model.n==9)
	pet.position.y = y
	pet.size = Vector2(720,stage)
	h.panel.add_child(pet)
	var pet_area = h.flat("",0,y,720,stage,func():pass)
	pet_area.gui_input.connect(pet.touch)
	pet_area.accessibility_name = h.Kit.title(c.id)
	var w := 242
	h.sheet(34,104,294,98,29,5,c.card)
	brand(60,116,w,c.dark,c.ink)
	if not equipped:
		var xp = h.flat("Lv.%d   ·   %d EXP" % [h.growth.level,h.growth.p.xp],409,111,269,75,h.hub.levels,"",24)
		paint(xp,c.ink,c.card,34)
	var row := y+stage
	var symbols := {"arcana":["密信","Letter"],"abyss":["宝箱","Chest"],"north":["足迹","Trail"]}
	h.sheet(28,row+12,664,98,26,6,c.card)
	var icon: String = {"arcana":"scroll-text","abyss":"gem","north":"footprints"}[c.id]
	h.picture("icons/check.svg" if done else "insignia/"+icon+".svg",59,row+43,35,35).modulate = c.key
	caption(L.t("每日挑战")+"  ·  "+str(symbols[c.id][int(L.english)]),98,row+14,271,91,25,c.ink)
	var daily = h.flat("",34,row+14,335,91,h.hub.open_daily)
	daily.accessibility_name = L.t("每日挑战")
	caption(h.hub.goal(today.left(7)),379,row+18,260,82,21,c.key)
	h.flat("",379,row+16,303,88,h.hub.open_daily).accessibility_name = L.t("挑战日历")
	caption("›",639,row+16,42,84,34,c.key)
	var tabs := row+133
	for i in 6:
		var active: bool = model.n==4+i
		var x := 34+i*110
		var dy := int(18*cos(i*PI*0.4)) if north else i*6 if sea else 0
		var top := tabs+dy
		var style: Color = c.key if active else c.card
		if arc:
			h.sheet(x+1,top+6,99,90,10,0,Color("a97559"))
			h.sheet(x+2,top+1,98,90,9,0,Color("fff0ad"))
		elif north: h.sheet(x+45,top+75,9,19,2,0,Color("8d6b3d"))
		elif not sea: h.sheet(x,top,99,86,11,0,c.pop if active else c.edge)
		var b := level_button(i,x+3,top+3,93,80,h.LEVELS[i+1],25)
		paint(b,c.onkey if active else c.ink,style,40 if sea else 10 if not north else 18,c.pop if active and not sea else c.edge)
		if not active and h.saved_for(i+4): h.sheet(x+44,top+66,11,9,4,0,c.pop)
	var base := tabs+135
	var depth := height-base-44
	var side := mini(322,depth-52)
	var right := sea or north
	var bx := 672-side if right else 49
	var tx := 36 if right else 96+side
	var width := 586-side
	var backing: Color = c.card if not arc else Color("49335b")
	h.sheet(bx-11,base+depth/2-side/2-11,side+22,side+22,17,12,backing)
	preview(bx,base+depth/2-side/2,side)
	var text_y := base+depth/2-167
	caption(grade+"   "+grid,tx,text_y,width,68,34,c.ink)
	caption(timer if timer else h.hub.next_reward(),tx,text_y+66,width,59,21,c.key)
	shuffle(tx+11,text_y+137,width-22,c.ink,c.peer)
	start_button(tx,text_y+236,width,98,c.key,c.onkey,20 if arc else 42,31)
