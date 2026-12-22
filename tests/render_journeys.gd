extends SceneTree
var ui
var suffix := ""

func _init() -> void:
	render.call_deferred()

func snap(filename: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../build/"+filename+suffix+".png"))

func render() -> void:
	ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.lang = "zh"
	ui.data.sound = false
	ui.data.music = false
	ui.data.intro = true
	root.add_child(ui)
	ui.dev.open(false)
	ui.dev.ui.year = 2028
	ui.dev.ui.month = 2
	ui.dev.run("month/all")
	ui.dev.hidden_until = Time.get_ticks_msec()+60000
	for en in [false,true]:
		ui.L.english = en
		suffix = "-en" if en else ""
		ui.skins.apply("south")
		ui.hub.cups(2028)
		await snap("annual")
		ui.hub.annual(2028,0)
		await snap("annual-detail")
		ui.hub.journal.collection("2028-02",ui.hub.cups)
		await snap("month-detail")
		ui.hub.profile()
		await snap("honors")
		ui.hub.achievements()
		await snap("album")
		ui.hub.levels()
		await snap("route")
		for item in ui.hub.reward_list():
			if item.lv in [8,40,50,80,100]:
				ui.hub.rewards.detail(item,ui.hub.levels)
				await snap("award-"+str(item.lv))
		if not en:
			for id in ui.Kit.JOURNEYS:
				ui.preview_finish(id,ui.home,3,"legend")
				if ui.victory.transition: ui.victory.transition.kill()
				ui.victory.frame(1.93,false)
				await snap("legend-"+id)
			ui.preview_finish("south",ui.home,3,"year")
			ui.victory.skip()
			await snap("seals")
			for id in ["north","south"]:
				ui.skins.apply(id)
				ui.dev.hour = 14
				for month in [4,7,10,1]:
					ui.dev.season = month
					ui.home()
					await snap(id+"-"+str(month))
		ui.dev.fixtures.rewards.run_checks()
		await snap("dev-rewards")
	ui.dev.exit()
	ui.queue_free()
	await process_frame
	print("RENDERED")
	quit()
