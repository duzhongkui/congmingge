extends SceneTree

var ui
var music

func _init() -> void:
	run.call_deferred()

func sliders() -> Array:
	return ui.panel.find_children("*","HSlider",true,false)

func stems(name_: String,shore: String) -> void:
	music._process(2.0)
	assert(music.track=="south" and music.arrangement==name_)
	assert(music.layers.size()==2)
	var finished := name_=="south_whisper"
	if finished: assert(not music.layers[1].stream)
	for i in (1 if finished else 2):
		var stream = music.layers[i].stream
		assert(stream.resource_path.ends_with(name_+("" if finished else ["_chords","_melody"][i])+".ogg"))
		assert(stream.loop and absf(stream.get_length()-160)<0.02)
		assert(not music.layers[i].stream_paused)
	assert(music.ambient_track==shore)
	assert(music.lakeside.stream.resource_path.ends_with(shore+".ogg"))
	assert(music.lakeside.stream.loop and absf(music.lakeside.stream.get_length()-48)<0.02)
	assert(not music.lakeside.stream_paused)

func settings() -> void:
	for lang in ["zh","en"]:
		ui.L.english = lang=="en"
		for height in [1280,1558]:
			ui.dev.sim_height = height
			ui.settings()
			var controls := sliders()
			assert(controls.size()==3)
			assert(controls[2].accessibility_name==ui.L.say("水乡环境音","Lake sounds"))
			for item in ui.panel.get_children():
				if item is HSlider or item is Button or item is Label:
					assert(Rect2(Vector2.ZERO,ui.panel.size).grow(1).encloses(item.get_rect()))
	sliders()[2].value = 29
	assert(ui.data.ambience and is_equal_approx(ui.data.ambient_volume,.29))
	assert(is_equal_approx(ui.data.music_volume,.40) and not ui.data.sound)
	sliders()[0].value = 0
	music._process(1)
	assert(not ui.data.music and music.layers[0].stream_paused)
	assert(is_equal_approx(music.ambient_level,.29) and not music.lakeside.stream_paused)
	sliders()[2].value = 0
	music._process(1)
	assert(not ui.data.ambience and music.lakeside.stream_paused)
	ui.toggle("music",false)
	music._process(1)
	assert(not music.layers[0].stream_paused and music.lakeside.stream_paused)
	ui.toggle("ambience",false)
	music._process(1)
	assert(is_equal_approx(music.ambient_level,.29))
	assert(not music.lakeside.stream_paused)
	ui.data.ambience = false
	ui.data.ambient_volume = 0
	ui.toggle("ambience",false)
	assert(is_equal_approx(ui.data.ambient_volume,.4))

func check_mix() -> void:
	music._process(1)
	for channel in music.layers:
		if channel.stream:
			assert(not channel.stream_paused and is_equal_approx(db_to_linear(channel.volume_db),ui.data.music_volume))
	assert(not music.lakeside.stream_paused and is_equal_approx(db_to_linear(music.lakeside.volume_db),ui.data.ambient_volume))

func transport() -> void:
	ui.home()
	music._process(1.0)
	var score = music.layers[0].stream
	var lake = music.lakeside.stream
	ui.start("6-4/63")
	music._process(1)
	check_mix()
	ui.hint()
	check_mix()
	ui.play()
	assert(music.layers[0].stream==score and music.lakeside.stream==lake)
	ui.pause_game()
	music._process(1)
	assert(music.layers[0].stream_paused and music.lakeside.stream_paused)
	ui.settings(true)
	sliders()[2].value = 47
	sliders()[0].value = 52
	music._process(1)
	assert(music.layers[0].stream_paused and music.lakeside.stream_paused)
	ui.play()
	music._process(1)
	check_mix()
	music.suspend(true)
	assert(music.lakeside.stream_paused and music.layers[1].stream_paused)
	music.suspend(false)
	music._process(1)
	check_mix()
	ui.home()

func songbook() -> void:
	var prefs = ui.preferences
	for lang in ["zh","en"]:
		ui.L.english = lang=="en"
		for height in [1280,1558]:
			ui.dev.sim_height = height
			ui.settings()
			var opened := false
			for b in ui.panel.find_children("*","Button",true,false):
				if b.accessibility_name.begins_with(ui.L.say("江南曲目","River music")):
					b.pressed.emit()
					opened = true
					break
			assert(opened and ui.page=="songbook" and sliders().size()==2)
			for node in ui.panel.get_children():
				if node is Button or node is Label or node is HSlider:
					assert(Rect2(Vector2.ZERO,ui.panel.size).grow(1).encloses(node.get_rect()))
	assert(music.selection()=="auto")
	prefs.preview_song("whisper")
	music._process(1)
	stems("south_whisper","south_water")
	assert(music.selection()=="auto" and music.playing_sample)
	prefs.preview_song("night")
	stems("south_night","south_water")
	assert(music.layers[1].stream)
	prefs.pick_song("night")
	assert(not music.playing_sample and music.selection()=="night")
	prefs.pick_song("auto")
	prefs.preview_song("whisper")
	prefs.back()
	assert(not music.playing_sample)
	stems("south","south_water")
	prefs.songbook()
	prefs.pick_song("day")
	ui.dev.hour = 21
	ui.home()
	stems("south","south_water")
	prefs.pick_song("night")
	ui.dev.hour = 12
	ui.home()
	stems("south_night","south_water")
	prefs.pick_song("whisper")
	ui.start("6-4/63")
	music._process(1)
	assert(music.arrangement=="south_whisper")
	check_mix()
	ui.hint()
	check_mix()
	ui.play()
	ui.pause_game()
	ui.settings(true)
	prefs.songbook()
	music._process(1)
	assert(music.layers[0].stream_paused)
	prefs.preview_song("whisper")
	music._process(1)
	assert(not music.layers[0].stream_paused)
	prefs.back()
	music._process(1)
	assert(music.layers[0].stream_paused)
	ui.settings()
	prefs.songbook()
	prefs.toggle_song("music")
	music._process(1)
	assert(not ui.data.music and music.layers[0].stream_paused)
	prefs.preview_song("whisper")
	music._process(1)
	assert(not ui.data.music and not music.layers[0].stream_paused)
	prefs.back()
	music._process(1)
	assert(not ui.data.music and not music.layers[0].stream)
	ui.toggle("music",false)
	music._process(1)
	assert(music.layers[0].stream and not music.layers[0].stream_paused)
	prefs.pick_song("auto")
	ui.home()
	assert(music.layers[1].stream)

func run() -> void:
	ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.intro = true
	ui.data.music = true
	ui.data.sound = false
	ui.data.lang = "zh"
	root.add_child(ui)
	music = ui.music
	ui.settings()
	assert(sliders().size()==2 and not music.lakeside.stream)
	ui.dev.open(false)
	ui.dev.date = "2026-04-01"
	ui.dev.hour = 10
	ui.skins.owned.south = true
	assert(ui.skins.apply("south"))
	ui.home()
	await process_frame
	stems("south","south_water")
	settings()
	transport()
	songbook()
	ui.dev.season = 6
	ui.home()
	await process_frame
	stems("south","south_rain")
	ui.dev.hour = 21
	ui.home()
	await process_frame
	stems("south_night","south_rain")
	ui.dev.hour = 13
	ui.data.appearance = 1
	ui.dev.season = 0
	ui.growth.p.calendar_awards["2026-12"] = true
	ui.data.wallpaper = "2026-12"
	ui.home()
	stems("south_night","south_water")
	ui.data.appearance = 0
	music._process(31.0)
	stems("south","south_water")
	ui.skins.apply("cafe")
	ui.home()
	music._process(1)
	assert(music.track=="cafe" and not music.lakeside.stream)
	music.audition("south",true)
	await process_frame
	stems("south","south_water")
	assert(music.playing_sample)
	music.restore()
	music._process(1)
	assert(music.track=="cafe" and not music.playing_sample and not music.lakeside.stream)
	ui.dev.exit()
	for old in [{"music":false},{"sound":false}]:
		ui.reload_profile(old)
		assert(not ui.data.ambience)
		assert(ui.data.south_score=="auto" and not ui.data.has("south_hum"))
	ui.queue_free()
	# Start the audio drain interval after the players have exited the tree.
	# A long frame spent swapping scores can otherwise consume the timer.
	await process_frame
	await create_timer(.3).timeout
	print("PASS Jiangnan score, ambient loops, settings, time and playback")
	quit()
