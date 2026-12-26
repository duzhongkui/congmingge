extends RefCounted

const L = preload("res://locale.gd")
const Store = preload("res://dev/storage.gd")
const Files = preload("res://dev/backup_files.gd")
const Growth = preload("res://progression/growth.gd")
const VERSION := "CG1"
const MAX_BYTES := Files.MAX_BYTES
var h
var validator
var on_back: Callable
var pending := {}
var stamp := ""
var pending_kind := ""
var dialog: FileDialog
var message := ""
var error := ""
var phase := "menu"
var serial := 0
var picker_kind := ""
var suggested := ""
var source_name := ""
var operation := ""
var interrupted := false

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
	stamp = ""
	error = "empty"
	if not code: return {}
	error = "large"
	if code.length()>MAX_BYTES: return {}
	var parts := code.strip_edges().split(".",true,4)
	error = "format"
	if parts.size()!=5 or not parts[0].begins_with("CG"): return {}
	error = "version"
	if parts[0]!=VERSION: return {}
	error = "kind"
	if parts[1]!=profile_kind(): return {}
	error = "damaged"
	if parts[2].length()!=19 or not validator.valid_date(parts[2].left(10)): return {}
	if ".".join(parts.slice(0,4)).sha256_text()!=parts[4]: return {}
	var bytes := Marshalls.base64_to_raw(parts[3])
	if bytes.size()<4: return {}
	# No object deserialization. Validate the playable state before any replacement.
	var profile = bytes_to_var(bytes)
	error = "incompatible"
	if not profile is Dictionary or not valid(profile): return {}
	stamp = parts[2].replace("T"," ")
	error = ""
	return profile

func valid(profile: Dictionary) -> bool:
	return validator.valid(profile)

func open(back: Callable) -> void:
	on_back = back
	h.persist()
	show_menu()

func reset() -> void:
	serial += 1
	phase = "menu"
	error = ""
	pending = {}
	pending_kind = ""
	source_name = ""
	interrupted = false
	if is_instance_valid(dialog):
		dialog.queue_free()
		dialog = null

func back() -> void:
	if phase=="busy": return
	if phase=="menu": on_back.call()
	elif phase=="restored": finish()
	elif phase=="picker": show_menu(L.say("已取消选择文件","File selection canceled"))
	else: show_menu()

func finish() -> void:
	reset()
	h.home()

func show_menu(status: String="") -> void:
	reset()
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

func progress(data: Dictionary) -> String:
	var level := 1
	while level<100 and data.growth.xp>=Growth.required_xp(level+1): level += 1
	return "Lv.%d   ·   %d XP" % [level,data.growth.xp]

func reason(code: String) -> String:
	match code:
		"picker": return L.say("无法打开文件选择器。请重试或使用备份码。","Could not open the file picker. Retry or use a backup code.")
		"missing": return L.say("系统没有返回文件。请重新选择，或先把文件保存到手机再导入。","No file returned. Choose it again or download it to your device first.")
		"open": return L.say("无法打开选中的文件。请确认文件在本机，并重新选择。","Could not open the file. Check that it is on this device and select it again.")
		"read": return L.say("文件没有读完。请将文件下载到本机后重试。","The file could not be read completely. Download a local copy and retry.")
		"empty": return L.say("这个文件是空的（0 B）。请在保留原进度的设备上重新导出。","This file is empty (0 B). Export again from the device with the original progress.")
		"clipboard": return L.say("剪贴板中没有备份码。请先复制完整的备份码。","Copy the complete backup code first.")
		"large": return L.say("备份超过 24 MB，无法处理。","The backup exceeds the 24 MB limit.")
		"version": return L.say("备份版本不兼容。请确认两个设备上的游戏版本。","Unsupported backup version. Check the game version on both devices.")
		"kind": return L.say("正式存档和 DEV 测试档不能互相导入。请切换到对应的存档。","Player and DEV backups are separate. Switch to the matching profile.")
		"format": return L.say("没有识别到游戏备份。请选择导出的 .cgbak 文件或使用完整备份码。","Choose an exported .cgbak file or use a complete backup code.")
		"damaged": return L.say("备份不完整或已经损坏。请重新导出或复制完整的备份码。","The backup is incomplete or damaged. Export it again or copy the entire code.")
		"incompatible": return L.say("存档数据未通过检查，请使用与原设备相同或更新的游戏版本。","The saved data did not pass validation. Check the game version.")
		"write": return L.say("无法写入文件。请检查可用空间，并尝试保存到本机的下载目录。","Cannot write the file. Check free space and try the Downloads folder.")
		"verify": return L.say("未能读回完整的备份。请勿依赖这个文件，换个位置重新导出。","The file could not be verified. Do not rely on it. Export to another location.")
		"recovery": return L.say("无法保存恢复前的进度。为保护存档，已停止恢复。","Could not save a recovery copy. Restore stopped to protect your progress.")
	return L.say("写入进度失败，请检查可用空间后重试。","Could not save progress. Check available storage and retry.")

func notice(title: String,detail: String,bad:=false) -> void:
	h.screen("backups")
	h.heading(L.say("存档备份","Save backups"),back)
	h.sheet(42,244,636,535)
	h.label(title,298,92,37,60,600).add_theme_color_override("font_color",h.colors.error if bad else h.colors.key)
	h.label(detail,405,236,28,82,556)
	if bad: h.label(L.say("原进度已保留","Your progress is unchanged"),658,70,25).add_theme_color_override("font_color",h.colors.soft)

func failure(code: String) -> void:
	reset()
	phase = "error"
	error = code
	message = reason(code)
	var title := L.say("操作未完成","Could not finish")
	if operation=="import" or operation=="clipboard": title = L.say("导入未完成","Import failed")
	elif operation=="export": title = L.say("导出未完成","Export failed")
	notice(title,message,true)
	if operation in ["import","export"] and code!="kind":
		h.btn(L.say("重新选择文件","Choose again"),76,846,568,choose.bind(operation=="export"),84,true,28)
	h.btn(L.say("返回存档备份","Back to backups"),76,951,568,show_menu,84,false,27)

func local_save() -> void:
	if h.preview: return
	operation = "local"
	if not valid(h.data): return failure("incompatible")
	var problem := Files.write(path("snapshot"),encode(h.data).to_utf8_buffer())
	if problem: return failure(problem)
	show_menu(L.say("已保存本机快照","Local snapshot saved"))

func choose(exporting: bool) -> void:
	if h.preview: return
	reset()
	operation = "export" if exporting else "import"
	if exporting and not valid(h.data): return failure("incompatible")
	picker_kind = profile_kind()
	phase = "picker"
	var title := L.say("导出备份","Export backup") if exporting else L.say("导入备份","Import backup")
	suggested = "CG-"+picker_kind+"-"+Time.get_datetime_string_from_system().replace(":","")+".cgbak" if exporting else ""
	notice(title,L.say("请在系统中选择文件。若未弹出文件列表，请返回后重试。","Choose a file in the system picker. If it does not open, go back and retry."))
	h.btn(L.say("取消","Cancel"),76,880,568,back,84,false,27)
	var directory := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if OS.get_name()=="Android":
		# Receive the provider URI directly. FileDialog's filesystem name
		# handling is inappropriate for opaque document IDs.
		var mode := DisplayServer.FILE_DIALOG_MODE_SAVE_FILE if exporting else DisplayServer.FILE_DIALOG_MODE_OPEN_FILE
		var filters := PackedStringArray(["*.cgbak;CG;application/octet-stream"]) if exporting else PackedStringArray(["*;All files;*/*"])
		var result := DisplayServer.file_dialog_show(title,directory,suggested,false,mode,filters,picked.bind(serial))
		if result!=OK: failure("picker")
		return
	dialog = FileDialog.new()
	h.panel.add_child(dialog)
	dialog.title = title
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = true
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if exporting else FileDialog.FILE_MODE_OPEN_FILE
	dialog.add_filter("*.cgbak","CG")
	dialog.current_dir = directory
	if exporting: dialog.current_file = suggested
	dialog.file_selected.connect(selected.bind(serial))
	dialog.canceled.connect(picked.bind(false,PackedStringArray(),0,serial))
	dialog.popup_centered_ratio(0.88)

func selected(file: String,token: int) -> void:
	picked(true,PackedStringArray([file]),0,token)

func current(token: int) -> bool:
	return token==serial and h.page=="backups" and profile_kind()==picker_kind

func picked(ok: bool,files: PackedStringArray,_filter: int,token: int) -> void:
	if not current(token) or phase!="picker": return
	phase = "busy"
	handle_selection.call_deferred(ok,files,token)

func handle_selection(ok: bool,files: PackedStringArray,token: int) -> void:
	if not current(token): return
	if not ok:
		reset()
		phase = "canceled"
		notice(L.say("未选择文件","No file selected"),L.say("未收到文件，原进度已保留。可以重新选择，或先将文件下载到本机。","No file was returned. Your progress is unchanged. Try again or download a local copy."))
		h.btn(L.say("重新选择文件","Choose again"),76,846,568,choose.bind(operation=="export"),84,true,28)
		h.btn(L.say("返回存档备份","Back to backups"),76,951,568,show_menu,84,false,27)
		return
	if files.size()!=1 or not files[0]: return failure("missing")
	var exporting := operation=="export"
	notice(L.say("正在导出","Exporting") if exporting else L.say("正在读取","Reading backup"),
		L.say("写入完成后会重新打开文件，核对全部内容。","The file will be reopened and checked after writing.") if exporting else L.say("正在检查备份。确认前不会改动进度。","Checking the backup. Nothing changes until you confirm."))
	# Let the progress card render before file access, including on resume.
	await h.get_tree().process_frame
	await h.get_tree().process_frame
	if not current(token): return
	if exporting: write_export(files[0])
	else: read(files[0])

func focus_returned() -> void:
	if phase!="picker" or not interrupted: return
	interrupted = false
	var token := serial
	await h.get_tree().create_timer(2.5).timeout
	if current(token) and phase=="picker" and not interrupted: failure("missing")

func write_export(file: String) -> void:
	if h.preview: return
	file = Files.destination(file)
	if not Files.document(file):
		var target := ProjectSettings.globalize_path(file).simplify_path().to_lower()
		if target.begins_with(OS.get_user_data_dir().simplify_path().to_lower()+"/"): return failure("write")
	var bytes := encode(h.data).to_utf8_buffer()
	var problem := Files.write(file,bytes)
	if problem: return failure(problem)
	exported(file,bytes.size())

func exported(file: String,length: int) -> void:
	phase = "exported"
	var name := Files.display_name(file)
	if not name: name = L.say("建议文件名 ","Suggested name ")+suggested
	if name.length()>46: name = name.left(26)+"…"+name.right(18)
	var size_text := String.humanize_size(length)
	notice(L.say("已导出并核验","Export verified"),name+"\n"+size_text+"\n\n"+progress(h.data)+"\n"+summary(h.data))
	h.btn(L.say("完成","Done"),76,880,568,show_menu,84,true,27)

func read(file: String) -> void:
	operation = "local" if file.begins_with("user://") else "import"
	source_name = Files.display_name(file) if operation=="import" else ""
	var result := Files.read(file)
	if result.has("error"): return failure(result.error)
	preview(result.bytes.get_string_from_ascii())

func copy_code() -> void:
	operation = "clipboard"
	if not valid(h.data): return failure("incompatible")
	var code := encode(h.data)
	if code.length()<=MAX_BYTES and DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(code)
		if DisplayServer.clipboard_get()==code:
			show_menu(L.say("已复制。请粘贴到自己信任的位置妥善保存。","Copied. Paste it into a trusted location for safekeeping."))
			return
	show_menu(L.say("剪贴板无法容纳备份，请使用文件导出。","Clipboard unavailable or too small. Use file export."))

func paste() -> void:
	operation = "clipboard"
	source_name = ""
	var code := DisplayServer.clipboard_get().strip_edges()
	if not code: return failure("clipboard")
	preview(code)

func compare_card(profile: Dictionary,caption: String,y: int) -> void:
	h.sheet(44,y,632,214)
	h.label(caption,y+12,55,24).add_theme_color_override("font_color",h.colors.key)
	h.label(progress(profile),y+67,71,35)
	h.label(summary(profile),y+139,56,25)

func preview(code: String) -> void:
	pending = decode(code)
	pending_kind = profile_kind()
	if pending.is_empty(): return failure(error)
	phase = "confirm"
	h.screen("backups")
	h.heading(L.say("确认恢复","Confirm restore"),back)
	h.label(source_name.left(52) if source_name else L.say("备份时间","Backup date"),112,58,23,48,624)
	h.label(stamp,174,54,27)
	compare_card(pending,L.say("即将导入","Incoming progress"),254)
	compare_card(h.data,L.say("当前进度","Current progress"),492)
	var warning := L.say("将替换本机进度、残局和设置。恢复前会保存当前进度，方便撤销本次导入。","Progress, unfinished games and settings will be replaced. A copy will be kept so you can undo this import.")
	if h.dev.active: warning = L.say("仅替换 DEV 独立测试档。","Only the DEV sandbox will be replaced.")
	h.label(warning,728,133,26,68,584)
	h.btn(L.say("取消，保留当前进度","Cancel and keep progress"),68,895,584,back,88,true,29)
	h.btn(L.say("确认覆盖并恢复","Replace and restore"),68,1006,584,confirm,88,false,29)

func save_progress(profile: Dictionary) -> bool:
	if h.dev.active: return h.dev.write_profile(profile)
	return Store.save(h.SAVE,profile,h.recovered)

func confirm() -> void:
	if phase!="confirm": return
	if pending_kind!=profile_kind(): return failure("kind")
	if pending.is_empty() or not valid(pending): return failure("incompatible")
	var before: Dictionary = h.data
	phase = "busy"
	if not h.preview:
		if not valid(before): return failure("recovery")
		var issue := Files.install(path("pre_import"),encode(before).to_utf8_buffer(),save_progress.bind(pending))
		if issue: return failure(issue)
	var restored := pending
	reset()
	h.recovered = false
	h.reload_profile(restored)
	phase = "restored"
	h.screen("backups")
	h.heading(L.say("恢复成功","Restored"),finish)
	compare_card(h.data,L.say("已恢复的进度","Restored progress"),186)
	compare_card(before,L.say("恢复前的进度","Before restore"),428)
	h.label(L.say("下次导入前，可在「存档备份」中找回原进度。","Your previous progress is available in Save backups until your next import."),683,143,26,70,580)
	h.btn(L.say("返回首页","Home"),68,861,584,finish,88,true,29)
	h.btn(L.say("撤销本次导入","Undo this import"),68,970,584,read.bind(path("pre_import")),84,false,26).disabled = h.preview

# Exercise the same reader and error screens against isolated sandbox files.
func simulate(kind: String) -> void:
	if not h.dev.active or not OS.is_debug_build(): return
	h.dev.select_case("manual")
	reset()
	on_back = h.dev.center
	var data := encode(h.data)
	match kind:
		"empty": data = ""
		"damaged": data = data.left(-9)
		"version": data = "CG2"+data.substr(3)
	var file := path("transfer_test")
	if not Store.replace(file,data.to_utf8_buffer()): return failure("write")
	read(file)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
