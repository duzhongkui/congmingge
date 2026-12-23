extends SceneTree

const South = preload("res://themes/jiangnan.gd")
const Friend = preload("res://themes/river_friend.gd")
const RiverScene = preload("res://themes/river_scene.gd")
var ui

func _init() -> void:
	run.call_deferred()

func by_meta(key: String,value: Variant) -> Control:
	for node in ui.panel.get_children():
		if node.has_meta(key) and node.get_meta(key)==value:
			return node
	assert(false,"Missing control %s=%s" % [key,value])
	return null

func button(title: String) -> Button:
	for b in ui.panel.get_children():
		if b is Button and (b.text==title or b.accessibility_name==title):
			return b
	assert(false,"Missing button "+title)
	return null

func check_dates() -> void:
	for year in range(1970,2101):
		var n := year-1970
		var pair: String = South.DATES[n/10].substr((n%10)*8,8)
		for start in [0,4]:
			var date := "%d-%s-%s" % [year,pair.substr(start,2),pair.substr(start+2,2)]
			assert(Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(date))==date)
			assert(South.holiday(date)==("spring" if start==0 else "moon"))
	for date in ["2025-01-29","2026-02-16","2026-02-17","2027-02-06"]:
		assert(South.holiday(date)=="spring")
	assert(South.holiday("2026-03-03")=="lantern")
	assert(South.holiday("2026-09-25")=="moon")
	assert(South.holiday("2025-10-06")=="moon")
	for date in ["2026-02-15","2026-03-04","2026-09-24","1969-01-01","2101-01-01"]:
		assert(South.holiday(date).is_empty())
	for i in range(1,14):
		var day = load(South.path(i,false))
		var night = load(South.path(i,true))
		assert(day and night and day!=night and day.get_size()==night.get_size())
		if i<=12:
			var thumb := South.thumbnail(i,true)
			assert(thumb.atlas and thumb.get_size()==Vector2(360,225))

func check_viewer() -> void:
	var key: String = ui.preview_key
	var saves: Dictionary = ui.data.games.duplicate(true)
	var awards: Dictionary = ui.growth.p.calendar_awards.duplicate(true)
	var wallpaper: String = ui.data.wallpaper
	by_meta("season_album",true).pressed.emit()
	assert(ui.page=="hub")
	for night in [true,false]:
		button(ui.L.say("夜景","Night") if night else ui.L.say("日景","Day")).pressed.emit()
		for month in [2,4,6,12]:
			by_meta("view_month",month).pressed.emit()
			var image = by_meta("river_art",month)
			assert(image.texture.resource_path==South.path(month,night))
			await process_frame
	ui.hub_back.call()
	assert(ui.page=="home" and ui.preview_key==key and ui.data.games==saves)
	assert(ui.data.wallpaper==wallpaper and ui.growth.p.calendar_awards==awards)

func swim() -> void:
	var fish = Friend.new(4,12,"",false,1)
	fish.size = Vector2(720,510)
	var tap := InputEventScreenTouch.new()
	tap.pressed = true
	tap.position = Vector2(240,399)
	fish.touch(tap)
	fish._process(0.82)
	assert(fish.at.x<430 and fish.afloat>0)
	for i in 200: fish._process(0.04)
	assert(fish.at.distance_to(fish.home)<1)
	fish.free()

func run() -> void:
	check_dates()
	swim()
	ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.merge({"lang":"zh","intro":true,"music":false,"sound":false,"ambience":false},true)
	root.add_child(ui)
	ui.dev.open(false)
	ui.dev.hidden_until = Time.get_ticks_msec()+60000
	ui.dev.date = "2026-03-03"
	ui.dev.hour = 21
	ui.skins.owned.south = true
	assert(ui.skins.apply("south"))
	ui.home()
	var art = by_meta("river_art",2)
	assert(art.texture.resource_path==South.path(2,true))
	assert(art.get_child(0) is RiverScene and not art.get_child(0).is_processing())
	assert(art.get_child(1) is Friend and art.get_child(1).festival=="lantern")
	assert(art.get_child(1).month==2)
	var perch: Vector2 = art.get_child(1).home
	ui.open_themes()
	var found := false
	for node in ui.panel.find_children("*","Control",true,false):
		if node is Friend:
			assert(node.month==2 and node.home==perch and node.festival=="lantern")
			found = true
	assert(found)
	ui.home()
	assert(South.context(ui,"2026-03").scene==3)
	ui.dev.date = "2026-04-21"
	for hour in [4,5,18,19]:
		ui.dev.hour = hour
		assert(South.context(ui).night==(hour==4 or hour==19))
	ui.dev.hour = 12
	ui.data.wallpaper = "2025-06"
	assert(South.context(ui).scene==4)
	ui.growth.p.calendar_awards["2025-06"] = true
	assert(South.context(ui).rain)
	ui.growth.p.calendar_awards["2025"] = true
	ui.data.wallpaper = "2025"
	assert(South.context(ui).scene==13)
	ui.hub.preview_backdrop("2025-06",ui.home)
	assert(by_meta("river_art",6).texture.resource_path==South.path(6,false))
	assert(ui.data.wallpaper=="2025")
	ui.hub_back.call()
	ui.dev.season = 4
	for en in [false,true]:
		ui.L.english = en
		for height in [1280,1558]:
			ui.dev.sim_height = height
			ui.home()
			for i in range(1,7):
				by_meta("level",i).pressed.emit()
				assert(ui.page=="home" and ui.data.home_size==i+3 and ui.data.games.is_empty())
				assert(ui.home_board.end.y<height and ui.home_board.size.x>=270)
				var start := button(ui.L.t("开始游戏"))
				assert(start.get_rect().end.y==ui.home_board.end.y+6)
				assert(button(ui.L.t("换一题")).get_rect().end.y<start.position.y)
				for b in ui.panel.get_children():
					if b is Button:
						assert(b.position.x>=0 and b.position.y>=0 and b.position.x+b.size.x<=720 and b.position.y+b.size.y<=height)
				await process_frame
		await check_viewer()
	ui.L.english = false
	ui.home()
	button("每日挑战").pressed.emit()
	assert(ui.page=="hub" and ui.data.games.is_empty())
	ui.home()
	by_meta("level",3).pressed.emit()
	button("开始游戏").pressed.emit()
	assert(ui.page=="play" and ui.model.n==6)
	var old: String = ui.key
	ui.model.state.time = 72.0
	ui.leave()
	assert(ui.preview_key==old and ui.data.games.has(old))
	assert(button("继续游戏").get_rect().end.y==ui.home_board.end.y+6)
	await check_viewer()
	button("换一题").pressed.emit()
	assert(ui.preview_key!=old and ui.data.games.has(old))
	button("返回上局").pressed.emit()
	if ui.page=="home": button("继续游戏").pressed.emit()
	assert(ui.page=="play" and ui.key==old and ui.model.state.time>=72)
	ui.leave()
	ui.skins.apply("cafe")
	ui.home()
	var original: String = ui.preview_key
	ui.open_themes()
	ui.gallery.try_skin("south")
	assert(ui.page=="peek" and ui.skins.id=="cafe" and ui.preview_key==original)
	ui.dev.exit()
	ui.queue_free()
	await process_frame
	print("PASS Jiangnan scroll, lunar dates, seasons, bilingual controls, viewer, saves and read-only gallery")
	quit()
