extends RefCounted

const Kit = preload("res://themes/collection.gd")
const L = preload("res://locale.gd")
const RoundModel = preload("res://round.gd")
const SAMPLE := [[1,2,3,3,1,2,2,3,1],[["2÷",[0,1]],["6×",[2,5]],["18×",[3,6,7]],["1",[4]],["1",[8]]]]
var h
var kit
var tab := 0
var ret: Callable
var scroll := 0
var current := ""
var demo
var grid
var status: Label
var pencil: Button
var undo_button: Button
var sample_audio: AudioStreamPlayer

func _init(host, collection) -> void:
	h = host
	kit = collection

func open(back: Callable) -> void:
	ret = back
	tab = 0
	scroll = 0
	show_list()

func back() -> void:
	if h.page=="try_skin":
		show_list()
	else:
		ret.call()

func filter_by(index: int) -> void:
	tab = index
	scroll = 0
	show_list()

func sample():
	var m = RoundModel.new(SAMPLE)
	for i in [0,5,6]: m.state["values"][i] = m.answer[i]
	m.selected = 1
	m.state.notes[1] = 6
	return m

func show_list() -> void:
	h.screen("gallery")
	grid = null
	demo = null
	h.heading("主题馆",back)
	h.label("%d / 10" % kit.owned.size(),9,75,25,569,124)
	for i in 3:
		h.btn(["全部","已解锁","未解锁"][i],36+i*220,119,208,filter_by.bind(i),79,i==tab,27)
	var sc := ScrollContainer.new()
	sc.position = Vector2(19,228)
	sc.size = Vector2(682,949)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.scroll_deadzone = 10
	sc.follow_focus = false
	h.panel.add_child(sc)
	var wrap := Control.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_PASS
	sc.add_child(wrap)
	var count := 0
	for k in Kit.IDS:
		var got: bool = kit.owned.has(k)
		if (tab==1 and not got) or (tab==2 and got): continue
		card(k,wrap,Vector2(15+count%2*333,8+count/2*384),sc)
		count+=1
	wrap.custom_minimum_size = Vector2(660,ceil(count/2.0)*384+20)
	if count==0: h.label("全部主题已解锁",510)
	sc.set_deferred("scroll_vertical",scroll)

func card(k: String, parent: Control, at: Vector2, sc: ScrollContainer) -> void:
	var colors := Kit.palette(k)
	var chosen: bool = kit.id==k
	var b := Button.new()
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.position = at
	b.size = Vector2(313,358)
	b.focus_mode = Control.FOCUS_NONE
	var bg := Kit.box(colors.card,23,h.colors.key if chosen else colors.edge,5 if chosen else 2)
	bg.shadow_size = 6
	bg.shadow_color = Color(0,0,0,0.1)
	for state in ["normal","hover","pressed"]: b.add_theme_stylebox_override(state,bg)
	b.pressed.connect(func():
		scroll = sc.scroll_vertical
		try_skin(k))
	parent.add_child(b)
	var banner := TextureRect.new()
	banner.texture = load("res://themes/art/"+k+"_sm.webp")
	banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner.position = Vector2(9,9)
	banner.size = Vector2(295,198)
	banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(banner)
	var tiny = h.Board.new()
	tiny.model = sample()
	tiny.skin = colors
	tiny.mini = true
	tiny.size = Vector2(648,648)
	tiny.scale = Vector2.ONE*0.211
	tiny.position = Vector2(88,99)
	tiny.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(tiny)
	var title := Label.new()
	title.size = Vector2(311,50)
	title.position.y = 244
	title.text = Kit.title(k)+("  ✓" if chosen else "")
	title.add_theme_font_size_override("font_size",30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color",colors.ink)
	b.add_child(title)
	var info := Label.new()
	info.text = L.t("使用中") if chosen else kit.condition(k)
	info.size = Vector2(311,42)
	info.position.y = 293
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size",23)
	info.add_theme_color_override("font_color",colors.soft)
	b.add_child(info)
	for child in b.get_children(): child.mouse_filter = Control.MOUSE_FILTER_IGNORE

func try_skin(k: String, resume_demo:=false) -> void:
	current = k
	h.screen("try_skin",k)
	h.heading(Kit.title(k),back)
	h.btn("重置",572,6,116,try_skin.bind(k),75,false,24)
	status = h.label(Kit.description(k),77,59,26)
	if not resume_demo: demo = sample()
	h.sheet(24,142,672,672,25,15)
	grid = h.Board.new()
	grid.model = demo
	grid.skin = h.colors
	grid.typeface = h.growth.p.font
	grid.mode = 0
	grid.position = Vector2(36,154)
	grid.size = Vector2.ONE*648
	grid.picked.connect(pick)
	h.panel.add_child(grid)
	for i in 3: h.btn(str(i+1),36+i*112,834,101,enter.bind(i+1),90,true,40)
	pencil = h.btn("笔记",372,834,102,toggle,90,demo.pencil,26)
	h.btn("擦除",482,834,98,enter.bind(0),90,false,26)
	undo_button = h.btn("撤销",589,834,96,undo,90,false,26)
	undo_button.disabled = demo.state.past.is_empty()
	h.btn("通关特效",36,951,305,celebrate,82,false,26).disabled = not h.growth.p.effects
	h.btn("首页预览",359,951,325,peek,82,false,26)
	var can: bool = kit.owned.has(k)
	h.label(kit.condition(k),1034,66 if can else 49,25)
	if not can:
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = Kit.META[k][5]
		bar.value = kit.amount(k)
		bar.position = Vector2(108,1083)
		bar.size = Vector2(504,7)
		bar.add_theme_stylebox_override("background",Kit.box(h.colors.edge,3))
		bar.add_theme_stylebox_override("fill",Kit.box(h.colors.key,3))
		h.panel.add_child(bar)
	h.btn("应用主题" if can else "尚未解锁",36,1101,648,apply_preview,85,true).disabled = not can
	sample_audio = AudioStreamPlayer.new()
	sample_audio.stream = h.skin_tone(k,0)
	h.panel.add_child(sample_audio)

func peek() -> void:
	h.home(current)

func apply_preview() -> void:
	if not kit.apply(current): return
	h.set_audio()
	h.persist()
	ret.call()

func pick(i: int) -> void:
	demo.selected = i
	status.text = L.t("固定数字不可修改") if demo.fixed(i) else Kit.description(current)
	grid.queue_redraw()

func toggle() -> void:
	demo.pencil = not demo.pencil
	h.style_button(pencil,demo.pencil)

func enter(d: int) -> void:
	if demo.fixed(demo.selected): return
	demo.enter(d,true)
	undo_button.disabled = demo.state.past.is_empty()
	if h.data.sound: sample_audio.play()
	if h.growth.p.effects and d: grid.pulse(demo.selected)
	grid.queue_redraw()
	if demo.state["values"]==demo.answer:
		status.text = L.t("挑战成功")
		celebrate()
	else: status.text = Kit.description(current)

func undo() -> void:
	demo.history(true)
	undo_button.disabled = demo.state.past.is_empty()
	pick(demo.selected)

func celebrate() -> void:
	h.celebrate()
	if h.data.sound:
		var audio := AudioStreamPlayer.new()
		audio.stream = h.skin_tone(current,2)
		h.panel.add_child(audio)
		audio.finished.connect(audio.queue_free)
		audio.play()

