extends RefCounted
## A waterfront, a rail of hanging level tags and a playable handscroll.
const L = preload("res://locale.gd")
const South = preload("res://themes/jiangnan.gd")
const Boat = preload("res://themes/river_scene.gd")
const Friend = preload("res://themes/river_friend.gd")
const Seal = preload("res://progression/jiangnan_seal.gd")
const JADE := Color("125e54")
const RICE := Color("fff3d0")
const GOLD := Color("c59958")
const RED := Color("bd3e2c")
var v
var h
var c: Dictionary

func _init(home) -> void:
	v = home
	h = v.h
	c = v.c

func build() -> void:
	var state := South.gallery(h) if h.page=="peek" else South.context(h,v.wallpaper if h.page=="hub" else "")
	if h.page=="home" and not h.preview:
		var clock := Timer.new()
		clock.set_meta("controller",self)
		h.panel.add_child(clock)
		clock.timeout.connect(refresh_scenery.bind(state,clock))
		clock.start(30.0)
	# Share the painting's native 16:10 plane with the boat and touch map.
	var top := 119+int(v.extra*0.18)
	# The sky above the title reaches beyond the safe header.
	h.backdrop.home_scene("",top,c.bg)
	h.backdrop.artwork = load(state.texture)
	var depth := 450
	var bottom := top+depth
	var rail := bottom+102+int(v.extra*0.16)
	var scroll := rail+159+int(v.extra*0.18)
	var end: int = v.height-34-int(v.extra*0.12)
	var drawing := Frame.new()
	drawing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drawing.size = Vector2(720,v.height)
	drawing.c = c
	drawing.rail = rail
	drawing.scroll = scroll
	drawing.end = end
	drawing.active = v.model.n-4
	h.panel.add_child(drawing)
	scenery(state,top,depth)
	journal(bottom,rail)
	for i in 6:
		var x := 42+i*108
		var active: bool = i==drawing.active
		var text: Color = RICE if active else c.ink
		var y := rail+11
		var b = v.level_button(i,x-4,y,104,116,"",25)
		b.accessibility_name = L.t(h.LEVELS[i+1])
		var name := L.t(h.LEVELS[i+1])
		v.caption(name,x-2,y+18,100,48,24 if L.english else 29,text)
		v.caption("%d × %d" % [i+4,i+4],x,y+63,96,36,22,Color(text,0.88))
		if not active and h.saved_for(i+4): h.sheet(x+43,y+100,10,10,5,0,c.pop)
	handscroll(scroll,end)

func refresh_scenery(state: Dictionary,clock: Timer) -> void:
	if h.page!="home" or clock.get_parent()!=h.panel: return
	var current := South.context(h)
	if current.texture!=state.texture or current.festival!=state.festival or h.today()!=v.today:
		h.landing("",v.id)

func painting(state: Dictionary,top: int,depth: int,margin:=0) -> void:
	var amount: float = h.data.effects_strength if v.moving else 0.0
	var art := TextureRect.new()
	art.texture = load(state.texture)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.position = Vector2(margin,top)
	art.size = Vector2(720-2*margin,depth)
	art.clip_contents = true
	art.set_meta("river_art",state.scene)
	h.panel.add_child(art)
	var boat := Boat.new(state,amount)
	var friend := Friend.new(state.scene,state.hour,state.festival,state.night,amount,margin==0)
	for item in [boat,friend]:
		item.size = art.size
		art.add_child(item)
	if margin>0: return
	var water = h.flat("",margin,top,720-2*margin,depth,func(): pass)
	water.accessibility_name = L.say("轻触水面，小龟会游过来","Tap the river to call the turtle") if amount else state.title
	water.gui_input.connect(friend.touch)

func scenery(state: Dictionary,top: int,depth: int) -> void:
	painting(state,top,depth)
	var shade := GradientTexture2D.new()
	shade.gradient = Gradient.new()
	shade.gradient.colors = PackedColorArray([c.bg,Color(c.bg,0.73),Color(c.bg,0)])
	shade.gradient.offsets = PackedFloat32Array([0,0.48 if v.equipped else 0.29,1])
	shade.fill_to = Vector2.DOWN
	var veil := TextureRect.new()
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.texture = shade
	veil.position = Vector2(0,top)
	veil.size = Vector2(720,114 if v.equipped else 87)
	h.panel.add_child(veil)
	if v.equipped:
		if L.english: v.brand(52,top-7,265,false,c.ink)
		else:
			h.picture("art/journeys/calligraphy.webp",35,top-7,258,69).modulate = c.ink
			h.sheet(299,top-2,32,57,5,0,RED)
			for i in 2: v.caption("江南"[i],299,top+i*26,32,27,22,RICE)
	elif L.english:
		v.brand(228,top-24,264,false,c.ink)
	else:
		h.picture("art/journeys/calligraphy.webp",185,top-28,290,77).modulate = c.ink
		h.sheet(485,top-16,33,61,5,0,RED)
		for i in 2: v.caption("江南"[i],485,top-14+i*27,33,28,23,RICE)
	var y := top+depth-66
	var w := 340 if L.english else 262
	h.sheet(33,y,w,49,6,0,Color("0d3034",0.81))
	h.sheet(45,y+13,4,23,1,0,GOLD)
	var browse = h.flat(state.title+L.say("  ·  赏景 ›","   ·   View ›"),40,y-10,w-8,69,h.river_album.bind(state.scene if state.scene<=12 else 2,state.night),"",24)
	browse.set_meta("season_album",true)
	v.paint(browse,RICE)
	h.sheet(0,top+depth-4,720,4,0,0,GOLD)

# A temporary print viewer. Opening a month never grants or pins a backdrop.
func album(month: int,night: bool) -> void:
	h.hub.page(L.say("江南十二景","A year in Jiangnan"),h.landing.bind("",v.id))
	var state := South.sample(month,night)
	var more := int(v.extra*0.2)
	var top := 211+more/2
	v.caption(state.title,52,top-96,347,84,35,c.ink,HORIZONTAL_ALIGNMENT_LEFT)
	for i in 2:
		var tab = h.flat([L.say("日景","Day"),L.say("夜景","Night")][i],420+113*i,top-89,108,72,h.river_album.bind(month,i==1),"",26)
		v.paint(tab,c.onkey if i==int(night) else c.ink,c.key if i==int(night) else c.peer,16)
	var depth := 390
	h.sheet(44,top-4,632,depth+8,4,0,GOLD)
	painting(state,top,depth,48)
	var period := preload("res://themes/viewer.gd").edition(h,month)
	var view = h.flat("",48,top,624,depth,h.view_scene.bind(period,h.river_album.bind(month,night),true,night))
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
		var b = h.flat("",x,row,194,spacing-11,h.river_album.bind(a,night))
		b.set_meta("view_month",a)
		b.accessibility_name = South.month_title(a)
		v.paint(b,c.ink,c.key if selected else c.peer,8,GOLD if selected else c.edge)
		var tile := TextureRect.new()
		tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tile.texture = South.thumbnail(a,night)
		tile.size = Vector2(180,spacing-64)
		tile.position = Vector2(x+7,row+7)
		h.panel.add_child(tile)
		v.caption(South.month_title(a),x+5,row+spacing-56,184,41,20 if L.english else 23,c.onkey if selected else c.ink)
	var got: bool = h.growth.p.calendar_awards.has(period)
	var text := L.say("设为首页背景","Set as home scene") if got else L.say("%d 月全勤解锁此背景  ›","Unlock with a full month · %02d  ›") % month
	var action: Callable = h.hub.wallpaper.bind(period) if got else h.hub.preview_backdrop.bind(period,h.river_album.bind(month,night))
	var backdrops = h.flat(text,44,v.height-119,632,86,action,"",25)
	v.paint(backdrops,c.key)

func journal(top: int,rail: int) -> void:
	var middle := (top+rail)/2
	var day := int(v.today.right(2))
	Seal.place(h.panel,Seal.DAY,0 if v.done else day,43,middle-33,66)
	v.caption(L.say("江南游记","Daily journey"),127,middle-43,225,48,30,c.ink,HORIZONTAL_ALIGNMENT_LEFT)
	v.caption(L.say("今日已盖印","Today sealed") if v.done else L.t("每日挑战"),128,middle+3,225,39,22,c.key,HORIZONTAL_ALIGNMENT_LEFT)
	v.caption(h.hub.goal(v.today.left(7)),312,middle-21,315,42,22,c.key,HORIZONTAL_ALIGNMENT_RIGHT)
	v.caption("›",627,middle-40,60,80,40,c.key)
	var b = h.flat("",27,top+5,666,rail-top-10,h.hub.open_daily)
	b.accessibility_name = L.t("每日挑战")

func handscroll(top: int,end: int) -> void:
	var center := (top+end)/2
	var side := mini(316,end-top-68)
	var x := 213-side/2
	var y := center-side/2
	h.sheet(x-6,y-6,side+12,side+12,5,5,c.edge)
	v.preview(x,y,side)
	var left := 387
	var width := 261
	var dy := mini(141,(end-top)/2-67)
	var up := center-dy-41
	if v.equipped:
		up -= 32 if v.timer else 8
	else:
		var xp = h.flat("Lv.%d   ·   %d EXP" % [h.growth.level,h.growth.p.xp],left,up-4,width,66,h.hub.levels,"",23)
		v.paint(xp,c.key)
	v.caption(v.grade+"   "+v.grid,left,up+59,width,59,34,c.ink)
	if v.timer: v.caption(v.timer,left,up+113,width,36,23,c.key)
	# Use the preview frame's lower edge for both Start and Continue.
	var button_top := y+side+6-95
	v.shuffle(left,button_top-92,width,c.ink)
	var start = v.start_button(left,button_top,width,95,JADE,RICE,12,32)
	start.accessibility_name = start.text
	var outline := Frame.new()
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outline.size = start.size
	start.add_child(outline)

class Frame:
	extends Control
	var c: Dictionary
	var rail: int
	var scroll: int
	var end: int
	var active: int

	func polygon(box: Rect2,cut: int,fill: Color,edge: Color,w: float) -> void:
		var pts := PackedVector2Array()
		for i in 4:
			var x := box.end.x if i in [1,2] else box.position.x
			var y := box.end.y if i>1 else box.position.y
			var a := Vector2(x+(-cut if i in [1,2] else cut),y)
			var b := Vector2(x,y+(-cut if i>1 else cut))
			pts.append(a if i%2 else b)
			pts.append(b if i%2 else a)
		if fill.a: draw_colored_polygon(pts,fill)
		pts.append(pts[0])
		draw_polyline(pts,edge,w,true)

	func _draw() -> void:
		if not c:
			polygon(Rect2(7,7,size.x-14,size.y-19),10,Color.TRANSPARENT,Color("f3cc85"),1.7)
			for x in [20,size.x-20]:
				for y in [19,size.y-24]:
					var side := 1 if x==20 else -1
					var down := 1 if y==19 else -1
					draw_circle(Vector2(x,y),2.5,GOLD)
					draw_set_transform(Vector2(x,y),0,Vector2(side,down))
					draw_polyline([Vector2(0,9),Vector2(0,5),Vector2(6,5),Vector2(6,0),Vector2(14,0)],GOLD,1.5,true)
					draw_set_transform(Vector2.ZERO)
			return
		var sand := Color("e7c38c") if c.night else Color("b48a54")
		var silk := Color("153335") if c.night else Color("efe4cc")
		draw_rect(Rect2(0,rail,720,size.y-rail),silk)
		# Faint overlapping ranges on silk, behind the paper only.
		for i in 4:
			var pts := PackedVector2Array([Vector2(0,size.y)])
			for x in range(0,721,4):
				pts.append(Vector2(x,rail+91+i*50+33*sin(x*0.017+i*1.6)+5*cos(i+x*0.051)))
			pts.append(Vector2(720,size.y))
			draw_colored_polygon(pts,Color(c.key,0.055))
		draw_line(Vector2(29,rail),Vector2(691,rail),sand,2)
		for i in 6:
			var x := 42+i*108
			var selected := i==active
			var panel := Rect2(x+2,rail+14,92,112)
			var thread := RED if selected else sand
			var edge := GOLD if selected else Color(sand,0.73)
			if selected:
				panel.size.y += 5
				draw_line(Vector2(x+48,rail+126),Vector2(x+48,rail+147),thread,3)
				draw_circle(Vector2(x+48,rail+139),6,thread)
				for dx in range(-5,6,2):
					draw_line(Vector2(x+48,rail+144),Vector2(x+48+dx,rail+155),thread,1.6)
			polygon(panel,12,JADE if selected else c.card,edge,2)
			polygon(panel.grow(-5),9,Color.TRANSPARENT,edge,1)
			draw_line(Vector2(x+48,rail-1),Vector2(x+48,rail+17),thread,3)
			draw_circle(Vector2(x+48,rail+21),5,GOLD)
			draw_circle(Vector2(x+48,rail+21),2.7,thread)
		draw_rect(Rect2(30,scroll+8,660,end-scroll),Color("252515",0.14))
		draw_rect(Rect2(32,scroll,656,end-scroll),c.card)
		# Negative space around the board is painted in progressively diluted ink.
		for i in 3:
			var peaks := PackedVector2Array([Vector2(38,end-8)])
			for x in range(38,683,4):
				var mist := 0.45+0.55*absf(x-360)/322.0
				var rise := 26+i*13+11*sin(x*0.029+i*1.4)+5*cos(x*0.083)+1.5*cos(x*0.6)
				peaks.append(Vector2(x,end-8-mist*rise))
			peaks.append(Vector2(682,end-8))
			draw_colored_polygon(peaks,Color(c.key,0.054))
		for j in range(9):
			var x := 173+j*43
			var y := scroll+21+sin(j*0.58)*5
			draw_line(Vector2(x-19,y),Vector2(x+12,y),Color(sand,0.34),1.5)
		for y in [scroll,end]:
			for j in [0,7]:
				var yy: int = y+j if y==scroll else y-j
				draw_line(Vector2(36,yy),Vector2(684,yy),sand,2 if j==0 else 1)
		for x in [29,691]:
			for y in [scroll-20,end-8]:
				draw_rect(Rect2(x-9,y,18,30),Color("472c1d"))
				draw_rect(Rect2(x-4,y,5,30),Color("906344"))
				for dy in [3,22]: draw_rect(Rect2(x-10,y+dy,20,4),sand)
			for i in 30:
				var t := (sin(i*0.139)+1)*0.5
				draw_rect(Rect2(x-15+i,scroll-5,1,end-scroll+10),Color("6e411f").lerp(Color("f0ca88"),t))
			for y in [scroll,scroll+8,end-8,end]:
				draw_line(Vector2(x-15,y),Vector2(x+15,y),Color("705032"),3)
