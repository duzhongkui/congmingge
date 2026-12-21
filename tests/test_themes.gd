extends SceneTree

const Kit = preload("res://themes/collection.gd")

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.lang = "zh"
	ui.data.sound = false
	ui.data.intro = true
	root.add_child(ui)
	ui.start("4-2/148")
	ui.pause_game()
	var snapshot := var_to_bytes(ui.data)
	var g = ui.growth
	var trial = ui.gallery
	ui.open_themes()
	for idx in [1,2,0]:
		trial.filter_by(idx)
		var sc = ui.panel.find_children("*","ScrollContainer",false,false)[0]
		assert(sc.get_child(0).get_child_count()==[10,2,8][idx])
	for k in Kit.IDS:
		trial.try_skin(k)
		assert(ui.colors.id==k)
		if not ui.skins.owned.has(k):
			trial.apply_preview()
			assert(ui.page=="try_skin")
		trial.toggle()
		trial.enter(3)
		trial.undo()
		if trial.demo.pencil: trial.toggle()
		for i in [1,2,3,7]:
			trial.pick(i)
			trial.enter(trial.demo.answer[i])
		assert(trial.demo.state["values"]==trial.demo.answer)
		trial.peek()
		assert(ui.page=="peek")
		await process_frame
		trial.try_skin(k,true)
		assert(trial.demo.state["values"]==trial.demo.answer)
		trial.back()
		assert(var_to_bytes(ui.data)==snapshot)
	trial.try_skin("night")
	trial.apply_preview()
	assert(ui.page=="home" and ui.skins.current()=="night")
	ui.play()
	assert(ui.board.skin.id=="night")
	ui.pause_game()
	for n in Kit.OLD.size():
		g.p.erase("skin")
		g.p.erase("owned")
		g.p.theme=n
		g.data.dark=false
		var old = Kit.new(g)
		assert(old.current()==Kit.OLD[n] and old.owned.has(old.current()))
	for k in Kit.IDS.slice(2):
		g.p.skin="sky"
		g.p.erase("owned")
		g.p.stats={}
		g.level=1
		var kit = Kit.new(g)
		var key = Kit.META[k][4]
		var limit = Kit.META[k][5]
		for value in [limit-1,limit]:
			if key=="level": g.level=value
			else: g.p.stats[key]=value
			kit.unlock()
			assert(kit.owned.has(k)==(value==limit))
		g.level=1
		g.p.stats.clear()
		assert(Kit.new(g).apply(k))
	ui.queue_free()
	await process_frame
	print("PASS themes")
	quit()
