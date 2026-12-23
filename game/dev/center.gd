extends RefCounted

const L = preload("res://locale.gd")
const Fixtures = preload("res://dev/fixtures.gd")
const Overlay = preload("res://dev/overlay.gd")
const Store = preload("res://dev/storage.gd")
const Backup = preload("res://dev/backups.gd")
const SAVE := "user://dev_progress.dat"
const REPORT := "user://dev_tests.json"
const QUICK := ["first","compare","last","multiple"]
const ORIGINAL := ["data","growth","hub","skins","gallery","model","key","proof","proof_index","elapsed",
	"locked","last_result","reward_text","preview_history","preview_key","choices","home_board","onboarding",
	"lesson_step","recovered","hub_back","games_back","games_offset","return_game","orbit_preview"]
var h
var backup
var fixtures
var active := false
var date := ""
var hour := -1
var season := 0
var coach_state := {}
var lab_state := {}
var sim_height := 0
var sim_top := 0
var show_bounds := false
var hidden_until := 0
var dock := Vector2.INF
var touch := Vector2(-1,-1)
var overlay
var status := ""
var scene := ""
var puzzle := Fixtures.SAMPLE
var meta := {"recent":[],"favorites":[],"reports":{}}
var original := {}
var reviews := {}
var back_paused := false
var running := false
var recovered := false
var memory := {}
var previous := {}
var history := []
var tab := 0
var offsets := {}
var ui

func _init(host) -> void:
	h = host
	backup = Backup.new(h)
	fixtures = Fixtures.new(h)
	ui = preload("res://dev/menu.gd").new(h)

func backups(back_to: Callable) -> void:
	backup.open(back_to)

func interacting() -> bool:
	return active and is_instance_valid(overlay) and overlay.is_inside_tree() and is_instance_valid(overlay.popup)

func back() -> bool:
	if h.page=="backups":
		backup.back()
		return true
	if not active: return false
	if is_instance_valid(overlay) and overlay.is_inside_tree() and overlay.collapse(): return true
	if h.page=="dev":
		if h.panel.get_meta("effects_menu",false): center()
		elif tab==0: exit()
		else: select(0)
		return true
	if h.page=="home":
		center()
		return true
	return false

func attach() -> void:
	if not active: return
	if is_instance_valid(overlay):
		overlay.hide()
		overlay = null
	if h.page!="dev":
		log_action("page "+h.page)
		attach_after_layout.call_deferred(h.panel)

func attach_after_layout(panel) -> void:
	if not active or not is_instance_valid(panel) or panel!=h.panel or panel.has_node("DeveloperOverlay"): return
	overlay = Overlay.new(h)

func open(paused: bool) -> void:
	if not OS.is_debug_build(): return
	if active:
		center()
		return
	back_paused = paused
	for key in ORIGINAL: original[key] = h.get(key)
	for key in ["pages","frame_index","stage","report","inquiry","detailed","revealed","counted"]:
		coach_state[key] = h.coach.get(key)
	h.coach.pages = []
	h.coach.report = ""
	for key in ["current","targeted","back_paused"]: lab_state[key] = h.lab.get(key)
	reviews = h.lab.reviews
	h.lab.use_report(true)
	h.choices = {}
	h.preview_history = {}
	h.last_result = {}
	h.proof = []
	h.recovered = false
	active = true
	running = false
	scene = ""
	tab = 0
	date = ""
	history.clear()
	status = L.say("正式进度已冻结，选择场景开始测试","Player progress frozen. Choose a test.")
	if not h.preview and FileAccess.file_exists(REPORT):
		var saved = JSON.parse_string(FileAccess.get_file_as_string(REPORT))
		if saved is Dictionary: load_meta(saved)
	# The in-memory copy lets the tester inspect existing progress without
	# replacing the previous sandbox before they choose a starting point.
	h.reload_profile(original.data.duplicate(true))
	center()

func exit() -> void:
	if not active: return
	h.lab.restore()
	h.coach.reviewing = false
	if running: h.persist()
	h.music.restore()
	h.music.suspend(false)
	for key in ORIGINAL: h.set(key,original[key])
	for key in coach_state: h.coach.set(key,coach_state[key])
	for key in lab_state: h.lab.set(key,lab_state[key])
	coach_state.clear()
	lab_state.clear()
	original.clear()
	h.lab.report_file = h.lab.REPORT
	h.lab.reviews = reviews
	L.english = h.data.lang=="en"
	running = false
	sim_height = 0
	sim_top = 0
	show_bounds = false
	hidden_until = 0
	date = ""
	hour = -1
	season = 0
	scene = ""
	backup.pending = {}
	# pause_game() normally persists. Leave its write routed to the now idle
	# sandbox until the original screen is visible, keeping the player's .bak.
	if back_paused and h.model: h.pause_game()
	else: h.settings(false)
	active = false

func center() -> void:
	if not active: return
	backup.pending = {}
	h.lab.restore()
	h.coach.reviewing = false
	if running and h.page!="dev": h.persist()
	h.music.restore()
	h.music.suspend(false)
	ui.render()

func select(index: int) -> void:
	tab = index
	center()

func hints() -> void:
	if not active: return
	select_case("lab")
	h.lab.targeted = true
	h.lab.list_cases()

func save() -> void:
	if active and running and not h.lab.active and not write_profile(h.data):
		status = L.say("测试档写入失败","Sandbox write failed")

func write_profile(profile: Dictionary) -> bool:
	if not active: return false
	var value := {"profile":profile,"date":date,"hour":hour,"season":season,"scene":scene,"puzzle":puzzle}
	if h.preview:
		if not recovered: previous = memory
		memory = value.duplicate(true)
	elif not Store.save(SAVE,value,recovered):
		return false
	recovered = false
	running = true
	return true

func saved(secondary:=false) -> Dictionary:
	if h.preview: return previous if secondary else memory
	return Store.read_save(SAVE+(".bak" if secondary else ""))

func available() -> bool:
	if h.preview: return not memory.is_empty() or not previous.is_empty()
	return FileAccess.file_exists(SAVE) or FileAccess.file_exists(SAVE+".bak")

func valid_save(value: Dictionary) -> bool:
	if not value.get("profile") is Dictionary or not backup.valid(value.profile): return false
	if value.get("date","")!="" and not backup.validator.valid_date(value.date): return false
	if not backup.validator.integer(value.get("hour",-1),-1,23): return false
	if not backup.validator.integer(value.get("season",0),0,12): return false
	return value.get("scene","") is String and value.get("puzzle","") is String

func resume() -> void:
	if not active: return
	var value := saved()
	recovered = not valid_save(value)
	if recovered: value = saved(true)
	if recovered and not valid_save(value):
		status = L.say("没有有效测试存档","No valid sandbox found")
		ui.render()
		return
	date = value.get("date","")
	hour = value.get("hour",-1)
	season = value.get("season",0)
	scene = value.get("scene","copy")
	puzzle = value.get("puzzle",Fixtures.SAMPLE)
	running = true
	h.reload_profile(value.profile.duplicate(true))
	status = L.say("已从备份恢复","Recovered from backup") if recovered else L.say("已载入上次测试","Previous test restored")
	if recovered: ui.render()
	elif h.data.games.has(h.data.last): h.start(h.data.last)
	else: h.home()

func storage_test(damage: bool) -> void:
	if not active: return
	running = true
	if not write_profile(h.data) or not write_profile(h.data):
		status = L.say("测试主档写入失败","Cannot write test save")
		ui.render()
		return
	if damage:
		# Both generations now contain the current test; damage only the DEV primary.
		if h.preview: memory = {}
		elif not Store.replace(SAVE,"damaged".to_utf8_buffer()):
			status = L.say("未能准备损坏样本","Could not prepare damaged save")
			ui.render()
			return
		resume()
		return
	var before := var_to_bytes(saved())
	var failed: bool = h.preview or not Store.save(SAVE+"/failure.dat",h.data)
	status = L.say("已拒绝写入，主档完好","Write failed as expected. Save intact.") if failed and before==var_to_bytes(saved()) else L.say("写入隔离异常","Unexpected write result")
	ui.render()

func select_case(id: String) -> void:
	h.lab.restore()
	h.coach.reviewing = false
	h.music.restore()
	status = ""
	scene = id
	running = true
	history.clear()
	log_action(id)
	meta.recent.erase(id)
	meta.recent.push_front(id)
	if meta.recent.size()>6: meta.recent.pop_back()
	if id.begins_with("result/") and not entry().has("rating"): entry().rating = 3
	save_meta()

func run(id: String) -> void:
	if not active or not ui.valid_id(id): return
	if id=="lab":
		hints()
		return
	if id.begins_with("board/") and not h.order.layouts.has(puzzle):
		status = L.say("题目键不存在","Unknown puzzle key")
		ui.render()
		return
	select_case(id)
	match id:
		"copy","current":
			date = ""
			hour = -1
			season = 0
			h.reload_profile(original.data.duplicate(true))
			if id=="current" and h.data.games.has(original.key): h.start(original.key)
			elif id=="current" and h.data.games.has(h.data.last): h.start(h.data.last)
			else: h.home()
		"manual": backups(center)
		_: fixtures.run(id)
	if h.page!="dev": h.persist()

func reset_scene() -> void:
	if h.lab.active:
		h.lab.launch(h.lab.current)
		return
	if not scene: center()
	else: run(scene)

func title(id: String) -> String:
	return ui.title(id)

func ratings() -> Array:
	return [L.say("未测","Untested"),L.say("通过","Passed"),L.say("异常","Issue"),L.say("仅预览","Preview")]

func entry() -> Dictionary:
	if not meta.reports.has(scene): meta.reports[scene] = {}
	return meta.reports[scene]

func rating() -> int:
	return clampi(int(entry().get("rating",0)),0,3)

func edit_report(value,key: String) -> void:
	entry()[key] = value
	save_meta()

func favorite(id: String) -> void:
	if id in meta.favorites: meta.favorites.erase(id)
	else: meta.favorites.push_front(id)
	save_meta()

func load_meta(saved: Dictionary) -> void:
	meta = {"recent":[],"favorites":[],"reports":{}}
	for group in ["recent","favorites"]:
		if not saved.get(group) is Array: continue
		for id in saved[group]:
			if id is String and ui.valid_id(id) and id not in meta[group]: meta[group].append(id)
	if not saved.get("reports") is Dictionary: return
	for id in saved.reports:
		var record = saved.reports[id]
		if not id is String or not ui.valid_id(id) or not record is Dictionary: continue
		var value = record.get("rating",0)
		if not (value is int or value is float): continue
		meta.reports[id] = {"rating":clampi(int(value),0,3),"expected":str(record.get("expected","")).left(160),"actual":str(record.get("actual","")).left(160)}

func save_meta() -> void:
	if active and not h.preview: Store.replace(REPORT,JSON.stringify(meta).to_utf8_buffer())

func metrics() -> String:
	var viewport: Vector2i = DisplayServer.window_get_size()
	var real: Rect2i = DisplayServer.get_display_safe_area()
	return L.say("设备 %s  ·  安全区 %s\n面板 %s  ·  模拟高度 %d / 顶部 %d","Device %s  ·  Safe %s\nPanel %s  ·  Simulated height %d / top %d") % [str(viewport),str(real),str(h.panel.size),sim_height,sim_top]

func reason() -> String:
	if scene.begins_with("result/"): return L.say("预设结算仅用于预览，不计入实测。","Sample result for preview only.")
	if not h.model: return L.say("仅记录本机测试，复制时不包含整份存档。","Local diagnostics only. Reports exclude the full save.")
	var s: Dictionary = h.model.state
	var independent: bool = h.growth.star_reasons(s).is_empty()
	var clean: bool = s.errors==0 and not s.get("legacy",false)
	var aids := ", ".join(s.get("aids",[]).map(L.t))
	return L.say("通关 1  ·  零错误 %d  ·  独立 %d  ·  无辅助资格 %s\n错填 %d  ·  辅助 %s\nLv.%d  ·  %d XP  ·  用时 %s","Finish 1  ·  Clean %d  ·  Independent %d  ·  Aid-free %s\nErrors %d  ·  Aids %s\nLv.%d  ·  %d XP  ·  Time %s") % [int(clean),int(independent),"✓" if not aids else "×",s.errors,aids if aids else "—",h.growth.level,h.growth.p.xp,h.time_text(s.time)]

func log_action(event: String) -> void:
	history.append([Time.get_ticks_msec(),event])
	if history.size()>18: history.pop_front()

func notify(what: int) -> void:
	match what:
		MainLoop.NOTIFICATION_APPLICATION_PAUSED: log_action("paused")
		MainLoop.NOTIFICATION_APPLICATION_RESUMED: log_action("resumed")
		MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT: log_action("focus_out")
		Node.NOTIFICATION_WM_GO_BACK_REQUEST: log_action("system_back")

func log_input(event: InputEvent) -> void:
	if not active or not is_instance_valid(h.panel): return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		touch = h.panel.get_global_transform_with_canvas().affine_inverse()*event.position
		if is_instance_valid(overlay): overlay.queue_redraw()
		var target = h.get_viewport().gui_get_hovered_control()
		var action := ""
		if target is Button and target.text.length()<50: action = target.text
		log_action(("↓" if event.pressed else "↑")+str(Vector2i(touch))+" "+h.page+" "+action)
	elif event is InputEventKey and event.pressed and h.page=="play" and not h.get_viewport().gui_get_focus_owner() is LineEdit:
		if event.keycode>=KEY_0 and event.keycode<=KEY_9: log_action("digit "+event.as_text())

func report() -> Dictionary:
	var info := {"version":ProjectSettings.get_setting("application/config/version","dev"),
		"engine":Engine.get_version_info().string,"platform":OS.get_name(),"page":h.page,
		"theme":h.colors.id,"language":h.data.lang,"screen":metrics(),"safe_logical":str(h.safe_rect),
		"scene":scene,"puzzle":h.key,"date":h.today(),"hour":hour,"actions":history.duplicate(true),
		"expected":entry().get("expected",""),"actual":entry().get("actual",""),"status":ratings()[rating()]}
	if h.model:
		var s: Dictionary = h.model.state
		info.board = {"values":s["values"],"notes":s.notes,"selected":h.model.selected,"pencil":h.model.pencil,
			"automatic":s.automatic,"edited_notes":s.edited_notes,"excluded":s.excluded,"errors":s.errors,"hints":s.hints,"aids":s.get("aids",[]),"mode":h.data.mode}
	if show_bounds and is_instance_valid(overlay): info.layout_warnings = overlay.inspector.issues.duplicate()
	if h.lab.active: info.lab = {"index":h.lab.current,"targeted":h.lab.targeted,"step":h.proof_index}
	return info

func copy_report() -> String:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD): return L.say("剪贴板不可用","Clipboard unavailable")
	DisplayServer.clipboard_set(JSON.stringify(report(),"\t"))
	return L.say("已复制复现信息","Report copied")
