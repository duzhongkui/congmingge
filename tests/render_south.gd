extends SceneTree
var ui
var view: SubViewport

func _init() -> void:
	render.call_deferred()

func snap(filename: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/"+filename+".png"))

func render() -> void:
	view = SubViewport.new()
	view.size = Vector2i(720,1558)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.lang = "zh"
	ui.data.sound = false
	ui.data.music = false
	ui.data.intro = true
	view.add_child(ui)
	ui.dev.open(false)
	ui.dev.hidden_until = Time.get_ticks_msec()+60000
	ui.dev.fixtures.fresh("2026-04-20")
	seed(752619)
	ui.growth.p.xp = ui.growth.required_xp(20)+110
	ui.growth.update_level()
	ui.skins.unlock()
	for i in 16: ui.dev.fixtures.complete(ui.daily_id("2026-04-%02d" % (i+1)),i)
	ui.growth.notices.clear()
	ui.skins.apply("south")
	ui.dev.hour = 14
	ui.data.ambience = false
	for item in [[2,21,0,1558,4],[4,14,0,1280,6],[6,14,0,1558,5],[12,21,1,1558,9],[8,14,0,1280,7]]:
		view.size.y = item[3]
		ui.dev.season = item[0]
		ui.dev.hour = item[1]
		ui.data.appearance = item[2]
		ui.dev.sim_height = item[3]
		ui.data.home_size = item[4]
		ui.L.english = item[0]==8
		ui.home()
		await snap("river-"+str(item[0]))
	ui.L.english = false
	ui.dev.season = 4
	ui.dev.hour = 14
	view.size.y = 1558
	ui.dev.sim_height = 1558
	ui.data.home_size = 6
	ui.home()
	await snap("river-spring")
	for b in ui.panel.get_children():
		if b.has_meta("season_album"):
			b.pressed.emit()
			assert(ui.page=="hub")
			break
	await snap("river-album")
	ui.hub_back.call()
	ui.start(ui.preview_key)
	await snap("river-play")
	ui.model.state.time = 35.0
	ui.leave()
	await snap("river-resume")
	ui.hub.open_daily()
	await snap("river-daily")
	ui.hub.achievements()
	await snap("river-achievements")
	ui.settings()
	await snap("river-audio")
	ui.preview_finish("south",ui.home,3,"legend")
	if ui.victory.transition: ui.victory.transition.kill()
	ui.victory.skip()
	await snap("river-prize")
	ui.open_themes()
	ui.gallery.try_skin("south")
	await snap("river-trial")
	view.size.y = 1280
	ui.dev.sim_height = 1280
	ui.data.home_size = 4
	ui.dev.hour = 21
	ui.dev.season = 2
	for id in ["south","north","abyss","arcana"]:
		ui.skins.owned[id] = true
		ui.skins.apply(id)
		ui.home()
		await snap("postcard-"+id)
		ui.dev.hour = 14
		ui.dev.season = 6
	ui.dev.exit()
	ui.queue_free()
	await process_frame
	print("RENDERED")
	quit()
