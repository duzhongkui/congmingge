extends SceneTree

const Text = preload("res://hints/move_text.gd")
const Validation = preload("res://dev/validation.gd")
var ui
var view: SubViewport
var capture := false

func _init() -> void:
	run.call_deferred()

func snap(id: String) -> void:
	if not capture: return
	await process_frame
	ui.board.finish_marks()
	RenderingServer.force_draw(false)
	var file := ProjectSettings.globalize_path("res://../build/trial-"+id+".png")
	assert(view.get_texture().get_image().save_png(file)==OK)

func press(label: String) -> void:
	for child in ui.panel.get_children():
		if child is Button and child.text==label and not child.is_queued_for_deletion():
			child.pressed.emit()
			return
	assert(false,label)

func check_example(id: String,target: int,d: int,split: int,options: Array,conflicts: Array) -> void:
	ui.dev.run("trial/"+id)
	var m = ui.model
	var c = ui.coach
	var before: Array = m.snapshot()
	assert(ui.page=="hint" and c.stage==1 and m.state.hints==0)
	var s: Dictionary = ui.proof[0]
	assert(s.target==target and s.eliminate==[d] and s.split==split and s.choices==options)
	assert(s.has("alternative") and not s.alternative.has("split"))
	await snap(id+"-route")
	var easy: Dictionary = s.alternative
	press("先看简单一步")
	assert(ui.proof[0]==easy and m.state.hints==0)
	assert(Text.frames(m,easy).size()>0)
	c.close()
	m.select_cell(target)
	ui.hint()
	press("继续分析 "+id.to_upper())
	assert(m.state.hints==0 and m.snapshot()==before)
	press("查看解法")
	assert(m.state.hints==1 and Validation.review(m.state.review,9))
	s = ui.proof[0]
	var expected := "G1 和 G7" if id=="b7" else "超过上限 9"
	assert(expected in Text.describe(m,s))
	await snap(id+"-summary")
	c.why()
	assert(c.pages[0].focus.ghost=={target:d})
	c.render(c.pages.size()-2)
	var fork: Dictionary = c.pages[c.frame_index]
	assert(fork.split==split and fork.options==options)
	await snap(id+"-cases")
	for k in options.size():
		var choice: int = options[k]
		for child in ui.panel.get_children():
			if child.get_meta("trial_digit",0)==choice and not child.is_queued_for_deletion():
				child.pressed.emit()
				break
		assert(c.branches.size()==1 and c.pages[0].path=={target:d,split:choice})
		assert(c.pages[0].focus.ghost[split]==choice)
		for f in c.pages:
			assert("所有分支" not in f.text and "→" not in f.text)
		c.render(c.pages.size()-1)
		assert(ui.board.focus_step.conflict==conflicts[k])
		await snap(id+"-conflict"+str(choice))
		ui.apply_hint()
		assert(m.snapshot()==before and m.state.hints==1 and ui.page=="hint")
		press("返回上层分支")
		assert(c.branches.is_empty() and c.pages[c.frame_index]==fork)
	c.render(c.pages.size()-1)
	ui.apply_hint()
	assert(ui.page=="play" and m.state.hints==1)
	var notes: Array = before[1].duplicate()
	notes[target] &= ~(1<<d)
	assert(m.state.notes==notes and m.state["values"]==before[0])
	m.history(true)
	assert(m.snapshot()==before)
	ui.L.english = true
	c.review()
	assert("Suppose" in c.pages.back().text)
	assert(c.pages[-2].options==options and m.state.hints==1)
	c.render(c.pages.size()-2)
	c.open_case(options[0])
	ui.close_hint()
	assert(c.branches.is_empty() and m.snapshot()==before)
	c.reviewing = false
	c.close()
	ui.L.english = false

func visit_cases(f: Dictionary) -> int:
	if not f.has("options"):
		assert(f.focus.conflict and "所有分支" not in f.text and "all branches" not in f.text)
		return 1
	var leaves := 0
	for d in f.options:
		var path: Array = f.expand.call(d)
		assert(path[0].path[f.split]==d)
		leaves += visit_cases(path.back())
	return leaves

func check_rules() -> void:
	var seen := {}
	for id in ["4-4/7","6-4/235","9-5/2"]:
		var m = ui.dev.fixtures.round_for(id)
		m.auto_notes()
		for k in 120:
			if m.state["values"]==m.answer: break
			m.selected = m.state["values"].find(0)
			m.hint_focus = -1
			var s: Dictionary = m.next_hint()
			assert(s.technique!="stalled")
			if s.result:
				m.selected = s.target
				m.enter(s.result,true)
				continue
			for i in s.changes: assert(m.answer[i] not in s.changes[i])
			var before: Array = m.snapshot()
			for key in ["bounds","bridge","spots","follow","split"]:
				if not s.has(key): continue
				seen[key] = true
				var review := {"values":m.state["values"],"query":0,"index":0,"lang":false,"step":s}
				assert(Validation.review(review,m.n),key)
				for en in [true,false]:
					ui.L.english = en
					var pages := Text.frames(m,s)
					assert(pages.size()>=2 and Text.describe(m,s))
					if key=="split": assert(visit_cases(pages[-2])>=2)
					if key=="spots": assert(Text.marks(s).focus_digits.keys()==s.spots)
			assert(m.snapshot()==before)
			m.apply_changes(s)
			if s.has("follow"):
				m.history(true)
				assert(m.snapshot()==before)
				m.history(false)
		assert(m.state["values"]==m.answer,id)
	assert(seen.size()==5,str(seen))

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
	ui.dev.hidden_until = Time.get_ticks_msec()+90000
	ui.dev.sim_height = 1280
	ui.skins.owned.arcana = true
	ui.skins.apply("arcana")
	await check_example("b7",55,3,69,[2,3],[[33,34],[6,60]])
	await check_example("a4",27,5,0,[1,2],[[13],[29]])
	check_rules()
	ui.dev.select(2)
	ui.dev.ui.toggle_paths()
	assert(not ui.dev.ui.valid_id("branch/9-5/2"))
	ui.dev.run("branch/6-4/235")
	assert(ui.proof[0].has("split") and ui.model.state.hints==0)
	ui.dev.run("chain/9-5/2")
	assert(ui.key=="9-5/2" and not ui.proof[0].result and ui.model.state.hints==0)
	ui.dev.exit()
	view.queue_free()
	await create_timer(.25).timeout
	print("PASS Trial hints, cases, short moves, review and undo")
	quit()
