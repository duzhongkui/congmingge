extends Control

const L = preload("res://locale.gd")
const Art = preload("res://progression/month_art.gd")
const South = preload("res://themes/jiangnan.gd")
const Boat = preload("res://themes/river_scene.gd")
const Friend = preload("res://themes/river_friend.gd")
const VERSES := [
	"瓦上新雪轻，梅影落无声。","一桥灯照水，万点碎成春。",
	"岸柳垂新绿，春潮叩小门。","花瓣随波去，长堤又一弯。",
	"紫藤攀白墙，桨声过短巷。","檐雨三两滴，满河都是圆。",
	"风来荷叶侧，小鱼借把伞。","落霞铺半幅，归棹写余行。",
	"月从桥下过，船向月中游。","山红倒映处，秋水也生枫。",
	"银杏铺金路，风翻一页秋。","炉边茶正暖，雪落一窗静。",
	"一卷收四季，水色伴晨昏。"]
const TRANSLATIONS := [
	"Snow on the tiles, a plum shadow in the hush.","One bridge of lanterns, a river of sparks.",
	"The spring tide knocks at a little gate.","Petals follow the bend in the causeway.",
	"Wisteria climbs, an oar slips past.","Three drops from the eaves, circles everywhere.",
	"A little fish borrows a lotus parasol.","A returning oar writes across the sunset.",
	"The moon slips under the bridge, a boat sails into it.","Red hills grow again beneath the water.",
	"The wind turns a golden page.","Tea by the hearth, snow at the window.",
	"Four seasons gathered on one scroll."]

var h
var period := ""
var night := false
var album := false
var back: Callable
var art: Control
var friend: Control
var chrome: Control
var verse: Label
var rotated := false
var zoom := 1.0
var offset := Vector2.ZERO
var start := Vector2.ZERO
var anchor := Vector2.ZERO
var fingers := {}
var pinch := false
var previous_span := 0.0
var previous_center := Vector2.ZERO
var pressed := false
var hud := true
var wash: Texture2D
var last_tap := -1000
var last_pos := Vector2.ZERO
var safe: Rect2

static func edition(host,month: int) -> String:
	var suffix := "-%02d" % month
	var id: String = host.today().left(4)+suffix
	if host.growth.p.calendar_awards.has(id): return id
	var owned := ""
	for key in host.growth.p.calendar_awards:
		if key.ends_with(suffix) and key>owned: owned = key
	return owned if owned else id

func setup(host,id: String,ret: Callable,river_album: bool,dark: bool) -> void:
	h = host
	album = river_album
	period = id
	night = dark
	back = ret
	name = "ScenicViewer"
	top_level = true
	mouse_filter = MOUSE_FILTER_STOP
	h.hub_back = close
	h.resized.connect(layout)
	layout()
	load_scene()

func close() -> void:
	if album and h.colors.id=="north": h.prairie_album(int(period.right(2)),night)
	elif album: h.river_album(int(period.right(2)),night)
	else: back.call()

func layout() -> void:
	if not is_inside_tree(): return
	var dims: Vector2 = h.size
	var bounds: Rect2 = h.safe_rect
	var factor := maxf(0.01,minf(dims.x,dims.y)/720)
	scale = Vector2.ONE*factor
	rotation = PI/2 if rotated else 0.0
	position = Vector2(dims.x,0) if rotated else Vector2.ZERO
	size = (Vector2(dims.y,dims.x) if rotated else dims)/factor
	if rotated:
		bounds = Rect2(Vector2(bounds.position.y,dims.x-bounds.end.x),Vector2(bounds.size.y,bounds.size.x))
	safe = Rect2(bounds.position/factor,bounds.size/factor)
	if art:
		apply_zoom()
		toolbar()
	queue_redraw()

func rotate_view() -> void:
	rotated = not rotated
	zoom = 1
	offset = Vector2.ZERO
	layout()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("081b22" if not night else "070e1b"))
	if wash:
		draw_texture_rect(wash,Rect2(Vector2.ZERO,size),false,Color(1,1,1,0.37))

func load_scene() -> void:
	if art: art.free()
	var style: String = h.colors.id
	var south := style=="south"
	var number := 13 if period.length()==4 else int(period.right(2))
	if style=="north": h.music.prairie_ambience(number)
	var scene := South.sample(number,night) if south else {}
	var unlocked: bool = h.growth.p.calendar_awards.has(period)
	var progress: int = h.growth.full_months(period.left(4)) if period.length()==4 else h.growth.p.months.get(period,0)
	# River motion belongs to the scenery. Ownership only gates equipping the wallpaper.
	var amount: float = h.data.effects_strength if h.growth.p.effects else 0.0
	var image := Art.new(period,style,progress,unlocked,night,amount,scene)
	# Extend the picture's palette into the margins without stretching the scene.
	if DisplayServer.get_name()!="headless":
		var pixels := image.art.get_image()
		if pixels and (not pixels.is_compressed() or pixels.decompress()==OK):
			pixels.resize(8,6,Image.INTERPOLATE_TRILINEAR)
			wash = ImageTexture.create_from_image(pixels)
	image.backdrop = true
	image.size = image.art.get_size()
	if style=="north":
		image.river_album = album
		image.size = Vector2(720,450)
		friend = preload("res://themes/prairie_scene.gd").new({"scene":number,"night":night},amount)
		friend.size = image.size
		friend.in_viewer = true
		image.add_child(friend)
	if south:
		image.river_album = album
		image.size = Boat.CANVAS
		friend = Friend.new(number,scene.hour,scene.festival,night,amount)
		for layer in [Boat.new(scene,amount),friend]:
			layer.size = image.size
			image.add_child(layer)
	art = image
	add_child(art)
	zoom = 1
	offset = Vector2.ZERO
	apply_zoom()
	toolbar()
	queue_redraw()

func toolbar() -> void:
	if chrome:
		remove_child(chrome)
		chrome.queue_free()
	chrome = Control.new()
	chrome.mouse_filter = MOUSE_FILTER_IGNORE
	chrome.visible = hud
	add_child(chrome)
	var x := int(safe.position.x+20)
	var y := int(safe.position.y+16)
	var right := int(safe.end.x-20)
	var foot := int(safe.end.y-96)
	var south: bool = h.colors.id=="south"
	var number := 13 if period.length()==4 else int(period.right(2))
	button(L.t("返回"),x,y,108,close)
	button(L.say("竖屏","Portrait") if size.x>size.y else L.say("横屏","Landscape"),right-145,y,145,rotate_view)
	if south or h.colors.id=="north": button(L.say("日景","Day") if night else L.say("夜景","Night"),right-271,y,118,toggle_light)
	var caption := Art.title(period,h.colors.id)
	var line: String = (TRANSLATIONS if L.english else VERSES)[number-1] if south else L.say("滑动切换风景  ·  双指缩放","Swipe to browse  ·  Pinch to zoom")
	if h.colors.id=="north": line = L.say("轻触近景唤马  ·  连点三次唤马群","Tap the foreground for the pony, three times for the herd")
	var text_y := maxi(y+105,int((size.y-450)*0.25)) if size.x<size.y else y+2
	var left := x if size.x<size.y else x+124
	var w := right-left if size.x<size.y else right-left-290
	var heading = label(caption,left,text_y,w,49,33)
	verse = label(line,left,text_y+50,w,62,23)
	if h.growth.p.effects and h.data.effects_strength>0:
		var tween := chrome.create_tween()
		tween.tween_interval(3.2)
		tween.tween_property(verse,"modulate:a",0.0,.65)
		tween.parallel().tween_property(heading,"modulate:a",0.0,.65)
	var got: bool = h.growth.p.calendar_awards.has(period)
	var summary: String = h.hub.journal.backdrop_progress(period)
	var action := L.say("前往每日挑战","Challenge")
	if got: action = L.say("设为首页背景","Set as home")
	if period>h.today().left(7) and not got: action = L.say("查看日历","Calendar")
	var mid := int(safe.get_center().x)
	label(summary,mid-336,foot-74,672,67,23)
	button("‹",mid-294,foot,96,step.bind(-1),39)
	button(action,mid-185,foot,370,apply_or_play)
	button("›",mid+198,foot,96,step.bind(1),39)
	if size.x<size.y:
		label(L.say("滑动切换  ·  双指缩放  ·  双击复原","Swipe  ·  Pinch to zoom  ·  Double-tap to reset"),mid-330,foot-144,660,54,21)
		var tip := L.say("点画面隐藏工具栏","Tap the picture to hide controls")
		label(tip,mid-330,foot-186,660,42,20)

func label(text_: String,x: int,y: int,w: int,ht: int,fs: int) -> Label:
	var l = h.label(text_,y,ht,fs,x,w)
	l.reparent(chrome,false)
	l.add_theme_color_override("font_color",Color.WHITE)
	l.add_theme_color_override("font_outline_color",Color("071424b5"))
	l.add_theme_constant_override("outline_size",6)
	return l

func button(text_: String,x: int,y: int,w: int,cb: Callable,fs:=24) -> void:
	var b = h.btn(text_,x,y,w,cb,72,false,fs)
	b.reparent(chrome,false)
	b.add_theme_stylebox_override("normal",h.Kit.box(Color("091728cf"),32,Color("ffffff50"),1))
	b.add_theme_color_override("font_color",Color.WHITE)

func apply_or_play() -> void:
	if h.growth.p.calendar_awards.has(period): h.hub.wallpaper(period)
	else: h.hub.journal.go_to_reward(period)

func toggle_light() -> void:
	night = not night
	load_scene()

func step(dir: int) -> void:
	var current := 13 if period.length()==4 else int(period.right(2))
	var next := wrapi(current+dir,1,13 if album else 14)
	period = edition(h,next) if album else period.left(4)+("-%02d" % next if next<13 else "")
	load_scene()

func apply_zoom() -> void:
	var factor := minf(size.x/art.size.x,size.y/art.size.y)*zoom
	art.scale = Vector2.ONE*factor
	var limits := ((art.size*factor-size)/2).max(Vector2.ZERO)
	offset = offset.clamp(-limits,limits)
	art.position = (size-art.size*factor)/2+offset

func magnify(at: Vector2,factor: float,pan:=Vector2.ZERO) -> void:
	var old := zoom
	zoom = clampf(zoom*factor,1,5)
	offset += pan+(at-size/2-offset)*(1-zoom/old)
	apply_zoom()

func begin(at: Vector2) -> void:
	start = at
	anchor = offset
	pressed = true

func drag(at: Vector2) -> void:
	if not pressed or zoom<=1: return
	offset = anchor+at-start
	apply_zoom()

func end(at: Vector2) -> void:
	if not pressed: return
	pressed = false
	var delta := at-start
	if zoom<=1 and absf(delta.x)>68 and absf(delta.x)>absf(delta.y)*1.25:
		step(-1 if delta.x>0 else 1)
		return
	if delta.length()>16: return
	var now := Time.get_ticks_msec()
	if h.colors.id=="north" and friend:
		# A second tap can be both a zoom reset and part of the herd gesture.
		var tap := InputEventMouseButton.new()
		tap.pressed = true
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.position = (at-art.position)/art.scale
		if Rect2(Vector2.ZERO,art.size).has_point(tap.position): friend.touch(tap)
	if now-last_tap<310 and at.distance_to(last_pos)<50:
		zoom = 1
		offset = Vector2.ZERO
		apply_zoom()
		hud = not hud
		last_tap = -1000
	else:
		last_tap = now
		last_pos = at
		hud = not hud
		if friend and h.colors.id!="north":
			var event := InputEventMouseButton.new()
			event.pressed = true
			event.button_index = MOUSE_BUTTON_LEFT
			event.position = (at-art.position)/art.scale
			if Rect2(Vector2.ZERO,art.size).has_point(event.position): friend.touch(event)
	chrome.visible = hud

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			fingers[event.index] = event.position
			if fingers.size()==1: begin(event.position)
			elif fingers.size()==2:
				pressed = false
				pinch = true
				var pts := fingers.values()
				previous_span = pts[0].distance_to(pts[1])
				previous_center = (pts[0]+pts[1])/2
		else:
			fingers.erase(event.index)
			if not pinch and not event.canceled: end(event.position)
			if fingers.is_empty():
				pinch = false
				pressed = false
	elif event is InputEventScreenDrag:
		if not fingers.has(event.index): return
		fingers[event.index] = event.position
		if fingers.size()==2:
			var pts := fingers.values()
			var span: float = pts[0].distance_to(pts[1])
			var center: Vector2 = (pts[0]+pts[1])/2
			magnify(previous_center,span/maxf(1,previous_span),center-previous_center)
			previous_span = span
			previous_center = center
		else: drag(event.position)
	elif event.device!=InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseMotion: drag(event.position)
		elif event is InputEventMouseButton:
			if event.button_index==MOUSE_BUTTON_LEFT:
				if event.pressed: begin(event.position)
				else: end(event.position)
			elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				magnify(event.position,1.25 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 0.8)
