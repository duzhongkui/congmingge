extends SceneTree

func _init() -> void:
	render.call_deferred()

func snap(filename: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/"+filename+".png"))

func render() -> void:
	seed(123)
	var ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.lang = "zh"
	ui.data.sound = false
	ui.data.music = false
	ui.data.intro = true
	root.add_child(ui)
	for key in ui.Kit.IDS: ui.skins.owned[key] = true
	for i in ui.HOME_COUNT:
		await snap("sky-"+str(ui.data.home_layout+1))
		if ui.skins.id=="orbit":
			ui.flip_orbit()
			await snap("orbit-board")
		ui.switch_layout()
	ui.home()
	for i in range(1,7):
		ui.set_level(i)
		await snap("level-"+str(i+3))
	await snap("legend")
	ui.start(ui.preview_key)
	ui.fill_notes()
	await snap("notes")
	ui.note_menu()
	await snap("manage")
	ui.guide()
	await snap("guide")
	ui.lesson()
	await snap("lesson")
	ui.hub.profile()
	await snap("profile")
	ui.hub.open_daily()
	await snap("daily")
	var year: String = ui.growth.today.left(4)
	for i in 6:
		ui.growth.unlock_calendar(year+"-%02d" % (i+1),false)
	ui.hub.cups()
	await snap("awards")
	ui.L.english = true
	ui.home()
	for i in ui.HOME_COUNT:
		await snap("en-"+str(ui.data.home_layout+1))
		ui.switch_layout()
	ui.queue_free()
	await process_frame
	quit()
