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

func touch(index: int,p: Vector2,down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = p
	event.pressed = down
	view.push_input(event,true)

func motion(index: int,p: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = p
	view.push_input(event,true)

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
	dev.run("showcase")
	await snap("dec24-dev")
	for key in ["empty","two","full","dense","restore","diff"]:
		dev.run("slots/"+key)
		await snap("dec24-"+key)
		assert(dev.valid_save(dev.saved()),key)
		if key=="restore":
			var old = ui.model.snapshot()
			var time: float = ui.model.state.time
			ui.snapshots.restore(1)
			assert(ui.model.state.time>=time and ui.model.state.errors==2 and ui.model.state.hints==1)
			assert(not ui.growth.star_reasons(ui.model.state).is_empty())
			assert(ui.model.snapshot()!=old)
			ui.history(true)
			assert(ui.model.snapshot()==old)
			ui.history(false)
			assert(ui.snapshots.count()==2 and ui.model.snapshot()!=old)
		if key=="diff":
			var changes = ui.snapshots.changes(ui.snapshots.sample(1))
			assert(changes.values().has(0) and changes.values().has(1) and changes.values().has(2))
			if capture:
				var path := ProjectSettings.globalize_path("res://../build/dec24-board.png")
				await ui.snapshots.export_png(path,1)
				assert(Image.load_from_file(path).get_size()==Vector2i(1440,1800))
	dev.run("slots/empty")
	ui.model.pencil = true
	ui.pick(15)
	ui.input_digit(2)
	ui.input_digit(5)
	ui.model.dismiss(15,[5])
	var marked = ui.model.snapshot()
	for b in ui.panel.get_children():
		if b is Button and b.text=="快照":
			b.button_down.emit()
			break
	assert(ui.snapshots.down>=0)
	while Time.get_ticks_msec()<500: await process_frame
	ui.snapshots.down = Time.get_ticks_msec()-481
	ui._process(0)
	assert(ui.page=="play" and ui.snapshots.count()==1)
	ui.toggle_pen()
	ui.input_digit(3)
	var then = ui.model.snapshot()
	ui.snapshots.open()
	ui.snapshots.confirm(0,false)
	press("取消")
	assert(ui.snapshots.sample(0).snapshot()==marked)
	ui.snapshots.restore(0)
	assert(ui.model.pencil and ui.model.snapshot()==marked)
	ui.history(true)
	assert(not ui.model.pencil and ui.model.snapshot()==then)
	ui.history(false)
	ui.fill_notes(true)
	assert(ui.snapshots.sample(3).snapshot()==marked)
	ui.snapshots.quick()
	ui.snapshots.quick()
	ui.snapshots.quick()
	assert(ui.page=="snapshots" and ui.snapshots.count()==3)
	ui.snapshots.detail(0)
	ui.snapshots.confirm(0,false)
	press("覆盖")
	assert(ui.snapshots.count()==3 and ui.snapshots.sample(0).snapshot()==ui.model.snapshot())
	ui.snapshots.open()
	ui.snapshots.detail(0)
	ui.snapshots.confirm(0,true)
	press("删除")
	assert(not ui.snapshots.slots().has(0))
	var saved = dev.saved()
	assert(dev.valid_save(saved))
	var restored = dev.backup.decode(dev.backup.encode(saved.profile))
	assert(restored.games[ui.key].slots==ui.model.state.slots)
	# An entirely filled but incorrect board is still an unfinished game.
	var filled: Dictionary = saved.duplicate(true)
	filled.profile.games[ui.key].slots[1].position[0].fill(1)
	assert(dev.valid_save(filled))
	var damaged: Dictionary = saved.duplicate(true)
	damaged.profile.games[ui.key].slots[1].position[0].pop_back()
	assert(not dev.valid_save(damaged))
	dev.resume()
	assert(ui.snapshots.count()==2 and ui.snapshots.sample(3).snapshot()==marked)
	ui.snapshots.restore(3)
	assert(ui.model.state.excluded.has(15))
	ui.confirm_reset()
	ui.reset()
	assert(ui.snapshots.count()==0)
	for bad in ["wrong","double"]:
		dev.run("finish/"+bad)
		assert(not ui.can_finish and ui.finish_button.text=="检查")
	dev.run("finish/last")
	assert(ui.can_finish and ui.finish_button.text=="一键收尾")
	ui.data.effects_strength = 0.0
	press("一键收尾")
	assert(ui.page=="win" and ui.last_result.stars==3)
	for n in [7,8,9]:
		dev.run("finish/"+str(n))
		await snap("dec24-finish"+str(n))
		assert(ui.can_finish and ui.finish_button.text=="一键收尾")
		ui.snapshots.quick()
		var time: float = ui.model.state.time
		if n!=8: ui.data.effects_strength = 0.0
		press("一键收尾")
		if n==8:
			assert(ui.page=="finishing")
			await create_timer(1.1).timeout
		assert(ui.page=="win" and ui.last_result.stars==3 and ui.last_result.time==time)
		assert(not ui.data.games.has(ui.key) and not ui.snapshots.slots())
	dev.run("calendar/five")
	var daily_key: String = ui.daily_id("2026-04-19")
	dev.fixtures.launch_board(daily_key,"last")
	ui.snapshots.quick()
	ui.start(ui.growth.base(daily_key))
	assert(not ui.snapshots.slots())
	ui.start(daily_key)
	assert(ui.snapshots.count()==1 and not ui.can_finish)
	ui.input_digit(ui.model.answer[ui.model.selected])
	ui.victory.skip()
	await snap("dec24-daily")
	assert(ui.last_result.first_daily and not ui.snapshots.slots())
	for which in ["month","year"]:
		dev.run("scenic/"+which)
		ui.input_digit(ui.model.answer[ui.model.selected])
		assert(ui.page=="win" and ui.last_result.has(which))
		ui.victory.skip()
		await snap("dec24-"+which)
	for skin in ui.Kit.IDS:
		ui.skins.owned[skin] = true
		ui.skins.apply(skin)
		dev.run("calendar/six")
		await snap("dec24-calendar-"+skin)
		ui.home()
		await snap("dec24-home-"+skin)
		ui.view_scene("2026-03",ui.home)
		var viewer = ui.panel.get_node("ScenicViewer")
		await snap("dec24-view-"+skin)
		viewer.begin(Vector2(540,600))
		viewer.end(Vector2(240,600))
		assert(viewer.period=="2026-04")
		viewer.magnify(Vector2(300,501),2)
		assert(viewer.zoom==2)
		viewer.rotate_view()
		assert(viewer.size.x>viewer.size.y and viewer.zoom==1)
		viewer.close()
	dev.run("scenic/album")
	await snap("dec24-album")
	dev.run("scenic/view")
	var scene = ui.panel.get_node("ScenicViewer")
	var pristine = var_to_bytes(ui.data.games)
	assert(not scene.art.full and scene.art.river_album)
	var boat = scene.art.get_child(0)
	assert(boat.is_processing() and scene.friend.is_processing())
	var start_pos = boat.position_on_river()
	await create_timer(0.11).timeout
	assert(boat.position_on_river()!=start_pos and scene.friend.elapsed>0)
	await snap("dec24-river")
	touch(0,Vector2(530,500),true)
	motion(0,Vector2(240,500))
	touch(0,Vector2(240,500),false)
	assert(scene.period=="2026-03",scene.period)
	touch(0,Vector2(340,600),true)
	touch(1,Vector2(380,600),true)
	motion(1,Vector2(420,600))
	touch(1,Vector2(420,600),false)
	touch(0,Vector2(340,600),false)
	assert(scene.zoom>1)
	for j in 2:
		touch(0,Vector2(320,550),true)
		touch(0,Vector2(320,550),false)
	assert(scene.zoom==1 and scene.hud)
	scene.hud = false
	scene.step(-1)
	assert(not scene.chrome.visible)
	assert(scene.art.get_child(0).is_processing() and scene.friend.is_processing())
	scene.hud = true
	scene.step(1)
	scene.toggle_light()
	scene.step(1)
	scene.rotate_view()
	assert(scene.art.get_child(0).is_processing() and scene.friend.is_processing())
	scene.begin(scene.art.position+Vector2(310,359)*scene.art.scale)
	scene.end(scene.art.position+Vector2(310,359)*scene.art.scale)
	assert(scene.friend.since==0)
	scene.hud = true
	scene.chrome.visible = true
	await snap("dec24-horizontal")
	ui.growth.p.effects = false
	scene.toggle_light()
	assert(not scene.art.get_child(0).is_processing() and not scene.friend.is_processing())
	ui.growth.p.effects = true
	scene.close()
	assert(ui.page=="hub" and not ui.data.wallpaper and var_to_bytes(ui.data.games)==pristine)
	dev.run("scenic/locked")
	await snap("dec24-locked")
	ui.view_scene("2026-04",ui.home)
	var locked_view = ui.panel.get_node("ScenicViewer")
	assert(not locked_view.art.full)
	locked_view.close()
	dev.run("scenic/locked")
	press("前往每日挑战")
	assert(ui.hub.journal.selected=="2026-04-19")
	await snap("dec24-catchup")
	dev.run("scenic/owned")
	await snap("dec24-home-preview")
	ui.L.english = true
	dev.sim_height = 1558
	ui.hub.journal.show_day("2026-12-31")
	await snap("dec24-english-calendar")
	ui.hub.journal.preview_selected()
	await snap("dec24-english-view")
	ui.hub_back.call()
	ui.L.english = false
	dev.exit()
	view.queue_free()
	await create_timer(.3).timeout
	print("PASS Snapshots, finish and scenery")
	quit()
