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
	dev.run("effects")
	await snap("dev-effects")
	for night in [false,true]:
		ui.data.appearance = int(night)
		for id in ui.Kit.IDS:
			dev.run("solid/"+id)
			assert(ui.skins.current()==id and ui.model.selected==15 and ui.board.skin.night==night)
			await snap(("night-" if night else "solid-")+id)
			if capture:
				var rect: Rect2 = ui.board.get_global_rect()
				var square := rect.size.x/6
				var cell := Rect2i(Vector2i(rect.position+Vector2(3,2)*square)+Vector2i(6,6),Vector2i.ONE*(int(square)-12))
				var crop := view.get_texture().get_image().get_region(cell)
				assert(crop.is_invisible()==false)
				var plain := Image.create_empty(crop.get_width(),crop.get_height(),false,crop.get_format())
				plain.fill(crop.get_pixel(0,0))
				assert(crop.get_data()==plain.get_data(),id)
	ui.data.appearance = 0
	for kind in ["sum","hand","pair","cross"]:
		dev.run("notes/"+kind)
		assert(ui.page=="hint")
		var before = ui.model.snapshot()
		var ix: int = ui.proof_index
		ui.board.finish_marks()
		await snap("notes-"+kind)
		if kind=="sum" or kind=="hand":
			assert(ui.board.display_notes(6)==0 and ui.board.display_notes(7)==0)
			assert(ui.board.display_notes(0)==(10 if kind=="hand" else 0))
			assert(ui.board.display_notes(5)==28)
		if kind=="pair":
			assert(ui.board.display_notes(7)==0 and ui.board.display_notes(11)==0)
		ui.show_hint(4,ix)
		for i in ui.model.n*ui.model.n:
			if i!=ui.board.focus_step.target:
				assert(ui.board.display_notes(i)==ui.model.visible_notes(i,true))
		ui.coach.close()
		assert(ui.model.snapshot()==before)
	dev.run("song/whisper")
	assert(ui.page=="songbook" and ui.music.arrangement=="south_whisper")
	await snap("whisper")
	dev.run("arrival/first")
	assert(ui.page=="win" and ui.victory.items.front()=="handheld")
	ui.victory.skip()
	await snap("first-win")
	assert(ui.growth.p.pending_collect==["handheld"])
	var fresh_save = ui.data.duplicate(true)
	ui.reload_profile(fresh_save)
	ui.home()
	assert(ui.panel.get_node("Arrival").active)
	var tap := InputEventMouseButton.new()
	tap.pressed = true
	tap.button_index = MOUSE_BUTTON_LEFT
	ui.panel.get_node("Arrival")._gui_input(tap)
	assert(ui.growth.p.new_themes.has("handheld") and not ui.growth.p.pending_collect)
	ui.home()
	assert(not ui.panel.get_node("Arrival").active)
	ui.open_themes()
	assert(ui.page=="peek" and ui.gallery.current=="handheld" and not ui.growth.p.new_themes)
	assert(ui.skins.current()=="cafe")
	ui.gallery.back()
	await snap("collection-list")
	ui.gallery.show_backgrounds()
	await snap("collection-backgrounds")
	for id in ["handheld","north","arcana","abyss","orbit","south","month","year","batch","still"]:
		dev.run("arrival/"+id)
		var arrival = ui.panel.get_node("Arrival")
		if id=="still":
			assert(not arrival.active and ui.growth.p.pending_collect.is_empty())
			continue
		assert(arrival.active and arrival.batch.size()==(2 if id=="batch" else 1),id)
		assert(dev.valid_save(dev.saved()),id)
		arrival._process(0.78)
		await snap("arrival-"+id)
		arrival._process(arrival.flight+0.25-arrival.elapsed)
		await snap("flight-"+id)
		arrival._process(0.55)
		assert(not arrival.active and not ui.growth.p.pending_collect)
		await snap("delivered-"+id)
		ui.open_themes()
		if id in ["month","year"]:
			assert(ui.page=="hub" and not ui.growth.p.new_backdrops)
			ui.hub_back.call()
		else:
			assert(ui.gallery.current==arrival.latest and ui.page=="peek")
		assert(ui.skins.current()=="cafe" and not ui.data.wallpaper)
	dev.run("arrival/near")
	assert(ui.skins.near("north"))
	ui.open_themes()
	await snap("near-unlock")
	dev.run("arrival/handheld")
	dev.reset_scene()
	assert(ui.panel.get_node("Arrival").active)
	ui.panel.get_node("Arrival").deliver(false)
	dev.run("effects")
	assert(dev.back() and dev.active and ui.page=="dev")
	dev.run("theme/default")
	ui.skins.owned.orbit = true
	ui.skins.apply("orbit")
	var old = ui.data.duplicate(true)
	old.growth.owned.handheld = true
	for key in ["pending_collect","new_backdrops","last_collect"]: old.growth.erase(key)
	ui.reload_profile(old)
	assert(ui.skins.current()=="orbit" and ui.skins.owned.handheld and not ui.growth.p.pending_collect)
	dev.exit()
	assert(ui.skins.current()=="cafe" and ui.skins.owned.size()==1)
	view.queue_free()
	await create_timer(.3).timeout
	print("PASS Collectibles, solid fills and targeted notes")
	quit()
