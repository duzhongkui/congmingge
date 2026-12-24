extends SceneTree

var ui

func _init() -> void:
	run.call_deferred()

func next_index() -> int:
	return ui.model.state["values"].find(0)

func finish_board() -> void:
	var m = ui.model
	for i in m.n*m.n:
		if not m.fixed(i) and m.state["values"][i]!=m.answer[i]:
			ui.pick(i)
			ui.input_digit(m.answer[i])
	assert(ui.page=="win")

func opening() -> void:
	assert(ui.page=="home" and ui.colors.id=="cafe" and not ui.data.intro)
	ui.start(ui.daily_id())
	var id = ui.key
	ui._process(5)
	assert(ui.onboarding and ui.page=="teaching" and ui.model.state.time==0)
	var saved_values: Array = ui.model.state["values"].duplicate()
	ui.teaching.next()
	assert(ui.teaching.step==1 and ui.model.state["values"]==saved_values and ui.model.state.time==0)
	ui.teaching.previous()
	ui.teaching.close()
	assert(ui.data.intro and not ui.onboarding and ui.page=="play")
	assert(ui.model.state["values"]==saved_values and ui.model.state.time==0)
	# Earn the two early badges through real moves after dismissing the lesson.
	ui.pick(next_index())
	ui.toggle_pen()
	ui.input_digit(1)
	ui.toggle_pen()
	ui.input_digit(ui.model.answer[ui.model.selected])
	assert(ui.key==id and ui.model.state.badges_in_play.size()==2)
	ui.settings(true)
	ui.guide()
	ui.preferences.restart_guide()
	assert(ui.page=="teaching" and ui.onboarding)
	ui.teaching.close()
	ui.leave()
	ui.start("6-4/63")
	assert(not ui.onboarding and not ui.model.state.errors)

func board_controls() -> void:
	ui.pick(15)
	ui.fill_notes()
	var snap = ui.model.snapshot()
	ui.toggle_focus()
	assert(ui.data.focus and ui.backdrop.focus and ui.clock.text.is_empty())
	ui.input_digit(0)
	ui.history(true)
	ui.toggle_focus()
	assert(ui.model.snapshot()==snap and not ui.data.focus)
	assert(ui.growth.star_reasons(ui.model.state).is_empty())
	ui.data.region = true
	ui.pick(13)
	assert(ui.region_text().begins_with("30×"))
	ui.model.state["values"][14] = 5
	var a = ui.region_text()
	assert(a.ends_with("× 6"))
	var solution = ui.model.answer
	ui.model.answer = []
	assert(ui.region_text()==a)
	ui.model.answer = solution
	ui.model.state["values"][14] = 0
	ui.data.region = false
	ui.bookmark()
	ui.hub.toggle_bookmark(ui.key,1,ui.play)
	ui.hub_back.call()
	assert(ui.page=="play" and ui.data.favorites[ui.key]==[1])
	ui.leave()
	ui.swap()
	var swap = ui.preview_key
	var before = var_to_bytes(ui.data.games)
	ui.hub.open_daily()
	ui.hub.journal.pick(ui.growth.shift(ui.today(),-1))
	ui.hub_back.call()
	assert(ui.page=="home" and ui.preview_key==swap and var_to_bytes(ui.data.games)==before)
	ui.start("6-4/63")
	ui.pick(13)
	ui.toggle_pen()
	ui.input_digit(1)
	ui.toggle_pen()
	assert(ui.dev.backup.valid(ui.data))

func victory() -> void:
	ui.growth.p.effects = true
	var s = ui.model.state
	ui.data.timer = false
	finish_board()
	var xp: int = ui.growth.p.xp
	var result = ui.last_result
	assert(result.stars==3 and result.xp==result.badge_xp+result.task_xp+result.play_xp)
	assert(xp-result.before_xp==result.xp)
	assert(result.badge_xp>=10 and ui.victory.shield.visible)
	ui.victory.transition.pause()
	for t in [0.0,0.25,0.60,0.82,1.11,1.52,1.8,2.16,2.37,2.52,2.72,2.95]:
		ui.victory.frame(t)
		assert(ui.growth.p.xp==xp and ui.page=="win")
	ui.victory.skip()
	assert(not ui.victory.shield.visible)
	ui.win()
	ui.victory.details()
	ui.victory.finished_grid()
	ui.back_from_result()
	assert(ui.page=="result_info" and not ui.panel.has_meta("back_to_details"))
	ui.back_from_result()
	assert(ui.last_result==result and ui.growth.p.xp==xp and ui.data.completed==1)
	assert(not ui.victory.shield.visible and not ui.data.games.has(result.key))
	assert(ui.growth.settle(result.key,s,ui.today()).is_empty())
	ui.start(ui.daily_id())
	finish_board()
	var k = ui.key
	ui.victory.skip()
	assert(ui.last_result.first_daily and ui.data.days.has(ui.today()))
	# The daily round earned two badges before the other board was opened.
	assert(ui.last_result.xp+result.xp==ui.growth.p.xp)
	assert(ui.last_result.xp>ui.growth.p.xp-xp)
	ui.hub.after_daily(k)
	assert(ui.hub.journal.selected==ui.today() and ui.data.completed==2)
	ui.start(k)
	ui.growth.p.effects = false
	finish_board()
	assert(not ui.last_result.first_daily and ui.last_result.replay and ui.growth.p.months[ui.today().left(7)]==1)
	assert(ui.data.completed==3 and ui.victory.time==ui.victory.DURATION)
	ui.home()

func controls() -> void:
	assert(ui.data.show_target and ui.data.music and is_equal_approx(ui.data.music_volume,0.4))
	ui.settings()
	var sliders = ui.panel.find_children("*","HSlider",true,false)
	assert(sliders.size()==2)
	sliders[0].value = 27
	assert(ui.data.music and is_equal_approx(ui.data.music_volume,0.27))
	sliders[0].value = 0
	assert(not ui.data.music)
	ui.toggle("music",false)
	assert(ui.data.music and is_equal_approx(ui.data.music_volume,0.27))
	ui.home()

func check_mix(gain: float) -> void:
	ui.music._process(2.0)
	for layer in ui.music.layers:
		if not layer.stream: continue
		assert(not layer.stream_paused and is_equal_approx(db_to_linear(layer.volume_db),gain))

func media() -> void:
	ui.music._process(2.0)
	assert(ui.music.track=="cafe")
	check_mix(.27)
	var stem = ui.music.layers[0].stream
	assert(stem.loop and absf(stem.get_length()-160.0)<0.02)
	ui.start("9-5/40")
	var aids = ui.model.state.aids.duplicate()
	var ops := {}
	for cage in ui.model.cages:
		ui.pick(cage[1][0])
		assert(ui.target_label.text==ui.target_text())
		if ui.model.fixed(ui.model.selected): assert(ui.target_label.text.begins_with("固定数字"))
		else:
			ops[cage[0].right(1)] = true
			assert(cage[0].right(1) in ui.target_label.text)
	assert(ops.size()==4 and ui.model.state.aids==aids)
	ui.toggle_focus()
	assert(ui.target_label.text==ui.target_text())
	ui.toggle_focus()
	ui.music._process(2.0)
	assert(ui.music.layers[0].stream==stem)
	check_mix(.27)
	ui.hint()
	check_mix(.27)
	ui.play()
	ui.pause_game()
	ui.music._process(1.0)
	assert(ui.music.layers[0].stream_paused)
	ui.music.suspend(true)
	ui.music.suspend(false)
	ui.music._process(1.0)
	assert(ui.music.layers[0].stream_paused)
	ui.play()
	ui.music._process(1.0)
	check_mix(.27)
	ui.data.music_volume = 1.0
	for theme in preload("res://themes/collection.gd").IDS:
		ui.skins.id = theme
		ui.music.scene("home")
		check_mix(1.0)
		var song = ui.music.layers[0].stream
		ui.music.dim = 3.0
		for scene in ["play","notes","combinations","hint","report"]:
			ui.music.scene(scene)
			check_mix(1.0)
			assert(ui.music.layers[0].stream==song)
	ui.skins.id = "cafe"
	ui.data.music_volume = .27
	ui.home()
	ui.settings()
	ui.data.sound_volume = 0
	ui.data.sound = false
	ui.toggle("sound",false)
	assert(ui.data.sound and ui.data.sound_volume>0)
	for k in ["cafe","handheld","orbit"]:
		ui.music.audition(k,true)
		await process_frame
		assert(ui.music.track==k and ui.music.playing_sample)
		for layer in ui.music.layers:
			assert(layer.stream.loop and absf(layer.stream.get_length()-160.0)<0.02)
		ui.music.restore()
		await process_frame
	ui.growth.p.effects = true
	ui.open_themes()
	var original = var_to_bytes(ui.data)
	ui.gallery.try_skin("orbit")
	ui.gallery.change_scene(ui.gallery.FINISH)
	ui.victory.skip()
	ui.gallery.change_theme(1)
	ui.victory.skip()
	ui.gallery.back()
	assert(ui.data.completed==3 and var_to_bytes(ui.data)==original)

func run() -> void:
	ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.lang = "zh"
	root.add_child(ui)
	controls()
	opening()
	board_controls()
	victory()
	await media()
	ui.dev.open(false)
	ui.dev.sim_top = 90
	ui.dev.sim_height = 1558
	ui.start("6-4/63")
	assert(ui.panel.position.y>=89.99 and ui.panel.get_global_rect().end.y<=ui.size.y+0.01)
	ui.dev.run("result/many")
	assert(ui.page=="preview_end")
	ui.victory.toggle_pause()
	ui.victory.rate()
	ui.victory.replay()
	ui.victory.skip()
	assert(ui.victory.xp_label.text=="+%d EXP" % ui.victory.r.xp)
	assert(ui.victory.items.size()==4)
	ui.victory.show_award(1)
	assert(ui.victory.reward_index==1)
	ui.victory.show_award(-1)
	assert(ui.victory.reward_index==0)
	ui.victory.close_preview()
	ui.dev.exit()
	assert(ui.data.completed==3)
	ui.queue_free()
	# Allow Godot's audio thread to release the last two streaming voices.
	await create_timer(0.25).timeout
	print("PASS in-game guide, music, safety, score ledger and animations")
	quit()
