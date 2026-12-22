extends RefCounted

const L = preload("res://locale.gd")
const Store = preload("res://dev/storage.gd")
const VERSION := "CG1"
const MAX_BYTES := 24*1024*1024
var h
var validator
var on_back: Callable
var pending := {}
var stamp := ""
var pending_kind := ""
var dialog: FileDialog
var message := ""

func _init(host) -> void:
	h = host
	validator = preload("res://dev/validation.gd").new(host)

func path(slot: String) -> String:
	return "user://"+("dev_" if h.dev.active else "")+slot+".cgbak"

func profile_kind() -> String:
	return "DEV" if h.dev.active else "PLAYER"

# The digest covers the date, format and target as well as the whole payload.
# This detects incomplete copies. It is not an identity or ownership check.
func encode(data: Dictionary) -> String:
	var body := ".".join([VERSION,profile_kind(),Time.get_datetime_string_from_system(),Marshalls.raw_to_base64(var_to_bytes(data))])
	return body+"."+body.sha256_text()

func decode(code: String) -> Dictionary:
	if code.length()>MAX_BYTES: return {}
	var parts := code.strip_edges().split(".",true,4)
	if parts.size()!=5 or parts[0]!=VERSION or parts[1]!=profile_kind(): return {}
	if parts[2].length()!=19 or not validator.valid_date(parts[2].left(10)): return {}
	if ".".join(parts.slice(0,4)).sha256_text()!=parts[4]: return {}
	var bytes := Marshalls.base64_to_raw(parts[3])
	if bytes.size()<4: return {}
	# No object deserialization. Validate the playable state before any replacement.
	var profile = bytes_to_var(bytes)
	if not profile is Dictionary or not valid(profile): return {}
	stamp = parts[2].replace("T"," ")
	return profile

func valid(profile: Dictionary) -> bool:
	return validator.valid(profile)

func open(back: Callable) -> void:
	on_back = back
	h.persist()
	show_menu()

func back() -> void:
	if is_instance_valid(dialog) and dialog.visible:
		dialog.hide()
		return
	if pending.is_empty(): on_back.call()
	else: show_menu()

func show_menu(status: String="") -> void:
	pending = {}
	h.screen("backups")
	h.heading(L.say("存档备份","Save backups"),back)
	h.sheet(36,112,648,222)
	h.label(L.say("当前进度","Current progress")+"   ·   Lv.%d  ·  %d XP" % [h.growth.level,h.growth.p.xp],129,72,33)
	h.label(summary(h.data),202,60,26)
	h.label(L.say("含全部解锁、收藏、设置和残局","Includes unlocks, favorites, settings & unfinished games"),263,50,23)
	h.label(L.say("本机快照","Local snapshot"),357,54,29)
	for i in 2:
		var btn = h.btn([L.say("保存快照","Save snapshot"),L.say("恢复快照","Load snapshot")][i],42+i*326,424,308,[local_save,read.bind(path("snapshot"))][i],86,i==0,27)
		if i==1: btn.disabled = not FileAccess.file_exists(path("snapshot"))
	h.label(L.say("迁移到其他设备","Transfer to another device"),542,56,29)
	h.btn(L.say("导出文件","Export file"),42,608,308,choose.bind(true),84,false,26)
	h.btn(L.say("导入文件","Import file"),368,608,308,choose.bind(false),84,false,26)
	h.btn(L.say("复制备份码","Copy backup code"),42,708,308,copy_code,84,false,26)
	h.btn(L.say("从剪贴板导入","Paste from clipboard"),368,708,308,paste,84,false,26)
	h.label(L.say("仅导入自己保存的备份。卸载应用可能清除本机快照。","Only restore your own backups. Uninstalling may remove local snapshots."),812,100,24,60,600)
	var previous = h.btn(L.say("找回上次导入前的进度","Recover progress from before import"),42,925,634,read.bind(path("pre_import")),82,false,26)
	previous.disabled = not FileAccess.file_exists(path("pre_import"))
	message = status
	if h.dev.active: message = L.say("仅限 DEV 测试档  ·  ","DEV sandbox only  ·  ")+status
	h.label(message,1027,122,25,52,616).add_theme_color_override("font_color",h.colors.key)

func summary(data: Dictionary) -> String:
	return L.say("通关 %d 局  ·  每日 %d 天  ·  残局 %d","%d wins  ·  %d daily wins  ·  %d unfinished") % [data.completed,data.days.size(),data.games.size()]

func failure() -> void:
	show_menu(L.say("操作失败，原进度已保留。请检查可用空间或使用备份码。","Failed. Your progress is unchanged. Check storage or use a backup code."))

func local_save() -> void:
	if h.preview: return
	var bytes := encode(h.data).to_utf8_buffer()
	if bytes.size()>MAX_BYTES or not Store.replace(path("snapshot"),bytes):
		failure()
		return
	show_menu(L.say("已保存本机快照","Local snapshot saved"))

func choose(exporting: bool) -> void:
	if h.preview: return
	dialog = FileDialog.new()
	h.panel.add_child(dialog)
	dialog.title = L.say("导出备份","Export backup") if exporting else L.say("导入备份","Import backup")
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = true
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if exporting else FileDialog.FILE_MODE_OPEN_FILE
	dialog.add_filter("*.cgbak","CG")
	dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if exporting:
		dialog.current_file = "CG-"+profile_kind()+"-"+Time.get_date_string_from_system()+".cgbak"
	dialog.file_selected.connect(write_export if exporting else read)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered_ratio(0.88)

func write_export(file: String) -> void:
	if h.preview: return
	if file.get_extension().to_lower()!="cgbak": file += ".cgbak"
	var target := ProjectSettings.globalize_path(file).simplify_path().to_lower()
	if target.begins_with(OS.get_user_data_dir().simplify_path().to_lower()+"/"):
		failure()
		return
	var bytes := encode(h.data).to_utf8_buffer()
	if bytes.size()>MAX_BYTES or not Store.replace(file,bytes):
		failure()
		return
	show_menu(L.say("备份已导出","Backup exported"))

func read(file: String) -> void:
	var stream := FileAccess.open(file,FileAccess.READ)
	if not stream or stream.get_length()>MAX_BYTES:
		failure()
		return
	preview(stream.get_as_text())

func copy_code() -> void:
	var code := encode(h.data)
	if code.length()<=MAX_BYTES and DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(code)
		if DisplayServer.clipboard_get()==code:
			show_menu(L.say("已复制。请粘贴到自己信任的位置妥善保存。","Copied. Paste it into a trusted location for safekeeping."))
			return
	show_menu(L.say("剪贴板无法容纳备份，请使用文件导出。","Clipboard unavailable or too small. Use file export."))

func paste() -> void:
	preview(DisplayServer.clipboard_get())

func preview(code: String) -> void:
	pending = decode(code)
	pending_kind = profile_kind()
	if pending.is_empty():
		show_menu(L.say("备份无效、版本不兼容或存档类型不匹配。原进度未更改。","Damaged backup, incompatible version or wrong profile type. No changes made."))
		return
	h.screen("backups")
	h.heading(L.say("确认恢复","Confirm restore"),back)
	h.label(L.say("即将导入","Incoming backup")+"   ·   "+stamp,138,76,30)
	h.sheet(40,232,640,228)
	h.label("%d XP   ·   %s" % [pending.growth.xp,h.skins.title(pending.growth.skin)],257,72,34)
	h.label(summary(pending),334,78,28)
	h.label(L.say("将被覆盖的当前进度","Your current progress"),515,73,31)
	h.label(summary(h.data),590,66,28)
	var warning := L.say("将覆盖本机所有进度、残局和设置。恢复前会自动保存当前进度，供下次导入前找回。","This replaces progress, unfinished games and settings. A recovery copy will be kept until your next import.")
	if h.dev.active: warning = L.say("仅替换 DEV 独立测试档。","Only the DEV sandbox will be replaced.")
	h.label(warning,698,148,27,68,584)
	h.btn(L.say("取消，保留当前进度","Cancel and keep progress"),68,895,584,back,88,true,29)
	h.btn(L.say("确认覆盖并恢复","Replace and restore"),68,1006,584,confirm,88,false,29)

func confirm() -> void:
	if pending_kind!=profile_kind() or pending.is_empty() or not valid(pending):
		failure()
		return
	if not h.preview:
		var before := encode(h.data).to_utf8_buffer()
		if before.size()>MAX_BYTES or not Store.replace(path("pre_import"),before):
			failure()
			return
		var ok: bool
		if h.dev.active: ok = h.dev.write_profile(pending)
		else: ok = Store.save(h.SAVE,pending,h.recovered)
		if not ok:
			failure()
			return
	var restored := pending
	pending = {}
	h.recovered = false
	h.reload_profile(restored)
	h.home()
