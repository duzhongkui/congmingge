extends RefCounted

const Kit = preload("res://themes/collection.gd")
const L = preload("res://locale.gd")
const RoundModel = preload("res://round.gd")
const SAMPLES := {4:["4-3",169],6:["6-4",63],9:["9-5",40]}
enum { HOME, PLAY, FINISH }
var h
var kit
var tab := 0
var ret: Callable
var direct := false
var scroll := 0
var current := ""
var scene := HOME
var samples := {}
var demo
var grid
var pencil: Button
var undo_button: Button
var sample_audio: AudioStreamPlayer
var auditioning := false

func _init(host, collection) -> void:
	h = host
	kit = collection

func open(back_to: Callable) -> void:
	ret = back_to
	direct = false
	tab = 0
	scroll = 0
	show_list()

func reward(k: String, back_to: Callable) -> void:
	ret = back_to
	direct = true
	try_skin(k)

func back() -> void:
	stop_music()
	if h.page!="gallery" and not direct: show_list()
	else: ret.call()

func filter_by(index: int) -> void:
	tab = index
	scroll = 0
	show_list()

func tabs(names: Array, y: int, selected: int, action: Callable) -> void:
	var c: Dictionary = h.colors
	for i in names.size():
		var x := 36+i*216
		var b = h.flat(names[i],x,y,216,73,action.bind(i),"",29 if i==selected else 26)
		b.add_theme_color_override("font_color",c.key if i==selected else c.soft)
		if i==selected: h.sheet(x+82,y+65,52,5,3,0,c.key)

func show_list() -> void:
	h.screen("gallery")
	grid = null
	demo = null
	samples.clear()
	h.heading("主题馆",back)
	var count_text := L.say("已解锁 %d 款","%d owned") % kit.owned.size()
	h.label(count_text,8,72,23,517,173).add_theme_color_override("font_color",h.colors.soft)
	tabs(["全部","已解锁","未解锁"],91,tab,filter_by)
	var sc := ScrollContainer.new()
	sc.position = Vector2(20,177)
	sc.size = Vector2(683,h.panel_height()-198)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.scroll_deadzone = 10
	sc.follow_focus = false
	h.panel.add_child(sc)
	var wrap := Control.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_PASS
	sc.add_child(wrap)
	var y := 11
	if tab!=2:
		card(kit.id,wrap,Vector2(15,y),sc,true)
		y+=275
	var count := 0
	for k in Kit.IDS:
		var got: bool = kit.owned.has(k)
		if k==kit.id or (tab==1 and not got) or (tab==2 and got): continue
		card(k,wrap,Vector2(15+count%2*334,y+count/2*296),sc,false)
		count+=1
	wrap.custom_minimum_size = Vector2(668,y+ceil(count/2.0)*296)
	if count==0:
		h.picture("icons/trophy.svg",307,405,106,106).modulate = h.colors.key
		h.label("全部主题已解锁",526)
	sc.set_deferred("scroll_vertical",scroll)

# Keep the covers free of UI miniatures. Crop the train at the bridge and retain
# the cat's open book, the astronaut and the console keys even in the wider banner.
class Cover:
	extends Control
	var id: String
	var paper: Color
	var banner: bool
	var texture: Texture2D

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO,size)
		var file: String = Kit.BANNERS.get(id,id+"_sm")
		if id=="sky": file = "express"
		texture = load("res://themes/art/"+file+".webp")
		var fit := maxf(size.x/texture.get_width(),size.y/texture.get_height())
		var sample := size/fit
		var start := (texture.get_size()-sample)*0.5
		if id=="sky": start.y *= 1.55
		draw_texture_rect_region(texture,rect,Rect2(start,sample))
		match id:
			"orbit":
				draw_texture_rect(preload("res://themes/art/stargazer.webp"),Rect2(size.x*0.5-88,4,188,188),false)
				draw_texture_rect_region(preload("res://themes/art/planets.webp"),Rect2(20,36,52,52),Rect2(240,240,240,240))
			"handheld":
				draw_set_transform(size*0.5,-0.14)
				draw_texture_rect(preload("res://themes/art/pocket.svg"),Rect2(-120,-80,240,160),false)
				draw_set_transform(Vector2.ZERO)
			"sky":
				draw_texture_rect(preload("res://themes/art/bird.svg"),Rect2(size.x-108,size.y-89,88,84),false)
		if banner:
			for i in 55: draw_rect(Rect2(i,0,1,size.y),Color(paper,1.0-i/55.0))

func words(parent: Control,s: String,x: int,y: int,w: int,height: int,fs: int,ink: Color,align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var label = h.label(s,y,height,fs,x,w)
	label.reparent(parent,false)
	label.add_theme_color_override("font_color",ink)
	label.horizontal_alignment = align

func card(k: String, parent: Control, at: Vector2, sc: ScrollContainer, chosen: bool) -> void:
	var b := Button.new()
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.position = at
	b.size = Vector2(650,250) if chosen else Vector2(316,272)
	b.focus_mode = Control.FOCUS_NONE
	b.accessibility_name = Kit.title(k)+" · "+(L.t("使用中") if chosen else kit.condition(k))
	var c: Dictionary = h.colors
	var paper: Color = c.card
	if chosen and not c.dark: paper = c.bg.lerp(c.card,0.3)
	var bg := Kit.box(paper,27)
	bg.shadow_size = 10
	bg.shadow_offset = Vector2(0,4)
	bg.shadow_color = Color(Color.BLACK if c.dark else c.ink,0.24 if c.dark else 0.10)
	for state in ["normal","hover","pressed"]: b.add_theme_stylebox_override(state,bg)
	b.pressed.connect(func():
		scroll = sc.scroll_vertical
		try_skin(k))
	parent.add_child(b)
	var mask := Panel.new()
	mask.size = b.size
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.add_theme_stylebox_override("panel",Kit.box(paper,27))
	mask.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	b.add_child(mask)
	var art := Cover.new()
	art.id = k
	art.banner = chosen
	art.paper = paper
	art.size = Vector2(366,220) if chosen else Vector2(316,196)
	art.position = Vector2(284,15) if chosen else Vector2.ZERO
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mask.add_child(art)
	if chosen:
		words(b,L.t("使用中"),27,10,246,43,22,c.key)
		words(b,Kit.title(k),25,46,278,56,36,c.ink)
		words(b,Kit.description(k),27,99,263,76,23,c.soft)
		words(b,L.say("查看效果  ›","Preview  ›"),27,182,250,52,27,c.key)
	else:
		var sub := ""
		if not kit.owned.has(k): sub = "Lv.%d" % Kit.META[k][5]
		elif k=="sky": sub = L.say("5 种布局","5 layouts")
		elif kit.growth.p.new_themes.has(k): sub = L.say("新","New")
		words(b,Kit.title(k),18,196,201 if sub else 276,74,27,c.ink)
		if sub: words(b,sub,207,196,91,74,21,c.key,HORIZONTAL_ALIGNMENT_RIGHT)

func try_skin(k: String,resume_demo:=false) -> void:
	if k!=current: stop_music()
	current = k
	if not resume_demo:
		h.coast_trial = clampi(h.data.get("coast_layout",0),0,4)
		scene = HOME
		samples.clear()
		demo = null
	if h.growth.p.new_themes.erase(k): h.persist()
	redraw()

func change_theme(step: int) -> void:
	var i := wrapi(Kit.IDS.find(current)+step,0,Kit.IDS.size())
	try_skin(Kit.IDS[i],true)

func change_scene(index: int) -> void:
	if scene==index: return
	scene = index
	redraw()

func redraw() -> void:
	match scene:
		HOME: peek()
		PLAY: play_preview()
		FINISH: h.preview_finish(current,back)

func next_coast() -> void:
	h.coast_trial = (h.coast_trial+1)%5
	peek()

func peek() -> void:
	scene = HOME
	var original: String = h.preview_key
	var board_rect: Rect2 = h.home_board
	h.home(current)
	h.preview_key = original
	h.home_board = board_rect

func home_controls() -> void:
	current = h.colors.id
	scene = HOME
	preview_controls()

# Render the real home / finish panel read-only, preserving the original
# size and layout. The comparison controls sit outside its interactive area.
func preview_controls() -> void:
	var children: Array = h.panel.get_children()
	var frame := Control.new()
	frame.size = h.panel.size
	var extra := 78 if scene==FINISH or current=="sky" else 0
	var factor := (frame.size.y-296-extra)/frame.size.y
	frame.position = Vector2((720-720*factor)*0.5,175)
	frame.scale = Vector2.ONE*factor
	frame.clip_contents = true
	frame.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	frame.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	h.sheet(frame.position.x-5,170,720*factor+10,frame.size.y*factor+10,7,12,h.colors.edge)
	h.sheet(frame.position.x,175,720*factor,frame.size.y*factor,0,0,h.colors.bg)
	h.panel.add_child(frame)
	for child in children: child.reparent(frame,false)
	if scene==FINISH:
		h.flat(L.say("重播通关","Replay finish"),187,h.panel_height()-194,346,72,redraw,"redo")
	elif current=="sky":
		h.flat(L.say("换布局  %d / 5","Layout  %d / 5") % (h.coast_trial+1),187,h.panel_height()-194,346,72,next_coast,"swap")
	navigation()

func navigation() -> void:
	h.flat("",12,0,83,85,back,"left",27,39)
	h.flat("",113,0,84,85,change_theme.bind(-1),"left",25,32).accessibility_name = L.say("上个主题","Previous theme")
	h.label(Kit.title(current),0,85,35,197,292)
	var next = h.flat("",490,0,84,85,change_theme.bind(1),"left",25,32)
	next.pivot_offset = next.size/2
	next.rotation = PI
	next.accessibility_name = L.say("下个主题","Next theme")
	if h.data.music and h.data.music_volume>0:
		h.flat(L.say("停止","Stop") if auditioning else L.say("试听","Listen"),573,0,136,85,audition,
			"pause" if auditioning else "play",23,28)
	else:
		h.label(L.say("音乐已关","Music off"),0,85,22,567,136).add_theme_color_override("font_color",h.colors.soft)
	tabs([L.say("首页","Home"),L.say("对局","Play"),L.say("结算","Finish")],78,scene,change_scene)
	var owned: bool = kit.owned.has(current)
	var is_current: bool = kit.id==current
	var layout_changed: bool = current=="sky" and h.coast_trial!=h.data.get("coast_layout",0)
	var title := L.t("应用主题")
	if is_current: title = L.say("应用布局","Apply layout") if layout_changed else L.t("使用中")
	if not owned:
		var y: int = h.panel_height()-101
		h.label(kit.condition(current),y,57,26)
		h.sheet(110,y+64,500,8,4,0,h.colors.edge)
		var fraction := float(h.growth.p.xp)/maxi(1,h.growth.required_xp(Kit.META[current][5]))
		h.sheet(110,y+64,clampf(fraction,0,1)*500,8,4,0,h.colors.key)
	elif is_current and not layout_changed:
		h.flat(title,180,h.panel_height()-105,360,84,func(): pass,"check",29,32).mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		h.btn(title,36,h.panel_height()-105,648,apply_preview,84,true)

func stop_music() -> void:
	if auditioning:
		h.music.restore()
		auditioning = false

func audition() -> void:
	if auditioning: stop_music()
	else:
		h.music.audition(current)
		auditioning = true
	redraw()

func apply_preview() -> void:
	if not kit.owned.has(current): return
	if current=="sky": h.data.coast_layout = h.coast_trial
	if not kit.apply(current): return
	stop_music()
	h.set_audio()
	h.persist()
	ret.call()

func sample(side: int) -> RoundModel:
	var item: Array = SAMPLES[side]
	var m := RoundModel.new(h.library.get_puzzle(item[0],item[1]))
	if side==4: return m
	for i in [1,8,11,21,25]:
		if not m.fixed(i): m.state["values"][i] = m.answer[i]
	var notes := m.candidates()
	for i in side*side:
		if side==9 or i in [4,10,13,14,15,16,19,20,27]: m.state.notes[i] = notes[i]
	m.selected = 15 if side==6 else m.state["values"].find(0)
	return m

func use_size(side: int) -> void:
	if not samples.has(side): samples[side] = sample(side)
	demo = samples[side]
	play_preview()

func reset() -> void:
	samples.erase(demo.n)
	use_size(demo.n)

func play_preview() -> void:
	scene = PLAY
	if not demo:
		demo = sample(6)
		samples[6] = demo
	h.screen("try_skin",current)
	navigation()
	var offset: int = (h.panel_height()-1200)/3
	var top := 236+offset
	for i in SAMPLES.size():
		var side: int = SAMPLES.keys()[i]
		h.btn("%d × %d" % [side,side],36+i*162,top-77,149,use_size.bind(side),60,demo.n==side,25)
	h.flat("重置",516,top-79,168,64,reset,"swap",24,28)
	h.sheet(26,top-10,668,668,17,11,Kit.board_colors(h.colors).card)
	grid = h.Board.new()
	grid.model = demo
	grid.skin = Kit.board_colors(h.colors)
	grid.prefs = h.data
	grid.typeface = h.growth.p.font
	grid.mode = 0
	grid.position = Vector2(36,top)
	grid.size = Vector2.ONE*648
	grid.picked.connect(pick)
	h.panel.add_child(grid)
	var width: int = 648/demo.n
	var row := top+670+offset/2
	for i in demo.n:
		h.btn(str(i+1),39+i*width,row,width-6,enter.bind(i+1),79+offset/3,true,36)
	var tools := row+90+offset/2
	pencil = h.icon(h.btn("笔记",36,tools,206,toggle,76,demo.pencil,26),"notes",29)
	h.icon(h.btn("擦除",257,tools,206,enter.bind(0),76,false,26),"erase",29)
	undo_button = h.icon(h.btn("撤销",478,tools,206,undo,76,false,26),"undo",29)
	undo_button.disabled = demo.state.past.is_empty()
	sample_audio = AudioStreamPlayer.new()
	sample_audio.stream = h.skin_tone(current,0)
	sample_audio.volume_db = linear_to_db(maxf(0.0001,h.data.sound_volume))
	h.panel.add_child(sample_audio)

func pick(i: int) -> void:
	demo.selected = i
	grid.queue_redraw()

func toggle() -> void:
	demo.pencil = not demo.pencil
	h.style_button(pencil,demo.pencil)
	grid.queue_redraw()

func enter(d: int) -> void:
	if demo.fixed(demo.selected): return
	demo.enter(d,true)
	undo_button.disabled = demo.state.past.is_empty()
	if h.data.sound: sample_audio.play()
	if h.growth.p.effects and h.data.effects_strength>0 and d: grid.pulse(demo.selected)
	grid.queue_redraw()
	if demo.state["values"]==demo.answer: h.celebrate()

func undo() -> void:
	demo.history(true)
	undo_button.disabled = demo.state.past.is_empty()
	pick(demo.selected)
