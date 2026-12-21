extends Control

const L = preload("res://locale.gd")

const RoundModel = preload("res://round.gd")
const Board = preload("res://board.gd")
const LEVELS := ["入门","简单","普通","困难","专家","大师","传奇"]
const SkyHome = preload("res://themes/sky_home.gd")
const HOME_COUNT := 8
var home_board := Rect2()
var orbit_preview := false
var preview_history := {}
var sky_font := FontVariation.new()
const CHECKS := ["即时纠错","规则冲突","仅通关检查"]
const SAVE := "user://progress_v1.dat"
var growth
var hub
var hub_back: Callable
const Kit = preload("res://themes/collection.gd")
const SceneArt = preload("res://themes/scenery.gd")
const Fx = preload("res://themes/effects.gd")
const UI_FONT = preload("res://themes/fonts/outfit.ttf")
var skins
var gallery
var colors: Dictionary
var audio_skin := ""
var font_bold := FontVariation.new()

var recovered := false
var preview := false
var library = preload("res://library.gd").new()
var order: Dictionary
var pools := {}
var proof := []
var proof_index := 0

var data := {"games":{}, "wins":{}, "last":"", "dark":false, "clean":true,
	"timer":true, "mode":1, "sound":true, "buzz":false, "days":{}, "completed":0}
var page := ""
var panel: Control
var backdrop: SceneArt
var board
var model
var key := ""
var clock: Label
var message: Label
var pen: Button
var undo: Button
var redo: Button
var player := AudioStreamPlayer.new()
var elapsed := 0.0
var lesson_step := 0
var onboarding := false
var locked := 0
var digit_keys := []
var notes_demo := false
var hint_demo := false
var last_touch := 0
var last_cell := -1
var sound_win := AudioStreamPlayer.new()
var sound_note := AudioStreamPlayer.new()

func _ready() -> void:
	get_tree().quit_on_go_back = false
	Engine.max_fps = 60
	OS.low_processor_usage_mode = true
	OS.low_processor_usage_mode_sleep_usec = 8000
	order = JSON.parse_string(FileAccess.get_file_as_string("res://order.json"))
	# Storage group suffixes are historical ratings. Only the side determines difficulty.
	for side in range(3,10): pools[side] = []
	for id in order.layouts: pools[int(id[0])].append(id)
	for path in [SAVE,SAVE+".bak"]:
		if preview: break
		if FileAccess.file_exists(path):
			var saved = FileAccess.open(path,FileAccess.READ).get_var()
			if saved is Dictionary and saved.has("payload"):
				if hash(saved.payload) != saved.check: continue
				saved = bytes_to_var(saved.payload)
			if saved is Dictionary and saved.has("games"):
				recovered = path.ends_with(".bak")
				data.merge(saved,true)
				break
	data.merge({"lang":"zh" if OS.get_locale_language()=="zh" else "en","advance":false,"intro":not data.games.is_empty() or data.completed>0})
	L.english = data.lang=="en"
	restore_selection()
	growth = preload("res://progression/growth.gd").new(data,order.layouts,order.practice,Time.get_date_string_from_system())
	skins = Kit.new(growth)
	gallery = preload("res://themes/gallery.gd").new(self,skins)
	var base_theme := Theme.new()
	base_theme.default_font = UI_FONT
	theme = base_theme
	font_bold.base_font = UI_FONT
	font_bold.variation_embolden = 0.3
	var chinese := SystemFont.new()
	chinese.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","PingFang SC"])
	chinese.font_weight = 500
	sky_font.base_font = UI_FONT
	sky_font.fallbacks = [chinese]
	sky_font.variation_embolden = 0.35
	hub = preload("res://progression/hub.gd").new(self,growth)
	add_child(player)
	add_child(sound_note)
	add_child(sound_win)
	set_audio()

	if data.intro: home()
	else:
		onboarding = true
		guide()
	persist()

func set_audio() -> void:
	if audio_skin==skins.id: return
	audio_skin = skins.id
	player.stream = skin_tone(audio_skin,0)
	sound_note.stream = skin_tone(audio_skin,1)
	sound_win.stream = skin_tone(audio_skin,2)

func skin_tone(k: String, kind: int) -> AudioStreamWAV:
	var root: float = Kit.META[k][7]
	var notes := [root,root*1.25,root*1.5,root*2.0]
	if k in ["forest","ink","night"]: notes = [root,root*1.5,root*2,root*2.25]
	return tone([[root],[root*1.5],notes][kind],[0.10,0.074,0.145][kind],k)

func tone(frequencies: Array, seconds: float, k: String) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 22050
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	var samples := PackedByteArray()
	var count := int(wav.mix_rate*seconds)
	samples.resize(2*count*frequencies.size())
	for i in frequencies.size():
		var freq: float = frequencies[i]
		for j in count:
			var phase := TAU*freq*j/wav.mix_rate
			var volume := minf(1.0,j/65.0)*pow(1.0-float(j)/count,2)
			var wave := sin(phase)+0.2*sin(2*phase)
			if k in ["chalk","paper"]:
				wave = wave*0.38+sin(phase*7+sin(j*j*0.51)*5)*0.18
			elif k in ["wood","ink","forest"]: wave = (wave+sin(phase*2.7)*0.4)*exp(-4.0*j/count)
			elif k in ["galaxy","gold","night"]: wave += 0.27*sin(phase*3.01)
			samples.encode_s16((i*count+j)*2,int(wave*volume*8500))
	wav.data = samples
	return wav

func persist() -> void:
	skins.unlock()
	if preview: return
	var f := FileAccess.open(SAVE+".tmp",FileAccess.WRITE)
	if not f:
		push_error("无法创建存档")
		return
	var payload := var_to_bytes(data)
	f.store_var({"payload":payload,"check":hash(payload)})
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if not ok: return
	var dir := DirAccess.open("user://")
	if not recovered and dir.file_exists("progress_v1.dat"):
		if dir.rename("progress_v1.dat","progress_v1.dat.bak") != OK: return
	if dir.rename("progress_v1.dat.tmp","progress_v1.dat") != OK:
		push_error("存档写入失败")
		return
	recovered = false

func screen(name_: String, sample_id: String="") -> void:
	if sample_id.is_empty():
		skins.use(skins.current())
		set_audio()
	colors = skins.c if sample_id.is_empty() else Kit.palette(sample_id)
	page = name_
	theme.default_font = sky_font if colors.id=="sky" else UI_FONT
	font_bold.base_font = theme.default_font
	note_down_at = -1
	last_cell = -1
	digit_keys.clear()
	held = 0
	if panel:
		remove_child(panel)
		panel.queue_free()
	panel = Control.new()
	add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	var full_height := name_ in ["home","peek","play","hint","combinations","notes","beginner"]
	if colors.id=="sky" and name_ in ["guide","lesson","learned","settings","options","win","stats","ongoing","hub"]: full_height = true
	panel.size = Vector2(720,clampf(size.y,1280,1558) if full_height else 1200)
	panel.position = (size-panel.size)/2
	RenderingServer.set_default_clear_color(colors.bg)
	backdrop = SceneArt.new(colors,"home" if page=="peek" else page)
	panel.add_child(backdrop)

func label(text_: String,y: int,h:=72,fs:=32,x:=30,w:=660) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = Vector2(x,y)
	l.size = Vector2(w,h)
	l.text = L.t(text_)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color",colors.ink)
	if L.english and fs<42: fs = maxi(20,fs-2)
	l.add_theme_font_size_override("font_size",fs)
	if fs>=38:
		l.add_theme_font_override("font",font_bold)
		if not L.english and fs<48:
			l.add_theme_constant_override("outline_size",1)
			l.add_theme_color_override("font_outline_color",colors.ink)
	panel.add_child(l)
	return l

func btn(title: String,x: int,y: int,w: int,action: Callable,h:=82,active:=false,fs:=30) -> Button:
	var b := Button.new()
	b.position = Vector2(x,y)
	b.size = Vector2(w,h)
	title = L.t(title)
	b.text = title
	b.clip_text = true
	b.focus_mode = Control.FOCUS_NONE
	var font := theme.default_font
	var fit := fs
	for line in title.split("\n"):
		while fit>17 and font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,fit).x>w-20: fit -= 1
	b.add_theme_font_size_override("font_size",fit)
	style_button(b,active)

	if fs>=32:
		b.add_theme_font_override("font",font_bold)
		if not L.english:
			b.add_theme_constant_override("outline_size",1)
			b.add_theme_color_override("font_outline_color",colors.onkey if active else colors.ink)
	b.pressed.connect(action)
	panel.add_child(b)
	return b

func style_button(b: Button, active: bool, quiet:=false) -> void:
	b.set_meta("active",active)
	Kit.style(colors,b,active,quiet)
	if b.icon: tint_icon(b,colors.onkey if active else colors.key)

func tint_icon(b: Button, color: Color) -> void:
	for state in ["icon_normal_color","icon_hover_color","icon_pressed_color","icon_hover_pressed_color"]:
		b.add_theme_color_override(state,color)

func icon(b: Button, glyph: String, width:=35) -> Button:
	b.icon = load("res://themes/icons/"+glyph+".svg")
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width",width)
	b.add_theme_constant_override("h_separation",10)
	if not b.text.is_empty():
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var fs := b.get_theme_font_size("font_size")
		var font := b.get_theme_font("font")
		var room := b.size.x-width-10
		while fs>17 and font.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>room-14: fs -= 1
		b.add_theme_font_size_override("font_size",fs)
		var pad := floorf((room-font.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x)/2)
		for state in ["normal","pressed","disabled"]:
			b.get_theme_stylebox(state).content_margin_left = maxf(3,pad)
	tint_icon(b,colors.onkey if b.get_meta("active",false) else colors.key)
	return b

func celebrate() -> void:
	if not growth.p.effects: return
	var old := panel.get_node_or_null("Celebration")
	if old: old.free()
	var burst := Fx.new(colors,true)
	burst.name = "Celebration"
	panel.add_child(burst)

func open_themes() -> void:
	gallery.open(home)

func menu(title: String, y: int, action: Callable, active:=false) -> Button:
	return btn(title,70,y,580,action,88,active)

func time_text(seconds: float) -> String:
	return "%02d:%02d" % [int(seconds)/60,int(seconds)%60]

func description(id: String) -> String:
	var parts := id.split("/")
	var n := int(id[0])
	var prefix := L.t("每日 ") + parts[2] if parts.size()>2 else ""
	return ("%d × %d  ·  %s   %s" % [n,n,L.t(LEVELS[n-3]),prefix]).strip_edges()

func daily_id(date: String="") -> String:
	if date.is_empty(): date = Time.get_date_string_from_system()
	var day := int(Time.get_unix_time_from_datetime_string(date+"T00:00:00")/86400)
	var g := "%d-%d" % [4+day%3,day%5]
	return "%s/%d/%s" % [g,(day/15)%order[g].size(),date]

func announce() -> void:
	if growth.notices.is_empty() or not is_inside_tree(): return
	var notices: Array = growth.notices.duplicate()
	growth.notices.clear()
	var toast := Button.new()
	style_button(toast,true)
	toast.text = notices[0] + (L.t("   等 %d 项奖励") % notices.size() if notices.size()>1 else (" EXP" if "+" in notices[0] else ""))
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.add_theme_font_size_override("font_size",21)
	toast.clip_text = true
	toast.size = Vector2(358,64)
	toast.position = Vector2(140,16)
	panel.add_child(toast)
	var anim := toast.create_tween()
	anim.tween_interval(2.5)
	anim.tween_property(toast,"modulate:a",0.0,0.35)
	anim.tween_callback(toast.queue_free)

var preview_key := ""
var choices := {}
var slide_from := Vector2.ZERO

func sheet(x: float,y: float,w: float,h: float,r:=28,shade:=14,paint:=Color.TRANSPARENT) -> Panel:
	var p := Panel.new()
	p.position = Vector2(x,y)
	p.size = Vector2(w,h)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := Kit.box(colors.card if not paint.a else paint,r)
	box.shadow_size = shade
	box.shadow_offset = Vector2(0,shade*0.45)
	box.shadow_color = Color(colors.ink if not colors.dark else Color.BLACK,0.14)
	p.add_theme_stylebox_override("panel",box)
	panel.add_child(p)
	return p

func picture(file: String,x: float,y: float,w: float,h: float) -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.texture = load("res://themes/"+file)
	t.position = Vector2(x,y)
	t.size = Vector2(w,h)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(t)
	return t

func flat(title: String,x: int,y: int,w: int,h: int,action: Callable,glyph:="",fs:=27,px:=34) -> Button:
	var b := btn(title,x,y,w,action,h,false,fs)
	style_button(b,false,true)
	if glyph:
		icon(b,glyph,px)
		tint_icon(b,colors.ink)
	return b

func panel_height() -> int:
	return int(panel.size.y)

func heading(title: String,back: Callable) -> void:
	flat("",24,0,92,88,back,"left",26,42)
	label(title,0,88,38,116,488)

func switch_at(x: int,y: int,on: bool) -> void:
	sheet(x,y,56,34,17,0,colors.key if on else colors.soft.lerp(colors.bg,0.45))
	sheet(x+(26 if on else 4),y+4,26,26,13,0,colors.onkey if on else Color.WHITE)

func restore_selection() -> void:
	data.merge({"by_size":{},"home_layout":0})
	data.home_layout = clampi(data.home_layout,0,HOME_COUNT-1)
	var old: String = data.get("regular",data.last)
	if data.games.has(old) and old.count("/")==1: data.by_size[int(old[0])] = old
	if not data.has("home_size"):
		var side: int = data.get("board_size",0)
		if not side: side = [3,4,5,6,7,9][data.get("grade",1)]
		if data.games.has(old) and old.count("/")==1: side = int(old[0])
		data.home_size = side
	# Starter puzzles still use their original IDs, but have their own practice page.
	if data.games.has(data.last) and data.last.count("/")==1 and int(data.last[0])>=4:
		data.home_size = int(data.last[0])
	if data.home_size<4 or data.home_size>9: data.home_size = 4
	for obsolete in ["regular","grade","board_size","smart"]: data.erase(obsolete)

func saved_for(n: int) -> String:
	var id: String = data.by_size.get(n,"")
	if data.games.has(id): return id
	# Older saves and additional unfinished puzzles remain accessible.
	var ids: Array = data.games.keys()
	ids.reverse()
	for other in ids:
		if other.count("/")==1 and int(other[0])==n: return other
	return ""

func home(sample_id: String="") -> void:
	landing(sample_id)

func switch_layout() -> void:
	if page!="home" or colors.id!="sky": return
	data.home_layout = (data.home_layout+1)%HOME_COUNT
	orbit_preview = false
	persist()
	landing("",preview_key,true)

func flip_orbit() -> void:
	orbit_preview = not orbit_preview
	landing("",preview_key,true)

func previous_preview() -> void:
	var history: Array = preview_history.get(data.home_size,[])
	if history.is_empty(): return
	var id: String = history.pop_back()
	choices[data.home_size] = id
	landing("",id,true)

func home_sound() -> void:
	data.sound = not data.sound
	if data.sound: sound_note.play()
	persist()
	landing("",preview_key)

func preview_for(n: int) -> String:
	var saved := saved_for(n)
	if not saved.is_empty(): return saved
	if not choices.has(n) or data.games.has(choices[n]): choices[n] = fresh(n)
	return choices[n]

func preview_model(id: String) -> RoundModel:
	var parts := id.split("/")
	return RoundModel.new(library.get_puzzle(parts[0],int(parts[1])),data.games.get(id,{}).duplicate(true))

func board_preview(sample: RoundModel,id: String,x: float,y: float,side: float) -> Board:
	home_board = Rect2(roundf(x),roundf(y),roundf(side),roundf(side))
	var tile := Board.new()
	tile.model = sample
	tile.skin = colors
	tile.preview_mode = true
	tile.typeface = growth.p.font
	tile.position = home_board.position
	tile.size = Vector2.ONE*Board.SIDE
	tile.scale = home_board.size/Board.SIDE
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(tile)
	var hit := Control.new()
	hit.position = home_board.position
	hit.size = home_board.size
	hit.gui_input.connect(swipe.bind(id))
	panel.add_child(hit)
	return tile

func landing(sample_id: String="",id: String="",animate:=false) -> void:
	var trial := not sample_id.is_empty()
	if not trial: growth.roll(Time.get_date_string_from_system())
	screen("peek" if trial else "home",sample_id)
	if id.is_empty(): id = preview_for(data.home_size)
	var resume: bool = data.games.has(id)
	preview_key = id
	var sample = preview_model(id)
	var view := SkyHome.new(self)
	if colors.id=="sky": view.draw_home(sample,id,resume,animate)
	else: view.draw_classic(sample,id,resume,animate)
	if trial:
		var cover := Control.new()
		cover.size = panel.size
		panel.add_child(cover)
		btn("返回预览",180,panel_height()-163,360,gallery.try_skin.bind(colors.id,true),92,true)
	else: announce()

func swipe(event: InputEvent,id: String) -> void:
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT: return
	if event.pressed:
		slide_from = event.position
	else:
		if absf(event.position.x-slide_from.x)>58: swap()
		elif slide_from.distance_to(event.position)<20:
			start(id)

func set_level(level: int) -> void:
	if level<1 or level>=LEVELS.size(): return
	data.home_size = level+3
	persist()
	landing("","",true)

func swap() -> void:
	var n: int = 3 if page=="beginner" else data.home_size
	if page=="home":
		if not preview_history.has(n): preview_history[n] = []
		var history: Array = preview_history[n]
		history.append(preview_key)
		if history.size()>20: history.pop_front()
		if colors.id=="sky" and data.home_layout==5: orbit_preview = true
	choices[n] = fresh(n,preview_key)
	if n==3: beginner(choices[n])
	else: landing("",choices[n],true)

func fresh(n: int, avoid: String="") -> String:
	var pool: Array = pools[n].duplicate()
	pool.shuffle()
	var replay := ""
	for id in pool:
		if id==avoid or data.games.has(id): continue
		if not growth.p.stars.has(id): return id
		if replay.is_empty(): replay = id
	if not replay.is_empty(): return replay
	# If every puzzle has been started, never overwrite an unfinished round.
	return pool[0] if pool[0]!=avoid else pool[1]

func quick() -> void:
	start(fresh(model.n,key))

func practice() -> void:
	var pool: Array = order.practice.filter(func(id): return not data.wins.has(id) and not data.games.has(id))
	start(order.practice.pick_random() if pool.is_empty() else pool.pick_random())

var beginner_back: Callable

func beginner(id: String="") -> void:
	if page!="beginner": beginner_back = settings if page=="settings" else home
	screen("beginner")
	heading(L.t("新手练习")+"   ·   3×3",beginner_back)
	var saved := saved_for(3)
	preview_key = preview_for(3) if id.is_empty() else id
	var sample := preview_model(preview_key)
	var resume: bool = data.games.has(preview_key)
	var count: int = growth.p.stats.get("size3",0)
	var total: int = pools[3].size()
	label(L.t("已完成 %d / %d 题") % [count,total],119,67,29)
	sheet(122,199,476,12,6,0,colors.peer)
	if count: sheet(122,199,476.0*count/total,12,6,0,colors.key)
	var side := mini(574,panel_height()-740)
	var top := (panel_height()-side-153)/2
	var left := (720-side)/2
	sheet(left-16,top-16,side+32,side+32,30,16)
	board_preview(sample,preview_key,left,top,side)
	var status := L.t("每行每列各填一次 1、2、3。")
	if resume and data.timer: status = L.t("进行中")+"   ·   "+time_text(sample.state.time)
	label(status,top+side+27,panel_height()-top-side-273,28)
	icon(btn("换一题",56,panel_height()-231,220,swap,96,false,27),"swap",30)
	btn("继续游戏" if resume else "开始练习",296,panel_height()-231,368,start.bind(preview_key),96,true,32)
	if not resume and not saved.is_empty():
		flat("继续上局练习",111,panel_height()-116,498,86,start.bind(saved),"play")
	else:
		flat("玩法说明",111,panel_height()-116,498,86,guide,"grid")

func ongoing(offset: int) -> void:
	screen("ongoing")
	heading("进行中的对局",hub.profile)
	if data.games.is_empty():
		if colors.id=="sky": picture("art/bird.svg",280,367,160,132)
		menu("新游戏",550,swap,true)
	var ids: Array = data.games.keys()
	for i in min(8,ids.size()-offset):
		var id: String = ids[offset+i]
		icon(menu(description(id)+"   ·   "+time_text(data.games[id].time),120+i*108,start.bind(id)),"play",26)
	btn(L.t("上一页"),40,panel_height()-160,200,ongoing.bind(offset-8)).disabled = offset == 0
	btn(L.t("首页"),260,panel_height()-160,200,home)
	btn(L.t("下一页"),480,panel_height()-160,200,ongoing.bind(offset+8)).disabled = offset+8 >= ids.size()

func start(id: String, resets:=0) -> void:
	var entering: bool = page in ["home","beginner"] and id==preview_key and growth.p.effects and not preview
	key = id
	locked = 0
	last_cell = -1
	var parts := id.split("/")
	if parts.size()==2:
		var side := int(id[0])
		preview_history.erase(side)
		if side>=4: data.home_size = side
		data.by_size[side] = id
		choices.erase(side)
	model = RoundModel.new(library.get_puzzle(parts[0],int(parts[1])),data.games.get(id,{}))
	growth.roll(Time.get_date_string_from_system())
	growth.begin(id,model.state,resets)
	data.games[id] = model.state
	data.last = id
	persist()
	play()
	if entering:
		var target: Vector2 = board.position
		var scale_from := home_board.size.x/648
		board.position = home_board.position
		board.scale = Vector2.ONE*scale_from
		var transition := panel.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		transition.tween_property(board,"position",target,0.23)
		transition.tween_property(board,"scale",Vector2.ONE,0.23)
		for item in panel.get_children():
			if item==board or item is SceneArt: continue
			var opacity: float = item.modulate.a
			item.modulate.a = 0
			transition.tween_property(item,"modulate:a",opacity,0.16).set_delay(0.10)

func game_header(where: String) -> int:
	screen(where)
	var top := SceneArt.board_top(panel.size.y)
	var u := float(top)/176.0
	var row := int(47*u)
	var close := leave if where=="play" else play
	flat("",18,row-42,92,84,close,"left",25,42)
	flat("",610,row-42,92,84,pause_game,"pause",25,40)
	label(description(key),row-34,68,32 if key.count("/")==1 else 23,112,496)
	clock = label("",int(85*u)-29,58,26)
	update_clock()
	if colors.id=="sky": picture("art/bird.svg",360-23*u,top-16-37*u,46*u,38*u)
	sheet(19,top-17,682,682,28,19)
	board = Board.new()
	board.model = model
	board.mode = data.mode
	board.skin = colors
	board.typeface = growth.p.font
	board.position = Vector2(36,top)
	board.size = Vector2.ONE*648
	panel.add_child(board)
	return top+665

func play() -> void:
	if data.mode == 0: growth.assist(model.state,"即时纠错")
	var base := game_header("play")
	var u := (panel.size.y-base)/317.0
	board.picked.connect(pick)
	var y := base+int(33*u)
	for i in 3:
		var act: Callable = [fill_notes,combinations,check][i]
		var tool := flat(["自动笔记","区域组合","检查"][i],22+i*226,y-40,224,80,act,["wand","grid","check"][i],25,31)
		if i==0:
			tool.button_down.connect(func(): note_down_at = Time.get_ticks_msec())
			tool.button_up.connect(func(): note_down_at = -1)
			tool.tooltip_text = L.t("长按管理笔记")
		if i: sheet(22+i*226,y-13,2,26,0,0,colors.edge)
	y = base+int(101*u)
	var actions := [history.bind(true),history.bind(false),input_digit.bind(0),toggle_pen,hint]
	for i in 5:
		var x := 26+i*134
		var b := flat("",x,y-55,128,110,actions[i])
		b.accessibility_name = L.t(["撤销","重做","擦除","笔记","提示"][i])
		var image := picture("icons/"+["undo","redo","erase","pen","bulb"][i]+".svg",x+43,y-44,42,42)
		var text_ := label(["撤销","重做","擦除","笔记","提示"][i],y+3,47,26,x,128)
		b.set_meta("picture",image)
		b.set_meta("caption",text_)
		if i==0: undo = b
		if i==1: redo = b
		if i==3: pen = b
		image.modulate = colors.ink
	var width: int = 670/model.n
	var left: int = (720-width*model.n)/2
	for i in model.n:
		var key_btn := btn(str(i+1),left+7+i*width,base+int(159*u),width-14,number_release.bind(i+1),int(73*u),true,48)
		key_btn.button_down.connect(number_down.bind(i+1))
		key_btn.button_up.connect(number_up.bind(i+1))
		digit_keys.append(key_btn)
	message = label("",base+int(271*u)-48,96,24)
	message.add_theme_color_override("font_color",colors.soft)
	refresh()

func bottom_card(base: int,title: String,glyph: String,back: Callable) -> int:
	var y := base+21
	sheet(24,y,672,panel.size.y-y-28,32,18)
	picture("icons/"+glyph+".svg",57,y+27,38,38).modulate = colors.key
	var header := label(title,y+10,70,30,108,488)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	header.add_theme_color_override("font_color",colors.key)
	flat("",606,y+4,84,82,back,"cross")
	return y

func reading(text_: String,y: int,height: int) -> void:
	var area := ScrollContainer.new()
	area.position = Vector2(59,y)
	area.size = Vector2(606,height)
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	area.scroll_deadzone = 8
	panel.add_child(area)
	var body := Label.new()
	body.text = text_
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_color_override("font_color",colors.ink)
	body.add_theme_font_size_override("font_size",27)
	body.add_theme_constant_override("line_spacing",6)
	area.add_child(body)


var held := 0
var held_at := 0
var long_press := false

func number_down(d: int) -> void:
	held = d
	held_at = Time.get_ticks_msec()
	long_press = false

func number_up(d: int) -> void:
	if held==d: held = 0

func number_release(d: int) -> void:
	if long_press: return
	if locked:
		locked = 0 if locked==d else d
		refresh()
	else: input_digit(d)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo: return
	var code: int = event.keycode
	if page in ["pause","notes"] and code==KEY_ESCAPE: play()
	elif page=="beginner" and code==KEY_ESCAPE: beginner_back.call()
	elif page=="play":
		if code>=KEY_1 and code<KEY_1+model.n: input_digit(code-KEY_0)
		elif code>=KEY_KP_1 and code<KEY_KP_1+model.n: input_digit(code-KEY_KP_1+1)
		elif code in [KEY_BACKSPACE,KEY_DELETE]: input_digit(0)
		elif code==KEY_N: toggle_pen()
		elif code==KEY_Z: history(true)
		elif code==KEY_Y: history(false)
		elif code==KEY_ESCAPE: pause_game()
		elif code in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
			var delta: int = {KEY_UP:-model.n,KEY_DOWN:model.n,KEY_LEFT:-1,KEY_RIGHT:1}[code]
			model.selected = posmod(model.selected+delta,model.n*model.n)
			refresh()

func refresh(msg: String="") -> void:
	undo.disabled = model.state.past.is_empty()
	redo.disabled = model.state.future.is_empty()
	for b in [undo,redo,pen]:
		var paint: Color = colors.onkey if b==pen and model.pencil else colors.ink
		if b.disabled: paint.a = 0.35
		b.get_meta("picture").modulate = paint
		b.get_meta("caption").add_theme_color_override("font_color",paint)
		if b.disabled: b.add_theme_stylebox_override("disabled",StyleBoxEmpty.new())
	style_button(pen,model.pencil,not model.pencil)
	for i in digit_keys.size():
		var active: bool = locked==i+1 if locked else not model.pencil
		var digit: Button = digit_keys[i]
		style_button(digit,active)
		if not active and model.pencil and model.state.notes[model.selected] & (2 << i):
			var box := Kit.box(colors.peer,colors.radius,colors.key,4)
			digit.add_theme_stylebox_override("normal",box)
			digit.add_theme_stylebox_override("hover",box)
			digit.add_theme_color_override("font_color",colors.key)
	if locked and msg.is_empty(): msg = L.t("已锁定 %d，点格子连续填写，再点数字解锁。") % locked
	message.text = msg
	if msg.is_empty():
		message.text = L.t("选中空格后可记录多个候选数") if model.pencil else L.t("每行每列填入 1 至 %d。长按数字可连续填写。") % model.n
	board.queue_redraw()
	update_clock()

func update_clock() -> void:
	var fields := PackedStringArray()
	if data.mode==0: fields.append(L.t("失误 %d") % model.state.errors)
	if data.timer: fields.append(time_text(model.state.time))
	fields.append(L.t("提示 %d") % model.state.hints)
	clock.text = "     ·     ".join(fields)

func pick(i: int) -> void:
	model.selected = i
	if locked and not model.fixed(i):
		input_digit(locked)
		return
	var now := Time.get_ticks_msec()
	if last_cell==i and now-last_touch<300 and not model.fixed(i) and model.state["values"][i]==0:
		toggle_pen()
		last_cell = -1
		return
	last_cell = i
	last_touch = now
	refresh(L.t("固定数字不可修改") if model.fixed(i) else "")

func toggle_pen() -> void:
	model.pencil = not model.pencil
	refresh()

func input_digit(d: int) -> void:
	if model.fixed(model.selected):
		refresh(L.t("固定数字不可修改"))
		return
	if model.pencil and d and model.state["values"][model.selected]:
		refresh(L.t("请先擦除数字，再做笔记"))
		return
	if d and model.pencil:
		model.state.pencil_used = true
		growth.event("note")
	elif d and d == model.answer[model.selected]:
		growth.event("digit")
	if d and not model.pencil and d!=model.state["values"][model.selected]:
		model.state.inputs = model.state.get("inputs",0)+1
	model.enter(d,data.clean)
	if d and growth.p.effects and not model.pencil:
		board.pulse(model.selected)
	if data.sound:
		if model.pencil or d==0: sound_note.play()
		else: player.play()
	if d and data.advance and not model.pencil and not locked:
		for offset in range(1,model.n*model.n):
			var j: int = (model.selected+offset)%(model.n*model.n)
			if not model.state["values"][j]:
				model.selected = j
				break
	if data.buzz and OS.has_feature("android"): Input.vibrate_handheld(30)
	changed()

func history(backward: bool) -> void:
	var prev: Array = model.state["values"].duplicate()
	model.history(backward)
	if backward:
		for i in prev.size():
			if prev[i] and prev[i] != model.answer[i] and prev[i] != model.state["values"][i]:
				growth.event("undo")
	changed()

var note_down_at := -1

func note_menu() -> void:
	var y := bottom_card(game_header("notes"),"笔记管理","wand",play)
	var unit := (int(panel.size.y)-y-121)/3
	for i in 3:
		var action := fill_notes if not i else delete_notes.bind(i==2)
		btn(["重新生成自动笔记","清空自动笔记","清空全部笔记"][i],58,y+82+i*unit,604,action,unit-10,i==0,27)

func delete_notes(all_notes: bool) -> void:
	model.clear_notes(all_notes)
	persist()
	play()
	refresh(L.t("笔记已清理，可撤销。"))

func fill_notes() -> void:
	if page=="notes": play()
	growth.assist(model.state,"自动笔记")
	model.auto_notes()
	persist()
	refresh(L.t("已保留手写笔记。长按「自动笔记」可清空。"))

func combinations() -> void:
	growth.assist(model.state,"区域组合")
	growth.event("combo")
	persist()
	var cage: Array = model.group[model.selected]
	var rows := []
	model.enumerate_cage(cage,model.state["values"].duplicate(),0,rows)
	var unique := PackedStringArray()
	for row in rows:
		row.sort()
		var digits := ", ".join(row.map(func(d): return str(d)))
		if not unique.has(digits): unique.append(digits)
	var base := game_header("combinations")
	var y := bottom_card(base,L.t("区域 %s   ·   %d 种组合") % [cage[0],unique.size()],"grid",play)
	var body := L.t("没有可行组合，请检查已填数字。") if unique.is_empty() else "     ".join(Array(unique).map(func(s): return "( "+s+" )"))
	reading(L.t("已考虑当前填数与行列限制，忽略排列顺序。")+"\n\n"+body,y+103,int(panel.size.y)-y-161)

func hint() -> void:
	growth.assist(model.state,"推理提示")
	proof = model.explain()
	if proof.is_empty(): return
	persist()
	show_hint(1)

func show_hint(stage: int, index:=0) -> void:
	model.state.depth = maxi(stage,model.state.get("depth",0))
	locked = 0
	if stage > 1:
		if stage==2: growth.observe(proof[index].technique)
		growth.event("hint" if stage==2 else "reveal")
		persist()
	proof_index = index
	var s: Dictionary = proof[index]
	var names := {"line_single":L.t("行列排除"),"cage_single":L.t("区域唯一候选"),"single":L.t("唯一候选"),
		"hidden_single":L.t("唯一位置"),"propagation":L.t("区域传播"),"naked_2":L.t("裸数对"),"hidden_2":L.t("隐性数对"),
		"naked_3":L.t("裸三数组"),"hidden_3":L.t("隐性三数组"),"lock":L.t("区域锁定"),"parity":L.t("奇偶性"),
		"sum":L.t("行列总和"),"joint":L.t("跨区域推理"),"contradiction":L.t("假设反证"),"correct":L.t("检查错格"),"lookup":L.t("查看答案")}
	var title: String = [L.t("观察方向"),L.t("推理过程"),L.t("结论")][stage-1]
	var base := game_header("hint")
	board.mode = 2
	board.focus_step = s
	board.show_removals = stage == 2
	var y := bottom_card(base,title+"   ·   "+names[s.technique],"bulb",close_hint)
	for i in 3:
		sheet(56+i*205,y+87,198,7,4,0,colors.key if i<stage else colors.peer)
	var pos := L.t("第%d行第%d列") % [s.target/model.n+1,s.target%model.n+1]
	var text_: String = L.t("观察高亮位置，结合粗框运算和同行同列的数字，试试能否自己推出下一步。")
	if stage == 2:
		text_ = s.why
		if not s.result and not s.eliminate.is_empty():
			text_ += L.t(" %s排除 %s，剩 %s。") % [pos,s.eliminate,s.remaining]
	elif stage == 3:
		text_ = L.t("%s填入 %d。") % [pos,s.result] if s.result else L.t("擦除%s的错误数字。") % pos
		if s.technique == "lookup": text_ = L.t("题库答案 · ")+text_
	var bottom := int(panel.size.y)-145
	var steps := stage==2 and proof.size()>1
	reading(text_,y+113,bottom-y-125-(72 if steps else 0))
	if steps:
		flat("上一步",46,bottom-77,206,68,show_hint.bind(2,index-1)).disabled = index == 0
		label("%d / %d" % [index+1,proof.size()],bottom-77,68,26,256,208)
		flat("下一步",468,bottom-77,206,68,show_hint.bind(2,index+1)).disabled = index+1 == proof.size()
	if stage == 3:
		btn("回看推理",54,bottom,258,show_hint.bind(2,index),86)
		btn("自动填入" if s.result else "擦除错格",330,bottom,336,apply_hint,86,true)
	else:
		btn("自己填",54,bottom,258,close_hint,86)
		if stage==1: btn("查看推理",330,bottom,336,show_hint.bind(2,0),86,true)
		else: btn("查看结论",330,bottom,336,show_hint.bind(3,proof.size()-1),86,true)


func close_hint() -> void:
	model.selected = proof[proof_index].target
	play()

func apply_hint() -> void:
	close_hint()
	model.pencil = false
	input_digit(proof.back().result)

func check() -> void:
	growth.assist(model.state,"检查答案")
	persist()
	var bad: Dictionary = model.conflicts(0)
	if bad.is_empty(): refresh(L.t("已填数字正确，继续加油！"))
	else:
		for i in bad:
			if model.state["values"][i] != model.answer[i]:
				model.selected = i
				break
		refresh(L.t("选中格与答案不符，请再检查。"))

func changed() -> void:
	if model.state["values"] == model.answer:
		win()
		return
	persist()
	refresh(L.t("还未解开，请检查数字。") if not model.state["values"].has(0) else "")

func _process(delta: float) -> void:
	if note_down_at>=0 and page=="play" and Time.get_ticks_msec()-note_down_at>=480:
		note_menu()
	if held and page=="play" and Time.get_ticks_msec()-held_at>=420:
		locked = 0 if locked==held else held
		long_press = true
		held = 0
		refresh()
		if data.sound: sound_note.play()
	if page in ["play","combinations","hint","notes"]:
		var previous := int(model.state.time)
		model.state.time += delta
		growth.p.seconds += delta
		elapsed += delta
		if previous != int(model.state.time):
			update_clock()
		if elapsed >= 10:
			elapsed = 0
			persist()

func leave() -> void:
	persist()
	home()

func pause_game() -> void:
	persist()
	screen("pause")
	sheet(43,244,634,845,46,24)
	if colors.id=="sky": picture("art/bird.svg",302,149,116,96)
	label("已暂停",284,90,51)
	label(description(key),390,62,29)
	label(time_text(model.state.time) if data.timer else "休闲",460,80,53).add_theme_color_override("font_color",colors.key)
	label(L.t("无辅助") if model.state.aids.is_empty() else L.t("已辅助  ")+", ".join(model.state.aids.map(L.t)),554,89,24,71,578)
	btn("继续游戏",87,675,546,play,100,true,34)
	icon(btn("重开",87,803,261,confirm_reset,91),"swap")
	icon(btn("设置",371,803,262,settings.bind(true),91),"settings")
	flat("返回首页",130,933,460,90,home,"home")

func confirm_reset() -> void:
	screen("reset")
	sheet(43,334,634,465,46,24)
	if colors.id=="sky": picture("art/bird.svg",302,239,116,96)
	label("重开",366,91,41)
	label("清空本局的数字与笔记并重置计时？",474,120,29,76,568)
	btn("取消",87,630,260,pause_game,92,true)
	btn("确认重开",374,630,260,reset,92)

func reset() -> void:
	data.games.erase(key)
	start(key,model.state.resets+1)

func win() -> void:
	var s: Dictionary = model.state
	var result: Dictionary = growth.settle(key,s,Time.get_date_string_from_system())
	if result.is_empty(): return
	persist()
	screen("win")
	if data.sound: sound_win.play()
	label(L.t("挑战成功"),18,92,52)
	var stars := label("★".repeat(result.stars)+"☆".repeat(3-result.stars),115,126,78)
	stars.add_theme_color_override("font_color",colors.pop)
	celebrate()
	if growth.p.effects:
		stars.pivot_offset = stars.size/2
		stars.scale = Vector2.ONE*0.4
		stars.create_tween().tween_property(stars,"scale",Vector2.ONE,0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	sheet(42,247,636,293,30,0,colors.peer)
	label(description(key),249)
	label(L.t("用时 %s    错误 %d    提示 %d") % [time_text(s.time),s.errors,s.hints],310)
	label(L.t("无辅助") if s.aids.is_empty() else L.t("已辅助  ")+", ".join(s.aids.map(L.t)),382,78,24)
	label(L.t("最佳 %s    Lv.%d    本局 +%d EXP") % [time_text(data.wins[key]),growth.level,result.xp],465,80,29)
	var list := ScrollContainer.new()
	list.position = Vector2(40,562)
	list.size = Vector2(640,panel_height()-1000)
	panel.add_child(list)
	var rewards := Label.new()
	rewards.text = L.t("奖励明细\n")+"\n".join(growth.notices) if growth.notices else L.t("已记录本局成绩")
	rewards.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rewards.custom_minimum_size.x = 605
	rewards.add_theme_font_size_override("font_size",27)
	rewards.add_theme_color_override("font_color",colors.ink)
	list.add_child(rewards)
	growth.notices.clear()
	menu("再来一题",panel_height()-404,quick,true)
	menu(L.t("再玩一次"),panel_height()-295,start.bind(key))
	menu(L.t("返回首页"),panel_height()-186,home)

func settings(paused:=false) -> void:
	screen("options" if paused else "settings")
	heading("游戏设置",pause_game if paused else home)
	for i in 2:
		var y := 118+436*i
		sheet(36,y,648,413,32,0,colors.peer.lerp(colors.card,0.32))
		var cap := label("显示与声音" if i else "解题偏好",y+8,66,25,68,580)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		cap.add_theme_color_override("font_color",colors.key)
	var names := ["检查方式","自动清理同行列笔记","自动跳至下一空格","显示计时","输入音效","手机振动","跟随系统深色模式","语言"]
	var keys := ["mode","clean","advance","timer","sound","buzz","system_theme","lang"]
	for i in 8:
		var k: String = keys[i]
		var y := 194+i/4*436+i%4*82
		var action := toggle.bind(k,paused)
		if k=="system_theme": action = toggle_system.bind(paused)
		if k=="lang": action = language.bind(paused)
		if i%4: sheet(68,y,582,1,0,0,colors.edge)
		flat("",42,y,636,82,action)
		var line := label(names[i],y,82,26,68,437)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		if i in [0,7]:
			var option: String = CHECKS[data.mode] if i==0 else ("简体中文" if L.english else "English")
			picture("icons/down.svg",648,y+27,25,25).modulate = colors.key
			var value := label(option,y,82,25,340,310)
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			value.add_theme_color_override("font_color",colors.key)
		else: switch_at(588,y+24,growth.p.system_theme if i==6 else data[k])
	var actions_y := panel_height()-188
	if paused:
		icon(btn("主题馆",39,actions_y,310,gallery.open.bind(settings.bind(true)),92),"palette")
		icon(btn("继续游戏",371,actions_y,310,play,92,true),"play")
	else:
		icon(btn("主题馆",36,actions_y,204,gallery.open.bind(settings),92,false,26),"palette",31)
		icon(btn("玩法说明",258,actions_y,204,guide,92,false,26),"bulb",31)
		icon(btn("新手练习",480,actions_y,204,beginner,92,false,26),"grid",31)
		if not saved_for(3).is_empty(): sheet(659,actions_y+8,13,13,7,0,colors.pop)
	flat("返回",160,panel_height()-91,400,80,pause_game if paused else home)

func toggle_system(paused: bool) -> void:
	growth.p.system_theme = not growth.p.system_theme
	skins.use(skins.current())
	persist()
	settings(paused)

func toggle(k: String, paused: bool) -> void:
	if k == "mode": data.mode = (data.mode+1)%3
	else: data[k] = not data[k]
	persist()
	settings(paused)

func language(paused:=false) -> void:
	L.english = not L.english
	data.lang = "en" if L.english else "zh"
	persist()
	if page=="guide": guide()
	else: settings(paused)

func finish_intro() -> void:
	data.intro = true
	onboarding = false
	persist()
	home()

func guide() -> void:
	screen("guide")
	var bottom := panel_height()
	var row := (bottom-482)/5
	label("玩法教学",0,91,39)
	btn("English" if not L.english else "简体中文",533,10,158,language,70,false,25)
	var instructions := L.t("以 4×4 为例，每行每列各填一次 1, 2, 3, 4。\n\n粗线框是运算区域。左上角的 6× 表示区域内所有数字相乘得到 6。\n\n减法用大数减小数，除法用大数除以小数。单格数字已固定。\n\n同一区域内的数字可以重复，只要不在同一行或同一列。\n\n点格子再点数字。打开笔记可标记候选数，再点同一数字取消标记。").split("\n\n")
	for i in instructions.size():
		var top := 111+i*row
		sheet(40,top,640,row-14,25,0,colors.peer.lerp(colors.card,0.29))
		sheet(57,top+row/2-32,50,50,25,0,colors.key)
		label(str(i+1),top+row/2-32,50,26,57,50).add_theme_color_override("font_color",colors.onkey)
		var rule := label(instructions[i],top+3,row-21,27,130,534)
		rule.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label(L.t("双击空格切换笔记。长按数字锁定，再点数字解锁。"),bottom-367,112,25)
	menu(L.t("开始分步练习"),bottom-239,lesson,true)
	menu(L.t("跳过") if onboarding else L.t("返回首页"),bottom-129,finish_intro)

func lesson() -> void:
	screen("lesson")
	var bottom := int(panel.size.y)
	var top := 120+(bottom-1200)/4
	lesson_step = 0
	notes_demo = false
	hint_demo = false
	model = RoundModel.new([[1,2,3,3,1,2,2,3,1],
		[["2÷",[0,1]],["6×",[2,5]],["18×",[3,6,7]],["1",[4]],["1",[8]]]])
	model.selected = 1
	heading("分步练习   ·   3×3",guide)
	sheet(25,top-11,670,670,30,17)
	board = Board.new()
	board.model = model
	board.skin = colors
	board.typeface = growth.p.font
	board.position = Vector2(36,top)
	board.size = Vector2.ONE*648
	panel.add_child(board)
	message = label(L.t("每行每列各填一次 1、2、3。小框里的 1 已固定。先点笔记。"),top+663,bottom-top-938,28)
	for i in 3:
		btn(str(i+1),36+i*220,bottom-266,207,lesson_answer.bind(i+1),94,true,42)
	pen = btn(L.t("笔记"),36,bottom-137,207,demo_note)
	btn(L.t("提示"),256,bottom-137,207,demo_hint)
	btn(L.t("跳过"),476,bottom-137,207,finish_intro)

func demo_note() -> void:
	if notes_demo: return
	model.pencil = true
	pen.text = L.t("笔记开")
	message.text = L.t("点数字 2，记下一个候选数。笔记不会正式填入数字。")

func demo_hint() -> void:
	if not notes_demo:
		message.text = L.t("先点笔记，再点数字 2。")
		return
	hint_demo = true
	message.text = [L.t("2÷ 只能用 1 和 2。中间列已有 1，填 2。"),L.t("2 除以 1 等于 2，填 1。"),L.t("这一行缺 3。"),
		L.t("3 乘 2 等于 6，填 2。"),L.t("这一行缺 3。"),L.t("这一列缺 2。"),L.t("18 除以 2 和 3，剩下 3。")][lesson_step]

func lesson_answer(d: int) -> void:
	if not notes_demo:
		if not model.pencil or d!=2:
			message.text = L.t("先点笔记，再点数字 2。")
			return
		model.enter(2,false)
		model.pencil = false
		pen.text = L.t("笔记")
		pen.disabled = true
		notes_demo = true
		message.text = L.t("已记下 2，练习已自动关闭笔记。点提示，看看这个数是否合适。")
		board.queue_redraw()
		return
	if not hint_demo:
		message.text = L.t("点提示查看推理。")
		return

	if d != model.answer[model.selected]:
		message.text = L.t("再试试。")+message.text.trim_prefix(L.t("再试试。"))
		return
	model.enter(d,false)
	lesson_step += 1
	var sequence := [1,0,2,5,3,6,7]
	if lesson_step == sequence.size():
		screen("learned")
		data.intro = true
		onboarding = false
		growth.event("lesson")
		persist()
		announce()
		sheet(27,126,666,panel_height()-164,40,24)
		if colors.id=="sky": picture("art/bird.svg",240,panel_height()*0.46,240,198)
		label(L.t("练习完成！"),174,120,54)
		label(L.t("你已经学会结合运算区域与行列限制来填数。"),312,130)
		menu("新手练习",panel_height()-300,beginner,true)
		menu(L.t("返回首页"),panel_height()-180,home)
		return
	model.selected = sequence[lesson_step]
	board.queue_redraw()
	message.text = ["",L.t("对了！现在 2÷ 区域还缺哪个数？"),L.t("第一行已有 1 和 2，只缺一个数。"),
		L.t("6× 区域里已有 3。几乘 3 等于 6？"),L.t("第二行已有 1 和 2，剩下填几？"),
		L.t("第一列已有 1 和 3，只能填几？"),L.t("18× 区域还缺一个数。2 乘 3 再乘几等于 18？")][lesson_step]

func stats() -> void:
	screen("stats")
	heading("游戏统计",hub.profile)
	sheet(45,129,630,198,29,0,colors.peer)
	picture("icons/trophy.svg",334,151,52,52).modulate = colors.key
	label(L.t("累计通关 %d 局   ·   每日挑战 %d 天") % [data.completed,data.days.size()],200)
	for i in LEVELS.size():
		var n := i+3
		var count := 0
		var best := INF
		for id in data.wins:
			if id.begins_with(str(n)) and id.count("/") == 1:
				count += 1
				best = min(best,data.wins[id])
		sheet(60,350+i*78,600,1,0,0,colors.edge)
		label(L.t("%d×%d     %d 题     最快 %s") % [n,n,count,time_text(best) if count else "--:--"],348+i*78,72,28)
	btn(L.t("挑战日历"),45,panel_height()-285,305,hub.calendar)
	btn(L.t("近期战绩"),370,panel_height()-285,305,hub.history)
	menu("返回",panel_height()-160,hub.profile)

func _pause_if_playing() -> void:
	if is_inside_tree() and page in ["play","combinations","hint","notes"]: pause_game()

func _notification(what: int) -> void:
	if preview: return
	if what==NOTIFICATION_APPLICATION_RESUMED and skins and growth.p.system_theme:
		if page=="home": home()
		elif page=="pause": pause_game()
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_CLOSE_REQUEST] and page in ["play","combinations","hint","notes"]:
		persist()
		_pause_if_playing.call_deferred()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		match page:
			"peek": gallery.try_skin(gallery.current,true)
			"gallery","try_skin": gallery.back()
			"hub": hub_back.call()
			"home": get_tree().quit()
			"beginner": beginner_back.call()
			"play": leave()
			"reset": pause_game()
			"stats","ongoing": hub.profile()
			"pause","combinations","notes": play()
			"hint": close_hint()
			"lesson": guide()
			"guide": finish_intro()
			"options": pause_game()
			_: home()

