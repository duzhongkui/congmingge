extends SceneTree

func _init() -> void:
	render.call_deferred()

func snap(filename: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var im = root.get_texture().get_image()
	im.save_png(ProjectSettings.globalize_path("res://../build/"+filename+".png"))

func render() -> void:
	var ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.lang = "zh"
	ui.data.sound = false
	ui.data.music = false
	ui.data.intro = true
	root.add_child(ui)
	ui.growth.p.effects = false
	ui.start("4-2/148")
	ui.input_digit(ui.model.answer[ui.model.selected])
	ui.model.auto_notes()
	ui.leave()
	ui.open_themes()
	await snap("gallery")
	for k in ui.Kit.IDS:
		ui.gallery.try_skin(k)
		await snap("try-home-"+k)
		ui.gallery.play_preview()
		if k=="south":
			ui.gallery.enter(3)
			await snap("conflict")
			ui.gallery.undo()
		await snap("demo-"+k)
		ui.skins.owned[k]=true
		ui.skins.apply(k)
		ui.home()
		await snap("cover-"+k)
		ui.play()
		await snap("grid-"+k)
		ui.L.english = true
		ui.home()
		await snap("cover-en-"+k)
		ui.L.english = false
	ui.queue_free()
	await process_frame
	print("RENDERED")
	quit()
