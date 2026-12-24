extends Control

const L = preload("res://locale.gd")

const RoundModel = preload("res://round.gd")
const Board = preload("res://board.gd")
const LEVELS := ["入门","简单","普通","困难","专家","大师","传奇"]
const SkyHome = preload("res://themes/sky_home.gd")
const HOME_COUNT := 7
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
var coach = preload("res://hints/coach.gd").new(self)
var lab = preload("res://hints/lab.gd").new(self)

const DEFAULTS := {"games":{}, "wins":{}, "last":"", "dark":false, "clean":true,
	"timer":true, "mode":1, "sound":true, "buzz":false, "days":{}, "completed":0,
	"focus":false,"region":false,"note_scale":1.0,"line_scale":1.0,"peers":false,"appearance":0,
	"ambience":true,"ambient_volume":0.4,"south_score":"auto",
	"show_target":true,"music_volume":0.40,"sound_volume":0.75,"buzz_strength":0.6,"effects_strength":1.0,
	"grace_ms":0,"favorites":{},"favorite_sources":{},"wallpaper":"","advance":false,"link_notes":true}
var data := DEFAULTS.duplicate(true)
var dev = preload("res://dev/center.gd").new(self)
var music = preload("res://music/player.gd").new()
var preferences = preload("res://ui/preferences.gd").new(self)
var victory = preload("res://ui/victory.gd").new(self)
var teaching = preload("res://ui/teaching.gd").new(self)
var safe_rect := Rect2()
var resume_redraws := 0
var grace_cell := -1
var grace_until := 0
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
var note_strip
var digit_keys := []
var skip_guide: Button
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
			var file := FileAccess.open(path,FileAccess.READ)
			if not file or file.get_length()<4: continue
			var saved = file.get_var()
			file.close()
			if saved is Dictionary and saved.has("payload"):
				if not saved.payload is PackedByteArray or hash(saved.payload) != saved.get("check"): continue
				saved = bytes_to_var(saved.payload)
			if saved is Dictionary and saved.get("games") is Dictionary:
				recovered = path.ends_with(".bak")
				data.merge(saved,true)
				if not saved.has("ambience"): data.erase("ambience")
				break
	L.entries.merge(JSON.parse_string(FileAccess.get_file_as_string("res://data/en_progress.json")),true)
	var base_theme := Theme.new()
	base_theme.default_font = UI_FONT
	theme = base_theme
	font_bold.base_font = UI_FONT
	font_bold.variation_embolden = 0.3
	var chinese := SystemFont.new()
	chinese.font_names = PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","Noto Sans CJK SC","PingFang SC"])
	chinese.font_weight = 500
	sky_font.base_font = UI_FONT
	# In a Latin/digit-only text run Android may never select a CJK face.
	sky_font.fallbacks = [preload("res://themes/fonts/punctuation.ttf"),chinese]
	sky_font.variation_embolden = 0.35
	for node in [player,sound_note,sound_win,music]: add_child(node)
	music.setup(self)
	reload_profile(data)
	resized.connect(fit_panel)
	home()
	persist()

func today() -> String:
	return dev.date if dev.active and dev.date else Time.get_date_string_from_system()

func reload_profile(profile: Dictionary) -> void:
	if music.playing_sample: music.restore()
	last_result = {}
	reward_text = ""
	preview_key = ""
	return_game = ""
	orbit_preview = false
	data = DEFAULTS.duplicate(true)
	data.merge(profile,true)
	data.clean_cage = profile.get("clean_cage",data.clean)
	data.erase("south_hum")
	if not profile.has("ambience"): data.ambience = data.sound and profile.get("music",true)
	data.merge({"lang":"zh" if OS.get_locale_language()=="zh" else "en","music":true,
		"intro":not data.games.is_empty() or data.completed>0 or data.has("growth")})
	if not dev.active:
		data.grace_ms = 0
		data.erase("debug_grid")
		data.erase("debug_frame")
		data.erase("debug_classic")
	L.english = data.lang=="en"
	restore_selection()
	model = null
	key = ""
	proof = []
	proof_index = 0
	onboarding = false
	lesson_step = 0
	elapsed = 0
	coach.reviewing = false
	choices = {}
	preview_history = {}
	home_board = Rect2()
	growth = preload("res://progression/growth.gd").new(data,order.layouts,order.practice,today())
	skins = Kit.new(growth)
	gallery = preload("res://themes/gallery.gd").new(self,skins)
	hub = preload("res://progression/hub.gd").new(self,growth)
	games_back = home
	hub_back = home
	set_audio()

func fit_panel(initial:=false) -> void:
	if not panel or not is_inside_tree() or size.x<=0 or size.y<=0: return
	safe_rect = Rect2(Vector2.ZERO,size)
	if OS.has_feature("mobile"):
		var window := Vector2(DisplayServer.window_get_size())
		var safe := Rect2(DisplayServer.get_display_safe_area())
		if safe.has_area() and window.x>0 and window.y>0:
			for cutout in DisplayServer.get_display_cutouts():
				var hole := Rect2(cutout)
				if hole.position.y<window.y*0.18 and hole.end.y>safe.position.y:
					var bottom := safe.end.y
					safe.position.y = hole.end.y
					safe.size.y = maxf(0,bottom-safe.position.y)
			var ratio := size/window
			var clipped := safe_rect.intersection(Rect2(safe.position*ratio,safe.size*ratio))
			if clipped.has_area(): safe_rect = clipped
	if dev.active and dev.sim_top>0:
		var top: float = minf(dev.sim_top,safe_rect.size.y/3)
		safe_rect.position.y += top
		safe_rect.size.y -= top
	# Lay out a tall phone using its usable height before scaling the controls.
	# Otherwise reserving camera space can introduce a border on both sides.
	if initial and not (dev.active and dev.sim_height) and page!="pause" and safe_rect.size.y<size.y:
		var by_width := clampf(safe_rect.size.x/720.0,0.01,1.0)
		panel.size.y = clampf(safe_rect.size.y/by_width,1280,1558)
	var factor := minf(1.0,minf(safe_rect.size.x/panel.size.x,safe_rect.size.y/panel.size.y))
	panel.scale = Vector2.ONE*factor
	panel.position = safe_rect.get_center()-panel.size*factor/2
	if is_instance_valid(backdrop): backdrop.queue_redraw()

func _input(event: InputEvent) -> void:
	if dev.active: dev.log_input(event)
	if page=="hub" and hub and not dev.interacting(): hub.journal.gesture(event)
	if event is InputEventMouseButton and event.pressed and page=="play" and model:
		model.state.reading_done = true

func set_audio() -> void:
	for node in [player,sound_note,sound_win]:
		node.volume_db = linear_to_db(maxf(0.0001,data.sound_volume))
	if audio_skin==skins.id: return
	audio_skin = skins.id
	player.stream = skin_tone(audio_skin,0)
	sound_note.stream = skin_tone(audio_skin,1)
	sound_win.stream = skin_tone(audio_skin,2)

func skin_tone(k: String, kind: int) -> AudioStreamWAV:
	var root: float = Kit.META[k][7]
	var notes := [root,root*1.25,root*1.5,root*2.0]
	if k in ["north","south","arcana"]: notes = [root,root*1.5,root*2,root*2.25]
	return tone([[root],[root*1.5],notes][kind],[0.10,0.074,0.145][kind],k)

func tone(frequencies: Array, seconds: float, k: String, chord:=false) -> AudioStreamWAV:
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
			if k=="cafe": wave = (sin(phase)+0.18*sin(phase*3.01))*exp(-3.2*j/count)
			if k=="handheld": wave = signf(sin(phase))*0.52
			if k=="orbit": wave = sin(phase)*0.78+sin(phase*2.006)*0.32
			if k in ["north","south"]: wave = (wave+sin(phase*2.7)*0.4)*exp(-4.0*j/count)
			elif k in ["abyss","arcana"]: wave += 0.27*sin(phase*3.01)
			if chord: wave = (wave+sin(phase*1.25)+sin(phase*1.5)+0.5*sin(phase*2))*0.46
			samples.encode_s16((i*count+j)*2,int(wave*volume*8500))
	wav.data = samples
	return wav

func persist() -> void:
	if lab.active or coach.reviewing: return
	if model and page in ["play","hint","combinations","notes","pause","snapshots","snapshot_detail","snapshot_confirm"]: model.remember()
	var owned_before: Array = skins.owned.keys()
	skins.unlock()
	if skins.owned.size()>owned_before.size() and model and data.games.has(key):
		for k in skins.owned:
			if k in owned_before: continue
			if not model.state.has("themes_in_play"): model.state.themes_in_play = []
			model.state.themes_in_play.append(k)
	if dev.active:
		dev.save()
		return
	if preview: return
	if preload("res://dev/storage.gd").save(SAVE,data,recovered):
		recovered = false
	else:
		push_error("存档写入失败，保留原进度")

func is_story() -> bool:
	return colors.id in Kit.HOMES

func screen(name_: String, sample_id: String="") -> void:
	if sample_id.is_empty():
		skins.use(skins.current())
		set_audio()
	colors = skins.c if sample_id.is_empty() else Kit.palette(sample_id,data.appearance)
	page = name_
	grace_cell = -1
	music.scene(page)
	theme.default_font = sky_font if is_story() else UI_FONT
	font_bold.base_font = theme.default_font
	note_down_at = -1
	snapshots.down = -1
	last_cell = -1
	digit_keys.clear()
	note_strip = null
	if panel:
		remove_child(panel)
		panel.queue_free()
	panel = Control.new()
	add_child(panel)
	var height: float = dev.sim_height if dev.active and dev.sim_height else size.y
	var compact := page=="pause"
	panel.size = Vector2(720,1200 if compact else clampf(height,1280,1558))
	fit_panel(true)
	RenderingServer.set_default_clear_color(colors.bg)
	backdrop = SceneArt.new(colors,"home" if page=="peek" else page)
	backdrop.focus = data.focus and name_=="play"
	if colors.id=="south" and backdrop.page!="home" and not backdrop.focus:
		backdrop.artwork = load(preload("res://themes/jiangnan.gd").context(self).texture)
	panel.add_child(backdrop)
	if page in ["pause","delete","reset","clear_notes","snapshot_confirm"]: sheet(-1000,-1000,2720,3600,0,0,Color("11172c",0.39))
	dev.attach()

# Preserve the screen underneath a modal without keeping it interactive.
func modal_page(where: String) -> void:
	var old := panel
	panel = null
	screen(where)
	old.reparent(panel,false)
	old.position = (panel.size-old.size)/2
	old.scale = Vector2.ONE
	old.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	old.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	old.name = "BehindSheet"
	panel.move_child(old,1)
	if old.has_node("DeveloperOverlay"): old.get_node("DeveloperOverlay").hide()
	if old.has_node("BehindSheet"): old.get_node("BehindSheet").queue_free()

func enter_sheet(node: Control,distance:=36) -> void:
	if not growth.p.effects or data.effects_strength<=0 or preview: return
	var motion := node.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion.tween_property(node,"position:y",node.position.y,0.19).from(node.position.y+distance)
	motion.tween_property(node,"modulate:a",1.0,0.14).from(0.0)

func confirmation(title: String,body: String,cancel: Callable,action: Callable,confirm: String) -> void:
	var cover := sheet(43,355,634,490,32,16)
	mascot(222,197,276,181)
	label(title,396,88,36,66,588)
	label(body,494,117,28,76,568)
	btn("取消",77,692,273,cancel,92,true,29)
	btn(confirm,370,692,273,action,92,false,28)
	for child in panel.get_children().slice(cover.get_index()):
		child.position.y += (panel_height()-1200)/2
		enter_sheet(child,18)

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
	b.icon = load("res://themes/"+(glyph if "/" in glyph else "icons/"+glyph)+".svg")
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
	gallery.open(home,page=="home")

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
	if date.is_empty(): date = today()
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
	elif title.is_empty():
		# The artwork or dimmer beneath this hit area must stay visible on press.
		for state in ["pressed","hover_pressed"]:
			b.add_theme_stylebox_override(state,b.get_theme_stylebox("normal"))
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
	if data.games.has(old) and old.count("/")==1 and not data.by_size.has(int(old[0])): data.by_size[int(old[0])] = old
	if not data.has("home_size"):
		var side: int = data.get("board_size",0)
		if not side: side = [3,4,5,6,7,9][data.get("grade",1)]
		if data.games.has(old) and old.count("/")==1: side = int(old[0])
		data.home_size = side
	# Old 3×3 saves remain accessible in Ongoing.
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
	ids.sort_custom(func(a,b): return data.games[a].get("recent",0)>data.games[b].get("recent",0))
	for other in ids:
		if other.count("/")==1 and int(other[0])==n: return other
	return ""

func home(sample_id: String="") -> void:
	landing(sample_id)

func view_scene(period: String,back: Callable,album:=false,dark: Variant=null) -> void:
	screen("hub")
	backdrop.hide()
	var viewer := preload("res://themes/viewer.gd").new()
	panel.add_child(viewer)
	var night: bool = preload("res://themes/jiangnan.gd").context(self,period).night if colors.id=="south" else colors.dark
	viewer.setup(self,period,back,album,night if dark==null else dark)

func river_album(month: int,night: bool) -> void:
	var view := SkyHome.new(self)
	view.id = preview_key
	preload("res://themes/river_home.gd").new(view).album(month,night)

func switch_layout() -> void:
	if page!="home" or not is_story(): return
	for step in range(1,HOME_COUNT+1):
		if skins.apply(Kit.IDS[(data.home_layout+step)%HOME_COUNT]): break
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

func switch_pref(k: String) -> void:
	data[k] = not data[k]
	var volume: String = {"sound":"sound_volume","music":"music_volume","ambience":"ambient_volume","buzz":"buzz_strength"}.get(k,"")
	if volume and data[k] and data[volume]<=0:
		data[volume] = DEFAULTS[volume]
		set_audio()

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
	tile.skin = Kit.board_colors(colors)
	tile.prefs = data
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
	if not trial: growth.roll(today())
	screen("peek" if trial else "home",sample_id)
	if id.is_empty(): id = preview_for(data.home_size)
	var resume: bool = data.games.has(id)
	preview_key = id
	if not trial:
		return_game = "" if resume else saved_for(int(id[0]))
	var sample = preview_model(id)
	var view := SkyHome.new(self)
	view.draw_home(sample,id,resume,animate)
	if trial: gallery.home_controls()
	else:
		var arrival := preload("res://themes/arrival.gd").new()
		panel.add_child(arrival)
		arrival.setup(self,panel.get_node("ThemePalette"))
		if not arrival.active: announce()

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
	var leaving_save: bool = page=="home" and data.games.has(preview_key)
	var n: int = data.home_size
	if page=="home":
		if not preview_history.has(n): preview_history[n] = []
		var history: Array = preview_history[n]
		history.append(preview_key)
		if history.size()>20: history.pop_front()
		if colors.id=="orbit": orbit_preview = true
	choices[n] = fresh(n,preview_key)
	landing("",choices[n],true)
	if leaving_save and return_game:
		var plate := panel.get_node_or_null("GrowthPlate") as Button
		var top := int(plate.get_rect().end.y)+16 if plate else 122
		var toast := btn("上一局已保存 · 返回上局",124,top,472,restore_game,78,true,26)
		var tween := toast.create_tween()
		tween.tween_interval(2.6)
		tween.tween_callback(toast.queue_free)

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
	if model and model.n==3: home()
	else: start(fresh(model.n if model else data.home_size,key))

func practice() -> void:
	var available: Array = order.practice.filter(func(id): return id[0]!="3")
	var pool: Array = available.filter(func(id): return not data.wins.has(id) and not data.games.has(id))
	start(available.pick_random() if pool.is_empty() else pool.pick_random())

var games_back: Callable
var games_offset := 0
var return_game := ""

func open_games() -> void:
	games_back = home
	ongoing(0)

func ongoing(offset: int) -> void:
	if page=="hub" or not games_back.is_valid(): games_back = home
	screen("ongoing")
	heading(L.say("我的题库","My puzzles"),games_back)
	hub.library_header(1)
	var ids: Array = data.games.keys()
	ids.reverse()
	ids.sort_custom(func(a,b): return data.games[a].get("recent",0)>data.games[b].get("recent",0))
	games_offset = clampi(offset,0,maxi(0,(ids.size()-1)/5*5))
	if ids.is_empty():
		mascot(240,346,240,174)
		label("没有进行中的对局",555)
		menu("返回首页",758,home,true)
		return
	var depth := (panel_height()-(347 if ids.size()>5 else 237))/5
	for i in mini(5,ids.size()-games_offset):
		var id: String = ids[i+games_offset]
		var m = preview_model(id)
		var y := 190+i*depth
		sheet(39,y,642,depth-12,24,0,colors.card)
		var card := flat("",39,y,530,depth-12,start.bind(id))
		card.accessibility_name = description(id)
		var tile := Board.new()
		tile.model = m
		tile.skin = Kit.board_colors(colors)
		tile.preview_mode = true
		tile.prefs = data
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.size = Vector2.ONE*648
		tile.scale = Vector2.ONE*minf(depth-46,166)/648
		tile.position = Vector2(63,y+(depth-12-tile.scale.x*648)/2)
		panel.add_child(tile)
		var source := L.t("每日挑战") if id.count("/")==2 else L.t("普通题")
		var detail := source+" · "+L.t(LEVELS[m.n-3])+"  %d×%d" % [m.n,m.n]
		if m.n==3: detail = L.say("旧版 3×3","Legacy 3×3")
		var date: String = id.get_slice("/",2) if id.count("/")==2 else m.state.get("played","")
		var line := L.t("已填 %s") % m.progress()
		if data.timer: line += "    "+time_text(m.state.time)
		for j in 3:
			var l := label([detail,line,date][j],y+(depth-12)/2-73+j*48,47,27 if j==0 else 24,251,335)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			if j>0: l.add_theme_color_override("font_color",colors.soft)
		if data.favorites.has(growth.base(id)):
			picture("icons/saved.svg",604,y+5,32,32).modulate = colors.key
			card.accessibility_name += L.say(" 已收藏"," Saved")
		flat("",579,y+(depth-12)/2-40,85,80,confirm_delete.bind(id),"cross").accessibility_name = L.t("删除残局")
	if ids.size()<=5: return
	btn("上一页",43,panel_height()-135,211,ongoing.bind(games_offset-5)).disabled = games_offset==0
	label("%d / %d" % [games_offset/5+1,(ids.size()+4)/5],panel_height()-135,82,29,265,190)
	btn("下一页",466,panel_height()-135,211,ongoing.bind(games_offset+5)).disabled = games_offset+5>=ids.size()

func confirm_delete(id: String) -> void:
	modal_page("delete")
	confirmation(description(id),L.say("将删除本局和全部棋盘快照，无法撤销。","Delete this game and all its snapshots? This cannot be undone.") if data.games[id].get("slots",{}) else "删除这局的填数、笔记和计时？无法撤销。",ongoing.bind(games_offset),delete_game.bind(id),"确认删除")

func delete_game(id: String) -> void:
	data.games.erase(id)
	if data.last==id: data.last = ""
	if return_game==id: return_game = ""
	choices.erase(int(id[0]))
	preview_history.erase(int(id[0]))
	persist()
	ongoing(games_offset)

func restore_game() -> void:
	if data.games.has(return_game): start(return_game)
	else: home()

func start(id: String, resets:=0) -> void:
	var entering: bool = page=="home" and id==preview_key and growth.p.effects and not preview and home_board.has_area() and not data.focus and data.effects_strength>0.5
	coach.reviewing = false
	var resuming: bool = data.games.has(id)
	key = id
	last_cell = -1
	var parts := id.split("/")
	if parts.size()==2:
		var side := int(id[0])
		preview_history.erase(side)
		if side>=4: data.home_size = side
		data.by_size[side] = id
		choices.erase(side)
	model = RoundModel.new(library.get_puzzle(parts[0],int(parts[1])),data.games.get(id,{}))
	growth.roll(today())
	growth.begin(id,model.state,resets)
	data.games[id] = model.state
	data.visit = data.get("visit",0)+1
	model.state.recent = data.visit
	model.state.played = growth.today
	data.last = id
	onboarding = not data.intro and not lab.active
	lesson_step = model.state.get("teaching",0) if onboarding else 0
	persist()
	play()
	if entering and not resuming:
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

func mascot(x: int,y: int,w: int,ht: int) -> void:
	var file: String = {"cafe":"reader.svg","orbit":"stargazer.webp","handheld":"pocket.svg"}.get(colors.id,"")
	if colors.id in Kit.JOURNEYS: file = "journeys/"+colors.id+".svg"
	if file:
		var art := picture("art/"+file,x,y,w,ht)
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

func surprise() -> void:
	if data.sound: sound_note.play()
	if not growth.p.effects or data.effects_strength<=0 or panel.has_node("Surprise"): return
	var trail := Control.new()
	trail.name = "Surprise"
	trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(trail)
	for j in 5:
		var mark: Control
		if colors.id=="handheld":
			mark = sheet(594,60,16,16,2,0,[colors.key,colors.pop,colors.digit][j%3])
		else:
			mark = picture("icons/"+("paw" if colors.id=="cafe" else "star")+".svg",594,50,31,31)
			mark.modulate = colors.pop
		mark.reparent(trail,false)
		mark.modulate.a = 0.0
		var tween := mark.create_tween().set_parallel(true)
		tween.tween_property(mark,"modulate:a",1.0,0.12).set_delay(j*0.08)
		tween.tween_property(mark,"position",Vector2(468+50*j,12+18*(j%2)),0.65).set_delay(j*0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(mark,"modulate:a",0.0,0.28).set_delay(0.45+j*0.08)
	trail.create_tween().tween_interval(1.2).finished.connect(trail.queue_free)

func vibrate(ms: int) -> void:
	if data.buzz and data.buzz_strength>0 and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms,data.buzz_strength)

func toggle_focus() -> void:
	data.focus = not data.focus
	persist()
	play()

func bookmark() -> void:
	persist()
	hub.bookmark(key,play)

func finish_intro(redraw:=true) -> void:
	data.intro = true
	onboarding = false
	lesson_step = 0
	model.state.erase("teaching")
	if is_instance_valid(skip_guide): skip_guide.visible = false
	board.region_visible = false
	message.size.x = 664
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if redraw:
		persist()
		play()

func teaching_text() -> String:
	if lesson_step==0:
		return L.say("每行每列各填一次 1 到 %d。点一个空格看看。","Use 1 to %d once per row and column. Tap a blank cell.") % model.n
	var cage: Array = model.group[model.selected]
	if model.fixed(model.selected): return L.say("这是固定数。请点一个空格。","Given number. Tap a blank cell.")
	var clue: String = cage[0]
	var total := clue.left(-1)
	var rule: String = {
		"+":L.say("这 %d 格相加得 %s","These %d cells add up to %s") % [cage[1].size(),total],
		"×":L.say("这 %d 格相乘得 %s","These %d cells multiply to %s") % [cage[1].size(),total],
		"−":L.say("两数大减小得 %s","The difference is %s") % total,
		"÷":L.say("两数大除以小得 %s","Larger ÷ smaller = %s") % total
	}.get(clue.right(1),"")
	return clue+"  "+rule+L.say("。点上方数字键试填。",". Try a number above.")

func region_text() -> String:
	var cage: Array = model.group[model.selected]
	var clue: String = cage[0]
	if clue.right(1) not in ["+","×"]: return ""
	var product := clue.ends_with("×")
	var filled := PackedStringArray()
	var combined := 1 if product else 0
	for cell in cage[1]:
		var d: int = model.state["values"][cell]
		if not d: continue
		combined = combined*d if product else combined+d
		filled.append(str(d))
	var left: int = cage[1].size()-filled.size()
	var target := int(clue.left(-1))
	var op := " × " if product else " + "
	if not filled: return clue+L.say("  ·  剩余 %d 格","  ·  %d empty") % left
	var text := op.join(filled)
	if not left: return "%s    %s = %d" % [clue,text,combined]
	var need := str(target-combined)
	if product: need = str(target/combined) if target%combined==0 else "%d/%d" % [target,combined]
	return L.say("%s  ·  已填 %s  ·  剩 %d 格  ·  还需%s %s","%s  ·  %s  ·  %d left  ·  need %s %s") % [clue,text,left,op.strip_edges(),need]

var target_label: Label
var target_fade: Tween

func target_text() -> String:
	if model.fixed(model.selected):
		return L.say("固定数字  %d","Given  %d") % model.state["values"][model.selected]
	var clue: String = model.group[model.selected][0]
	var op := clue.right(1)
	var names := {"+":L.say("加法","Add"),"−":L.say("减法","Subtract"),"×":L.say("乘法","Multiply"),"÷":L.say("除法","Divide")}
	return L.say("目标 %s     %s %s","Target %s     %s %s") % [clue.left(-1),op,names.get(op,"")]

func update_target() -> void:
	if not is_instance_valid(target_label): return
	var next := target_text()
	if target_label.text==next: return
	if target_fade: target_fade.kill()
	if target_label.text and growth.p.effects and data.effects_strength and not preview:
		target_fade = target_label.create_tween()
		target_fade.tween_property(target_label,"modulate:a",1.0,0.14).from(0.52)
	target_label.text = next

func game_header(where: String) -> int:
	screen(where)
	var hint_inset := 40+clampi(1330-panel_height(),0,12) if where=="hint" else 0
	var top := SceneArt.board_top(panel.size.y)-hint_inset
	var compact := clampi(1310-panel_height(),0,14) if where=="hint" else 0
	var u := float(top)/176.0
	var show: bool = where=="play" and data.show_target
	target_label = null
	var row := int(42*u) if show else int(47*u)
	var close := leave if where=="play" else play
	if where=="hint": close = close_hint
	flat("",18,row-31,92,62,close,"left",25,42)
	if not coach.reviewing: flat("",610,row-31,92,62,pause_game,"pause",25,40)
	label(description(key),row-34,68,32 if key.count("/")==1 else 23,112,496)
	var plain: bool = data.focus and where=="play"
	var interactive: bool = where=="play" and not lab.active
	var mid := int(88*u) if show else int(105*u)
	clock = label("",mid-23 if interactive else mid-29,58,24,175,370)
	update_clock()
	if interactive:
		var focus_title := L.say("退出专注","Show UI") if plain else L.say("专注","Focus")
		flat(focus_title,24,mid-18,146,54,toggle_focus,"focus",23,28)
		var saved: bool = data.favorites.has(growth.base(key))
		var title := L.say("已收藏","Saved") if saved else L.say("收藏","Save")
		if model.n!=3: flat(title,550,mid-18,146,54,bookmark,"saved" if saved else "bookmark",23,27)
	if show:
		target_label = label("",top-67,52,32,144,432)
		target_label.add_theme_font_override("font",font_bold)
		target_label.add_theme_color_override("font_color",colors.key)
	elif not plain and where!="hint":
		if colors.id in Kit.JOURNEYS: mascot(494,top-65,92,60)
		if colors.id=="cafe": mascot(474,top-64,119,55)
		if colors.id=="orbit": mascot(517,top-72,67,67)
	sheet(24,top-12,672,672,18,0 if plain else 9,Kit.board_colors(colors).card).name = "BoardMat"
	board = Board.new()
	board.model = model
	if coach.reviewing:
		var replay = preview_model(key)
		replay.state["values"] = model.state.review["values"].duplicate()
		if model.state.review.has("notes"): replay.state.notes = model.state.review.notes.duplicate()
		board.model = replay
		clock.text = L.t("回看")
	board.mode = data.mode
	board.skin = Kit.board_colors(colors)
	board.prefs = data
	board.region_visible = where=="combinations"
	board.typeface = growth.p.font
	board.trail = growth.enabled(25) and growth.p.effects and data.effects_strength>0
	board.glow = growth.enabled(40)
	board.position = Vector2(36,top)
	board.size = Vector2.ONE*648
	if where=="hint":
		board.coordinates = true
		var mat: Panel = panel.get_node("BoardMat")
		mat.size -= Vector2.ONE*compact
		mat.position.x += compact/2.0
		board.position += Vector2(32+compact/2.0,32)
		board.scale = Vector2.ONE*(616-compact)/648.0
	panel.add_child(board)
	return SceneArt.deck_top(panel.size.y)+6-hint_inset-compact

func play() -> void:
	if data.mode == 0: growth.assist(model.state,"即时纠错")
	var base := game_header("play")
	var u := (panel.size.y-base)/317.0
	board.slide_select = true
	board.picked.connect(pick)
	var y := base+int(33*u)
	var tools := 3 if lab.active else 4
	var width_tool := 676/tools
	for i in tools:
		var kind := 3 if tools==3 and i==2 else i
		var act: Callable = [fill_notes,combinations,snapshots.open,check_or_finish][kind]
		var x := 22+i*width_tool
		var tool := flat(["自动笔记","区域组合",L.say("快照","Snap"),"检查"][kind],x,y-36,width_tool,72,act,["wand","grid","","check"][kind],25,28)
		if data.focus: tool.modulate.a = 0.78
		if kind==0:
			tool.button_down.connect(func(): note_down_at = Time.get_ticks_msec())
			tool.button_up.connect(func(): note_down_at = -1)
			tool.tooltip_text = L.t("长按管理笔记")
		elif kind==2:
			tool.button_down.connect(func(): snapshots.down = Time.get_ticks_msec())
			tool.button_up.connect(func(): snapshots.down = -1)
			tool.tooltip_text = L.say("长按快速保存","Hold to save a snapshot")
			icon(tool,"insignia/layers",28)
			tint_icon(tool,colors.ink)
			for k in snapshots.count(): sheet(x+71+12*k,y+23,7,7,4,0,colors.pop)
		elif kind==3:
			finish_button = tool
			finish_button.pivot_offset = tool.size/2
			can_finish = false
		if i: sheet(x,y-13,2,26,0,0,colors.edge)
	y = base+int(101*u)
	var actions := [history.bind(true),history.bind(false),input_digit.bind(0),toggle_pen,hint]
	for i in 5:
		var x := 26+i*134
		var b := flat("",x,y-49,128,101,actions[i])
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
		var key_btn := btn(str(i+1),left+7+i*width,base+int(159*u),width-14,input_digit.bind(i+1),int(73*u),true,48)
		digit_keys.append(key_btn)
	note_strip = preload("res://ui/note_strip.gd").new(self)
	note_strip.position = Vector2(left,digit_keys[0].position.y)
	note_strip.size = Vector2(width*model.n,digit_keys[0].size.y)
	panel.add_child(note_strip)
	var footer := base+int(234*u)
	var show_teaching: bool = onboarding and not lab.active
	var room := panel_height()-footer-5
	message = label("",footer,room,23 if show_teaching else 24,28,493 if show_teaching else 664)
	if show_teaching:
		skip_guide = flat(L.say("跳过引导","Skip guide"),530,footer,170,room,finish_intro,"",24)
		message.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	message.add_theme_color_override("font_color",colors.soft)
	if lab.active: lab.controls(base)
	refresh()
	if onboarding and not lab.active and not dev.active:
		teaching.open()

func bottom_card(base: int,title: String,glyph: String,back: Callable) -> int:
	var y := base-4
	sheet(24,y,672,panel.size.y-y-22,28,10).name = "BottomCard"
	if page!="hint": animate_card.call_deferred(panel)
	picture("icons/"+glyph+".svg",57,y+27,38,38).modulate = colors.key
	var header_width := 415 if page=="hint" and lab.active and OS.is_debug_build() else 488
	var fs := 30
	while fs>20 and theme.default_font.get_string_size(L.t(title),0,-1,fs).x>header_width: fs -= 1
	var header := label(title,y+10,70,fs,108,header_width)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if colors.id=="cafe":
		sheet(119,y-8,102,19,4,0,Color("edb966",0.76)).rotation = -0.07
	elif colors.id=="handheld":
		for j in 3: sheet(56+j*15,y-5,11,11,2,0,[colors.pop,colors.key,colors.digit][j])
	header.add_theme_color_override("font_color",colors.key)
	flat("",600,y+3,84,76,back,"cross").accessibility_name = L.say("关闭","Close")
	return y

func animate_card(parent: Control) -> void:
	if parent!=panel or not is_instance_valid(parent) or not panel.has_node("BottomCard"): return
	for node in panel.get_children().slice(panel.get_node("BottomCard").get_index()):
		if node.name!="DeveloperOverlay": enter_sheet(node,26)

func hint_text(text_: String) -> RichTextLabel:
	var body := RichTextLabel.new()
	body.name = "HintText"
	body.fit_content = true
	body.scroll_active = false
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_theme_color_override("default_color",colors.ink)
	body.add_theme_font_size_override("normal_font_size",27)
	body.add_theme_font_override("normal_font",theme.default_font)
	body.add_theme_constant_override("line_separation",6)
	body.meta_underlined = true
	body.meta_clicked.connect(board.point_to)
	var n: int = board.model.n
	for k in n:
		var col_name := String.chr(65+k)
		if (col_name+" 列") in text_ or ("column "+col_name) in text_:
			board.named_axes.append(k)
		if ("第 %d 行" % (k+1)) in text_ or ("row %d" % (k+1)) in text_:
			board.named_axes.append(n+k)
	var ref := RegEx.create_from_string("(?<![A-Za-z0-9])([A-I])([1-9])(?![A-Za-z0-9])")
	var pos := 0
	for hit in ref.search_all(text_):
		var col := hit.get_string(1).unicode_at(0)-65
		var row := int(hit.get_string(2))-1
		if col>=n or row>=n: continue
		var index := row*n+col
		if not board.coordinate_links.has(index): board.coordinate_links.append(index)
		body.add_text(text_.substr(pos,hit.get_start()-pos))
		body.push_meta(index)
		body.push_color(colors.key.lerp(colors.ink,.23))
		body.add_text(hit.get_string())
		body.pop()
		body.pop()
		pos = hit.get_end()
	body.add_text(text_.substr(pos))
	board.show_hint_marks(growth.p.effects and data.effects_strength>0)
	return body

func reading(text_: String,y: int,height: int,scroll_gap:=0) -> void:
	var area := ScrollContainer.new()
	area.position = Vector2(59,y)
	area.size = Vector2(606+scroll_gap,height)
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	area.scroll_deadzone = 8
	panel.add_child(area)
	var body: Control
	if page=="hint":
		body = hint_text(text_)
	else:
		var plain := Label.new()
		plain.text = text_
		plain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		plain.add_theme_color_override("font_color",colors.ink)
		plain.add_theme_font_size_override("font_size",27)
		plain.add_theme_constant_override("line_spacing",6)
		plain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body = plain
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size.x = 580
	if scroll_gap:
		var inset := MarginContainer.new()
		inset.mouse_filter = Control.MOUSE_FILTER_PASS
		inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inset.add_theme_constant_override("margin_right",scroll_gap)
		area.add_child(inset)
		inset.add_child(body)
	else:
		area.add_child(body)
	if page=="hint":
		# Keep the same cell under the reader's eye on every page of a proof.
		var rich := body as RichTextLabel
		if rich.get_content_height()>height:
			rich.add_theme_font_size_override("normal_font_size",25)
			rich.add_theme_constant_override("line_separation",3)
		if rich.get_content_height()>height:
			area.size.x = 573
			var arrow := picture("icons/down.svg",636,area.position.y+area.size.y-34,26,26)
			arrow.modulate = colors.key
			var scroll := area.get_v_scroll_bar()
			scroll.value_changed.connect(func(value): arrow.visible = value+scroll.page<scroll.max_value-1)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo: return
	var code: int = event.keycode
	if get_viewport().gui_get_focus_owner() is LineEdit: return
	if code==KEY_ESCAPE and dev.back(): return
	if dev.interacting() or page=="finishing": return
	if code==KEY_ESCAPE and page in ["snapshots","snapshot_detail","snapshot_confirm"]:
		snapshots.back()
		return
	if code==KEY_ESCAPE and page=="preview_end":
		victory.close_preview()
		return
	if code==KEY_ESCAPE and page in ["comfort","guide","songbook"]:
		settings(preferences.paused)
		return
	if code==KEY_ESCAPE and page=="teaching":
		teaching.close()
		return
	if code==KEY_ESCAPE and page=="credits":
		preferences.credits.back()
		return
	if code==KEY_ESCAPE and page=="hub":
		hub_back.call()
		return
	if code==KEY_ESCAPE and page in ["gallery","try_skin","peek"]:
		gallery.back()
		return
	if code==KEY_ESCAPE and page=="result_info":
		back_from_result()
		return
	if page=="lab" and code==KEY_ESCAPE: lab.exit()
	elif page=="lab_menu" and code==KEY_ESCAPE: lab.list_cases()
	elif page=="report" and code==KEY_ESCAPE: coach.back_to_step()
	elif page=="reset" and code==KEY_ESCAPE: pause_game()
	elif page=="hint" and code==KEY_ESCAPE: close_hint()
	elif page=="clear_notes" and code==KEY_ESCAPE: note_menu()
	elif page in ["pause","notes","combinations"] and code==KEY_ESCAPE: play()
	elif page=="play":
		if code>=KEY_1 and code<KEY_1+model.n: input_digit(code-KEY_0)
		elif code>=KEY_KP_1 and code<KEY_KP_1+model.n: input_digit(code-KEY_KP_1+1)
		elif code in [KEY_BACKSPACE,KEY_DELETE]: input_digit(0)
		elif code==KEY_N: toggle_pen()
		elif code==KEY_Z: history(true)
		elif code==KEY_Y: history(false)
		elif code==KEY_ESCAPE: pause_game()
		elif code in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
			grace_cell = -1
			var delta: int = {KEY_UP:-model.n,KEY_DOWN:model.n,KEY_LEFT:-1,KEY_RIGHT:1}[code]
			model.select_cell(posmod(model.selected+delta,model.n*model.n))
			model.state.reading_done = true
			if onboarding and not model.fixed(model.selected):
				lesson_step = 1
				model.state.teaching = 1
			refresh()

func refresh(msg: String="") -> void:
	update_target()
	undo.disabled = model.state.past.is_empty()
	redo.disabled = model.state.future.is_empty()
	for b in [undo,redo,pen]:
		var paint: Color = colors.onkey if b==pen and model.pencil else colors.ink
		if b.disabled: paint.a = 0.35
		b.get_meta("picture").modulate = paint
		b.get_meta("caption").add_theme_color_override("font_color",paint)
		if b.disabled: b.add_theme_stylebox_override("disabled",StyleBoxEmpty.new())
	style_button(pen,model.pencil,not model.pencil)
	note_strip.visible = model.pencil
	note_strip.reset()
	paint_digits()
	if onboarding and not lab.active:
		board.region_visible = lesson_step>0
		if not msg: msg = teaching_text()
	var prompt := finish_prompt()
	if not msg: msg = prompt
	message.text = msg
	if msg.is_empty() and data.region: message.text = region_text()
	if not message.text and not data.focus:
		message.text = L.say("滑过数字可批量增删笔记，滑出键盘取消。","Swipe digits to add or remove notes. Slide off to cancel.") if model.pencil else L.say("滑动选格，双击空格切换笔记。","Slide to select. Double-tap a blank for notes.")
	board.queue_redraw()
	update_clock()

func paint_digits() -> void:
	var notes: int = board.draft_notes if board.draft_notes>=0 else model.visible_notes(model.selected,data.link_notes)
	for i in digit_keys.size():
		var digit: Button = digit_keys[i]
		style_button(digit,not model.pencil)
		if model.pencil and notes & (2<<i):
			var box := Kit.box(colors.peer,colors.radius,colors.key,4)
			digit.add_theme_stylebox_override("normal",box)
			digit.add_theme_stylebox_override("hover",box)
			digit.add_theme_color_override("font_color",colors.key)

func update_clock() -> void:
	if lab.active and page=="play": return
	if data.focus and page in ["play","combinations","notes","hint"]:
		clock.text = ""
		return
	var fields := PackedStringArray()
	if data.mode==0: fields.append(L.t("失误 %d") % model.state.errors)
	if data.timer: fields.append(time_text(model.state.time))
	fields.append(L.t("提示 %d") % model.state.hints)
	clock.text = ("  ·  " if fields.size()>2 else "     ·     ").join(fields)

func pick(i: int) -> void:
	grace_cell = -1
	model.select_cell(i)
	model.state.reading_done = true
	if onboarding and not model.fixed(i):
		lesson_step = 1
		model.state.teaching = 1
	if board.did_slide: last_cell = -1
	var now := Time.get_ticks_msec()
	if last_cell==i and now-last_touch<300 and not model.fixed(i) and model.state["values"][i]==0:
		toggle_pen()
		last_cell = -1
		return
	last_cell = -1 if board.did_slide else i
	last_touch = now
	refresh(L.t("固定数字不可修改") if model.fixed(i) else "")

func toggle_pen() -> void:
	grace_cell = -1
	model.pencil = not model.pencil
	var explain_note: bool = model.pencil and not data.get("pen_seen",false) and not lab.active
	if explain_note: data.pen_seen = true
	refresh(L.say("点数字记下候选，再点一次取消。笔记不计错。","Tap a digit to note it. Tap again to remove. Notes never count as errors.") if explain_note else "")

func commit_notes(bits: int) -> void:
	grace_cell = -1
	model.state.reading_done = true
	if lab.active: proof = []
	model.state.pencil_used = true
	growth.event("note",model.state)
	model.toggle_notes(bits)
	if data.sound: sound_note.play()
	vibrate(30)
	changed()

func input_digit(d: int) -> void:
	if page!="play": return
	model.state.reading_done = true
	if lab.active: proof = []
	if model.fixed(model.selected):
		refresh(L.t("固定数字不可修改"))
		return
	if model.pencil and d and model.state["values"][model.selected]:
		refresh(L.t("请先擦除数字，再做笔记"))
		return
	if d and model.pencil and data.link_notes and not (model.filtered.get(model.selected,-1) & (1<<d)):
		refresh(L.say("该候选数已被组合排除，可在区域组合中恢复。","Restore the crossed-out combination to use this note."))
		return
	if d and model.pencil:
		commit_notes(1<<d)
		return
	if d and d == model.answer[model.selected]:
		growth.event("digit",model.state)
	if d and not model.pencil and d!=model.state["values"][model.selected]:
		model.state.inputs = model.state.get("inputs",0)+1
	# Grace is only available in isolated DEV sessions. A later action keeps the error.
	var grace: bool = dev.active and data.grace_ms>0 and data.mode!=0 and not data.advance and not model.pencil
	var now := Time.get_ticks_msec()
	if grace and grace_cell==model.selected and now<=grace_until and (not d or d==model.answer[model.selected]):
		model.state.errors = maxi(0,model.state.errors-1)
	grace_cell = -1
	var before: int = model.state.errors
	model.enter(d,data.clean,data.clean_cage)
	if grace and model.state.errors>before:
		grace_cell = model.selected
		grace_until = now+data.grace_ms
	if onboarding and d and not model.pencil and not lab.active: finish_intro(false)
	if d and growth.p.effects and not model.pencil and not data.focus:
		board.pulse(model.selected)
	if data.sound:
		if model.pencil or d==0: sound_note.play()
		else: player.play()
	if d and data.advance and not model.pencil:
		model.selected = model.next_blank()
	vibrate(30)
	changed()

func history(backward: bool) -> void:
	grace_cell = -1
	if lab.active: proof = []
	var prev: Array = model.state["values"].duplicate()
	model.history(backward)
	if backward:
		for i in prev.size():
			if prev[i] and prev[i] != model.answer[i] and prev[i] != model.state["values"][i]:
				growth.event("undo",model.state)
	changed()
	if backward and page=="play" and not data.get("undo_seen",false) and not lab.active:
		data.undo_seen = true
		refresh(L.say("撤销可恢复上一步，不会清除已有的错填记录。","Undo restores your last move. Recorded mistakes still count."))

var snapshots = preload("res://ui/snapshots.gd").new(self)
var note_down_at := -1
var finish_button: Button
var can_finish := false

func finish_prompt() -> String:
	var moves: Dictionary = {} if lab.active or onboarding else model.last_singles()
	var ready_to_fill := not moves.is_empty()
	if can_finish!=ready_to_fill:
		can_finish = ready_to_fill
		finish_button.text = L.say("一键收尾","Finish") if can_finish else L.t("检查")
		style_button(finish_button,can_finish,not can_finish)
		icon(finish_button,"star" if can_finish else "check",27)
		if can_finish and growth.p.effects and data.effects_strength>0:
			var t := finish_button.create_tween().set_trans(Tween.TRANS_SINE)
			t.tween_property(finish_button,"scale",Vector2.ONE*1.05,0.25)
			t.tween_property(finish_button,"scale",Vector2.ONE,0.32)
	if not can_finish: return ""
	return L.say("剩余 %d 格均可确定，点「一键收尾」填完。","All %d blanks are determined. Tap Finish to fill them.") % moves.size()

func check_or_finish() -> void:
	if not can_finish:
		check()
		return
	var moves: Dictionary = model.last_singles()
	if moves.is_empty() or page!="play": return
	page = "finishing"
	panel.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	panel.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	message.text = ""
	# Animate a copy so a background save can never capture a partial finish.
	if growth.p.effects and data.effects_strength>0:
		board.model = preview_model(key)
		var t := panel.create_tween()
		for i in moves:
			t.tween_callback(reveal_single.bind(i,moves[i]))
			t.tween_interval(0.096)
		t.tween_callback(complete_singles)
	else: complete_singles()

func reveal_single(i: int,d: int) -> void:
	if page!="finishing": return
	board.model.state["values"][i] = d
	board.model.selected = i
	board.model.state.notes[i] = 0
	board.queue_redraw()
	if data.sound:
		var ch := AudioStreamPlayer.new()
		panel.add_child(ch)
		ch.stream = sound_note.stream
		ch.volume_db = sound_note.volume_db-5
		ch.pitch_scale = pow(2.0,(model.state["values"].count(0)-board.model.state["values"].count(0)-1)/12.0)
		ch.play()

func complete_singles() -> void:
	if page!="finishing": return
	var moves: Dictionary = model.last_singles()
	for i in moves:
		model.selected = i
		model.state["values"][i] = moves[i]
		model.state.notes[i] = 0
		model.state.automatic[i] = 0
	board.model = model
	page = "play"
	changed()


func note_menu() -> void:
	var y := bottom_card(game_header("notes"),"笔记管理","wand",play)
	var unit := (panel_height()-y-151)/2
	var help := L.say("补充时会保留手动修改或清空过的格子。","Filling skips cells you edited or erased.")
	label(help,y+74,40,22,43,634).add_theme_color_override("font_color",colors.soft)
	btn("补充空白笔记",58,y+118,294,fill_notes,unit-10,true,26)
	btn("重新生成全部笔记",368,y+118,294,ask_rebuild,unit-10,false,26)
	btn("清空自动笔记",58,y+118+unit,294,ask_clear.bind(false),unit-10,false,26)
	btn("清空全部笔记",368,y+118+unit,294,ask_clear.bind(true),unit-10,false,26)

func ask_rebuild() -> void:
	modal_page("clear_notes")
	confirmation("重新生成全部笔记",
		L.say("将覆盖手写笔记，可能补回手动删除的数字。提示已排除的数字不会补回。可撤销。",
			"Replaces handwritten notes and may restore digits you removed. Hint exclusions stay. You can undo this."),
		note_menu,fill_notes.bind(true),L.say("确认重新生成","Rebuild"))

func ask_clear(all_notes: bool) -> void:
	modal_page("clear_notes")
	confirmation("清空全部笔记" if all_notes else "清空自动笔记",
		L.say("将移除全部手写和自动笔记，可撤销。","Remove all notes? You can undo this.") if all_notes else L.say("手写笔记将保留，本次清理可撤销。","Keep handwritten notes and remove automatic ones? You can undo this."),
		note_menu,delete_notes.bind(all_notes),L.say("确认清空","Clear"))

func delete_notes(all_notes: bool) -> void:
	model.clear_notes(all_notes)
	persist()
	play()
	refresh(L.t("笔记已清理，可撤销。"))

func fill_notes(rebuild:=false) -> void:
	grace_cell = -1
	var counts: Dictionary = model.auto_notes(rebuild)
	var gaps: Dictionary = model.note_gaps()
	growth.assist(model.state,"自动笔记")
	model.state.pencil_used = true
	if page in ["notes","clear_notes"]: play()
	persist()
	var msg := L.say("无需更新笔记","Notes are up to date")
	if counts.updated:
		msg = L.say("已更新 %d 格","Updated %d cells") % counts.updated
		if rebuild: msg = L.say("已重建 %d 格笔记，可撤销","Rebuilt %d cells · Undo available") % counts.updated
	if counts.kept: msg += L.say("，你改过的 %d 格已保留"," · Kept %d edited cells") % counts.kept
	if gaps.protected: msg += L.say("，%d 格保留了你清空的笔记"," · %d cells kept empty by your edits") % gaps.protected
	if gaps.excluded: msg += L.say("，%d 格有主动排除"," · %d cells have exclusions") % gaps.excluded
	if gaps.linked: msg += L.say("，%d 格被区域组合联动隐藏"," · %d cells are hidden by combinations") % gaps.linked
	if gaps.empty: msg += L.say("，%d 格暂无可证明候选，请检查错填"," · %d cells have no proven candidate. Check entries") % gaps.empty
	refresh(msg)

func combinations() -> void:
	growth.assist(model.state,"区域组合")
	growth.event("combo",model.state)
	persist()
	var cage: Array = model.group[model.selected]
	var unique: Array = model.combinations_for(model.selected).keys()
	var base := game_header("combinations")
	var y := bottom_card(base,L.t("区域 %s   ·   %d 种组合") % [cage[0],unique.size()],"grid",play)
	if unique.is_empty():
		reading(L.t("没有可行组合，请检查已填数字。"),y+103,int(panel.size.y)-y-161)
		return
	var group_id: int = cage[1][0]
	var info := label("",y+79,53,22,46,433)
	info.name = "ComboInfo"
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var restore := flat(L.say("恢复全部","Restore all"),487,y+77,183,57,mark_combo.bind(group_id,""),"",23)
	restore.name = "ComboRestore"
	var sc := ScrollContainer.new()
	sc.position = Vector2(48,y+144)
	sc.size = Vector2(624,panel_height()-y-195)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(sc)
	var content := Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	content.custom_minimum_size = Vector2(612,ceil(unique.size()/3.0)*81)
	sc.add_child(content)
	for j in unique.size():
		var b := btn(unique[j],6+j%3*202,j/3*81,193,mark_combo.bind(group_id,unique[j]),70,false,26)
		b.set_meta("combination",unique[j])
		b.reparent(content,false)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		var strike := ColorRect.new()
		strike.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strike.size = Vector2(130,4)
		strike.position = Vector2(31,34)
		strike.color = colors.error
		b.add_child(strike)
		b.set_meta("strike",strike)
	update_combos(group_id)

func update_combos(i: int) -> void:
	var marks: Array = model.state.strikes.get(i,[])
	var left := 0
	for b in panel.find_children("*","Button",true,false):
		if not b.has_meta("combination"): continue
		var marked: bool = b.get_meta("combination") in marks
		paint_combo(b,marked)
		if not marked: left += 1
	var info := panel.get_node("ComboInfo") as Label
	info.text = L.say("已全部划掉，请检查排除结果","All crossed out. Check your choices.") if not left else L.t("点组合可划掉，再点恢复")
	info.add_theme_color_override("font_color",colors.soft if left else colors.error)
	panel.get_node("ComboRestore").disabled = marks.is_empty()

func paint_combo(b: Button, crossed: bool) -> void:
	b.modulate.a = 0.58 if crossed else 1.0
	b.get_meta("strike").visible = crossed

func mark_combo(i: int,text: String) -> void:
	var before := {}
	for cell in model.group[i][1]: before[cell] = model.visible_notes(cell,data.link_notes)
	model.strike(i,text)
	update_combos(i)
	board.animate_notes(before,growth.p.effects and data.effects_strength>0)
	persist()

func hint() -> void:
	grace_cell = -1
	model.state.reading_done = true
	coach.begin()

func show_hint(stage: int,index:=0) -> void:
	coach.show_level(stage,index)

func close_hint() -> void:
	if coach.frame_index>0: coach.render(coach.frame_index-1)
	else: coach.close()

func apply_hint() -> void:
	if coach.reviewing or page!="hint": return
	var s: Dictionary = proof[proof_index]
	var last_frame: bool = coach.stage==3 and s.get("live",false) and coach.frame_index>=0 and coach.frame_index==coach.pages.size()-1
	if coach.stage!=4 and not last_frame: return
	if s.get("live",false) and not s.result:
		if s.technique!="stalled": coach.apply_changes(s)
		return
	model.selected = s.target
	model.pencil = false
	play()
	input_digit(s.result)

func check() -> void:
	if growth.star_reasons(model.state).is_empty():
		var y := bottom_card(game_header("combinations"),"检查","check",play)
		board.mode = 2
		label("核对答案会影响独立解题星。",y+103,90,28)
		btn("取消",61,y+234,260,play,92)
		btn("确认检查",338,y+234,316,confirm_check,92,true)
		return
	confirm_check()

func confirm_check() -> void:
	grace_cell = -1
	if page!="play": play()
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
	# Android can resume before its surface is ready. In low-power mode request
	# fresh frames even on static screens such as the pause menu.
	if resume_redraws>0 and size.x>0 and size.y>0:
		fit_panel()
		panel.queue_redraw()
		resume_redraws -= 1
	if snapshots.down>=0 and page=="play" and Time.get_ticks_msec()-snapshots.down>=480:
		snapshots.quick()
	if note_down_at>=0 and page=="play" and Time.get_ticks_msec()-note_down_at>=480:
		note_menu()
	if page in ["play","combinations","hint","notes","snapshots","snapshot_detail","snapshot_confirm"] and not coach.reviewing:
		if dev.interacting() or (onboarding and not model.state.get("reading_done",false)): return
		var previous := int(model.state.time)
		model.state.time += delta
		growth.p.seconds += delta
		elapsed += delta
		if previous != int(model.state.time) and page not in ["snapshot_detail","snapshot_confirm"]:
			update_clock()
		if elapsed >= 10:
			elapsed = 0
			persist()

func leave() -> void:
	if lab.active:
		lab.list_cases()
		return
	persist()
	home()

func pause_game() -> void:
	if lab.active:
		lab.menu()
		return
	if coach.reviewing:
		coach.close()
		return
	persist()
	screen("pause")
	sheet(43,244,634,845,32,16)
	mascot(190,55,340,218)
	label("已暂停",284,90,51)
	label(description(key),390,62,29)
	label(time_text(model.state.time) if data.timer else "休闲",460,80,53).add_theme_color_override("font_color",colors.key)
	var reasons: Array = growth.star_reasons(model.state)
	label(L.t("保留独立解题资格") if reasons.is_empty() else L.t("已辅助  ")+", ".join(reasons.map(L.t)),554,89,24,71,578)
	btn("继续游戏",87,675,546,play,100,true,34)
	icon(btn("重开",87,803,261,confirm_reset,91),"swap")
	icon(btn("设置",371,803,262,settings.bind(true),91),"settings")
	flat("返回首页",130,933,460,90,home,"home")

func confirm_reset() -> void:
	screen("reset")
	confirmation("重开",L.say("将清空数字、笔记和本局快照，并重置计时。","Clear digits, notes and snapshots and reset the timer?") if snapshots.slots() else "清空本局的数字与笔记并重置计时？",pause_game,reset,"确认重开")

func reset() -> void:
	data.games.erase(key)
	start(key,model.state.resets+1)

var last_result := {}
var reward_text := ""

func win() -> void:
	if page=="win": return
	if lab.active:
		lab.menu()
		return
	var owned: Array = skins.owned.keys()
	var settled: Dictionary = growth.settle(key,model.state,today())
	if settled.is_empty(): return
	model.state.erase("slots")
	last_result = settled
	skins.unlock()
	last_result.unlocked = skins.owned.keys().filter(func(k): return not k in owned)
	for k in model.state.get("themes_in_play",[]):
		if k in Kit.IDS and not k in last_result.unlocked: last_result.unlocked.append(k)
	last_result.award_count = growth.notices.size()
	reward_text = L.t("奖励明细\n")+"\n".join(growth.notices) if growth.notices else L.t("已记录本局成绩")
	growth.notices.clear()
	persist()
	results(true)

func results(first:=false) -> void:
	victory.show_result(first)

func back_from_result() -> void:
	if panel.get_meta("back_to_details",false): victory.details()
	else: results()

func preview_finish(theme_id: String,back: Callable,stars:=3,scenario:="",speed:=1.0) -> void:
	victory.preview(theme_id,back,stars,scenario,speed)

func settings(paused:=false) -> void:
	preferences.open(paused)

func toggle(k: String,paused: bool) -> void:
	if k=="mode": data.mode = (data.mode+1)%3
	elif k=="appearance": data.appearance = (data.appearance+1)%3
	else: switch_pref(k)
	persist()
	settings(paused)

func language(paused:=false) -> void:
	L.english = not L.english
	data.lang = "en" if L.english else "zh"
	persist()
	if page=="guide": guide()
	else: settings(paused)

func guide() -> void:
	preferences.guide()

func stats() -> void:
	hub.stats()

func _pause_if_playing() -> void:
	if is_inside_tree() and page in ["play","combinations","hint","notes"]: pause_game()

func _notification(what: int) -> void:
	if not dev or not is_node_ready(): return
	if dev.active: dev.notify(what)
	if preview: return
	if what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN]:
		music.suspend(false)
		resume_redraws = 3
		if data.appearance==2:
			if page=="home": home()
			elif page=="pause": pause_game()
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_WM_CLOSE_REQUEST]:
		if page=="play" and note_strip: note_strip.reset()
		note_down_at = -1
		snapshots.down = -1
		if page=="finishing": complete_singles()
		music.suspend(true)
		for channel in [player,sound_note,sound_win]: channel.stop()
		if page in ["snapshots","snapshot_detail","snapshot_confirm"]: persist()
		if page in ["play","combinations","hint","notes"]:
			persist()
			_pause_if_playing.call_deferred()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if page=="finishing" or dev.back(): return
		match page:
			"lab": lab.exit()
			"lab_menu": lab.list_cases()
			"report": coach.back_to_step()
			"peek": gallery.back()
			"gallery","try_skin": gallery.back()
			"hub": hub_back.call()
			"home": get_tree().quit()
			"preview_end": victory.close_preview()
			"result_info": back_from_result()
			"play": leave()
			"reset": pause_game()
			"clear_notes": note_menu()
			"snapshots","snapshot_detail","snapshot_confirm": snapshots.back()
			"stats": hub.profile()
			"ongoing": games_back.call()
			"delete": ongoing(games_offset)
			"pause","combinations","notes": play()
			"hint": close_hint()
			"comfort","guide","songbook": settings(preferences.paused)
			"credits": preferences.credits.back()
			"options": pause_game()
			_: home()
