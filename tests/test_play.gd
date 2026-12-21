extends SceneTree

const L = preload("res://locale.gd")
var ui
var problems := []
var ideograph := RegEx.new()

func _init() -> void:
	ideograph.compile("[一-龥]")
	run.call_deferred()

func audit() -> void:
	for node in ui.panel.get_children():
		if not (node is Label or node is Button): continue
		if node.position.x+node.size.x>721 or node.position.y+node.size.y>ui.panel.size.y+1:
			problems.append([ui.page,"bounds",node.text.left(30),node.position,node.size])
		if L.english and node.text!="简体中文" and ideograph.search(node.text):
			problems.append([ui.page,"translation",node.text.left(60)])
		if node is Label and node.get_line_count()>node.get_visible_line_count():
			problems.append([ui.page,"cut off",node.text.left(60)])

func run() -> void:
	for en in [true,false]:
		ui = preload("res://main.tscn").instantiate()
		ui.preview = true
		ui.data.sound = false
		ui.data.lang = "en" if en else "zh"
		root.add_child(ui)
		assert(ui.page=="guide")
		audit()
		ui.lesson()
		ui.demo_note()
		ui.lesson_answer(2)
		ui.demo_hint()
		for digit in [2,1,3,2,3,2,3]:
			audit()
			ui.lesson_answer(digit)
		assert(ui.page=="learned" and ui.data.intro)
		for page in [ui.home,ui.stats,ui.settings,ui.choose,ui.hub.profile,ui.hub.calendar,ui.hub.rules,ui.hub.tasks,ui.hub.wardrobe,ui.hub.levels]:
			page.call()
			audit()
		# The raw ID points into a file, the displayed grade comes from the rating index.
		ui.select_size(5)
		ui.set_level(3)
		var first: String = ui.preview_key
		assert(first in ui.order["5-3"] and ui.data.games.is_empty())
		ui.set_level(4)
		ui.set_level(3)
		assert(first == ui.preview_key)
		ui.swap()
		assert(ui.preview_key != first and ui.preview_key in ui.order["5-3"])
		ui.start(ui.preview_key)
		assert(ui.key==ui.preview_key and ui.difficulty==3 and ui.model.n==5)
		ui.leave()
		ui.toggle_smart()
		assert(ui.data.smart and ui.data.last in ui.data.games and ui.preview_key!=ui.data.last)
		ui.size_menu()
		audit()
		ui.size_menu()
		var sample := {"key":first,"time":7200,"inputs":20,"errors":0,"hints":0,"depth":0}
		var recent := [sample,sample,sample]
		assert(ui.Picker.adapt(recent,ui.position_by_id,5)==[5,4])
		sample.errors = 6
		sample.hints = 3
		sample.depth = 2
		assert(ui.Picker.adapt(recent,ui.position_by_id,5)==[5,2])
		for i in 10:
			ui.hub.select_tab(i)
			audit()
		for a in ui.growth.catalog:
			ui.hub.detail(a,false)
			audit()
		ui.start(ui.order.practice[0])
		audit()
		ui.pick(ui.model.selected)
		ui.pick(ui.model.selected)
		assert(ui.model.pencil)
		ui.toggle_pen()
		ui.number_down(2)
		ui.held_at -= 500
		ui._process(0.01)
		ui.number_up(2)
		ui.number_release(2)
		assert(ui.locked==2)
		ui.pick(ui.model.selected)
		assert(ui.model.state["values"][ui.model.selected]==2)
		ui.history(true)
		ui.data.advance = true
		ui.hint()
		audit()
		for i in ui.proof.size():
			ui.show_hint(2,i)
			var rule = ui.proof[i].technique
			if ui.growth.SKILLS.has(rule):
				assert(ui.growth.p.stats.has("skill"+str(ui.growth.SKILLS[rule])))
			audit()
		ui.show_hint(3,ui.proof.size()-1)
		ui.apply_hint()
		ui.pause_game()
		audit()
		ui.settings(true)
		ui.language(true)
		assert(L.english!=en)
		ui.language(true)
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
		assert(ui.page=="play" and not ui.data.wins.has(ui.key))
		ui.queue_free()
		await process_frame
	if problems:
		print(problems.slice(0,30))
		quit(1)
		return
	print("PASS bilingual play")
	quit()
