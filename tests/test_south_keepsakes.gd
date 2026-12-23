extends SceneTree
## Without --capture, all checks run with the headless renderer.
const Keepsake = preload("res://progression/keepsake.gd")
const South = preload("res://themes/jiangnan.gd")
var ui
var view: SubViewport
var capture := false

func _init() -> void:
	run.call_deferred()

func frame(key: String) -> void:
	await process_frame
	if capture:
		await RenderingServer.frame_post_draw
		var output := ProjectSettings.globalize_path("res://../build/jiangnan-"+key+".png")
		assert(view.get_texture().get_image().save_png(output)==OK)

func run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	view = SubViewport.new()
	view.size = Vector2i(720,1280)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.merge({"lang":"zh","intro":true,"music":false,"sound":false,"ambience":false},true)
	view.add_child(ui)
	ui.dev.open(false)
	ui.dev.run("calendar/five")
	ui.dev.hidden_until = Time.get_ticks_msec()+60000
	ui.dev.hour = 14
	ui.growth.p.xp = ui.growth.required_xp(20)
	ui.growth.update_level()
	ui.skins.unlock()
	assert(ui.skins.apply("south"))
	for i in 16: ui.dev.fixtures.complete(ui.daily_id("2026-04-%02d" % (i+1)),i)
	var snapshot: Dictionary = ui.data.duplicate(true)
	var journal = ui.hub.journal
	ui.hub.open_daily()
	assert(journal.impressions.size()==16 and journal.art.stamps==2)
	assert(journal.art.title_text==South.month_title(4))
	assert(journal.art.art.resource_path==South.path(4,false))
	await frame("diary")
	journal.pick("2026-04-04")
	journal.open_selected()
	await frame("painting")
	ui.hub_back.call()
	assert(journal.selected=="2026-04-04")
	journal.open_tasks()
	ui.hub_back.call()
	assert(journal.selected=="2026-04-04")
	assert(ui.data.games==snapshot.games and ui.data.last==snapshot.last)
	var families := {}
	for family in 4:
		var members: Array = ui.hub.drawer_items(family)
		assert(not members.is_empty())
		for badge in members:
			assert(not families.has(badge.id))
			families[badge.id] = family
			assert(Keepsake.family(badge)==family)
	assert(families.size()==ui.growth.catalog.size() and families.size()==96)
	ui.hub.profile()
	await frame("cabinet")
	for family in 4:
		ui.hub.open_drawer(family)
		assert(ui.hub.drawer==family)
		for filter in 3:
			ui.hub.select_tab(filter)
			assert(ui.hub.drawer==family)
			if filter==0: await frame("drawer-"+str(family))
		ui.hub_back.call()
		assert(ui.hub.drawer==-1)
	for i in [1,2,0]:
		ui.hub.select_section(i)
		await frame("honors-"+str(i))
	assert(ui.growth.p.earned==snapshot.growth.earned)
	assert(ui.growth.p.xp==snapshot.growth.xp and ui.data.days==snapshot.days)
	ui.hub.detail(ui.growth.by_id.daily_7,true)
	await frame("souvenir")
	ui.hub.detail(ui.growth.by_id.perfect_500,true)
	await frame("locked")
	for day in range(17,22): ui.dev.fixtures.complete(ui.daily_id("2026-04-%02d" % day),day)
	ui.hub.after_daily(ui.daily_id("2026-04-21"))
	assert(journal.art.stamps==3 and journal.impressions.size()==21)
	ui.dev.fixtures.complete(ui.daily_id("2026-04-21"),3)
	ui.hub.after_daily(ui.daily_id("2026-04-21"))
	assert(journal.selected=="2026-04-21" and journal.impressions.size()==21)
	ui.hub.calendar("2026-04")
	journal.choose(2026)
	await frame("months")
	ui.dev.ui.year = 2028
	ui.dev.ui.month = 2
	ui.dev.run("month/all")
	ui.dev.hidden_until = Time.get_ticks_msec()+60000
	ui.dev.hour = 10
	assert(ui.skins.apply("south"))
	ui.hub.calendar("2028-02")
	assert(ui.hub.journal.art.stamps==4 and ui.hub.journal.impressions.size()==29)
	ui.hub.cups(2028)
	await frame("year")
	ui.hub.annual(2028,0)
	await frame("annual")
	ui.hub.journal.collection("2028-02",ui.hub.cups)
	await frame("collected")
	ui.hub.achievements()
	await frame("all")
	view.size = Vector2i(720,1558)
	ui.data.appearance = 1
	ui.L.english = true
	ui.dev.hour = 20
	ui.hub.calendar("2028-09")
	assert(ui.hub.journal.art.night and ui.hub.journal.art.art.resource_path==South.path(9,true))
	await frame("night")
	ui.hub.journal.open_selected()
	await frame("night-art")
	ui.hub.profile()
	await frame("night-honors")
	for date in ["2021-02","2024-02","2026-03"]:
		ui.hub.calendar(date)
		assert(ui.hub.journal.positions.size()==ui.growth.month_size(date))
		assert(ui.hub.journal.art.stamps==0)
	assert(ui.skins.apply("cafe"))
	ui.hub.calendar("2028-02")
	assert(ui.hub.journal.impressions.is_empty())
	assert(ui.growth.active_earned()==96)
	ui.dev.exit()
	view.queue_free()
	await process_frame
	await process_frame
	print("PASS Jiangnan journal and four keepsake families")
	quit()
