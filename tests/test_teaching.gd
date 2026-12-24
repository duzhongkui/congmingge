extends SceneTree

var ui
var view: SubViewport

func _init() -> void:
	run.call_deferred()

# Deliver pointer events after the old screen has been freed, just like a real tap.
func tap(button: Button) -> void:
	await process_frame
	assert(button.is_visible_in_tree() and not button.disabled)
	var point := button.get_global_rect().get_center()
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		view.push_input(event,true)
		await process_frame

func capture(id: String) -> void:
	if not "--capture" in OS.get_cmdline_user_args(): return
	RenderingServer.force_draw(false)
	var file := ProjectSettings.globalize_path("res://../build/tutorial-"+id+".png")
	assert(view.get_texture().get_image().save_png(file)==OK)

func run() -> void:
	view = SubViewport.new()
	view.size = Vector2i(720,1558)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.merge({"lang":"zh","music":false,"sound":false,"ambience":false},true)
	view.add_child(ui)
	var guide = ui.teaching
	var key = ui.preview_key
	ui.start(key)
	var game = ui.model
	var snapshot = game.snapshot()
	var xp = ui.growth.p.xp
	await process_frame
	assert(ui.page=="teaching" and guide.prev.disabled)
	await tap(guide.skip)
	assert(ui.page=="play" and ui.data.intro and ui.key==key and game==ui.model)
	assert(game.snapshot()==snapshot and ui.growth.p.xp==xp)
	ui.settings(true)
	ui.guide()
	ui.preferences.restart_guide()
	var original = guide.board
	var time = game.state.time
	await tap(guide.advance)
	await tap(guide.prev)
	assert(guide.step==0 and game.state.time==time)
	for i in guide.TOTAL:
		assert(guide.board==original and guide.step==i)
		assert(guide.skip.visible==(i!=5))
		assert(guide.advance.text==("开始游戏" if i==5 else "下一步"))
		if i==3:
			for j in 16:
				assert(guide.board.display_notes(j)==(18 if j in [0,1] else 0))
		if i==4:
			await create_timer(0.8).timeout
			assert(guide.demo.state["values"].slice(0,4)==[1,4,2,3])
		assert(game.snapshot()==snapshot and game.state.time==time and game.state.errors==0 and ui.growth.p.xp==xp)
		await tap(guide.advance)
	assert(ui.page=="play" and ui.key==key and ui.model==game)
	ui.leave()
	ui.settings()
	ui.guide()
	ui.preferences.restart_guide()
	assert(ui.page=="teaching" and guide.from_home)
	guide.show_step(5)
	assert(guide.advance.text=="返回首页")
	await tap(guide.advance)
	assert(ui.page=="home" and ui.data.intro)
	ui.dev.open(false)
	ui.dev.hidden_until = Time.get_ticks_msec()+90000
	for lang in ["zh","en"]:
		ui.data.lang = lang
		for height in [1280,1558]:
			view.size = Vector2i(720,height)
			ui.dev.sim_height = height
			ui.dev.sim_top = 140 if height==1558 else 0
			for skin in ui.Kit.IDS:
				ui.skins.owned[skin] = true
				ui.skins.apply(skin)
				ui.dev.run("tutorial/1")
				ui.growth.p.effects = false
				assert(ui.colors.id==skin)
				for i in guide.TOTAL:
					guide.show_step(i)
					await process_frame
					assert(guide.board.reveal==1.0)
					assert(guide.heading.position.y-guide.board.get_rect().end.y<95)
					for node in ui.panel.get_children():
						if not node.visible or not (node is Button or node is Label): continue
						assert(ui.safe_rect.grow(1).encloses(node.get_global_rect()),node.text)
						if node is Label:
							assert(node.get_line_count()<=node.get_visible_line_count(),node.text)
							assert(node.get_rect().end.y<=guide.advance.position.y,node.text)
					if skin=="cafe" or (i==3 and lang=="zh" and height==1280):
						capture("%s-%d-%s-%d" % [lang,height,skin,i])
	ui.dev.exit()
	ui.queue_free()
	await process_frame
	print("PASS Teaching controls, six steps, themes and safe area")
	quit()
