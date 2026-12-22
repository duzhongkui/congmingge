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
	ui.data.intro = true
	root.add_child(ui)
	await process_frame
	hub = ui.hub
	hub.profile()
	await process_frame
	hub.levels()
	hub.rules()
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
	for i in 10:
		hub.select_tab(i)
		await process_frame
	ui.guide()
	await process_frame
	print("PASS hub")
	quit()

func calendar() -> void:
	ui.home()
	var prior: String = ui.preview_key
	var last: String = ui.data.last
	var today: String = ui.today()
	hub.day_detail(today)
	assert(ui.page=="hub" and ui.preview_key==prior)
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
	hub.wallpaper(month,ui.home)
	assert(ui.data.wallpaper==month)
	hub.wallpaper("",ui.home)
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
