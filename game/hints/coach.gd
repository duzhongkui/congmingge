extends RefCounted

const L = preload("res://locale.gd")
const Lesson = preload("res://hints/lesson.gd")
var h
var pages := []
var frame_index := -1
var stage := 0
var reviewing := false
var report := ""
var rating_status: Label
var inquiry := 0
var detailed := false
var revealed := false
var counted := false

func _init(host) -> void:
	h = host

func begin(d:=0) -> void:
	reviewing = false
	if h.page!="hint" or not d: counted = false
	inquiry = d
	detailed = false
	revealed = false
	var m = h.model
	var previous: int = m.state.hints
	var index := 0
	var direct: bool = h.lab.active and h.lab.targeted and not d
	if direct:
		index = h.lab.specified()
		if index<0:
			m.state.hints = previous
			h.lab.menu()
			h.label("当前盘面无法复现，请重置题目。",204,51,24)
			return
	elif d:
		h.proof = [Lesson.candidate(m,m.selected,d)]
	else:
		h.proof = m.explain(true)
	# Count a hint once, only after useful content has been obtained.
	m.state.hints = previous
	if h.proof.is_empty(): return
	if not counted and h.proof[0].technique!="unknown":
		counted = true
		m.state.hints += 1
		h.growth.assist(m.state,"观察提示")
		h.persist()
	show_level(3 if direct else (2 if d else 1),index)

func inspect_note() -> void:
	if h.page!="hint": counted = false
	var m = h.model
	var digits := []
	for d in range(1,m.n+1):
		if m.visible_notes(m.selected,h.data.link_notes) & (1<<d): digits.append(d)
	if digits.is_empty(): return
	var y: int = h.bottom_card(h.game_header("hint"),"询问候选数","notes",h.play)
	h.board.mode = 2
	h.label("选择笔记中的数字，尝试证明能否排除。",y+105,74,26)
	var w := 610/digits.size()
	for j in digits.size():
		h.btn(str(digits[j]),56+j*w,y+205,w-6,begin.bind(digits[j]),91,true,34)

func remember(s: Dictionary) -> void:
	if reviewing or h.lab.active or s.technique=="unknown": return
	var state: Dictionary = h.model.state
	state.review = {"values":state["values"].duplicate(),"step":s,"index":h.proof_index,
		"lang":L.english,"query":inquiry}

func account(s: Dictionary) -> void:
	if reviewing or s.technique=="unknown": return
	var state: Dictionary = h.model.state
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
	h.locked = 0
	var s: Dictionary = h.proof[index]
	account(s)
	var m = h.model
	var secret: bool = s.technique in ["correct","lookup"]
	var titles := ["观察方向","尝试方法","详细推理","结论"]
	var title := L.t(titles[level-1])
	if level>=3 or not secret:
		title += " · "+L.t(Lesson.NAMES[s.technique])
	if inquiry and level<3: title = L.t("这个 %d 能排除吗？") % inquiry
	if reviewing: title = L.t("回看")+" · "+L.t(Lesson.NAMES[s.technique])
	var y: int = h.bottom_card(h.game_header("hint"),title,"bulb",close)
	h.board.mode = 2
	for i in 4:
		h.sheet(56+i*154,y+79,146,6,3,0,h.colors.key if i<level else h.colors.peer)
	if level>=3:
		h.board.focus_step = s
		h.board.show_removals = level==3
	elif not secret:
		h.board.focus_step = {"source_cells":s.source_cells,"target":-1}
	var end: int = h.panel_height()-121
	var body := ""
	if level==1:
		body = Lesson.direction(m,s)
		if not h.data.get("hint_seen",false) and not h.lab.active:
			h.data.hint_seen = true
			body += "\n"+L.say("先看方向和方法，仍可得独立解题星。","The first two hint levels keep your independence star.")
		if m.visible_notes(m.selected,h.data.link_notes):
			h.flat("询问候选数",175,end-74,370,67,inspect_note,"notes",25)
			end -= 75
	elif level==2:
		body = Lesson.method(s.technique)
		if inquiry: body = Lesson.method("contradiction")
		if h.growth.star_reasons(m.state).is_empty() and not h.lab.active:
			end -= 62
			h.label("查看详细推理会影响独立解题星。",end,60,23,52,616).add_theme_color_override("font_color",h.colors.error)
	elif level==3:
		body = Lesson.brief(h.board.model,s)
		if s.technique not in ["unknown","lookup"]: body += " "+Lesson.outcome(h.board.model,s)
		if not reviewing and h.proof.size()>1:
			end -= 69
			h.flat("上一步",41,end,180,63,show_level.bind(3,index-1),"",23).disabled = index==0
			h.label("%d / %d" % [index+1,h.proof.size()],end,63,24,232,256)
			h.flat("下一步",497,end,180,63,show_level.bind(3,index+1),"",23).disabled = index+1==h.proof.size()
		if OS.is_debug_build() and not reviewing:
			h.flat("",528,y+6,70,66,feedback,"list",22,28).accessibility_name = L.t("这一步没看懂")
	else: body = Lesson.outcome(m,s)
	h.reading(body,y+99,end-y-115)
	var bottom: int = h.panel_height()-119
	if level==3:
		h.btn("回到结算" if reviewing else "自己填",46,bottom,171,close,83,false,25)
		h.btn("为什么？",227,bottom,193,why,83,true,26)
		if reviewing:
			h.btn("同类练习",430,bottom,241,practice,83,false,24).disabled = secret or practice_pool().is_empty()
		elif inquiry or (s.eliminate and not s.result and h.lab.active and h.lab.targeted):
			h.btn("划掉候选",430,bottom,241,dismiss,83,false,24).disabled = s.eliminate.is_empty()
		else:
			h.btn("查看结论",430,bottom,241,show_level.bind(4,h.proof.size()-1),83,false,25)
	elif level==4:
		h.btn("回看推理",54,bottom,258,show_level.bind(3,index),84)
		h.btn("自动填入" if s.result else "擦除错格",330,bottom,336,h.apply_hint,84,true)
	else:
		h.btn("自己填",54,bottom,232,close,84)
		var next := "尝试方法" if level==1 else "查看推理"
		if level==2 and s.technique=="correct": next = "定位错格"
		h.btn(next,300,bottom,365,show_level.bind(level+1,index),84,true,28)

func why() -> void:
	pages = Lesson.frames(h.board.model,h.proof[h.proof_index])
	render(0)

func render(index: int) -> void:
	frame_index = index
	var f: Dictionary = pages[index]
	var title := L.t("为什么？")+"   %d / %d" % [index+1,pages.size()]
	var y: int = h.bottom_card(h.game_header("hint"),title,"bulb",back_to_step)
	h.board.mode = 2
	h.board.focus_step = f.focus
	h.board.show_removals = f.focus.get("remove",false)
	var bottom: int = h.panel_height()-121
	var quiz: bool = index==2 and Lesson.book_example(h.board.model,h.proof[h.proof_index])
	h.reading(f.text,y+83,bottom-y-99-(71 if quiz else 0))
	if quiz:
		for i in 3:
			var b = h.btn(["1 × 6","2 × 3","2 × 4"][i],50+i*209,bottom-70,195,answer_quiz.bind(i),60,false,23)
			b.set_meta("quiz",i)
	h.btn("上一步",48,bottom,182,render.bind(index-1),84,false,25).disabled = index==0
	h.btn("返回步骤",240,bottom,200,back_to_step,84,false,24)
	if index+1<pages.size():
		h.btn("继续讲解" if quiz else "下一步",450,bottom,220,render.bind(index+1),84,true,25)
	elif not reviewing and f.focus.eliminate.size() and f.focus.result==0:
		h.btn("划掉候选",450,bottom,220,dismiss,84,true,25)
	else:
		h.btn("回到结算" if reviewing else "回去试试",450,bottom,220,close,84,true,25)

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
	inquiry = record.query
	h.proof = [record.step]
	if L.english!=record.lang:
		var replay = h.preview_model(h.key)
		replay.state["values"] = record["values"].duplicate()
		if inquiry:
			replay.state.notes[record.step.target] = record.step.context.get(record.step.target,0)
			h.proof = [Lesson.candidate(replay,record.step.target,inquiry)]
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
	h.reading(Lesson.brief(h.model,s),240,165)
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
