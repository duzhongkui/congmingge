extends Control

const Kit = preload("res://themes/collection.gd")
const Gallery = preload("res://themes/gallery.gd")
const Month = preload("res://progression/month_art.gd")
const L = preload("res://locale.gd")
var h
var button: Button
var target: Vector2
var card: Control
var batch: Array
var latest: String
var style: String
var elapsed := 0.0
var flight := 1.8
var active := false
var annual := false
var accent := Color("ffc555")

static func thumbnail(host,id: String,w: int,height: int) -> Control:
	if id not in Kit.IDS:
		return host.hub.month_art(id,0,0,w,height,"",true)
	var frame := Control.new()
	frame.size = Vector2(w,height)
	frame.clip_contents = true
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.panel.add_child(frame)
	var art := Gallery.Cover.new()
	art.id = id
	art.size = Vector2(316,196)
	art.scale = Vector2.ONE*maxf(w/316.0,height/196.0)
	art.position = (frame.size-art.size*art.scale)*0.5
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(art)
	return frame

func setup(host,b: Button) -> void:
	name = "Arrival"
	set_process(false)
	mouse_filter = MOUSE_FILTER_IGNORE
	h = host
	size = h.panel.size
	button = b
	target = b.position+b.size/2
	b.pivot_offset = b.size/2
	var p: Dictionary = h.growth.p
	var motion: bool = p.effects and h.data.effects_strength>0
	batch = p.pending_collect.duplicate()
	if not batch:
		if p.new_themes or p.new_backdrops: dot()
		elif motion and h.skins.near(h.skins.next_theme()): pulse(0.6)
		return
	latest = batch.back()
	style = latest if latest in Kit.IDS else h.colors.id
	annual = latest.length()==4 and latest not in Kit.IDS
	if annual or style=="south": flight += 0.8
	active = true
	if not motion:
		deliver(false)
		return
	mouse_filter = MOUSE_FILTER_STOP
	make_card()
	if h.data.sound:
		var sound := AudioStreamPlayer.new()
		add_child(sound)
		var root: float = Kit.META[style][7]
		sound.stream = h.tone([root,root*1.5,root*2],0.21 if style!="handheld" else 0.12,style,annual)
		sound.volume_db = linear_to_db(maxf(0.0001,h.data.sound_volume))
		sound.play()
	set_process(true)
	_process(0)

func make_card() -> void:
	card = Control.new()
	card.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	card.size = Vector2(500,450)
	card.pivot_offset = card.size/2
	add_child(card)
	var paper: Color = h.colors.card
	for i in range(mini(2,batch.size()-1),0,-1):
		var layer = h.sheet(0,0,500,450,34,16,paper.lerp(accent,0.23*i))
		layer.pivot_offset = card.pivot_offset
		layer.rotation = -0.073*i
		layer.reparent(card,false)
	h.sheet(0,0,500,450,34,20,paper).reparent(card,false)
	var theme_item := latest in Kit.IDS
	var header := L.say("解锁新主题","New theme") if theme_item else L.say("解锁新背景","New backdrop")
	if annual: header = L.say("解锁年度限定背景","Annual backdrop")
	if batch.size()>1: header = L.say("收获 %d 件新装扮","%d new collectibles") % batch.size()
	var title := Kit.title(latest) if theme_item else Month.title(latest,style)
	var desc := Kit.description(latest) if theme_item else latest+"   ·   "+L.say("全勤纪念","Perfect attendance")
	if batch.size()>1:
		var other := []
		for id in batch.slice(0,-1): other.append(Kit.title(id) if id in Kit.IDS else Month.title(id,h.colors.id))
		desc = " + "+"  ·  ".join(other.slice(0,2))+(" …" if other.size()>2 else "")
	var heading = h.label(header,3,65,26,0,500)
	heading.add_theme_color_override("font_color",h.colors.key)
	heading.reparent(card,false)
	var image := thumbnail(h,latest,464,274)
	image.position = Vector2(18,67)
	image.reparent(card,false)
	var caption = h.label(title,344,57,37,6,488)
	caption.add_theme_font_override("font",h.font_bold)
	caption.reparent(card,false)
	var info = h.label(desc,398,39,22,12,476)
	info.add_theme_color_override("font_color",h.colors.soft)
	info.reparent(card,false)
	for x in [50,420]:
		var star = h.picture("icons/star.svg",x,18,30,30)
		star.modulate = accent
		star.reparent(card,false)
	h.label(L.say("轻触收下","Tap to collect"),474,55,24,0,500).reparent(card,false)
	card.get_child(-1).add_theme_color_override("font_color",Color.WHITE)

func pulse(duration: float) -> void:
	var t := button.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(button,"scale",Vector2.ONE*1.16,duration*0.42)
	t.tween_property(button,"scale",Vector2.ONE,duration*0.58)

func dot() -> void:
	var mark = h.sheet(button.size.x-32,10,18,18,9,0,Color("fff9db"))
	mark.reparent(button,false)
	h.sheet(2,2,14,14,7,0,Color("ffab17")).reparent(mark,false)

func deliver(bounce: bool) -> void:
	if not active: return
	active = false
	mouse_filter = MOUSE_FILTER_IGNORE
	if card: card.queue_free()
	for id in batch: h.growth.p.pending_collect.erase(id)
	h.growth.p.last_collect = latest
	h.persist()
	dot()
	if bounce: pulse(0.3)
	else: set_process(false)
	var title := L.say("新主题已收藏，点这里切换","New theme! Tap to switch") if latest in Kit.IDS else L.say("新背景已收藏，点这里更换","Backdrop saved! Tap to switch")
	if batch.size()>1: title = L.say("新装扮已收藏，点这里查看","Tap to see your new collection")
	var bubble = h.sheet(target.x-151,target.y+42,368,62,28,10,h.colors.key)
	h.sheet(151,-10,21,21,3,0,h.colors.key).reparent(bubble,false)
	bubble.get_child(0).rotation = PI/4
	var msg = h.label(title,0,62,23,0,368)
	msg.add_theme_color_override("font_color",h.colors.card)
	msg.reparent(bubble,false)
	var t = bubble.create_tween()
	t.tween_interval(3)
	if bounce: t.tween_property(bubble,"modulate:a",0.0,0.22)
	t.tween_callback(bubble.queue_free)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		accept_event()
		deliver(false)

func _process(delta: float) -> void:
	elapsed += delta
	if active:
		var reveal := smoothstep(0.15,0.60,elapsed)
		var f := smoothstep(flight,flight+0.6,elapsed)
		var center := size*0.5
		card.position = center.bezier_interpolate(center+Vector2(-210,-200),target+Vector2(-145,70),target,f)-card.pivot_offset
		card.modulate.a = reveal*(1.0-smoothstep(0.87,1.0,f))
		card.rotation = -0.15*sin(PI*f)
		var zoom := (0.76+0.24*reveal+0.09*sin(PI*reveal))*(1.0-0.94*f)
		card.scale = Vector2(zoom,zoom)
		if style=="south": card.scale.x *= 0.35+0.65*reveal
		if f>=1: deliver(true)
	if elapsed>=flight+0.9: set_process(false)
	queue_redraw()

func _draw() -> void:
	if elapsed<=0 or not is_processing(): return
	var fly := smoothstep(flight,flight+0.60,elapsed)
	if active: draw_rect(Rect2(-1000,-1000,2720,3800),Color(0.04,0.06,0.13,0.58*smoothstep(0,0.2,elapsed)*(1.0-fly)))
	var t := smoothstep(0.19,1.18,elapsed) if active else smoothstep(flight+0.6,flight+0.9,elapsed)
	var center := size*0.5 if active else target
	var radius := 242+65*t if active else 18+53*t
	for i in (32 if annual else 24):
		var angle := i*2.4+elapsed*0.23
		var ray := Vector2.from_angle(angle)
		var at := center+ray*(radius+sin(i*23.0)*radius*0.13)
		var color := Color(accent,(t*(1.0-fly) if active else 1.0-t)*h.data.effects_strength)
		if i%2: color = Color(Color.WHITE,color.a)
		draw_set_transform(at,angle)
		match style:
			"handheld": draw_rect(Rect2(-5,-5,10,10),color)
			"abyss": draw_arc(Vector2.ZERO,7,0,TAU,16,color,2,true)
			"north","south":
				draw_set_transform(at,angle,Vector2(1.0,0.48))
				draw_circle(Vector2.ZERO,9,Color(Color("ffbcc6"),color.a) if style=="south" else color)
			_:
				if style=="orbit": draw_line(Vector2.ZERO,Vector2(-32,0),color,2,true)
				draw_line(Vector2(-8,0),Vector2(8,0),color,3,true)
				draw_line(Vector2(0,-8),Vector2(0,8),color,3,true)
	draw_set_transform(Vector2.ZERO)
