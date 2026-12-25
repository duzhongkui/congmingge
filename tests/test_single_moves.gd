extends SceneTree

const MoveText = preload("res://hints/move_text.gd")
var ui
var capture := false
var view: SubViewport

func _init() -> void:
	run.call_deferred()

func snap(name_: String) -> void:
	await process_frame
	if not capture: return
	if ui.page=="hint": ui.board.finish_marks()
	RenderingServer.force_draw(false)
	var path := ProjectSettings.globalize_path("res://../build/move-"+name_+("-en" if ui.L.english else "")+".png")
	assert(view.get_texture().get_image().save_png(path)==OK)

func verify_move(m,s: Dictionary) -> void:
	assert(s.live and not s.changes.is_empty())
	assert(s.technique not in ["lookup","stalled"])
	for i in s.changes:
		assert(not m.fixed(i))
		for d in s.changes[i]:
			match s.technique:
				"correct": assert(m.state["values"][i]!=m.answer[i])
				"complete_notes","review_notes": assert(not (m.visible_notes(i) & (1<<d)))
				_:
					if s.result: assert(d==m.answer[i] and s.changes.size()==1)
					else: assert(d!=m.answer[i] and m.visible_notes(i) & (1<<d))
	assert(MoveText.describe(m,s) and MoveText.frames(m,s).size()>=1)

func ui_check(kind: String,rule: String) -> void:
	ui.dev.run("move/"+kind)
	var m = ui.model
	var before: Array = m.snapshot()
	var hints: int = m.state.hints
	ui.hint()
	assert(ui.page=="hint" and ui.coach.stage==1 and ui.proof.size()==1)
	assert(ui.growth.star_reasons(m.state).is_empty() and not m.state.has("review"))
	assert(ui.board.focus_step.target==-1 and ui.board.focus_step.size()==2)
	if kind=="values": assert(ui.board.focus_step.source_cells.is_empty())
	for i in m.answer.size(): assert(ui.board.display_notes(i)==m.visible_notes(i))
	ui.apply_hint()
	assert(m.snapshot()==before and m.state.hints==hints)
	assert(ui.clock.text.ends_with(ui.L.t("提示 %d") % hints) and "观察提示" in m.state.aids)
	await snap(kind+"-look")
	var reveal: Button
	for button in ui.panel.find_children("*","Button",false,false):
		if button.text==ui.L.say("查看解法","Show solution"): reveal = button
	assert(reveal)
	reveal.pressed.emit()
	assert(ui.coach.stage==4)
	var s: Dictionary = ui.proof[0]
	assert(s.technique==rule,str([kind,s.technique,s.changes]))
	verify_move(m,s)
	assert(m.snapshot()==before and m.state.hints==hints+1)
	assert(ui.clock.text.ends_with(ui.L.t("提示 %d") % (hints+1)))
	assert(ui.growth.star_reasons(m.state)==["检查答案" if kind=="values" else "推理提示"])
	if kind=="pair": assert(s.changes=={0:[2],3:[2],4:[2,3]})
	if kind=="partial":
		assert(s.changes=={0:[2],3:[2],4:[2]})
		assert(not (ui.board.display_notes(4)&8))
	if kind=="single": assert(s.target==0 and s.result==5)
	if kind=="values": assert(s.changes.size()==3)
	if kind=="complete": assert(s.changes.size()==3 and s.changes[0]==[5])
	if kind=="bad": assert(s.changes.size()>1)
	ui.board.finish_marks()
	await snap(kind)
	ui.coach.why()
	assert(ui.coach.pages.size()>=1)
	for idx in ui.coach.pages.size():
		ui.coach.render(idx)
		if kind=="partial": assert(not (ui.board.display_notes(4)&8))
	assert(m.snapshot()==before and m.state.hints==hints+1)
	assert(ui.dev.valid_save(ui.dev.saved()))
	var apply: Button
	for button in ui.panel.find_children("*","Button",false,false):
		if button.text==MoveText.action(s): apply = button
	assert(apply)
	apply.pressed.emit()
	assert(ui.page=="play" and m.state.past.size()==1)
	var after: Array = m.snapshot()
	assert(after!=before)
	if kind in ["pair","partial"]:
		assert(m.state["values"][0]==0 and m.state.notes[0]==32)
		var again: Dictionary = m.next_hint()
		assert(again.technique=="single" and again.target==0 and again.result==5)
	if kind=="complete": assert(m.state.notes[0]==36 and m.state.automatic[0]==32)
	if kind=="bad": assert(m.next_hint().technique!="clean_notes")
	if kind=="values": assert(not m.wrong_values() and m.state.errors==3)
	ui.history(true)
	assert(m.snapshot()==before)
	ui.history(false)
	assert(m.snapshot()==after)
	ui.leave()
	ui.start("5-4/181")
	assert(ui.model.snapshot()==after and ui.dev.valid_save(ui.dev.saved()))
	if kind=="partial":
		ui.fill_notes()
		assert(ui.model.state.notes[4]&12==0)
		ui.hint()
		assert(ui.proof[0].result==5)
		ui.coach.close()

func legend() -> void:
	ui.dev.run("move/marks")
	ui.hint()
	assert(ui.proof[0].technique=="cage_single")
	ui.show_hint(4)
	ui.coach.why()
	var label: RichTextLabel = ui.panel.find_child("HintText",true,false)
	assert(label.get_parsed_text().contains("B5 (1、2、4、5、6、7、8、9)、A6 (7)。"),label.get_parsed_text())
	var font: Font = label.get_theme_font("normal_font")
	for c in [0x3001,0x3002]: assert(font.fallbacks[0].has_char(c))
	await snap("marks")
	ui.dev.run("move/legend")
	var m = ui.model
	ui.hint()
	assert(ui.proof[0].technique=="correct")
	ui.show_hint(4)
	await snap("legend-error")
	ui.apply_hint()
	assert(not m.state["values"][3] and not m.state.notes[3])
	ui.pick(0)
	ui.hint()
	assert(ui.proof[0].technique=="complete_notes" and ui.proof[0].changes=={3:[4,5]},str(ui.proof[0]))
	ui.show_hint(4)
	await snap("legend-fill")
	ui.apply_hint()
	ui.hint()
	assert(ui.proof[0].technique=="hidden_single" and ui.proof[0].target==0,str(ui.proof[0]))
	ui.show_hint(4)
	await snap("legend-hidden")
	ui.dev.run("move/last_gap")
	ui.hint()
	assert(ui.proof[0].target==31 and ui.proof[0].result==2,str(ui.proof[0]))
	await snap("legend-look")
	ui.show_hint(4)
	assert("17 − 6 − 9 = 2" in MoveText.describe(ui.model,ui.proof[0]))
	var gap := MoveText.frames(ui.model,ui.proof[0])
	assert(gap.size()==3 and gap[2].focus.cut=={25:[3],34:[1]})
	assert("同行的 H4、I4 不能再填 2" in gap[2].text)
	assert("3 + 1 + 2 = 6" in gap[2].text and "3 + 2 + 1 = 6" in gap[2].text)
	assert(MoveText.marks(ui.proof[0],ui.model).cut[34]==[2,1])
	await snap("legend-gap")
	ui.dev.run("move/cage")
	m = ui.model
	ui.hint()
	var move: Dictionary = ui.proof[0]
	assert(move.target==11 and move.result==6 and not move.has("cleanup"))
	ui.show_hint(4)
	assert(move.cleanup.regions[23]==64 and move.cleanup.regions[26]==256,str(move.cleanup))
	var body := MoveText.describe(m,move)
	assert(body.find("同行的 G2、H2、I2")>0 and body.find("13+")>body.find("同行"))
	assert("G2 不能填 6，划掉 F3 的 6" in body and "I2 不能填 6，划掉 I3 的 8" in body,body)
	assert(ui.board.focus_step.cut=={15:[6],16:[6],17:[6],23:[6],26:[8]})
	assert(ui.dev.valid_save(ui.dev.saved()))
	await snap("legend-linked")
	var original: Array = m.state.notes.duplicate()
	var hints: int = m.state.hints
	var explain: Button
	for control in ui.panel.get_children():
		if control is Button and control.text=="查看详细推理": explain = control
	assert(explain)
	explain.pressed.emit()
	assert(ui.coach.pages.size()==4 and not ui.board.focus_step.cut)
	ui.coach.render(1)
	assert(ui.board.focus_step.cut=={15:[6],16:[6],17:[6]})
	assert("C2 填 6 后" in ui.coach.pages[1].text)
	await snap("cleanup-lines")
	ui.coach.render(2)
	assert("F2 + G2 + F3 = 1 + 6 + 6 = 13" in ui.coach.pages[2].text)
	assert(ui.board.focus_step.cut=={23:[6]} and 15 in ui.board.coordinate_links)
	await snap("cleanup-plus")
	ui.coach.render(3)
	assert(ui.board.focus_step.cut=={26:[8]} and "I3 − I2 = 8 − 6 = 2" in ui.coach.pages[3].text)
	assert(m.state.hints==hints and m.state.notes==original and not m.state.past)
	await snap("cleanup-subtract")
	ui.apply_hint()
	assert(m.state.hints==hints and m.state.past.size()==1)
	for i in m.answer.size():
		if i==11: continue
		assert((original[i] ^ m.state.notes[i])==(move.cleanup.regions.get(i,0) | move.cleanup.lines.get(i,0)))
	for switches in [[false,false],[false,true],[true,false]]:
		ui.dev.run("move/cage")
		m = ui.model
		ui.data.clean = switches[0]
		ui.data.clean_cage = switches[1]
		ui.hint()
		ui.show_hint(4)
		var info: Dictionary = ui.proof[0].get("cleanup",{"lines":{},"regions":{}})
		assert(info.lines.is_empty()!=switches[0])
		assert(info.regions.is_empty()!=switches[1])
		var text := MoveText.describe(m,ui.proof[0])
		assert(("自动划掉" in text)==switches[0] and ("划掉 F3" in text)==switches[1])
		var frames := MoveText.frames(m,ui.proof[0])
		assert(frames.size()==1+int(switches[0])+2*int(switches[1]))
		ui.apply_hint()
		assert(bool(m.state.notes[15]&64)!=switches[0])
		assert(bool(m.state.notes[23]&64)!=switches[1])
	ui.data.clean = true
	ui.data.clean_cage = true
	m = ui.dev.fixtures.round_for("9-5/70")
	for i in [4,13,19,22,28,29,36,37,38,45,64,73,74]: m.state["values"][i] = m.answer[i]
	m.auto_notes()
	var before: Array = m.snapshot()
	assert(m.state.notes[23]&64 and (m.state.notes[26]&320)==320)
	for i in [0,1,2,9,10,11]:
		m.selected = i
		m.enter(m.answer[i],true)
		assert(m.state.notes==m.candidates())
	assert(not (m.state.notes[23]&64) and not (m.state.notes[26]&320))
	assert(m.state.notes==m.candidates() and m.state.automatic==m.state.notes)
	for j in 6: m.history(true)
	assert(m.snapshot()==before)
	m.selected = 11
	m.enter(6,false)
	assert(m.state.notes[23]&64 and (m.state.notes[26]&320)==320)
	m.history(true)
	m.pencil = true
	m.selected = 23
	m.enter(6,true)
	m.enter(6,true)
	m.pencil = false
	for i in [0,1,2,9,10,11]:
		m.selected = i
		m.enter(m.answer[i],true)
	assert(m.state.notes[23]&64 and not (m.state.automatic[23]&64))

func cleanup_examples() -> void:
	# A1 takes 2. B1 cannot repeat it, so B2 loses the matching note.
	# Isolate each operation while leaving other legal arrangements available.
	for example in [["7+",5,"B1 + B2 = 2 + 5 = 7"],["6×",3,"B1 × B2 = 2 × 3 = 6"],["2÷",4,"B2 ÷ B1 = 4 ÷ 2 = 2"]]:
		var m = ui.RoundModel.new([range(25),[[example[0],[1,6]]]])
		m.auto_notes()
		var s := {"technique":"single","target":0,"result":2,"source_cells":[0],"changes":{0:[2]},"live":true}
		s.cleanup = m.cleanup_after(0,2,true,true)
		assert(s.cleanup.lines=={1:4} and s.cleanup.regions.get(6,0)&(1<<example[1]),str(s))
		var before: Array = m.snapshot()
		for en in [true,false]:
			ui.L.english = en
			var parts := MoveText.Cleanup.sections(m,s)
			assert(parts.size()==2 and example[2] in parts[1].text,str(parts))
			assert("B1" in parts[0].text and "B1" in parts[1].summary)
			assert(m.snapshot()==before)
	# A previously removed digit is never presented as a new cleanup.
	ui.dev.run("move/cage")
	var board = ui.model
	board.dismiss(23,[6])
	board.dismiss(15,[6])
	ui.hint()
	ui.show_hint(4)
	var step: Dictionary = ui.proof[0]
	assert(not step.cleanup.lines.has(15) and not step.cleanup.regions.has(23))
	assert("F3" not in MoveText.describe(board,step))
	ui.coach.close()

func selected_notes() -> void:
	# The first candidate in E2 survives. The second contradicts F1.
	var m = ui.dev.fixtures.round_for("9-5/14")
	for i in [14,50,59,72,73]: m.state["values"][i] = m.answer[i]
	m.auto_notes()
	m.dismiss(13,[9])
	m.select_cell(13)
	assert(m.visible_notes(13)==192)
	var before: Array = m.snapshot()
	var move: Dictionary = m.next_hint()
	verify_move(m,move)
	assert(move.technique=="contradiction" and move.changes=={13:[7]} and move.failure_cells==[5],str(move))
	assert(before==m.snapshot())
	m.apply_changes(move)
	assert(m.visible_notes(13)==64 and not m.state["values"][13])
	var fill: Dictionary = m.next_hint()
	assert(fill.target==13 and fill.result==6 and fill.technique=="single")
	m.history(true)
	assert(m.snapshot()==before)
	# One focused pair proof should still remove all other conflicts.
	m.select_cell(3)
	move = m.next_hint()
	assert(move.technique=="naked_2" and move.target==3 and move.changes=={2:[1,4],3:[1,4],7:[4]},str(move))
	m.select_cell(8)
	assert(m.next_hint().target!=8)
	# Both candidates at A1 have valid completions, but C3 is forced.
	m = ui.RoundModel.new([[2,3,1,3,1,2,1,2,3],[["6+",[0,1,2]],["6+",[3,4,5]],["1",[6]],["5+",[7,8]]]])
	m.state["values"][7] = 2
	m.auto_notes()
	m.select_cell(0)
	before = m.snapshot()
	move = m.next_hint()
	assert(move.target==8 and move.result==3 and m.snapshot()==before,str(move))

func manual() -> void:
	var m = ui.dev.fixtures.round_for("4-3/169")
	m.auto_notes()
	m.pencil = true
	for i in [0,4]:
		m.selected = i
		for d in [2,3]: m.enter(d,true)
	var next = m.next_hint()
	assert(next.technique!="complete_notes")
	for i in [0,4]:
		for d in next.changes.get(i,[]): assert(d not in [2,3])
	m = ui.dev.fixtures.round_for("5-4/181")
	m.auto_notes()
	m.pencil = true
	m.selected = 0
	m.enter(5,true)
	next = m.next_hint()
	assert(next.technique=="review_notes" and next.changes[0]==[5],str(next))
	m.apply_changes(next)
	assert(m.state.notes[0]==36 and not m.state.omitted.has(0))
	m = ui.dev.fixtures.round_for("4-3/169")
	m.auto_notes()
	var id: int = m.group[0][1][0]
	for text in m.combinations_for(id):
		m.strike(id,text)
	var before: Array = m.snapshot()
	next = m.next_hint()
	assert(next.technique=="review_notes" and next.restore.has(id))
	m.apply_changes(next)
	assert(m.visible_notes(0) & (1<<m.answer[0]))
	m.history(true)
	assert(m.snapshot()==before)
	assert(m.next_hint(false).technique=="naked_2")
	# Several crossed combinations share a digit with the necessary one.
	m = ui.dev.fixtures.round_for("6-4/63")
	m.auto_notes()
	for text in m.combinations_for(10): m.strike(10,text)
	next = m.next_hint()
	assert(next.technique=="review_notes" and next.restore[10]==["1, 2, 6"],str(next))
	m.apply_changes(next)
	assert(m.state.strikes.has(10) and "1, 2, 6" not in m.state.strikes[10])
	next = m.next_hint()
	assert(next.technique!="review_notes")
	for i in next.changes:
		if next.technique!="complete_notes" and not next.result:
			for d in next.changes[i]: assert(m.visible_notes(i)&(1<<d))

func chains() -> void:
	var seen := {}
	for id in ["4-2/148","4-4/203","4-4/152","5-4/181","6-4/63","6-4/153","7-4/10","8-5/1","9-5/40"]:
		var m = ui.dev.fixtures.round_for(id)
		for j in 260:
			if m.state["values"]==m.answer: break
			var before: Array = m.snapshot()
			var move: Dictionary = m.next_hint()
			verify_move(m,move)
			seen[move.technique] = true
			assert(m.snapshot()==before)
			if move.result:
				m.selected = move.target
				m.enter(move.result,true)
			else: m.apply_changes(move)
			assert(m.snapshot()!=before)
		assert(m.state["values"]==m.answer,id)
	for rule in ["naked_2","hidden_2","joint","sum","lock","propagation","single","complete_notes"]:
		assert(seen.has(rule),rule)

func run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	view = SubViewport.new()
	view.size = Vector2i(720,1280)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.merge({"lang":"zh","intro":true,"sound":false,"music":false,"ambience":false},true)
	view.add_child(ui)
	ui.dev.open(false)
	ui.dev.hidden_until = Time.get_ticks_msec()+90000
	await legend()
	cleanup_examples()
	selected_notes()
	manual()
	chains()
	var cases := {"pair":"naked_2","partial":"naked_2","single":"single","bad":"clean_notes","complete":"complete_notes","values":"correct"}
	for en in [false,true]:
		ui.dev.ui.language(en)
		for kind in cases:
			await ui_check(kind,cases[kind])
	ui.dev.exit()
	view.queue_free()
	await process_frame
	print("PASS Single moves, candidate evidence, batched edits, review and resume")
	quit()
