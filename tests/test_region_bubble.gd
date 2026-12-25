extends SceneTree

var ui
var view: SubViewport

func _init() -> void:
	run.call_deferred()

func center(cell: int) -> Vector2:
	var n: int = ui.model.n
	return ui.board.get_global_transform() * (Vector2(cell%n+.5,cell/n+.5)*(648.0/n))

func touch(cell: int, pressed: bool, canceled:=false) -> void:
	var event := InputEventScreenTouch.new()
	event.pressed = pressed
	event.canceled = canceled
	event.position = center(cell)
	view.push_input(event,true)

func drag(cell: int) -> void:
	var event := InputEventScreenDrag.new()
	event.position = center(cell)
	view.push_input(event,true)

func hold(cell: int, timed:=false) -> void:
	touch(cell,true)
	assert(ui.board.is_processing())
	if timed:
		while Time.get_ticks_msec()<=ui.board.hold_deadline: await process_frame
	else:
		ui.board.hold_deadline = 0
	await process_frame
	await process_frame
	assert(showing() and ui.model.selected==cell and ui.board.drag_cell<0)
	touch(cell,false)

func click(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	view.push_input(motion,true)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.pressed = down
		view.push_input(event,true)

func button(title: String) -> Button:
	for b in ui.region_bubble.find_children("*","Button",true,false):
		if b.text==title or b.accessibility_name==title: return b
	return null

func showing() -> bool:
	return is_instance_valid(ui.region_bubble) and ui.region_bubble.is_visible_in_tree()

func check_keys(mask: int) -> void:
	for i in ui.digit_keys.size():
		var box: StyleBoxFlat = ui.digit_keys[i].get_theme_stylebox("normal")
		assert((box.bg_color==ui.colors.peer)==bool(mask & (2<<i)),str([mask,i,box.bg_color]))

func check_options() -> void:
	var m = ui.dev.fixtures.round_for("4-4/203")
	assert(m.cage_options(0).notes=={0:30,1:30})
	m.strike(0,"2, 3")
	var opt: Dictionary = m.cage_options(0)
	# The only combination 1 + 4 can still be placed in either order.
	assert(not opt.forced and opt.notes=={0:18,1:18})
	m.dismiss(0,[4])
	assert(m.cage_options(0).forced=={0:1,1:4})
	m.toggle_notes(2)
	var before: Array = m.snapshot()
	m.fill_cage(0,true,true,true)
	assert(m.state.notes.slice(0,2)==[2,16] and m.state.automatic.slice(0,2)==[0,16])
	assert(m.state.notes.count(0)==14 and not m.cage_options(0).notes)
	m.history(true)
	assert(m.snapshot()==before)
	m.toggle_notes(2)
	m.fill_cage(0,true,true,true)
	assert(m.state.automatic.slice(0,2)==[2,16] and not m.state.edited_notes)
	m.strike(0,"1, 4")
	assert(not m.cage_options(0).forced and not m.cage_options(0).notes)

func gestures() -> void:
	ui.start("4-4/203")
	var m = ui.model
	ui.toggle_pen()
	m.selected = 0
	m.toggle_notes(2)
	m.selected = 1
	m.toggle_notes(12)
	ui.pick(0)
	check_keys(2)
	touch(0,true)
	drag(1)
	assert(ui.board.active_cell()==1 and m.selected==0 and not ui.board.is_processing())
	check_keys(12)
	touch(1,false,true)
	check_keys(2)
	assert(m.selected==0 and ui.board.drag_cell<0)
	touch(0,true)
	drag(1)
	touch(1,false)
	assert(m.selected==1 and ui.board.drag_cell<0)
	check_keys(12)
	ui.data.combo_bubble = false
	touch(0,true)
	assert(not ui.board.is_processing())
	touch(0,false)
	assert(not showing() and m.selected==0 and not m.state.aids)
	ui.data.combo_bubble = true
	await hold(1,true)
	check_keys(12)
	var before: Array = m.snapshot()
	click(center(15))
	await create_timer(.18).timeout
	assert(not showing() and m.snapshot()==before)
	check_keys(12)
	await hold(2)
	assert(showing() and not button("填入确定数字"))
	before = m.snapshot()
	click(button("填入候选数").get_global_rect().get_center())
	assert(not showing() and m.state.notes.slice(0,4)==[2,12,30,30])
	assert(m.state.aids==["区域组合"] and m.state.errors==0 and m.state.hints==0)
	assert(ui.growth.star_reasons(m.state).is_empty())
	check_keys(30)
	ui.history(true)
	assert(m.snapshot()==before)
	check_keys(0)
	ui.history(false)
	check_keys(30)
	click(center(0))
	assert(m.selected==0)
	check_keys(2)
	await hold(3)
	check_keys(30)
	assert(not button("填入候选数"))
	ui.preview = false
	ui._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	ui.preview = true
	await create_timer(.16).timeout
	assert(ui.page=="play" and not showing())
	await hold(0)
	check_keys(2)

func lifecycle() -> void:
	ui.region_bubble.close()
	ui.pause_game()
	ui.play()
	ui.show_region_bubble(0)
	await create_timer(.2).timeout
	assert(showing() and ui.page=="play")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_2
	var before: Array = ui.model.snapshot()
	ui._unhandled_key_input(key)
	assert(ui.model.snapshot()==before)
	key.keycode = KEY_ESCAPE
	ui._unhandled_key_input(key)
	await create_timer(.16).timeout
	assert(not showing() and ui.page=="play")
	ui.data.effects_strength = 0.0
	ui.show_region_bubble(2)
	click(button("关闭区域组合").get_global_rect().get_center())
	assert(not showing())
	ui.show_region_bubble(2)
	ui.hint()
	assert(not showing() and ui.page=="hint")
	ui.close_hint()

func examples() -> void:
	ui.dev.open(false)
	ui.dev.hidden_until = Time.get_ticks_msec()+90000
	ui.dev.sim_height = 1280
	ui.dev.sim_top = 72
	for kind in ["4","6","9","none","full","marked"]:
		ui.dev.run("combo/"+kind)
		await process_frame
		await process_frame
		assert(showing())
		var b = ui.region_bubble
		if b.motion: b.motion.custom_step(1.0)
		var rect: Rect2 = b.card.get_global_rect()
		assert(ui.safe_rect.encloses(rect) and rect.end.y<ui.note_strip.get_global_rect().position.y)
		for i in ui.model.group[ui.model.selected][1]:
			assert(not rect.has_point(center(i)))
		var digits := button("填入确定数字")
		var notes := button("填入候选数")
		if kind=="4":
			assert(digits and notes)
			var before: Array = ui.model.snapshot()
			click(digits.get_global_rect().get_center())
			assert(not showing() and ui.model.state["values"].slice(0,2)==[1,4])
			assert(ui.model.state.past.size()==1 and ui.model.state.errors==0)
			ui.history(true)
			assert(ui.model.snapshot()==before)
		elif kind in ["none","full"]:
			assert(not digits and not notes)
		else:
			assert(notes and not digits)
			if kind=="9":
				var list: ScrollContainer = b.find_children("*","ScrollContainer",true,false)[0]
				assert(list.get_v_scroll_bar().visible)
				list.scroll_vertical = 50
				assert(list.scroll_vertical>0)
	ui.dev.exit()

func run() -> void:
	view = SubViewport.new()
	view.size = Vector2i(720,1280)
	root.add_child(view)
	ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.merge({"lang":"zh","intro":true,"music":false,"sound":false,"ambience":false},true)
	view.add_child(ui)
	check_options()
	await gestures()
	await lifecycle()
	await examples()
	view.queue_free()
	await process_frame
	print("PASS region bubble touch, preview, controls, undo, navigation and safe areas")
	quit()
