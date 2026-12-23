extends SceneTree

const L = preload("res://locale.gd")
var ui
var hub

func _init() -> void:
	run.call_deferred()

func run() -> void:
	ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.lang = "zh"
	ui.data.sound = false
	ui.data.music = false
	ui.data.ambience = false
	ui.data.intro = true
	root.add_child(ui)
	await process_frame
	hub = ui.hub
	await list_interactions()
	hub.wardrobe()
	hub.tasks()
	hub.history()
	hub.stats()
	hub.stats(true)
	hub.favorites()
	hub.weekly.open()
	await process_frame
	await calendar()
	await lists()
	for a in ui.growth.catalog:
		hub.detail(a,false)
		hub.p.earned[a.id]="2026-01-01"
		hub.detail(a,false)
	for i in 3:
		hub.select_section(i)
		assert(ui.data.honors_layout==i)
		hub.select_tab(i)
		await process_frame
	await check_titles_and_edges()
	ui.guide()
	await process_frame
	ui.queue_free()
	await process_frame
	await process_frame
	print("PASS hub")
	quit()

func check_titles_and_edges() -> void:
	var id := "daily_7"
	hub.wear(id)
	assert(hub.p.title==id)
	var title: String = ui.growth.title()
	for layout in 3:
		hub.select_section(layout)
		await process_frame
		var area: ScrollContainer = ui.panel.find_children("*","ScrollContainer",false,false)[0]
		assert(area.clip_contents and area.position.y>=110 and area.get_rect().end.y<=ui.panel_height()-36)
		assert(area.find_children("*","Label",true,false).any(func(l): return title in l.text))
		area.scroll_vertical = 180
		await process_frame
		assert(area.scroll_vertical>0)
	for theme in ui.Kit.IDS:
		ui.skins.owned[theme] = true
		assert(ui.skins.apply(theme))
		ui.home()
		var plate: Button = ui.panel.get_node("GrowthPlate")
		assert(plate.position.y>=104 and ui.panel.get_rect().size.x>=plate.get_rect().end.x)
		var label: Label = plate.get_node("EquippedTitle")
		var badge: Control = plate.get_node("EquippedMedal")
		assert(label.text==title and badge.get_rect().end.x<label.position.x)
		assert(badge.position.x>0 and label.get_rect().end.x<=plate.size.x)
		plate.pressed.emit()
		assert(ui.page=="hub")
	ui.hub.open_daily()
	assert(hub.journal.art.position.y>=184)
	ui.open_themes()
	ui.gallery.show_backgrounds()
	for b in ui.panel.find_children("*","Button",false,false):
		if b.text in [L.t("主题馆"),L.say("我的背景","Backdrops")]: assert(b.position.y>=112)
	hub.wear(id)
	assert(hub.p.title=="")
	ui.home()
	assert(not ui.panel.has_node("GrowthPlate"))

func list_interactions() -> void:
	for show in [hub.profile,hub.achievements,hub.levels]:
		show.call()
		await process_frame
		await process_frame
		var area: ScrollContainer = ui.panel.find_children("*","ScrollContainer",true,false)[0]
		var hit: Button
		for button in area.find_children("*","Button",true,false):
			assert(button.mouse_filter==Control.MOUSE_FILTER_PASS)
			if button.text or button.icon: continue
			for mode in ["pressed","hover_pressed"]:
				assert(button.get_theme_stylebox(mode).bg_color.a==0)
			if not hit: hit = button
		assert(hit and area.get_global_rect().has_point(hit.get_global_rect().get_center()))
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
		wheel.pressed = true
		wheel.position = hit.get_global_rect().get_center()
		wheel.global_position = wheel.position
		root.push_input(wheel,true)
		assert(area.scroll_vertical>0)
		wheel.pressed = false
		root.push_input(wheel,true)
	for english in [true,false]:
		L.english = english
		await process_frame
		await process_frame
		var source: ScrollContainer = ui.panel.find_children("*","ScrollContainer",true,false)[0]
		source.scroll_vertical = 250
		ui.panel.get_child(-1).pressed.emit()
		await process_frame
		await process_frame
		var area: ScrollContainer = ui.panel.get_child(-1)
		var body: Label = area.find_children("*","Label",true,false)[0]
		var bar := area.get_v_scroll_bar()
		assert(area.position.y+area.size.y==ui.panel_height()-46)
		if bar.visible:
			assert(bar.get_global_rect().position.x-body.get_global_rect().end.x>=16*ui.panel.scale.x)
		ui.hub_back.call()
		assert(ui.hub_back==hub.profile)
		await process_frame
		await process_frame
		assert(ui.panel.find_children("*","ScrollContainer",true,false)[0].scroll_vertical==250)

func calendar() -> void:
	ui.home()
	var prior: String = ui.preview_key
	var last: String = ui.data.last
	var today: String = ui.today()
	hub.day_detail(today)
	assert(ui.page=="hub" and ui.preview_key==prior)
	var cover = ui.panel.get_node("DailySheet")
	assert(cover.position==Vector2.ZERO and cover.size==ui.panel.size)
	var outside: Button = cover.find_children("*","Button",false,false)[0]
	assert(outside.get_theme_stylebox("pressed").bg_color.a==0)
	assert(outside.get_theme_stylebox("hover_pressed").bg_color.a==0)
	ui.hub_back.call()
	await process_frame
	assert(ui.page=="home" and ui.preview_key==prior)
	var month: String = ui.growth.shift(today.left(7)+"-01",-1).left(7)
	hub.calendar(month)
	var first := month+"-02"
	hub.journal.pick(first)
	hub.journal.open_selected()
	ui.hub_back.call()
	assert(hub.journal.selected==first)
	assert(ui.data.games.is_empty() and ui.data.last==last)
	var key: String = ui.daily_id(first)
	# A normal win on the same puzzle is not a win for the daily challenge.
	hub.p.stars[ui.growth.base(key)] = 3
	assert(hub.journal.action(first)=="补做挑战")
	var button = hub.journal.details.back()
	assert(first in button.text)
	button.pressed.emit()
	assert(ui.key==key and ui.page=="play")
	ui.leave()
	hub.calendar(month)
	assert(hub.journal.action(first)=="继续挑战")
	var before: Dictionary = ui.data.games.duplicate(true)
	hub.journal.pick(first)
	hub.journal.pick(month+"-03")
	hub.journal.pick(first)
	assert(ui.data.games==before and ui.data.last==key)
	var id: String = ui.growth.base(key)
	hub.bookmark(key,hub.profile)
	hub.toggle_bookmark(key,1,hub.profile)
	assert(ui.data.favorites[id]==[1] and hub.favorite_id(id)==key)
	hub.favorites(1)
	assert(ui.panel.find_children("*","ScrollContainer",true,false).size()==1)
	hub.filter_size(9 if int(id[0])!=9 else 4,false)
	assert(ui.panel.find_children("*","ScrollContainer",true,false).is_empty())
	hub.open_library()
	assert(hub.library_size==0 and hub.tag==-1)
	hub.solved()
	hub.sort_time(true)
	assert(hub.oldest)
	hub.open_library()
	hub.toggle_bookmark(key,1,hub.profile)
	assert(not ui.data.favorites.has(id) and ui.data.games==before)
	var result: Dictionary = ui.growth.settle(key,ui.data.games[key],today)
	assert(result.first_daily and result.daily_count==1)
	hub.after_daily(key)
	assert(hub.journal.selected==first and hub.journal.action(first)=="再玩一次")
	ui.start(key)
	ui.leave()
	assert(hub.journal.action(first)=="继续重玩")
	hub.journal.show_day(first)
	assert(hub.journal.action(ui.growth.shift(today,1))=="尚未开放")
	for d in ui.growth.month_size(month):
		ui.data.days[month+"-%02d" % (d+1)]=true
	hub.p.months[month] = ui.growth.month_size(month)
	ui.growth.unlock_calendar(month,false)
	hub.cups(int(month.left(4)))
	hub.journal.collection(month,hub.cups)
	hub.wallpaper(month)
	assert(ui.data.wallpaper==month and ui.page=="home")
	var undo: Button = ui.panel.get_child(-1)
	undo.pressed.emit()
	assert(ui.data.wallpaper=="")
	var year := month.left(4)
	hub.wallpaper(year)
	assert(ui.data.wallpaper=="")
	var old: Dictionary = hub.p.calendar_awards.duplicate()
	for i in 12: ui.growth.unlock_calendar("%s-%02d" % [year,i+1],false)
	assert(hub.p.calendar_awards.has(year))
	for skin in ui.Kit.IDS:
		ui.skins.owned[skin] = true
		ui.skins.apply(skin)
		hub.backgrounds(ui.home,int(year))
		await process_frame
		hub.preview_backdrop(year,ui.home)
		assert(ui.page=="hub" and ui.data.wallpaper=="")
		ui.hub_back.call()
		assert(ui.page=="home")
	hub.wallpaper(year)
	assert(ui.data.wallpaper==year)
	hub.wallpaper("")
	hub.p.calendar_awards = old
	assert(ui.data.wallpaper=="")
	for skin in ["cafe","orbit","handheld"]:
		ui.skins.apply(skin)
		hub.calendar(month)
		await process_frame

func lists() -> void:
	var first: Dictionary = hub.p.history[0]
	ui.data.timer = false
	for lang in [false,true]:
		L.english = lang
		hub.p.history = []
		for count in [0,1,8,9,50]:
			while hub.p.history.size()<count:
				var row: Dictionary = first.duplicate(true)
				row.day = ui.growth.shift(ui.today(),-hub.p.history.size()/3)
				hub.p.history.append(row)
			hub.history()
			await process_frame
			if count==0: continue
			var area: ScrollContainer = ui.panel.get_child(-1)
			assert(area.get_child(0).custom_minimum_size.y>=116*count)
			if count==50:
				area.scroll_vertical = 335
				hub.history_detail(first,area)
				ui.hub_back.call()
				await process_frame
				await process_frame
				assert(ui.panel.get_child(-1).scroll_vertical==335)
		hub.stats()
		hub.weekly.open()
		await process_frame
		hub.profile()
