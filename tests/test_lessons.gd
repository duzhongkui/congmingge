extends SceneTree

const Growth = preload("res://progression/growth.gd")
var ui
var coach

func _init():
	run.call_deferred()

func button(text: String,scope=null) -> Button:
	for b in (ui.panel if scope==null else scope).find_children("*","Button",true,false):
		if b.text==ui.L.t(text) or b.accessibility_name==ui.L.t(text): return b
	return null

func audit():
	var bounds = Rect2(Vector2.ZERO,ui.panel.size).grow(1)
	for node in ui.panel.get_children():
		if (node is Button or node is Label) and node.visible:
			assert(bounds.encloses(node.get_rect()),ui.page+node.text)
			if ui.L.english:
				for c in node.text: assert(c.unicode_at(0)<19968 or c.unicode_at(0)>40959,node.text)

func lab_check():
	var lab = ui.lab
	ui.pause_game()
	ui.settings(true)
	var before=var_to_bytes(ui.data)
	for i in 5: lab.tap(true)
	assert(ui.page=="dev")
	ui.dev.hints()
	assert(ui.page=="lab" and lab.cases.size()==32)
	button(ui.L.t("例题 %d") % 1).pressed.emit()
	assert(lab.active)
	for j in lab.cases.size():
		lab.launch(j)
		button("提示").pressed.emit()
		assert(ui.page=="hint" and coach.stage==3)
		var s=ui.proof[ui.proof_index]
		assert(lab.matches(s))
		assert(ui.board.focus_step.target==s.target)
		if s.technique=="joint": assert(s.has("left_rows") and s.has("right_rows"))
		if s.technique=="lookup": assert(s.why==ui.L.t("预设推理上限为零，用于测试答案兜底。"))
		audit()
		assert(coach.frame_index==0 and coach.pages.size()>=1)
		for k in coach.pages.size():
			if k:
				var next = button("下一步")
				if not next: next = button("继续讲解")
				next.pressed.emit()
				assert(coach.frame_index==k)
			audit()
		coach.back_to_step()
		assert(lab.matches(ui.proof[ui.proof_index]))
		if s.technique in ["lookup","correct"]:
			button("查看结论").pressed.emit()
			assert(coach.stage==4)
			button("自动填入" if s.technique=="lookup" else "擦除错格").pressed.emit()
			assert(ui.page=="play" and ui.model.state["values"][s.target]==s.result)
			lab.launch(j)
		else: coach.close()
		lab.switch_mode()
		ui.hint()
		assert(coach.stage==1)
		button("定位错格" if ui.proof[0].technique=="correct" else ui.L.say("逐步讲解","Walk me through")).pressed.emit()
		assert(coach.stage==3 and coach.frame_index==0)
		coach.close()
		lab.switch_mode()
		if j%4==0: await process_frame
	lab.launch(lab.cases.size())
	ui.hint()
	assert(ui.proof_index==1 and lab.matches(ui.proof[1]))
	coach.why()
	assert(coach.pages.size()==5)
	coach.back_to_step()
	button("这一步没看懂").pressed.emit()
	button("解释不清").pressed.emit()
	var report = JSON.parse_string(coach.report)
	assert(report.id=="6-4/63" and report.index==2 and report.technique=="joint" and report["values"].size()==36)
	coach.back_to_step()
	coach.close()
	lab.launch(0)
	ui.input_digit(ui.model.answer[ui.model.selected])
	ui.hint()
	assert(ui.page=="lab_menu")
	lab.rate(0)
	assert(not lab.active and ui.page=="lab")
	lab.exit()
	ui.dev.exit()
	assert(ui.page=="pause" and var_to_bytes(ui.data)==before)
	ui.play()

func scoring():
	ui.start("6-4/63")
	ui.pick(15)
	ui.fill_notes()
	ui.combinations()
	ui.mark_combo(10,"1, 2, 6")
	assert("1, 2, 6" in ui.model.state.strikes[10])
	ui.play()
	ui.hint()
	assert(coach.stage==1 and not ui.model.state.has("review"))
	assert(ui.growth.star_reasons(ui.model.state).is_empty())
	coach.close()
	ui.check()
	button("取消").pressed.emit()
	assert(ui.growth.star_reasons(ui.model.state).is_empty())
	var state=ui.model.state
	ui.leave()
	ui.start("6-4/63")
	assert(ui.model.selected==15)
	for i in 36:
		if not ui.model.fixed(i):
			ui.pick(i)
			ui.input_digit(ui.model.answer[i])
	assert(ui.page=="win" and ui.last_result.stars==3)
	assert(not ui.growth.p.solo_sets.has("6-4/63"))
	assert(state.strikes.is_empty())
	audit()

func teaching():
	ui.start("6-4/63")
	ui.fill_notes()
	ui.toggle_pen()
	var snap=ui.model.snapshot()
	ui.hint()
	assert(ui.proof.size()==1 and ui.proof[0].technique=="lock")
	ui.show_hint(4)
	ui.apply_hint()
	ui.pick(15)
	snap = ui.model.snapshot()
	ui.hint()
	assert(ui.proof.size()==1 and ui.proof[0].technique=="joint" and ui.proof[0].target==15)
	ui.show_hint(3)
	assert(ui.model.state.hints==2 and ui.growth.star_reasons(ui.model.state)==["推理提示"])
	coach.why()
	assert(coach.pages.size()==6)
	coach.render(2)
	coach.answer_quiz(2)
	assert(ui.model.state.errors==0 and ui.model.snapshot()==snap)
	coach.back_to_step()
	assert(ui.proof_index==0)
	coach.why()
	coach.render(5)
	assert(not button("这一步没看懂") and not button(ui.L.say("返回本步","Back to move")))
	button(coach.MoveText.action(ui.proof[0])).pressed.emit()
	assert(not (ui.model.state.notes[15] & 32))
	ui.history(true)
	assert(ui.model.snapshot()==snap)
	ui.history(false)
	ui.fill_notes()
	assert(not (ui.model.state.notes[15]&32))
	assert(ui.model.state.hints==2 and ui.model.pencil)
	ui.toggle_pen()
	for i in 36:
		if not ui.model.fixed(i):
			ui.pick(i)
			ui.input_digit(ui.model.answer[i])
	assert(ui.page=="win" and ui.last_result.stars==2 and ui.growth.p.stars["6-4/63"]==3)
	var before=var_to_bytes(ui.data)
	button("回看这一步").pressed.emit()
	assert(ui.board.model.state["values"][15]==0 and ui.model.state["values"][15]>0)
	coach.why()
	coach.render(4)
	coach.close()
	assert(ui.page=="win" and var_to_bytes(ui.data)==before)
	coach.review()
	coach.practice()
	assert(ui.page=="play" and ui.key!="6-4/63" and "joint" in ui.growth.techniques[ui.key])

func selected_notes():
	ui.start("6-4/63")
	ui.fill_notes()
	ui.pick(15)
	ui.note_menu()
	assert(not button("询问候选数") and button("清空自动笔记"))
	ui.play()
	var before = ui.model.snapshot()
	ui.hint()
	assert(coach.stage==1 and ui.growth.star_reasons(ui.model.state).is_empty())
	assert(ui.proof[0].technique=="joint" and ui.proof[0].changes=={15:[5]})
	assert(not button("询问候选数") and ui.model.snapshot()==before)
	button(ui.L.say("查看解法","Show solution")).pressed.emit()
	assert(not button("询问候选数") and ui.model.state.hints==1)
	button(ui.L.say("查看详细推理","Explain this move")).pressed.emit()
	assert(coach.pages.size()==6 and ui.model.state.hints==1)
	assert(ui.growth.star_reasons(ui.model.state)==["推理提示"] and ui.model.snapshot()==before)
	coach.close()
	ui.input_digit(5)
	ui.hint()
	assert(ui.proof[0].technique=="correct" and not ui.board.focus_step.has("conflict"))
	ui.show_hint(4)
	assert(ui.board.focus_step.conflict==[15])
	ui.show_hint(3)
	assert(ui.board.focus_step.target==15)
	coach.close()

func resume_games():
	ui.start("6-4/63")
	ui.pick(16)
	ui.toggle_pen()
	ui.leave()
	ui.swap()
	assert(ui.return_game=="6-4/63")
	ui.start(ui.preview_key)
	ui.leave()
	ui.open_games()
	audit()
	ui.confirm_delete(ui.key)
	ui.delete_game(ui.key)
	ui.home()
	assert(ui.preview_key=="6-4/63")
	ui.start(ui.preview_key)
	assert(ui.model.selected==16 and ui.model.pencil)
	ui.toggle_pen()

func cross_theme_resume():
	var saved = ui.data.duplicate(true)
	var puzzle = "6-4/63"
	saved.games[puzzle].aids = ["自动笔记","区域组合"]
	saved.growth.skin = "sky"
	saved.home_layout = 6
	saved.timer = false
	var copy=preload("res://main.tscn").instantiate()
	copy.preview=true
	copy.data.merge(bytes_to_var(var_to_bytes(saved)),true)
	root.add_child(copy)
	assert(copy.skins.id=="cafe" and copy.preview_key==puzzle)
	copy.swap()
	var first=copy.preview_key
	copy.swap()
	copy.previous_preview()
	assert(copy.preview_key==first and copy.return_game==puzzle)
	for k in ["orbit","handheld","cafe"]:
		copy.skins.owned[k] = true
		assert(copy.skins.apply(k))
		copy.settings()
		copy.surprise()
		assert(not copy.panel.has_node("Surprise"))
		copy.growth.p.effects = true
		copy.surprise()
		assert(copy.panel.has_node("Surprise"))
		copy.growth.p.effects = false
		copy.home()
		assert(copy.preview_key==puzzle and copy.colors.id==k)
		copy.start(puzzle)
		assert(copy.model.selected==16)
		assert(copy.growth.star_reasons(copy.model.state).is_empty())
		copy.pause_game()
		copy.confirm_reset()
		assert(copy.page=="reset")
		copy.pause_game()
		copy.home()
	copy.start(copy.daily_id())
	copy.leave()
	assert(copy.data.games.has(puzzle) and copy.data.games.has(copy.daily_id()))
	copy.queue_free()

func run():
	for lang in ["zh","en"]:
		ui=preload("res://main.tscn").instantiate()
		ui.preview=true
		ui.data.lang=lang
		ui.data.sound=false
		ui.data.music=false
		ui.data.intro=true
		ui.data.home_layout=6
		root.add_child(ui)
		ui.growth.p.effects=false
		coach=ui.coach
		assert(ui.skins.id=="cafe")
		scoring()
		teaching()
		selected_notes()
		resume_games()
		cross_theme_resume()
		await lab_check()
		ui.queue_free()
		await process_frame
	print("PASS 32 bilingual lessons, scoring, review, candidate proofs, saved games, lab isolation")
	quit()
