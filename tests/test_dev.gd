extends SceneTree

const Store = preload("res://dev/storage.gd")
var ui
var dev
var backup
var original: PackedByteArray

func _init() -> void:
	run.call_deferred()

func bounds() -> void:
	var panel := Rect2(Vector2.ZERO,ui.panel.size).grow(2)
	for node in ui.panel.find_children("*","Control",true,false):
		if not node.is_visible_in_tree() or not (node is Button or node is Label): continue
		if node.get_parent().get_parent() is ScrollContainer: continue
		var rect: Rect2 = ui.panel.get_global_transform().affine_inverse()*node.get_global_rect()
		assert(panel.encloses(rect),str([ui.page,node.text,rect,panel]))

func backup_checks() -> void:
	ui.dev.backups(ui.home)
	assert(ui.page=="backups")
	bounds()
	var code: String = backup.encode(ui.data)
	assert(var_to_bytes(backup.decode(code))==var_to_bytes(ui.data))
	var old: Dictionary = ui.data.duplicate(true)
	old.erase("combo_bubble")
	assert(not backup.decode(backup.encode(old)).is_empty())
	old.combo_bubble = "invalid"
	assert(backup.decode(backup.encode(old)).is_empty())
	for bad in ["",code.left(-1),"CG2"+code.substr(3),code.replace(".PLAYER.",".DEV.")]:
		backup.preview(bad)
		assert(backup.pending.is_empty())
	var damaged = ui.data.duplicate(true)
	damaged.games[ui.key].notes.pop_back()
	assert(backup.decode(backup.encode(damaged)).is_empty())
	damaged = ui.data.duplicate(true)
	damaged.growth.erase("stars")
	assert(backup.decode(backup.encode(damaged)).is_empty())
	damaged = ui.data.duplicate(true)
	damaged.games[ui.key].past[0][4] = {"bad":22}
	assert(backup.decode(backup.encode(damaged)).is_empty())
	for bad in [{"weeks":{"2026-04-06":{"count":2,"clean":1,"independent":1,"first":[12]}}},
			{"stats":{"active":"oops"}},{"history":[{}]},{"tasks":[{"kind":"daily"}]},{"first_sizes":{"A":"2026-11-01"}}]:
		damaged = ui.data.duplicate(true)
		damaged.growth.merge(bad,true)
		assert(backup.decode(backup.encode(damaged)).is_empty())
	damaged = ui.data.duplicate(true)
	damaged.favorites[ui.key] = [5]
	assert(backup.decode(backup.encode(damaged)).is_empty())
	assert(var_to_bytes(ui.data)==original)
	backup.preview(code)
	bounds()
	assert(not backup.pending.is_empty())
	assert(dev.back() and backup.pending.is_empty())
	assert(dev.back() and ui.page=="home")
	ui.data.lang = "zh" if ui.data.lang=="en" else "en"
	dev.backups(ui.home)
	backup.preview(code)
	backup.confirm()
	assert(ui.page=="backups" and backup.phase=="restored")
	assert(dev.back() and ui.page=="home")
	assert(ui.data.games.has("6-4/63") and ui.data.lang==backup.decode(code).lang)

func scoring() -> void:
	for i in 5:
		dev.run("last")
		var m = ui.model
		var key: String = ui.key
		assert(m.state["values"].count(0)==1 and m.selected==m.state["values"].find(0))
		var answer: int = m.answer[m.selected]
		if i==1: ui.fill_notes()
		if i in [3,4]:
			ui.input_digit(answer%m.n+1)
			ui.history(true)
		if i in [2,4]: ui.growth.assist(m.state,"详细推理")
		ui.input_digit(answer)
		assert(ui.growth.p.stars[key]==[3,3,2,2,1][i])
		assert(ui.growth.p.solo_sets.has(key)==(i in [0,3]))
		var before := var_to_bytes(ui.data)
		assert(ui.growth.settle(key,m.state,ui.today()).is_empty() and var_to_bytes(ui.data)==before)
		await process_frame

func cases() -> void:
	dev.run("compare")
	assert(ui.key=="6-4/63" and ui.model.selected==15 and ui.page=="play")
	await process_frame
	assert(is_instance_valid(dev.overlay))
	dev.overlay.expand()
	dev.overlay.steps()
	assert(ui.model.state.hints==0)
	dev.overlay.show_step(0)
	assert(ui.page=="hint" and ui.coach.stage==3 and ui.model.state.hints==1)
	assert(backup.valid(ui.data))
	ui.close_hint()
	await process_frame
	dev.overlay.expand()
	assert(is_instance_valid(dev.overlay.popup))
	dev.edit_report("six cells","expected")
	dev.edit_report("five cells","actual")
	dev.overlay.rate(2)
	assert(dev.report().actual=="five cells" and dev.rating()==2 and not dev.report().has("games"))
	assert(dev.back() and ui.page=="play")
	var before := var_to_bytes(ui.model.state)
	dev.overlay.switch_skin()
	assert(var_to_bytes(ui.model.state)==before)
	for target in ["line","cage","wrong"]:
		dev.run("board/"+target)
		assert(ui.page=="play")
		assert(ui.model.conflicts(1).is_empty()==(target=="wrong"))
		assert(not ui.model.conflicts(0).is_empty())
	dev.run("dense")
	assert(ui.model.n==9 and ui.model.state.notes.count(0)<20)
	dev.run("multiple")
	assert(ui.data.games.size()==4)
	var id: String = ui.data.last
	var state = ui.data.games[id].duplicate(true)
	dev.center()
	dev.resume()
	assert(ui.page=="play" and ui.key==id and ui.model.selected==state.cursor and ui.model.state.notes==state.notes)
	dev.center()
	dev.storage_test(true)
	assert(dev.recovered and ui.data.games.size()==4)
	dev.storage_test(false)
	assert(not dev.recovered and ui.data.games.size()==4)
	dev.run("legacy")
	assert(ui.data.games.size()==1 and ui.data.games.values()[0].legacy)
	for n in [0,1,8,9,50]:
		dev.run("history/"+str(n))
		assert(ui.growth.p.history.size()==n)
		assert(ui.data.completed==n and ui.growth.p.stars.size()==n-int(n>1))
		await process_frame
	dev.run("theme/all")
	assert(ui.skins.owned.size()==ui.Kit.IDS.size())
	dev.ui.year = 2028
	dev.ui.month = 2
	for preset in ["full","year","all","reset","last","finale"]:
		dev.run("month/"+preset)
		assert(dev.valid_save(dev.saved()))
		match preset:
			"full": assert(ui.growth.p.months["2028-02"]==29 and ui.growth.full_months("2028")==1)
			"year": assert(ui.growth.full_months("2028")==12)
			"all": assert(ui.growth.active_earned()==ui.growth.catalog.size())
			"reset": assert(ui.growth.p.calendar_awards.is_empty() and ui.growth.p.earned.is_empty())
			_:
				assert(ui.page=="play" and ui.key.ends_with("/2028-02-29"))
				assert(not ui.growth.p.calendar_awards.has("2028-02"))
				ui.input_digit(ui.model.answer[ui.model.selected])
				assert(ui.page=="win" and ui.last_result.month=="2028-02")
				assert(ui.last_result.has("year")==(preset=="finale"))
				ui.victory.skip()
		await process_frame
	dev.run("rewards")
	var rewards = dev.fixtures.rewards
	var snapshot := var_to_bytes(ui.data)
	var report: Dictionary = rewards.audit()
	assert(report.size()==20 and not report.values().has(false),str(report))
	assert(var_to_bytes(ui.data)==snapshot)
	rewards.jump()
	assert(ui.growth.level==30 and ui.skins.owned.size()==7)
	for lv in [1,20,100]:
		rewards.apply_level(lv)
		assert(ui.growth.level==lv and dev.valid_save(dev.saved()))
		for item in ui.hub.reward_list():
			assert(item.got==(lv>1 if item.skin=="handheld" else lv>=item.lv))
			if item.skin: continue
			ui.hub.rewards.detail(item,rewards.show)
			if item.got:
				var on: bool = ui.growth.enabled(item.lv)
				ui.hub.rewards.toggle(item,rewards.show)
				assert(ui.growth.enabled(item.lv)!=on)
		await process_frame
	for lv in [20,100]:
		rewards.apply_level(lv,true)
		assert(ui.growth.level==lv-1 and ui.page=="play")
		ui.input_digit(ui.model.answer[ui.model.selected])
		assert(ui.page=="win" and ui.growth.level>=lv)
		assert(ui.skins.owned.has("south") and ui.skins.owned.has("north"))
		assert(ui.growth.p.earned.has("summit_100")== (lv==100))
		ui.victory.skip()
		await process_frame
	for lv in [15,60,70,80,100]:
		ui.preview_finish("cafe",rewards.show,3,"reward"+str(lv))
		assert(ui.victory.prize.more==(lv==15) and ui.victory.effect(60)==(lv==60))
		assert(ui.victory.prize.comet==(lv==70) and ui.victory.prize.finale==(lv==80))
		assert(ui.victory.prize.coronation==(lv==100))
		ui.victory.frame(1.83,false)
		ui.victory.skip()
		await process_frame
	dev.ui.preview_skin("north")
	dev.ui.preview_season(10)
	dev.ui.preview_hour(14)
	assert(ui.skins.id=="north" and dev.season==10 and dev.hour==14)
	assert(dev.valid_save(dev.saved()))
	dev.run("calendar/year")
	assert(ui.growth.full_months("2026")==12 and ui.skins.current()=="north")
	dev.run("journeys")
	assert(ui.growth.p.journeys.south.size()==3 and ui.growth.p.journeys.north.size()==2)
	assert(not ui.growth.p.earned.has("horizons_3"))
	ui.input_digit(ui.model.answer[ui.model.selected])
	assert(ui.page=="win" and ui.last_result.medals.has("horizons_3") and dev.valid_save(dev.saved()))
	ui.victory.skip()
	dev.run("calendar/leap")
	assert(ui.today()=="2024-02-29")
	dev.run("manual")
	assert(backup.decode(backup.encode(ui.data)).has("growth"))
	assert(backup.decode(backup.encode(ui.data).replace(".DEV.",".PLAYER.")).is_empty())
	dev.center()
	dev.hints()
	assert(ui.page=="lab" and ui.lab.cases.size()==32)
	ui.lab.launch(ui.lab.cases.size())
	assert(ui.lab.active and ui.lab.report_file!=ui.lab.REPORT)
	ui.lab.exit()
	assert(ui.page=="dev" and not ui.lab.active)

func scenarios() -> void:
	dev.select(6)
	dev.ui.inset(140)
	dev.ui.height(1280)
	dev.run("first")
	assert(ui.preview_key=="4-0/0" and not ui.data.intro and ui.safe_rect.position.y>=140)
	ui.start(ui.preview_key)
	assert(ui.onboarding)
	dev.run("interrupted")
	assert(ui.page=="pause" and ui.model.state.teaching==1)
	dev.center()
	dev.resume()
	assert(ui.onboarding and ui.page=="teaching" and ui.teaching.step==1)
	for i in ui.teaching.TOTAL:
		dev.run("tutorial/"+str(i+1))
		assert(ui.page=="teaching" and ui.teaching.step==i)
	await process_frame
	for i in ui.Kit.IDS.size():
		var old_skin = ui.skins.id
		dev.overlay.switch_skin()
		await process_frame
		assert(ui.skins.id!=old_skin and ui.teaching.step==5 and ui.page=="teaching")
	dev.run("skipped")
	assert(not ui.onboarding)
	dev.center()
	dev.ui.inset(0)
	dev.ui.height(1558)
	for id in ["copy","current","board/empty","board/notes","board/half","new","badges",
			"gallery","guide","settings","stats/1","stats/50","play","pause","reset","theme/default",
			"theme/new","theme/some","calendar/four","calendar/five","calendar/six","calendar/start",
			"calendar/again","calendar/almost","calendar/first","calendar/full","calendar/past",
			"level","badge","unlock","replay","daily_last","result/1","result/2","result/3","result/many",
			"result/legend","result/record","result/month","result/year"]:
		dev.run(id)
		await process_frame
		assert(dev.valid_save(dev.saved()),id)
		assert(ui.page!="dev",id)
		if id.begins_with("result/"):
			assert(dev.rating()==3 and ui.page=="preview_end")
			ui.victory.skip()
			if id=="result/year": assert(ui.victory.badges.size()==13)
			if id=="result/month": assert(ui.victory.badges.size()==1)
			if id=="result/legend": assert(ui.victory.grid.model.n==9)
			if id=="result/record": assert(ui.victory.r.previous_best>ui.victory.r.time)
		if id=="current": assert(ui.key=="6-4/63" and ui.model.selected==15)
		if id=="unlock": assert(ui.growth.p.xp==ui.growth.required_xp(12)-1)
		if id=="replay": assert(ui.growth.p.stars.has(ui.key))
		if id=="daily_last": assert(ui.key.count("/")==2)
		if id=="calendar/full":
			ui.data.wallpaper = "2026-04"
			assert(backup.valid(ui.data))
	dev.center()
	dev.ui.preview_hour(22)
	assert(dev.hour==22 and ui.page=="home")
	dev.center()
	dev.ui.grace(true)
	dev.run("last")
	var d: int = ui.model.answer[ui.model.selected]
	ui.input_digit(d%ui.model.n+1)
	ui.input_digit(0)
	assert(ui.model.state.errors==0)
	dev.center()
	dev.ui.grace(false)
	dev.ui.height(0)

func storage() -> void:
	var tmp := "user://dev_test_"+str(OS.get_process_id())+".dat"
	assert(Store.save(tmp,{"test":1}))
	assert(Store.save(tmp,{"test":2}))
	assert(Store.read_save(tmp).test==2 and Store.read_save(tmp+".bak").test==1)
	assert(not Store.save(tmp+"/no.dat",{}))
	assert(Store.read_save(tmp).test==2)
	var f := FileAccess.open(tmp,FileAccess.READ)
	var saved = f.get_var()
	assert(bytes_to_var(saved.payload).test==2)
	f.close()
	assert(Store.replace(tmp,"broken".to_utf8_buffer()) and Store.read_save(tmp).is_empty())
	assert(Store.save(tmp,{"test":3},true))
	assert(Store.read_save(tmp).test==3 and Store.read_save(tmp+".bak").test==1)
	for p in [tmp,tmp+".bak"]: DirAccess.remove_absolute(p)

func run() -> void:
	storage()
	ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.intro = true
	ui.data.lang = "zh"
	ui.data.sound = false
	ui.data.music = false
	root.add_child(ui)
	dev = ui.dev
	backup = dev.backup
	ui.start("6-4/63")
	ui.pick(15)
	ui.fill_notes()
	ui.pause_game()
	original = var_to_bytes(ui.data)
	backup_checks()
	ui.start("6-4/63")
	ui.pause_game()
	ui.settings(true)
	original = var_to_bytes(ui.data)
	var model = ui.model
	var elapsed: float = model.state.time
	for i in 5: ui.lab.tap(true)
	assert(dev.active and ui.page=="dev")
	for en in [false,true]:
		dev.ui.language(en)
		for i in dev.ui.PAGES.size():
			dev.select(i)
			await process_frame
			bounds()
	await cases()
	await scenarios()
	await scoring()
	dev.run("multiple")
	dev.exit()
	assert(not dev.active and ui.page=="pause" and ui.model==model and model.state.time==elapsed)
	assert(var_to_bytes(ui.data)==original and ui.lab.report_file==ui.lab.REPORT)
	dev.open(true)
	dev.resume()
	assert(ui.page=="play" and ui.data.games.size()==4)
	dev.exit()
	assert(var_to_bytes(ui.data)==original)
	ui.queue_free()
	await process_frame
	print("DEV & backups OK")
	quit()
