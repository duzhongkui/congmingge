extends RefCounted

const L = preload("res://locale.gd")
const North = preload("res://themes/prairie.gd")
const Pasture = preload("res://themes/prairie_scene.gd")
const BLUE := Color("174c68")
const BRASS := Color("d4a660")
const IVORY := Color("fff4d4")
var v
var h
var c: Dictionary

func _init(home) -> void:
	v = home
	h = v.h
	c = v.c

func build() -> void:
	var state := North.gallery(h) if h.page=="peek" else North.context(h,v.wallpaper if h.page=="hub" else "")
	var top := 121+int(v.extra*.15)
	var foot := top+450
	var rail := foot+104+int(v.extra*.14)
	var deck := rail+170+int(v.extra*.17)
	var bottom: int = v.height-30-int(v.extra*.12)
	h.backdrop.home_scene("",top,c.bg)
	var painting := TextureRect.new()
	painting.texture = load(state.texture)
	painting.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	painting.position.y = top
	painting.size = Vector2(720,450)
	painting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painting.clip_contents = true
	painting.set_meta("prairie_art",state.scene)
	h.panel.add_child(painting)
	var pony := Pasture.new(state,h.data.effects_strength if v.moving else 0.0)
	pony.size = painting.size
	painting.add_child(pony)
	var hit = h.flat("",0,top,720,450,func(): pass)
	hit.accessibility_name = L.say("点草地唤马，连点三次唤马群","Tap the ground to call the pony, three times for the herd")
	hit.gui_input.connect(pony.touch)
	var banner := GradientTexture2D.new()
	banner.gradient = Gradient.new()
	banner.gradient.colors = PackedColorArray([c.bg,Color(c.bg,.85),Color(c.bg,0)])
	banner.gradient.offsets = PackedFloat32Array([0,.35,1])
	banner.fill_to = Vector2.DOWN
	var wash := TextureRect.new()
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wash.texture = banner
	wash.position.y = top
	wash.size = Vector2(720,114 if v.equipped else 92)
	h.panel.add_child(wash)
	var x := 33 if v.equipped else 190
	var y := top-16
	if L.english: v.brand(46 if v.equipped else 215,y,283,false,c.ink)
	else:
		h.picture("art/journeys/calligraphy.webp",x,y-4,282,75).modulate = c.ink
		h.sheet(x+290,y+2,39,64,10,0,BLUE)
		for i in 2: v.caption("塞北"[i],x+290,y+4+i*28,39,28,23,IVORY)
	var width := 323 if L.english else 259
	var scenic_action: Callable = h.prairie_album.bind(state.scene,state.night)
	if state.scene==13: scenic_action = h.view_scene.bind(v.wallpaper,h.landing.bind("",v.id),false,state.night)
	var browse = h.flat(state.title+L.say("  ·  赏景  ›","  ·  View  ›"),30,foot-75,width,55,scenic_action,"",23)
	v.paint(browse,IVORY,Color("102f46e0"),13,BRASS)
	browse.set_meta("season_album",true)
	h.sheet(0,foot-3,720,4,0,0,BRASS)
	var mid := (foot+rail)/2
	var stamp := Trail.new()
	stamp.position = Vector2(42,mid-34)
	stamp.size = Vector2(68,68)
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.panel.add_child(stamp)
	v.caption(L.say("塞北行记","Prairie trail"),128,mid-42,232,46,30,c.ink,HORIZONTAL_ALIGNMENT_LEFT)
	v.caption(L.say("今日已完成","Done today") if v.done else L.t("每日挑战"),129,mid+3,232,38,22,c.key,HORIZONTAL_ALIGNMENT_LEFT)
	v.caption(h.hub.goal(v.today.left(7)),318,mid-30,315,60,22,c.key,HORIZONTAL_ALIGNMENT_RIGHT)
	v.caption("›",636,mid-39,50,78,38,c.key)
	h.flat("",28,foot,664,rail-foot,h.hub.open_daily).accessibility_name = L.t("每日挑战")
	var frame := Frame.new()
	frame.position.y = rail
	frame.size = Vector2(720,v.height-rail)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.deck = deck-rail
	frame.end = bottom-rail
	frame.active = v.model.n-4
	frame.dark = c.night
	h.panel.add_child(frame)
	for i in 6:
		var left := 39+109*i
		var active: bool = frame.active==i
		var color := IVORY if active else Color("4f3026")
		v.level_button(i,left,rail+12,97,122,"",24)
		var text := L.t(h.LEVELS[i+1])
		v.caption(text,left,rail+36,97,42,23 if L.english else 28,color)
		v.caption("%d × %d" % [i+4,i+4],left,rail+75,97,37,21,color)
		if not active and h.saved_for(i+4): h.sheet(left+43,rail+113,11,11,6,0,Color("b94225"))
	var center := (deck+bottom)/2
	var side := mini(318,bottom-deck-74)
	var board_y := center-side/2
	var board_x := 216-side/2
	h.sheet(board_x-6,board_y-6,side+12,side+12,5,7,Color("b08452"))
	v.preview(board_x,board_y,side)
	var tx := 389
	var tw := 262
	var start := board_y+side-84
	if not v.equipped:
		var xp = h.flat("Lv.%d   ·   %d EXP" % [h.growth.level,h.growth.p.xp],tx,board_y-12,tw,55,h.hub.levels,"",22)
		v.paint(xp,c.key)
	v.caption(v.grade+"   "+v.grid,tx,board_y+(10 if v.equipped else 43),tw,58,33,c.ink)
	if v.timer: v.caption(v.timer,tx,board_y+94,tw,35,22,c.key)
	v.shuffle(tx,start-78,tw,c.ink)
	var go = v.start_button(tx,start,tw,91,BLUE,IVORY,18,31)
	go.accessibility_name = go.text
	var edge := Panel.new()
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.position = Vector2(7,7)
	edge.size = Vector2(tw-14,72)
	edge.add_theme_stylebox_override("panel",h.Kit.box(Color.TRANSPARENT,11,BRASS,2))
	go.add_child(edge)
	if h.page=="home" and not h.preview:
		var timer := Timer.new()
		timer.set_meta("controller",self)
		h.panel.add_child(timer)
		timer.timeout.connect(refresh.bind(timer,state.texture))
		timer.start(30)

func refresh(timer: Timer,texture: String) -> void:
	if h.page=="home" and timer.get_parent()==h.panel and (North.context(h).texture!=texture or h.today()!=v.today):
		h.landing("",v.id)

class Trail:
	extends Control
	var item := 1
	var earned := true

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO,0,size/68)
		draw_circle(Vector2(34,34),33,BLUE if earned else Color("777775"))
		draw_circle(Vector2(34,34),29,BRASS,false,2,true)
		var ink := IVORY if earned else Color("cfc9c3")
		match item:
			1:
				draw_arc(Vector2(34,35),16,2.48,6.94,36,ink,8,true)
				for i in 7: draw_circle(Vector2(34,35)+Vector2.from_angle(2.6+i*.7)*16,1.6,BLUE)
			2:
				draw_texture_rect(preload("res://themes/insignia/feather.svg"),Rect2(14,14,40,40),false,ink)
			3:
				draw_polyline([Vector2(16,25),Vector2(24,32),Vector2(45,32),Vector2(51,21)],ink,7,true)
				draw_polyline([Vector2(23,32),Vector2(27,46),Vector2(41,46),Vector2(45,32)],ink,4,true)
			4:
				draw_polyline([Vector2(14,46),Vector2(15,30),Vector2(34,19),Vector2(53,30),Vector2(54,46),Vector2(14,46)],ink,3,true)
				draw_line(Vector2(15,31),Vector2(53,31),ink,3,true)
				draw_rect(Rect2(29,36,10,10),ink)

class Frame:
	extends Control
	var active: int
	var deck: int
	var end: int
	var dark: bool

	func _draw() -> void:
		var leather := Color("834529")
		var seam := Color("f0c786")
		draw_rect(Rect2(Vector2.ZERO,size),Color("142e40" if dark else "e4d4b3"))
		for i in 3:
			var points := PackedVector2Array()
			for j in 73:
				points.append(Vector2(j*10,126+16*i+13*sin(j*.17+i)+6*sin(j*.41)))
			points.append_array([Vector2(720,deck+45),Vector2(0,deck+45)])
			draw_colored_polygon(points,Color("687055",.12))
		for i in 2:
			draw_line(Vector2(0,3+i*5),Vector2(720,3+i*5),leather if i==1 else BRASS,5)
		for i in 6:
			var x := 87+i*109
			var on := i==active
			var shape := PackedVector2Array([Vector2(x-46,30),Vector2(x-34,18),Vector2(x+34,18),Vector2(x+46,30),Vector2(x+46,115),Vector2(x+35,128),Vector2(x-35,128),Vector2(x-46,115),Vector2(x-46,30)])
			draw_colored_polygon(shape,BLUE if on else Color("fff0d1"))
			draw_polyline(shape,BRASS if on else Color("a57243"),3,true)
			for a in shape.size()-1:
				draw_dashed_line(shape[a].lerp(Vector2(x,74),.09),shape[a+1].lerp(Vector2(x,74),.09),BRASS,1.25,5)
			draw_circle(Vector2(x,29),6,leather)
			draw_line(Vector2(x,3),Vector2(x,30),BRASS,5,true)
			if on:
				draw_line(Vector2(x,128),Vector2(x,136),BRASS,3,true)
				draw_circle(Vector2(x,136),6,Color("ad3927"))
				for j in range(-3,4): draw_line(Vector2(x,139),Vector2(x+j*2,154-abs(j)),Color("b44a2c"),2,true)
		var rect := Rect2(26,deck,668,end-deck)
		draw_style_box(preload("res://themes/collection.gd").box(leather,29,Color("57331e"),3),rect)
		draw_style_box(preload("res://themes/collection.gd").box(Color("1b364c" if dark else "fff7e6"),14,BRASS,3),rect.grow(-17))
		for y in [deck+9,end-9]:
			draw_dashed_line(Vector2(54,y),Vector2(666,y),seam,1.7,7)
		for x in [35,685]:
			draw_dashed_line(Vector2(x,deck+24),Vector2(x,end-24),seam,1.7,7)
			for y in [deck+15,end-15]:
				var spot := Vector2(x+(-6 if x>360 else 6),y)
				draw_circle(spot,7,Color("532d1d"))
				draw_circle(spot,6,BRASS)
				draw_circle(spot-Vector2(1,2),2.5,IVORY)

func album(month: int,night: bool) -> void:
	h.hub.page(L.say("塞北十二景","A year up north"),h.landing.bind("",v.id))
	var state := North.sample(month,night)
	var more := int(v.extra*0.2)
	var top := 211+more/2
	v.caption(state.title,52,top-96,347,84,35,c.ink,HORIZONTAL_ALIGNMENT_LEFT)
	for i in 2:
		var tab = h.flat([L.say("日景","Day"),L.say("夜景","Night")][i],420+113*i,top-89,108,72,h.prairie_album.bind(month,i==1),"",26)
		v.paint(tab,c.onkey if i==int(night) else c.ink,c.key if i==int(night) else c.peer,16)
	var depth := 390
	h.sheet(44,top-4,632,depth+8,4,0,BRASS)
	var art = h.picture(state.texture.trim_prefix("res://themes/"),48,top,624,depth)
	art.clip_contents = true
	var pony := Pasture.new(state,h.data.effects_strength if h.growth.p.effects and not h.preview else 0.0)
	pony.size = Vector2(624,depth)
	art.add_child(pony)
	var period := preload("res://themes/viewer.gd").edition(h,month)
	var view = h.flat("",48,top,624,depth,h.view_scene.bind(period,h.prairie_album.bind(month,night),true,night))
	view.accessibility_name = L.say("全屏赏景","Full screen")
	h.sheet(491,top+16,164,52,26,0,Color("132d31c9"))
	var txt = h.label(L.say("全屏赏景","Full screen"),top+16,52,21,493,160)
	txt.add_theme_color_override("font_color",Color.WHITE)
	var y := top+depth+21
	var spacing: int = (v.height-y-125)/4
	for i in 12:
		var a := i+1
		var x := 52+i%3*208
		var row := y+i/3*spacing
		var selected := month==a
		var b = h.flat("",x,row,194,spacing-11,h.prairie_album.bind(a,night))
		b.set_meta("view_month",a)
		b.accessibility_name = North.title(a)
		v.paint(b,c.ink,c.key if selected else c.peer,8,BRASS if selected else c.edge)
		var tile := TextureRect.new()
		tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tile.texture = North.thumbnail(a,night)
		tile.size = Vector2(180,spacing-64)
		tile.position = Vector2(x+7,row+7)
		h.panel.add_child(tile)
		v.caption(North.title(a),x+5,row+spacing-56,184,41,20 if L.english else 23,c.onkey if selected else c.ink)
	var got: bool = h.growth.p.calendar_awards.has(period)
	var text := L.say("设为首页背景","Set as home scene") if got else L.say("%d 月全勤解锁此背景  ›","Unlock with a full month · %02d  ›") % month
	var action: Callable = h.hub.wallpaper.bind(period) if got else h.hub.preview_backdrop.bind(period,h.prairie_album.bind(month,night))
	var backdrops = h.flat(text,44,v.height-119,632,86,action,"",25)
	v.paint(backdrops,c.key)
