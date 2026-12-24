extends SceneTree

var ui
var view: SubViewport
var capture := false

func _init() -> void:
	run.call_deferred()

func snap(name_: String) -> void:
	await process_frame
	if not capture: return
	RenderingServer.force_draw(false)
	var path := ProjectSettings.globalize_path("res://../build/"+name_+".png")
	assert(view.get_texture().get_image().save_png(path)==OK)
	print("Saved ",path)

func press(title: String) -> void:
	for child in ui.panel.get_children():
		if child is Button and child.text==title:
			child.pressed.emit()
			return
	assert(false,title)

func check_cleanup_settings() -> void:
	var legacy: Dictionary = ui.data.duplicate(true)
	legacy.erase("clean_cage")
	for enabled in [false,true]:
		legacy.clean = enabled
		ui.reload_profile(legacy)
		assert(ui.data.clean==enabled and ui.data.clean_cage==enabled)
	assert(ui.dev.write_profile(ui.data))
	ui.settings()
	for title in ["清理行列笔记","清理区域笔记"]:
		for button in ui.panel.find_children("*","Button",true,false):
			if button.accessibility_name==title:
				button.pressed.emit()
				break
		var saved: Dictionary = ui.dev.saved().profile
		assert(not saved.clean and saved.clean_cage==(title=="清理行列笔记"))
		ui.reload_profile(saved)
		assert(ui.data.clean==saved.clean and ui.data.clean_cage==saved.clean_cage)
		ui.settings()
	ui.reload_profile(legacy)
	ui.home()

func check_edits() -> void:
	var m = ui.dev.fixtures.round_for("4-4/203")
	m.auto_notes()
	m.pencil = true
	m.selected = 1
	m.enter(2,true)
	m.selected = 2
	m.enter(0,true)
	m.selected = 0
	for d in [1,2,3,4]: m.enter(d,true)
	assert(m.state.notes.slice(0,3)==[0,26,0])
	var before = m.snapshot()
	assert(m.auto_notes()=={"updated":2,"kept":1} and m.state.notes.slice(0,3)==[30,26,30])
	var filled = m.snapshot()
	assert(m.note_gaps().protected==0)
	m.history(true)
	assert(m.state.notes[0]==0)
	m.history(false)
	assert(m.snapshot()==filled)
	m.dismiss(3,[1])
	m.auto_notes(true)
	assert(m.state.notes.slice(0,4)==[30,30,30,28] and not m.state.edited_notes)
	m.history(true)
	assert(m.state.notes.slice(0,4)==[30,26,30,28] and m.state.edited_notes.size()==1)
	m.clear_notes(true)
	assert(not m.state.edited_notes)
	m.auto_notes()
	assert(m.state.notes.slice(0,4)==[30,30,30,28])
	m.history(true)
	m.history(true)
	m.selected = 1
	m.pencil = false
	m.enter(4,true)
	assert(not m.state.edited_notes.has(1))
	m.history(true)
	assert(m.state.edited_notes.has(1))
	# Peer cleanup may remove the final hand note without releasing protection.
	m.clear_notes(true)
	m.selected = 0
	m.pencil = true
	m.enter(4,true)
	m.pencil = false
	m.selected = 1
	m.enter(4,true)
	assert(not m.state.notes[0])
	m.enter(0,true)
	m.auto_notes()
	assert(m.state.notes[0]==30 and m.state.notes[1]==30)
	var legacy: Dictionary = m.state.duplicate(true)
	legacy.erase("edited_notes")
	legacy.erase("automatic")
	legacy.notes[0] = 2
	legacy.past = [[legacy["values"].duplicate(),legacy.notes.duplicate(),0]]
	var old = ui.RoundModel.new(ui.library.get_puzzle("4-4",203),legacy)
	old.auto_notes()
	assert(old.state.notes[0]==2)
	old.history(true)
	old.auto_notes()
	assert(old.state.notes[0]==2)

func run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	view = SubViewport.new()
	view.size = Vector2i(720,1280)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.merge({"lang":"zh","intro":true,"music":false,"sound":false,"ambience":false},true)
	view.add_child(ui)
	ui.dev.open(false)
	ui.dev.hidden_until = Time.get_ticks_msec()+90000
	ui.dev.season = 4
	ui.dev.hour = 14
	ui.dev.sim_height = 1280
	var dev = ui.dev
	check_cleanup_settings()
	check_edits()
	dev.run("notes/protect")
	assert(ui.page=="play" and ui.model.state.notes.slice(0,4)==[10,26,0,0])
	var before = ui.model.snapshot()
	assert(not ui.model.state.past)
	await snap("protected-before")
	press("自动笔记")
	assert(ui.model.state.notes.slice(0,4)==[10,26,30,30])
	assert(ui.message.text.contains("保留") and ui.message.text.contains("更新"))
	assert(not ui.growth.star_reasons(ui.model.state))
	var filled = ui.model.snapshot()
	await snap("protected-after")
	press("自动笔记")
	assert(ui.model.state.past.size()==1)
	ui.history(true)
	assert(ui.model.snapshot()==before)
	ui.history(false)
	assert(ui.model.snapshot()==filled)
	assert(dev.valid_save(dev.saved()))
	var bad: Dictionary = dev.saved().duplicate(true)
	bad.profile.games[ui.key].past[0][7][16] = true
	assert(not dev.valid_save(bad))
	dev.resume()
	assert(ui.model.snapshot()==filled)
	ui.skins.owned.south = true
	ui.skins.apply("south")
	ui.home()
	ui.start("4-4/203")
	ui.fill_notes()
	assert(ui.model.snapshot()==filled)
	for b in ui.panel.get_children():
		if b is Button and b.text=="自动笔记":
			b.button_down.emit()
			break
	assert(ui.note_down_at>=0 and ui.page=="play")
	while Time.get_ticks_msec()<500: await process_frame
	ui.note_down_at = Time.get_ticks_msec()-481
	ui._process(0)
	assert(ui.page=="notes")
	await snap("protected-menu")
	press("重新生成全部笔记")
	await snap("protected-confirm")
	press("取消")
	assert(ui.page=="notes" and ui.model.snapshot()==filled)
	press("重新生成全部笔记")
	press("确认重新生成")
	assert(ui.page=="play" and ui.model.state.notes.slice(0,4)==[30,30,30,30])
	assert(not ui.model.state.edited_notes)
	ui.history(true)
	assert(ui.model.snapshot()==filled)
	ui.note_menu()
	press("清空自动笔记")
	press("确认清空")
	assert(ui.model.state.notes[0]==10 and ui.model.state.notes.count(0)==15)
	ui.history(true)
	assert(ui.model.snapshot()==filled)
	ui.note_menu()
	press("清空全部笔记")
	press("确认清空")
	assert(ui.model.state.notes.count(0)==16 and not ui.model.state.edited_notes)
	ui.history(true)
	assert(ui.model.snapshot()==filled)
	ui.L.english = true
	ui.note_menu()
	press("Rebuild all notes")
	await snap("protected-confirm-en")
	press("Cancel")
	press("Fill missing notes")
	assert(ui.model.snapshot()==filled and ui.page=="play")
	ui.L.english = false
	dev.exit()
	assert(not ui.data.games.has("4-4/203"))
	view.queue_free()
	await create_timer(.3).timeout
	print("PASS Protected notes and rebuild")
	quit()
