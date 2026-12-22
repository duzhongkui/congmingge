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
		seed(123)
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
		for i in [1,2,3,5,7,8,10,11,12]:
			var day = ui.growth.shift(ui.growth.today,-i)
			ui.data.days[day] = true
			ui.growth.count_month(day)
		ui.data.home_size = 4
		ui.landing("","4-0/0")
		await snap("cover")
		ui.start("4-3/169")
		ui.model.state.time = 86.0
		ui.pick(6)
		ui.input_digit(ui.model.answer[6])
		await snap("4")
		ui.pause_game()
		await snap("pause")
		ui.start("6-4/63")
		ui.model.state.time = 576.0
		ui.fill_notes()
		ui.pick(15)
		await snap("6")
		ui.combinations()
		await snap("combos")
		ui.play()
		ui.hint()
		await snap("hint")
		ui.show_hint(2)
		await snap("method")
		ui.show_hint(3,1)
		await snap("why")
		ui.coach.why()
		for j in 5:
			ui.coach.render(j)
			await snap("step"+str(j+1))
		ui.coach.close()
		var animate := not tall and "motion" in OS.get_cmdline_user_args()
		ui.growth.p.effects = animate
		for i in 36:
			if ui.model.fixed(i): continue
			ui.model.selected = i
			ui.input_digit(ui.model.answer[i])
		if animate:
			ui.victory.transition.pause()
			for frame in range(61):
				ui.victory.frame(frame/20.0,false)
				await snap("transition%02d" % frame)
			ui.victory.skip()
			ui.growth.p.effects = false
		await snap("win")
		ui.victory.details()
		await snap("details")
		ui.results()
		ui.settings()
		ui.dev.open(false)
		await snap("dev")
		ui.dev.hints()
		await snap("lab")
		ui.lab.exit()
		ui.dev.exit()
		ui.start(ui.daily_id())
		ui.leave()
		ui.start("9-5/40")
		ui.fill_notes()
		ui.model.pencil = true
		ui.model.state.time = 243.0
		ui.refresh()
		await snap("9")
		ui.locked = 5
		ui.refresh()
		await snap("locked")
		ui.leave()
		await snap("resume")
		ui.open_games()
		await snap("games")
		ui.hub.calendar()
		await snap("calendar")
		ui.settings()
		await snap("settings")
		ui.preferences.comfort()
		await snap("comfort")
		ui.guide()
		await snap("guide")
		ui.dev.backups(ui.home)
		await snap("backups")
		ui.hub.profile()
		await snap("hub")
		ui.hub.select_section(1)
		await snap("collection")
		ui.hub.select_section(2)
		await snap("stats")
		ui.open_themes()
		await snap("gallery")
		ui.data.intro = false
		ui.start("4-0/0")
		ui.pick(ui.model.selected)
		await snap("intro")
		ui.finish_intro()
		ui.toggle_focus()
		ui.fill_notes()
		await snap("focus")
		ui.queue_free()
		await process_frame
	quit()
