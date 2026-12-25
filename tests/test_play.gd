extends SceneTree

const L = preload("res://locale.gd")
var ui
var problems := []
var ideograph := RegEx.new()

func _init() -> void:
	ideograph.compile("[一-龥]")
	run.call_deferred()

func audit() -> void:
	var scope: String = ui.page
	var controls: Array = ui.panel.get_children()
	if ui.page=="home":
		scope = "home %d, %dpx" % [ui.data.home_layout,ui.panel.size.y]
		controls = ui.panel.find_children("*","Control",true,false)
	var bounds := Rect2(Vector2.ZERO,ui.panel.size).grow(1)
	for node in controls:
		if not (node is Label or node is Button): continue
		if not node.is_visible_in_tree(): continue
		var transform: Transform2D = ui.panel.get_global_transform().affine_inverse()*node.get_global_transform()
		var rect: Rect2 = transform*Rect2(Vector2.ZERO,node.size)
		if not bounds.encloses(rect):
			problems.append([scope,"bounds",node.text.left(30),rect])
		if L.english and node.text!="简体中文" and ideograph.search(node.text):
			problems.append([scope,"translation",node.text.left(60)])
		if L.english and ui.page=="home" and ideograph.search(node.accessibility_name):
			problems.append([scope,"accessibility",node.accessibility_name])
		if node is Label and node.get_line_count()>node.get_visible_line_count():
			problems.append([scope,"cut off",node.text.left(60)])

func audit_homes() -> void:
	for key in ui.Kit.IDS: ui.skins.owned[key] = true
	var original_size: Vector2 = ui.size
	ui.set_anchors_preset(Control.PRESET_TOP_LEFT)
	var first_layout: int = ui.data.home_layout
	for height in [1280,1558]:
		ui.size = Vector2(720,height)
		ui.home()
		for i in ui.HOME_COUNT:
			assert(ui.panel.size.y==height and ui.data.home_layout==(first_layout+i)%ui.HOME_COUNT)
			audit()
			if ui.skins.id=="orbit": # Orbit has a second face with the board.
				ui.flip_orbit()
				audit()
			if ui.skins.id=="handheld": # The handheld also displays totals in untimed mode.
				var timer: bool = ui.data.timer
				ui.data.timer = false
				ui.home()
				audit()
				ui.data.timer = timer
			ui.switch_layout()
		assert(ui.data.home_layout==first_layout)
	ui.size = original_size
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.home()

func pointer(widget: Control,at: Vector2,phase: String) -> void:
	var event: InputEventMouse
	if phase=="move":
		event = InputEventMouseMotion.new()
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
	else:
		event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = phase=="start"
	event.position = at
	widget._gui_input(event)

func gestures() -> void:
	var m = ui.model
	var grid = ui.board
	var cell: int = m.selected
	var side: float = 648.0/m.n
	var here := Vector2(cell%m.n+.5,cell/m.n+.5)*side
	var other := Vector2(648,648)-here
	pointer(grid,here,"start")
	pointer(grid,other,"move")
	assert(grid.drag_cell!=cell and m.selected==cell)
	pointer(grid,here,"end")
	assert(m.selected==cell and not m.pencil and grid.drag_cell<0)
	ui.toggle_pen()
	var strip = ui.note_strip
	var stride: float = strip.size.x/m.n
	var a := Vector2(.5*stride,30)
	var b := Vector2(2.5*stride,30)
	var before: Array = m.snapshot()
	var count: int = m.state.past.size()
	pointer(strip,a,"start")
	pointer(strip,b,"move")
	assert(grid.draft_notes==14 and m.snapshot()==before)
	pointer(strip,a,"end")
	assert(m.state.notes[cell]==14 and m.state.past.size()==count+1)
	pointer(strip,b,"start")
	pointer(strip,a,"end")
	assert(not m.state.notes[cell] and m.state.past.size()==count+2)
	ui.history(true)
	assert(m.state.notes[cell]==14)
	ui.history(true)
	assert(m.snapshot()==before)
	pointer(strip,b,"start")
	pointer(strip,b-Vector2(0,100),"end")
	assert(m.snapshot()==before and grid.draft_notes==-1)
	ui.toggle_pen()

func run() -> void:
	for en in [true,false]:
		ui = preload("res://main.tscn").instantiate()
		ui.preview = true
		ui.data.sound = false
		ui.data.music = false
		ui.data.north_ambience = false
		ui.data.lang = "en" if en else "zh"
		root.add_child(ui)
		assert(ui.page=="home" and not ui.data.intro)
		ui.guide()
		audit()
		ui.home()
		ui.preferences.comfort()
		audit()
		for page in [ui.home,ui.stats,ui.settings,ui.swap,ui.hub.profile,ui.hub.calendar,ui.hub.rules,ui.hub.tasks,ui.hub.wardrobe,ui.hub.levels]:
			page.call()
			audit()
		for i in 3:
			ui.hub.select_section(i)
			audit()
			ui.hub.cups()
			audit()
			ui.home()
		audit_homes()
		for i in range(1,ui.LEVELS.size()):
			ui.set_level(i)
			assert(int(ui.preview_key[0])==i+3 and ui.data.games.is_empty())
			assert(L.t(ui.LEVELS[i]) in ui.description(ui.preview_key))
			audit()
		ui.set_level(2)
		var first: String = ui.preview_key
		ui.set_level(4)
		ui.set_level(2)
		assert(first == ui.preview_key)
		ui.swap()
		assert(ui.preview_key != first and ui.preview_key in ui.pools[5])
		ui.start(ui.preview_key)
		assert(ui.key==ui.preview_key and ui.model.n==5 and ui.onboarding and ui.page=="teaching")
		ui._process(2.0)
		assert(ui.model.state.time==0)
		audit()
		var old_values: Array = ui.model.state["values"].duplicate()
		ui.teaching.next()
		ui.teaching.next()
		ui.teaching.close()
		assert(ui.page=="play" and ui.data.intro and old_values==ui.model.state["values"])
		ui.leave()
		ui.set_level(3)
		assert(ui.preview_key in ui.pools[6] and ui.data.games.size()==1)
		ui.set_level(2)
		assert(ui.preview_key==ui.key)
		audit_homes()
		for i in 3:
			ui.hub.select_tab(i)
			audit()
		for a in ui.growth.catalog:
			ui.hub.detail(a,false)
			audit()
		ui.start(ui.order["9-5"][0])
		audit()
		ui.note_menu()
		audit()
		ui.start(ui.order.practice[0])
		audit()
		ui.pick(ui.model.selected)
		ui.pick(ui.model.selected)
		assert(ui.model.pencil)
		ui.toggle_pen()
		gestures()
		ui.digit_keys[1].pressed.emit()
		assert(ui.model.state["values"][ui.model.selected]==2)
		ui.history(true)
		ui.data.advance = true
		var cell: int = ui.model.selected
		ui.model.pencil = true
		ui.input_digit(1)
		assert(ui.model.selected==cell)
		ui.model.pencil = false
		ui.input_digit(0)
		assert(ui.model.selected==cell)
		ui.input_digit(ui.model.answer[cell])
		assert(ui.model.selected!=cell and ui.model.selected in ui.model.group[cell][1])
		ui.history(true)
		ui.hint()
		audit()
		for i in ui.proof.size():
			ui.show_hint(3,i)
			var rule = ui.proof[i].technique
			if ui.growth.SKILLS.has(rule):
				assert(ui.growth.p.stats.has("skill"+str(ui.growth.SKILLS[rule])))
			audit()
		ui.show_hint(4,ui.proof.size()-1)
		ui.apply_hint()
		ui.pause_game()
		audit()
		ui.settings(true)
		ui.language(true)
		assert(L.english!=en)
		ui.language(true)
		ui.growth.p.effects = false
		ui.start(ui.order["3-0"][0])
		for i in 9:
			if not ui.model.fixed(i):
				ui.pick(i)
				ui.input_digit(ui.model.answer[i])
		assert(ui.page=="win")
		audit()
		ui.hub.history()
		audit()
		ui.quick()
		assert(ui.page=="home" and ui.data.home_size>=4)
		ui.queue_free()
		await process_frame
	if problems:
		print(problems.slice(0,30))
		quit(1)
		return
	await create_timer(.3).timeout
	print("PASS bilingual play")
	quit()
