extends SceneTree

const Growth = preload("res://progression/growth.gd")
const Model = preload("res://round.gd")

# Exercise the real layout switch and reload path without touching a player's files.
class MemorySave:
	extends "res://main.gd"
	var payload := PackedByteArray()

	func persist() -> void:
		payload = var_to_bytes(data)

func _init() -> void:
	run.call_deferred()

func test_notes(puzzle: Array) -> void:
	var m := Model.new(puzzle)
	var i := m.selected
	var d: int = m.answer[i]
	m.pencil = true
	m.enter(d,true)
	var manual: Array = m.state.notes.duplicate()
	m.auto_notes()
	var combined: Array = m.state.notes.duplicate()
	assert(combined != manual)
	m.clear_notes(false)
	assert(m.state.notes == manual)
	m.history(true)
	assert(m.state.notes == combined)
	m.history(false)
	assert(m.state.notes == manual)
	m.clear_notes(true)
	assert(m.state.notes.all(func(bits): return not bits))
	m.history(true)
	assert(m.state.notes == manual)
	m.state.erase("automatic")
	m.state.past = [[m.state["values"].duplicate(),manual,i]]
	var restored := Model.new(puzzle,m.state)
	restored.history(true)
	restored.auto_notes()
	restored.clear_notes(false)
	assert(restored.state.notes == manual)

func test_calendar() -> void:
	var save := {"days":{},"mode":1,"games":{},"wins":{},"completed":0}
	for i in 366:
		var date := Growth.shift("2028-01-01",i)
		if date!="2028-02-29": save.days[date] = true
	var g := Growth.new(save,{"4-0/0":[0,0]},[],"2029-01-01")
	assert(g.full_months("2028")==11 and not g.p.calendar_awards.has("2028"))
	for i in 2:
		var id := "4-0/0/2028-02-29"
		var state := {"time":10.0,"errors":0}
		g.begin(id,state)
		save.games[id] = state
		g.settle(id,state,"2029-01-01")
	assert(g.p.months["2028-02"]==29 and g.p.stats.cups==12)
	assert(g.p.calendar_awards.has("2028") and g.p.calendar_awards.has("2028-02"))
	assert(g.full_months("2029")==0)
	g.p.erase("calendar_awards")
	var migrated := Growth.new(save,g.slots,[],"2029-01-01")
	assert(migrated.p.calendar_awards.size()==13 and migrated.p.stats.cups==12)

func test_old_practice() -> void:
	var ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.lang = "zh"
	ui.data.sound = false
	ui.data.music = false
	ui.data.intro = true
	ui.data.home_layout = 0
	var old := Model.new(ui.library.get_puzzle("3-0",0))
	old.state.time = 8.0
	old.enter(old.answer[old.selected],true)
	ui.data.games["3-0/0"] = old.state
	ui.data.last = "3-0/0"
	ui.data.home_size = 3
	root.add_child(ui)
	assert(ui.data.home_layout==0)
	assert(ui.page=="home" and ui.data.home_size==4 and ui.preview_key in ui.pools[4])
	assert(ui.saved_for(3)=="3-0/0")
	ui.open_games()
	assert(ui.page=="ongoing")
	ui.start("3-0/0")
	assert(ui.key=="3-0/0" and ui.model.n==3 and ui.model.state.time==8.0)
	assert(ui.model.state["values"][old.selected]==old.answer[old.selected])
	ui.leave()
	assert(ui.page=="home" and ui.data.home_size==4 and ui.preview_key in ui.pools[4])
	ui.queue_free()

func level_buttons(ui) -> Dictionary:
	var buttons := {}
	for node in ui.panel.find_children("*","Button",true,false):
		var level: int = node.get_meta("level",-1)
		if level<0: level = ui.LEVELS.find(node.text)
		if level<0: level = ui.LEVELS.find(node.accessibility_name)
		if level<0: continue
		assert(level>0 and level<=6 and not buttons.has(level))
		assert(node.is_visible_in_tree() and not node.disabled)
		buttons[level] = node
	assert(buttons.size()==6)
	return buttons

func test_layout_reload() -> void:
	var ui := MemorySave.new()
	ui.preview = true
	ui.data.lang = "zh"
	ui.data.intro = true
	ui.data.home_layout = 0
	ui.data.sound = false
	ui.data.music = false
	root.add_child(ui)
	for key in ui.Kit.IDS: ui.skins.owned[key] = true
	var last: int = ui.HOME_COUNT-1
	for i in last: ui.switch_layout()
	assert(ui.data.home_layout==last)
	var payload := ui.payload
	ui.free()
	var restored = preload("res://main.tscn").instantiate()
	restored.preview = true
	restored.data.merge(bytes_to_var(payload),true)
	root.add_child(restored)
	assert(restored.page=="home" and restored.data.home_layout==last)
	level_buttons(restored)
	restored.switch_layout()
	assert(restored.data.home_layout==0)
	restored.queue_free()

func test_level_controls(ui) -> void:
	for layout in ui.HOME_COUNT:
		for level in range(1,7):
			level_buttons(ui)[level].pressed.emit()
			assert(ui.page=="home" and ui.data.home_layout==layout)
			assert(ui.data.home_size==level+3 and ui.preview_key in ui.pools[level+3])
			assert(ui.data.games.is_empty())
		var current: String = ui.preview_key
		match layout:
			1: # Orbit
				ui.flip_orbit()
				assert(ui.orbit_preview and ui.preview_key==current)
				ui.flip_orbit()
				assert(not ui.orbit_preview and ui.preview_key==current)
			0: # Café
				var dates := []
				for button in ui.panel.find_children("*","Button",true,false):
					if button.has_meta("challenge"): dates.append(button.get_meta("challenge"))
				assert(dates.size()==7)
				for i in 7: assert(Growth.shift(ui.growth.today,i-6) in dates)
				for button in ui.panel.find_children("*","Button",true,false):
					if button.get_meta("challenge","")!=dates[0]: continue
					button.pressed.emit()
					assert(ui.page=="hub" and ui.data.games.is_empty() and ui.preview_key==current)
					ui.hub_back.call()
					assert(ui.page=="home" and ui.preview_key==current)
					break
			2: # Handheld
				ui.swap()
				var replacement: String = ui.preview_key
				ui.set_level(1)
				ui.previous_preview()
				assert(ui.preview_key in ui.pools[4])
				ui.set_level(6)
				assert(ui.preview_key==replacement and replacement!=current)
				ui.previous_preview()
				assert(ui.preview_key==current)
		ui.switch_layout()

func check_layout_cycle(ui) -> void:
	var first: int = ui.data.home_layout
	var puzzle: String = ui.preview_key
	var games := var_to_bytes(ui.data.games)
	for step in ui.HOME_COUNT:
		assert(ui.data.home_layout==(first+step)%ui.HOME_COUNT)
		level_buttons(ui)
		ui.switch_layout()
		assert(ui.page=="home" and ui.preview_key==puzzle)
		assert(var_to_bytes(ui.data.games)==games)
	assert(ui.data.home_layout==first)

func run() -> void:
	test_calendar()
	test_old_practice()
	test_layout_reload()
	var ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.lang = "zh"
	ui.data.sound = false
	ui.data.music = false
	ui.data.intro = true
	ui.data.home_layout = 0
	root.add_child(ui)
	for key in ui.Kit.IDS: ui.skins.owned[key] = true
	for group in ["7-4","8-5","9-5"]:
		for i in 100:
			var puzzle: Array = ui.library.get_puzzle(group,i)
			for cage in puzzle[1]:
				if cage[0].ends_with("×"): assert(cage[1].size()==2 and int(cage[0])<=48)
				if cage[1].size()==3: assert(cage[0].ends_with("+"))
	test_notes(ui.library.get_puzzle("9-5",0))
	check_layout_cycle(ui)
	test_level_controls(ui)
	var saved := {}
	for i in range(1,7):
		level_buttons(ui)[i].pressed.emit()
		assert(ui.page=="home" and ui.data.games.size()==i-1 and ui.data.home_size==i+3)
		saved[i] = ui.preview_key
		ui.start(ui.preview_key)
		assert(ui.page=="play" and ui.model.n==i+3 and ui.digit_keys.size()==i+3)
		assert(ui.data.games.has(saved[i]))
		ui.leave()
	check_layout_cycle(ui)
	for i in range(1,7):
		ui.set_level(i)
		assert(ui.preview_key==saved[i])
		ui.swap()
		assert(ui.preview_key!=saved[i] and ui.data.games.has(saved[i]))
		if i==6: check_layout_cycle(ui)
		ui.set_level(i)
		assert(ui.preview_key==saved[i])
	assert(ui.data.games.size()==6)
	for button in ui.panel.find_children("*","Button",true,false):
		assert(button.text!="新手练习")
	assert(ui.data.home_size==9 and ui.preview_key==saved[6])
	ui.start(ui.preview_key)
	assert(ui.model.n==9 and ui.digit_keys.size()==9)
	var tool: Button
	for node in ui.panel.get_children():
		if node is Button and node.text=="自动笔记": tool = node
	tool.button_down.emit()
	var pressed_at: int = ui.note_down_at
	assert(pressed_at >= 0)
	ui._process(0.01)
	assert(ui.page=="play")
	while Time.get_ticks_msec()-pressed_at<520: await process_frame
	assert(ui.page=="notes" and ui.model.state.aids.is_empty())
	ui.fill_notes()
	assert(ui.page=="play")
	ui.note_menu()
	ui.delete_notes(true)
	assert(ui.model.state.notes.all(func(bits): return not bits))
	ui.history(true)
	assert(ui.model.state.notes.any(func(bits): return bits))
	for i in 81:
		if ui.model.fixed(i): continue
		ui.pick(i)
		ui.input_digit(ui.model.answer[i])
	assert(ui.growth.p.stats.size9==1)
	ui.quick()
	assert(ui.model.n==9 and ui.data.games.has(ui.key))
	var regular: String = ui.key
	ui.hub.open_daily()
	ui.start(ui.daily_id())
	ui.leave()
	assert(ui.saved_for(9)==regular and ui.preview_key==regular)
	ui.start(ui.preview_key)
	assert(ui.key==regular)
	ui.queue_free()
	await process_frame
	print("PASS fixed levels, calendar, notes, Legend")
	quit()
