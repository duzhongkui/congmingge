extends SceneTree

const North = preload("res://themes/prairie.gd")
const Pony = preload("res://themes/prairie_scene.gd")
var ui

func _init() -> void:
	run.call_deferred()

func check_scene(month: int,night: bool) -> void:
	var state := North.sample(month,night)
	var found := false
	var levels := 0
	for item in ui.panel.get_children():
		if item.has_meta("level"): levels += 1
		if not item.has_meta("prairie_art"): continue
		found = true
		assert(item.get_meta("prairie_art")==month and item.texture.resource_path==state.texture)
		assert(item.size==Vector2(720,450))
		assert(item.get_child(0) is Pony)
	assert(found and levels==6)
	assert(ui.home_board.end.y<=ui.panel.size.y)

func run() -> void:
	ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.merge({"lang":"zh","intro":true,"sound":false,"music":true},true)
	root.add_child(ui)
	ui.dev.open(false)
	ui.dev.fixtures.fresh("2026-04-20")
	ui.skins.owned.north = true
	assert(ui.skins.apply("north"))
	ui.data.north_ambience = true
	ui.data.north_volume = .21
	ui.data.south_score = "whisper"
	ui.data.ambient_volume = .64
	ui.dev.hidden_until = Time.get_ticks_msec()+60000
	var titles := {}
	for m in range(1,14):
		var name := North.title(m)
		assert(not titles.has(name))
		titles[name] = true
		for dark in [false,true]:
			var art = load(North.sample(m,dark).texture)
			assert(art.get_size()==Vector2(1080,675))
			if m<13: assert(North.thumbnail(m,dark).get_size()==Vector2(360,225))
	for item in [[7,14,1280],[5,21,1558],[12,21,1280],[4,14,1558]]:
		ui.dev.season = item[0]
		ui.dev.hour = item[1]
		ui.dev.sim_height = item[2]
		ui.home()
		check_scene(item[0],item[1]==21)
		assert(ui.music.arrangement==("north_night" if item[1]==21 else "north"))
		var expected: String = {4:"north_water",12:"north_fire"}.get(item[0],"north_wind")
		assert(ui.music.ambient_track==expected)
		ui.music._process(2.0)
		assert(is_equal_approx(ui.music.ambient_level,.21))
		assert(ui.music.lakeside.stream.loop and absf(ui.music.lakeside.stream.get_length()-48)<.02)
		await process_frame
	ui.start(ui.preview_key)
	ui.music._process(2.0)
	assert(is_equal_approx(ui.music.ambient_level,.105))
	assert(is_equal_approx(ui.data.north_volume,.21))
	assert(ui.backdrop.artwork.resource_path==North.sample(4,false).texture)
	ui.hint()
	ui.music._process(2.0)
	assert(is_equal_approx(ui.music.ambient_level,.105))
	ui.close_hint()
	ui.pause_game()
	ui.music._process(2.0)
	assert(ui.music.ambient_level==0.0 and ui.music.lakeside.stream_paused)
	ui.play()
	ui.leave()
	ui.preview_finish("north",ui.home,3,"legend")
	assert(ui.victory.prize.landscape.resource_path==North.sample(4,false).texture)
	ui.victory.skip()
	ui.home()
	ui.dev.season = 0
	ui.growth.p.calendar_awards["2025-10"] = true
	ui.hub.wallpaper("2025-10",false)
	check_scene(10,false)
	ui.dev.hour = 22
	ui.home()
	check_scene(10,true)
	ui.prairie_album(10,true)
	assert(ui.panel.get_children().filter(func(n): return n.has_meta("view_month")).size()==12)
	ui.growth.p.effects = true
	ui.data.effects_strength = 1.0
	ui.view_scene("2026-12",ui.home,true,true)
	ui.music._process(2.0)
	assert(is_equal_approx(ui.music.ambient_level,.21))
	assert(ui.music.ambient_track=="north_fire")
	var viewer = ui.panel.get_node("ScenicViewer")
	viewer.step(1)
	assert(viewer.period=="2026-01" and ui.music.ambient_track=="north_wind")
	viewer.toggle_light()
	assert(viewer.art.art.resource_path==North.sample(1,false).texture)
	viewer.rotate_view()
	var pos: Vector2 = viewer.art.position+Vector2(349,337)*viewer.art.scale
	for i in 3:
		viewer.begin(pos)
		viewer.end(pos)
	assert(viewer.friend.herd>=0 and viewer.friend.target==349)
	viewer.friend._process(.31)
	assert(viewer.friend.x<524)
	viewer.close()
	assert(ui.data.wallpaper=="2025-10" and not ui.growth.p.calendar_awards.has("2026-01"))
	ui.growth.p.effects = false
	ui.view_scene("2026-07",ui.home,true,false)
	assert(not ui.panel.get_node("ScenicViewer").friend.is_processing())
	ui.settings()
	assert(ui.panel.find_children("*","HSlider",true,false).size()==3)
	ui.preferences.songbook()
	ui.preferences.preview_song("home")
	assert(ui.music.arrangement=="north_home" and ui.music.selection()=="auto")
	ui.preferences.pick_song("home")
	assert(ui.data.north_score=="home" and ui.data.south_score=="whisper")
	ui.preferences.toggle_song("north_ambience")
	ui.music._process(2)
	assert(ui.music.ambient_level==0 and ui.data.ambience and ui.data.ambient_volume==.64)
	assert(ui.hub.medal(ui.growth.by_id.unique_1,0,0,70).symbol=="mountain")
	ui.skins.owned.south = true
	assert(ui.skins.apply("south"))
	ui.home()
	assert(ui.music.arrangement=="south_whisper" and ui.music.ambient_track.begins_with("south_"))
	ui.skins.apply("cafe")
	ui.home()
	ui.music._process(2)
	assert(ui.music.track=="cafe" and not ui.music.lakeside.stream)
	assert(ui.hub.medal(ui.growth.by_id.unique_1,0,0,70).symbol==ui.growth.by_id.unique_1.symbol)
	ui.dev.exit()
	ui.queue_free()
	await process_frame
	await create_timer(.35).timeout
	print("PASS Prairie scenes, album, touch, trail and audio isolation")
	quit()
