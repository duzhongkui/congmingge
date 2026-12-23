extends RefCounted

const L = preload("res://locale.gd")
const MoveText = preload("res://hints/move_text.gd")
const Lesson = preload("res://hints/lesson.gd")
var h
var pages := []
var frame_index := -1
var stage := 0
var reviewing := false
var report := ""
var rating_status: Label
var detailed := false
var revealed := false

func _init(host) -> void:
	h = host

func begin(lesson:=false) -> void:
	reviewing = false
	detailed = false
	revealed = false
	var m = h.model
	var previous: int = m.state.hints
	var index := 0
	var direct: bool = h.lab.active and h.lab.targeted
	if direct:
		index = h.lab.specified()
		if index<0:
			m.state.hints = previous
			h.lab.menu()
			h.label("当前盘面无法复现，请重置题目。",204,51,24)
			return
	elif lesson or h.lab.active:
		h.proof = m.explain(true)
	else:
		var move: Dictionary = m.next_hint(h.data.link_notes)
		h.proof = [move] if move else []
	# Count a hint once, only after useful content has been obtained.
	m.state.hints = previous
	if h.proof.is_empty(): return
	if h.proof[0].technique not in ["unknown","stalled"]:
		m.state.hints += 1
		h.growth.assist(m.state,"观察提示")
		h.persist()
	show_level(3 if direct else 1,index)

func remember(s: Dictionary) -> void:
	if reviewing or h.lab.active or s.technique=="unknown": return
	var state: Dictionary = h.model.state
	state.review = {"values":state["values"].duplicate(),"step":s,"index":h.proof_index,
		"lang":L.english,"query":0}
	if s.get("live",false):
		var notes := []
		for i in state["values"].size(): notes.append(h.model.visible_notes(i,h.data.link_notes))
		state.review.notes = notes

func account(s: Dictionary) -> void:
	if reviewing or s.technique in ["unknown","stalled"]: return
	var state: Dictionary = h.model.state
	if s.get("live",false):
		if stage<3 or detailed: return
		detailed = true
		h.growth.assist(state,"检查答案" if s.technique=="correct" else "推理提示")
		state.depth = maxi(3,state.get("depth",0))
		h.growth.event("hint",state)
		h.growth.observe(s.technique,state)
		if s.result:
			h.growth.event("reveal",state)
			if h.data.clean or h.data.clean_cage:
				var cleanup: Dictionary = h.model.cleanup_after(s.target,s.result,h.data.clean,h.data.clean_cage)
				for group in cleanup.values():
					for i in group.keys():
						group[i] &= h.model.visible_notes(i,h.data.link_notes)
						if not group[i]: group.erase(i)
				if cleanup.lines or cleanup.regions: s.cleanup = cleanup
		remember(s)
		h.persist()
		return
	state.depth = maxi(stage,state.get("depth",0))
	if stage>=3:
		if not detailed:
			h.growth.assist(state,"检查答案" if s.technique=="correct" else "推理提示")
			h.growth.event("hint",state)
			detailed = true
		if stage==3:
			h.growth.observe(s.technique,state)
			remember(s)
		if stage==4 and not revealed:
			revealed = true
			h.growth.event("reveal",state)
	h.persist()

func show_level(level: int,index:=0) -> void:
	stage = level
	frame_index = -1
	h.proof_index = index
	var s: Dictionary = h.proof[index]
	account(s)
	if s.get("live",false) and level!=3:
		if level<3 and s.technique!="stalled":
			observation(s)
		else:
			move_card(s)
		return
	if level==3:
		pages.clear()
		render(0)
		return
	var first := level<3
	var secret: bool = s.technique in ["correct","lookup"]
	var title := L.say("给点思路","A starting point") if first else L.t("查看结论")
	if not first or not secret: title += " · "+L.t(Lesson.NAMES[s.technique])
	var y := card(title,0 if first else 2)
	var m = h.board.model
	var bottom: int = h.panel_height()-119
	var end := bottom-12
	if first:
		if not secret: h.board.focus_step = {"source_cells":s.source_cells,"target":-1}
		var body := Lesson.direction(m,s)
		if h.growth.star_reasons(m.state).is_empty() and not h.lab.active and s.technique!="unknown":
			var warning := L.say("看思路不扣星，继续讲解会影响独立解题星。","This clue is free. A walkthrough costs the independence star.")
			if s.technique=="correct": warning = L.say("定位错格会影响独立解题星。","Locating an error costs the independence star.")
			end -= 54
			h.label(warning,end,54,21,48,624).add_theme_color_override("font_color",h.colors.error)
		h.reading(body,y+100,end-y-100)
		h.btn("自己填",54,bottom,232,close,84)
		var next := L.t("定位错格") if s.technique=="correct" else L.say("逐步讲解","Walk me through")
		h.btn(next,300,bottom,365,show_level.bind(3,index),84,true,28)
		return
	h.board.focus_step = s
	h.board.show_removals = not s.result and not s.eliminate.is_empty()
	h.reading(Lesson.outcome(m,s),y+100,end-y-100)
	h.btn("回看推理",54,bottom,258,show_level.bind(3,index),84)
	if reviewing or s.technique=="unknown":
		h.btn("回到结算" if reviewing else "自己填",330,bottom,336,close,84,true)
	elif not s.result and s.eliminate:
		h.btn("划掉候选",330,bottom,336,dismiss,84,true)
	else:
		h.btn("自动填入" if s.result else "擦除错格",330,bottom,336,h.apply_hint,84,true)

func observation(s: Dictionary) -> void:
	var m = h.model
	var y: int = h.bottom_card(h.game_header("hint"),L.say("观察方向","Where to look"),"bulb",close)
	# Only pass the area to inspect. No projected notes, digits or error marks.
	var sources: Array = s.source_cells
	if s.technique=="correct": sources = []
	elif s.technique in ["review_notes","clean_notes"]: sources = m.group[s.target][1]
	h.board.focus_step = {"source_cells":sources,"target":-1}
	var bottom: int = h.panel_height()-119
	var end := bottom-12
	if h.growth.star_reasons(m.state).is_empty():
		end -= 54
		var warning := L.say("观察不扣星，查看解法会失去本局独立解题星。","Viewing the solution costs the independent star.")
		h.label(warning,end,54,21,48,624).add_theme_color_override("font_color",h.colors.error)
	h.reading(Lesson.direction(m,s),y+89,end-y-89)
	h.btn(L.say("自己试试","Try it myself"),49,bottom,283,close,84,true,26)
	h.btn(L.say("查看解法","Show solution"),345,bottom,326,show_level.bind(4),84,false,26)

func move_card(s: Dictionary) -> void:
	var m = h.model
	var y: int = h.bottom_card(h.game_header("hint"),Lesson.NAMES[s.technique],"bulb",close)
	h.board.mode = 2
	h.board.focus_step = MoveText.marks(s,m)
	h.board.show_removals = not h.board.focus_step.cut.is_empty()
	var bottom: int = h.panel_height()-119
	var end := bottom-8
	var stalled: bool = s.technique=="stalled"
	if s.has("cleanup") or s.technique not in ["correct","single","clean_notes","review_notes","line_single","stalled"]:
		end -= 63
		h.flat(L.say("查看详细推理","Explain this move"),167,end,385,58,why,"list",23,26)
	h.reading(MoveText.describe(m,s),y+89,end-y-89)
	if stalled:
		h.btn("返回",49,bottom,622,close,84,true)
		return
	h.btn(L.say("自己操作","Do it myself"),49,bottom,232,close,84,false,26)
	h.btn(MoveText.action(s),298,bottom,373,h.apply_hint,84,true,27)

func apply_changes(s: Dictionary) -> void:
	var model = h.model
	var prev := {}
	for i in model.n*model.n: prev[i] = model.visible_notes(i,h.data.link_notes)
	model.apply_changes(s,h.data.link_notes)
	if s.technique in ["complete_notes","review_notes"]: model.state.pencil_used = true
	close()
	h.changed()
	if h.page=="play":
		h.board.animate_notes(prev,h.growth.p.effects and h.data.effects_strength>0)
		h.refresh(L.say("已完成这一步，可撤销。","Move applied. You can undo it."))
		if h.data.sound: h.sound_note.play()

func card(title: String,phase: int) -> int:
	var y: int = h.bottom_card(h.game_header("hint"),title,"bulb",close)
	h.board.mode = 2
	for i in 3:
		h.sheet(56+i*206,y+79,196,6,3,0,h.colors.key if i<=phase else h.colors.peer)
	return y

func why() -> void:
	show_level(3,h.proof_index)

func render(index: int) -> void:
	var s: Dictionary = h.proof[h.proof_index]
	var title := L.t("回看") if reviewing else L.say("逐步讲解","Walkthrough")
	# Build explanations against the saved board when revisiting a move.
	if pages.is_empty():
		var m = h.model
		if reviewing:
			m = h.preview_model(h.key)
			m.state["values"] = h.model.state.review["values"].duplicate()
		pages = MoveText.frames(m,s) if s.get("live",false) else Lesson.frames(m,s)
	frame_index = clampi(index,0,pages.size()-1)
	var f: Dictionary = pages[frame_index]
	title += " · "+f.get("title",L.t(Lesson.NAMES[s.technique]))
	if pages.size()>1: title += "  %d/%d" % [frame_index+1,pages.size()]
	var more := frame_index+1<pages.size()
	var y := card(title,1 if more else 2)
	h.board.focus_step = f.focus
	h.board.show_removals = f.focus.get("remove",false)
	var bottom: int = h.panel_height()-119
	var end := bottom-11
	if OS.is_debug_build() and h.lab.active and not reviewing:
		h.flat("",528,y+6,70,66,feedback,"list",22,28).accessibility_name = L.t("这一步没看懂")
	if not reviewing and h.proof.size()>1:
		end -= 61
		var i: int = h.proof_index
		h.flat(L.say("上一推理","Prev. move"),44,end,157,58,show_level.bind(3,i-1),"",21).disabled = i==0
		h.label("%d / %d" % [i+1,h.proof.size()],end,58,23,201,103)
		h.flat(L.say("下一推理","Next move"),304,end,157,58,show_level.bind(3,i+1),"",21).disabled = i+1==h.proof.size()
		h.flat(L.say("查看最终填数","Final digit"),464,end,207,58,show_level.bind(4,h.proof.size()-1),"",21).disabled = i+1==h.proof.size()
	var quiz: bool = frame_index==2 and Lesson.book_example(h.board.model,s)
	if quiz:
		end -= 66
		for i in 3:
			var b = h.btn(["1 × 6","2 × 3","2 × 4"][i],50+i*209,end,195,answer_quiz.bind(i),57,false,23)
			b.set_meta("quiz",i)
	h.reading(f.text,y+98,end-y-98)
	if reviewing and not more:
		h.btn("回到结算",48,bottom,180,close,84,false,24)
		h.btn("上一步",240,bottom,200,render.bind(frame_index-1),84,false,24).disabled = frame_index==0
		h.btn("同类练习",450,bottom,220,practice,84,true,25).disabled = s.technique in ["correct","lookup","unknown"] or practice_pool().is_empty()
		return
	if s.get("live",false) and not reviewing:
		if frame_index: h.btn("上一步",48,bottom,180,render.bind(frame_index-1),84,false,25)
		else: h.btn(L.say("自己操作","Close"),48,bottom,180,close,84,false,24)
		if more:
			h.btn(L.say("返回本步","Back to move"),240,bottom,200,show_level.bind(4),84,false,24)
			h.btn(L.say("继续讲解","Continue"),450,bottom,220,render.bind(frame_index+1),84,true,24)
		else:
			if frame_index: h.btn(L.say("自己操作","Close"),240,bottom,174,close,84,false,23)
			h.btn(MoveText.action(s),426 if frame_index else 240,bottom,244 if frame_index else 430,h.apply_hint,84,true,24)
		return
	if frame_index:
		h.btn("上一步",48,bottom,180,render.bind(frame_index-1),84,false,25)
	else:
		h.btn("回到结算" if reviewing else "自己填",48,bottom,180,close,84,false,25)
	if more:
		if reviewing: h.btn("回到结算",240,bottom,200,close,84,false,24).visible = frame_index>0
		else: h.btn("查看结论",240,bottom,200,show_level.bind(4,h.proof_index),84,false,25)
		h.btn("继续讲解" if quiz else "下一步",450,bottom,220,render.bind(frame_index+1),84,true,25)
	elif s.technique=="unknown":
		h.btn("回去试试",240,bottom,430,close,84,true,26)
	elif not s.result and s.eliminate:
		h.btn("划掉候选",240,bottom,200,dismiss,84,false,25)
		h.btn("查看结论",450,bottom,220,show_level.bind(4,h.proof_index),84,true,25)
	else:
		h.btn("查看结论",240,bottom,430,show_level.bind(4,h.proof_index),84,true,27)

func answer_quiz(i: int) -> void:
	for b in h.panel.get_children():
		if b.get_meta("quiz",-1)==i:
			b.text = ["✓ 1 × 6","✓ 2 × 3","2 × 4 = 8"][i]
			h.style_button(b,i!=2)

func back_to_step() -> void:
	show_level(3,h.proof_index)

func dismiss() -> void:
	if reviewing: return
	var s: Dictionary = h.proof[h.proof_index]
	if not s.result and s.eliminate.size():
		h.model.dismiss(s.target,s.eliminate)
		h.persist()
	close()

func close() -> void:
	frame_index = -1
	if reviewing:
		reviewing = false
		h.results()
	else: h.play()

func review() -> void:
	reviewing = true
	var record: Dictionary = h.model.state.review
	h.proof = [record.step]
	if L.english!=record.lang and not record.step.get("live",false):
		var replay = h.preview_model(h.key)
		replay.state["values"] = record["values"].duplicate()
		# Rebuild single-candidate reviews from older saves in the new language.
		if record.query:
			replay.state.notes[record.step.target] = record.step.context.get(record.step.target,0)
			h.proof = [Lesson.candidate(replay,record.step.target,record.query)]
		else:
			var localized = replay.explain(true)
			if record.index<localized.size() and localized[record.index].technique==record.step.technique and localized[record.index].target==record.step.target:
				h.proof = [localized[record.index]]
	show_level(3)

func practice_pool() -> Array:
	var rule: String = h.model.state.review.step.technique
	var pool := []
	var distance := 99
	for source in [h.order.practice,h.growth.techniques]:
		for id in source:
			if id[0]=="3" or id==h.growth.base(h.key) or h.data.games.has(id) or rule not in h.growth.techniques[id]: continue
			var dist := absi(int(id[0])-h.model.n)
			if dist<distance:
				distance = dist
				pool.clear()
			if dist==distance: pool.append(id)
		if pool: break
	return pool

func practice() -> void:
	var pool := practice_pool()
	if pool.is_empty(): return
	reviewing = false
	h.start(pool.pick_random())

func feedback() -> void:
	var s: Dictionary = h.proof[h.proof_index]
	report = ""
	h.screen("report")
	h.heading("这一步没看懂",back_to_step)
	h.label(h.key+"  ·  "+L.t(Lesson.NAMES[s.technique]),151)
	h.reading(MoveText.describe(h.model,s) if s.get("live",false) else Lesson.brief(h.model,s),240,165)
	rating_status = h.label("",406,66,24)
	for i in 3: h.menu(h.lab.Ratings[i],498+i*115,rate.bind(i))
	h.menu("复制反馈",870,copy_feedback)
	h.menu("返回步骤",985,back_to_step,true)

func rate(i: int) -> void:
	report = h.lab.save_report(h.lab.Ratings[i],h.proof[h.proof_index])
	rating_status.text = L.t(h.lab.Ratings[i])+" · "+L.t("已记录在本机")

func copy_feedback() -> void:
	if report.is_empty(): rate(1)
	DisplayServer.clipboard_set(report)
	back_to_step()
