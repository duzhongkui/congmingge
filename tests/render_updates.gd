extends SceneTree
# Reproducible in-engine screenshots. Synthetic progress lives only in memory.
var ui
var view: SubViewport
var tall := false

func _init():
	run.call_deferred()

func snap(fname):
	await process_frame
	await RenderingServer.frame_post_draw
	var file = "res://../build/"+ui.colors.id+"-"+fname+("-en" if tall else "")+".png"
	assert(view.get_texture().get_image().save_png(ProjectSettings.globalize_path(file))==OK)

func run():
	tall = "en" in OS.get_cmdline_user_args()
	view = SubViewport.new()
	view.size = Vector2i(720,1558 if tall else 1280)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	for theme in ["cafe","orbit","handheld"]:
		ui = preload("res://main.tscn").instantiate()
		ui.preview = true
		ui.data.lang = "en" if tall else "zh"
		ui.data.intro = true
		ui.data.sound = false
		ui.data.music = false
		view.add_child(ui)
		OS.low_processor_usage_mode = false
		ui.skins.apply(theme)
		ui.growth.p.effects = false
		ui.home()
		await snap("newhome")
		ui.hub.profile()
		await snap("empty")
		ui.start("9-5/40")
		for i in 81:
			if ui.model.group[i][0].ends_with("÷"):
				ui.pick(i)
				break
		for i in 4:
			ui.data.debug_grid=i
			ui.board.queue_redraw()
			await snap("grid"+str(i))
		ui.data.debug_grid=2
		ui.fill_notes()
		await snap("notes9")
		ui.hub.toggle_bookmark(ui.key,1,ui.play)
		ui.settings()
		var sliders = ui.panel.find_children("*","HSlider",false,false)
		sliders[0].value = 40
		sliders[1].value = 75
		await snap("vol")
		ui.data.music = false
		ui.data.sound = false
		ui.hub.calendar()
		await snap("month")
		ui.hub.journal.open("2024-02")
		await snap("past")
		ui.hub.journal.choose(2024)
		await snap("choose")
		ui.dev.fixtures.records(19)
		ui.hub.toggle_bookmark(ui.growth.p.history[0].key,0,ui.home)
		ui.hub.favorites()
		await snap("saved")
		ui.open_games()
		await snap("ongoing")
		for i in 3:
			ui.hub.select_section(i)
			await snap("hall"+str(i))
		ui.hub.achievements()
		await snap("album")
		ui.hub.solved()
		await snap("solved")
		ui.settings()
		ui.dev.open(false)
		ui.dev.select(4)
		await snap("devyear")
		ui.dev.ui.year=2028
		ui.dev.ui.month=2
		ui.dev.run("month/finale")
		for i in ui.model.answer.size():
			if ui.model.state["values"][i]==0:
				ui.pick(i)
				ui.input_digit(ui.model.answer[i])
				break
		ui.victory.skip()
		await snap("finale")
		ui.dev.exit()
		ui.home()
		for i in 12:
			ui.growth.unlock_calendar("2026-%02d" % (i+1),false)
		ui.hub.backgrounds(ui.home,2026)
		await snap("scenes")
		ui.hub.backgrounds(ui.home,2026,1040)
		await snap("annual")
		ui.hub.preview_backdrop("2026-12",ui.home)
		await snap("scene-trial")
		for scene in ["2026-02","2026-07","2026-10","2026-12","2026"]:
			ui.hub.wallpaper(scene,false)
			await snap("home-"+scene)
		ui.hub.wallpaper("2026-01")
		await snap("undo")
		ui.queue_free()
		await create_timer(0.22).timeout
	quit()
