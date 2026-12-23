extends SceneTree

const Kit = preload("res://themes/collection.gd")

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.lang = "zh"
	ui.data.sound = false
	ui.data.music = false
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
		assert(sc.get_child(0).get_child_count()==[7,1,6][idx])
	for k in Kit.IDS:
		trial.try_skin(k)
		assert(ui.page=="peek" and ui.colors.id==k)
		if not ui.skins.owned.has(k):
			trial.apply_preview()
			assert(ui.page=="peek")
		trial.change_scene(trial.PLAY)
		assert(trial.demo.n==6 and trial.demo.selected==15)
		var initial: Array = trial.demo.snapshot()
		trial.toggle()
		trial.enter(3)
		trial.undo()
		assert(trial.demo.snapshot()==initial)
		trial.toggle()
		trial.enter(trial.demo.answer[15])
		trial.use_size(4)
		assert(trial.demo.n==4)
		trial.use_size(9)
		assert(trial.demo.n==9)
		trial.enter(3)
		var saved: Array = trial.demo.snapshot()
		trial.change_theme(1)
		assert(ui.page=="try_skin" and trial.demo.snapshot()==saved)
		trial.change_theme(-1)
		assert(ui.colors.id==k and trial.demo.snapshot()==saved)
		trial.use_size(6)
		assert(trial.demo.state["values"][15]==trial.demo.answer[15])
		if k in Kit.HOMES:
			trial.change_scene(trial.FINISH)
			assert(ui.page=="preview_end")
			trial.change_theme(1)
			assert(ui.page=="preview_end" and ui.colors.id!=k)
			trial.change_theme(-1)
			assert(trial.demo.state["values"][15]==trial.demo.answer[15])
		trial.peek()
		assert(ui.page=="peek")
		await process_frame
		trial.back()
		assert(var_to_bytes(ui.data)==snapshot)
		var light := Kit.board_colors(Kit.palette(k,0))
		var night := Kit.board_colors(Kit.palette(k,1))
		assert(light.id==night.id and night.night and night.dark)
		assert(night.note.get_luminance()>night.card.get_luminance())
		assert(night.ink.get_luminance()>night.note.get_luminance())
	ui.skins.owned.orbit = true
	trial.try_skin("handheld")
	trial.change_scene(trial.PLAY)
	trial.use_size(4)
	var cell: int = trial.demo.state["values"].find(0)
	trial.demo.state["values"] = trial.demo.answer.duplicate()
	trial.demo.state["values"][cell] = 0
	trial.pick(cell)
	trial.enter(trial.demo.answer[cell])
	assert(ui.page=="preview_end" and ui.victory.grid.model.n==4 and not ui.skins.owned.has("handheld"))
	assert(ui.data.completed==0 and not g.p.pending_collect)
	trial.try_skin("orbit")
	trial.apply_preview()
	assert(ui.page=="home" and ui.skins.current()=="orbit")
	ui.play()
	assert(ui.board.skin.id=="orbit")
	ui.pause_game()
	for legacy in Kit.RETIRED:
		g.p.skin = legacy
		g.p.owned = {legacy:true}
		var old = Kit.new(g)
		assert(old.current()=="cafe" and not old.owned.has(legacy))
	for k in Kit.IDS:
		if not Kit.META[k][4]: continue
		g.p.skin="sky"
		g.p.erase("owned")
		g.p.stats={}
		g.level=1
		var kit = Kit.new(g)
		var key = Kit.META[k][4]
		var limit = Kit.META[k][5]
		for value in [limit-1,limit]:
			if key=="level": g.level=value
			else: g.data.completed=value
			kit.unlock()
			assert(kit.owned.has(k)==(value==limit))
		g.level=1
		g.p.stats.clear()
		assert(Kit.new(g).apply(k))
	g.p.erase("level_themes")
	g.p.erase("owned")
	g.p.skin="cafe"
	g.p.stats={"stars":10000,"unique":50,"perfect":30}
	g.p.system_theme=true
	var migrated := Kit.new(g)
	assert(migrated.current()=="cafe" and g.data.appearance==2)
	for k in ["gold","chalk","paper","wood"]: assert(not migrated.owned.has(k))
	g.level=100
	migrated.unlock()
	assert(migrated.owned.size()==Kit.IDS.size())
	ui.queue_free()
	await process_frame
	print("PASS themes")
	quit()
