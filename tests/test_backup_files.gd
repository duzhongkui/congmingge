extends SceneTree

const Files = preload("res://dev/backup_files.gd")
const Store = preload("res://dev/storage.gd")
var ui
var view: SubViewport
var b
var folder: String
var capture := false

func _init() -> void:
	run.call_deferred()

func snap(id: String) -> void:
	await process_frame
	if not capture: return
	RenderingServer.force_draw(false)
	var target := ProjectSettings.globalize_path("res://../build/backup-"+id+".png")
	assert(view.get_texture().get_image().save_png(target)==OK)

func write_fixture(path: String,data: PackedByteArray) -> void:
	var file := FileAccess.open(path,FileAccess.WRITE)
	assert(file)
	file.store_buffer(data)
	file.close()

func stage_picker() -> int:
	b.show_menu()
	b.phase = "picker"
	b.operation = "import"
	b.picker_kind = b.profile_kind()
	return b.serial

func selection(path: String) -> void:
	var token := stage_picker()
	b.picked(true,PackedStringArray([path]),0,token)
	assert(b.phase=="busy")
	for i in 4: await process_frame

func check_files() -> void:
	var uri := "content://com.android.providers.downloads.documents/document/157"
	assert(Files.destination(uri)==uri and Files.display_name(uri)=="")
	var named := "content://provider/document/primary%3ADownload%2Fmy%20save.cgbak"
	assert(Files.destination(named)==named and Files.display_name(named)=="my save.cgbak")
	var file := Files.destination(folder+"/test")
	assert(file.ends_with("/test.cgbak"))
	var original: PackedByteArray = var_to_bytes(ui.data)
	var data: Dictionary = ui.data.duplicate(true)
	data.growth.xp = 5000
	data.completed = 19
	var bytes: PackedByteArray = b.encode(data).to_utf8_buffer()
	# Use a real file for the direct-write path as well as private storage.
	assert(Files.write_document(file,bytes)=="")
	assert(not FileAccess.file_exists(file+".tmp"))
	assert(Files.verify(file,bytes.slice(0,-4))=="verify")
	assert(Files.read(file).bytes==bytes)
	b.exported(file,bytes.size())
	await snap("export")
	await selection(file)
	assert(b.phase=="confirm" and b.pending.growth.xp==5000 and b.source_name=="test.cgbak")
	assert(var_to_bytes(ui.data)==original)
	await snap("confirm")
	b.back()
	assert(b.phase=="menu" and not b.pending and var_to_bytes(ui.data)==original)
	var token := stage_picker()
	b.picked(false,PackedStringArray(),0,token)
	await process_frame
	assert(b.phase=="canceled" and not b.pending)
	b.picked(true,PackedStringArray([file]),0,token)
	assert(b.phase=="canceled")
	token = stage_picker()
	b.picked(true,PackedStringArray(),0,token)
	await process_frame
	assert(b.phase=="error" and b.error=="missing")
	await selection(folder+"/absent.cgbak")
	assert(b.error=="open")
	var wrong := bytes.get_string_from_ascii().replace(".DEV.",".PLAYER.")
	write_fixture(file,wrong.to_utf8_buffer())
	await selection(file)
	assert(b.error=="kind" and not b.pending)
	var large := FileAccess.open(file,FileAccess.WRITE)
	assert(large.resize(Files.MAX_BYTES+1)==OK)
	large.close()
	await selection(file)
	assert(b.error=="large")
	for code in ["empty","damaged","version","valid"]:
		b.simulate(code)
		if code=="valid":
			assert(b.phase=="confirm" and b.pending)
		else:
			assert(b.phase=="error" and b.error==code and not b.pending)
			if code=="empty": await snap("empty")
		assert(var_to_bytes(ui.data)==original)
	assert(Files.write(file,bytes)=="")
	await selection(file)
	b.confirm()
	assert(b.phase=="restored" and ui.data.growth.xp==5000)
	await snap("restored")
	b.back()
	assert(ui.page=="home")

func check_recovery() -> void:
	var undo := folder+"/previous.cgbak"
	var save := folder+"/progress.dat"
	var previous := b.encode(ui.data).to_utf8_buffer() as PackedByteArray
	var next: Dictionary = ui.data.duplicate(true)
	next.completed += 1
	assert(Files.install(undo,previous,Store.save.bind(save,next))=="")
	assert(Store.read_save(save)==next)
	assert(b.decode(Files.read(undo).bytes.get_string_from_ascii())==ui.data)
	var current: PackedByteArray = b.encode(next).to_utf8_buffer()
	assert(Files.install(undo,current,func(): return false)=="save")
	assert(Files.read(undo).bytes==previous)
	assert(Files.install(undo,current,Store.save.bind(save,ui.data))=="")
	assert(Store.read_save(save)==ui.data and Files.read(undo).bytes==current)
	assert(Files.install(undo,PackedByteArray(),func(): assert(false))=="recovery")
	var payload := PackedByteArray()
	payload.resize(2*Files.CHUNK+1)
	payload.fill(68)
	assert(Files.write_document(undo,payload)=="")
	assert(Files.read(undo).bytes==payload)
	assert(Files.write_document(undo,previous)=="")
	assert(Files.read(undo).bytes==previous)

func run() -> void:
	folder = OS.get_cache_dir().path_join("cg-roundtrip-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec()))
	assert(DirAccess.make_dir_recursive_absolute(folder)==OK)
	capture = "--capture" in OS.get_cmdline_user_args()
	view = SubViewport.new()
	view.size = Vector2i(720,1280)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.merge({"lang":"zh","intro":true,"music":false,"sound":false},true)
	view.add_child(ui)
	ui.dev.open(false)
	ui.dev.sim_height = 1280
	ui.dev.hidden_until = Time.get_ticks_msec()+90000
	ui.dev.run("multiple")
	ui.dev.backups(ui.home)
	b = ui.dev.backup
	await check_files()
	check_recovery()
	for name_ in ["test.cgbak","previous.cgbak","progress.dat","progress.dat.bak"]:
		assert(DirAccess.remove_absolute(folder.path_join(name_))==OK)
	assert(DirAccess.remove_absolute(folder)==OK)
	ui.dev.exit()
	view.queue_free()
	await create_timer(.3).timeout
	print("PASS Backup files, validation, picker, undo and rollback")
	quit()
