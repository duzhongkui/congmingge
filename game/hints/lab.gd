extends RefCounted

const L = preload("res://locale.gd")
const Lesson = preload("res://hints/lesson.gd")
const REPORT := "user://hint_feedback.json"
const DEV_REPORT := "user://dev_hint_feedback.json"
var report_file := REPORT
const Ratings := ["容易理解","解释不清","推理存疑"]
var h
var taps := 0
var last_tap := 0
var active := false
var back_paused := false
var targeted := true
const EXAMPLE := ["joint","6-4/63","000000000000300000000000000000000005",1,15,0,[5]]
var current := 0
var original := {}
var reviews := {}
# technique, source id, board digits, offset in proof, expected target, result, eliminations
var cases: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/lessons.json"))

func _init(host) -> void:
	h = host
	use_report(false)

func use_report(dev: bool) -> void:
	report_file = DEV_REPORT if dev else REPORT
	reviews = {}
	if not h.preview and FileAccess.file_exists(report_file):
		var saved = JSON.parse_string(FileAccess.get_file_as_string(report_file))
		if saved is Dictionary: reviews = saved

func tap(paused: bool) -> void:
	var now := Time.get_ticks_msec()
	taps = taps+1 if now-last_tap<850 else 1
	last_tap = now
	if taps<5 or not OS.is_debug_build(): return
	taps = 0
	h.dev.open(paused)

func list_cases() -> void:
	restore()
	h.screen("lab")
	h.heading(L.say("推理题库","Hint lab"),exit)
	var sc := ScrollContainer.new()
	sc.position = Vector2(32,114)
	sc.size = Vector2(656,h.panel_height()-150)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.panel.add_child(sc)
	var body := Control.new()
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	sc.add_child(body)
	var example = h.btn(L.say("图解 · 黄格为什么不能填 5？","Walkthrough · Why not 5?"),12,6,618,launch.bind(cases.size()),80,true,27)
	example.reparent(body,false)
	example.mouse_filter = Control.MOUSE_FILTER_PASS
	var y := 95
	var groups := {0:"基础",4:"进阶",8:"高级",13:"极难",14:"特殊测试"}
	for i in cases.size()/2:
		if groups.has(i):
			var header = h.label(groups[i],y,62,28,0,650)
			header.reparent(body,false)
			y += 62
		var title = h.label(Lesson.NAMES[cases[i*2][0]],y,78,25,0,262)
		title.reparent(body,false)
		for j in 2:
			var k := i*2+j
			var status: String = reviews.get("case"+str(k),{}).get("rating","")
			var b = h.btn(L.t(status) if status else L.t("例题 %d") % (j+1),270+j*190,y,178,launch.bind(k),74,status=="容易理解",23)
			b.mouse_filter = Control.MOUSE_FILTER_PASS
			b.reparent(body,false)
		y += 87
	body.custom_minimum_size = Vector2(646,y)

func exit() -> void:
	restore()
	if h.dev.active: h.dev.center()
	else: h.settings(back_paused)

func restore() -> void:
	if not active: return
	for field in original: h.set(field,original[field])
	original.clear()
	active = false

func fixture() -> Array:
	return EXAMPLE if current==cases.size() else cases[current]

func launch(index: int) -> void:
	if not active:
		for field in ["model","key","growth","locked","elapsed","proof","proof_index"]:
			original[field] = h.get(field)
		active = true
	current = posmod(index,cases.size()+1)
	h.proof = []
	h.proof_index = 0
	var entry: Array = fixture()
	h.key = entry[1]
	var parts: PackedStringArray = h.key.split("/")
	var puzzle = h.library.get_puzzle(parts[0],int(parts[1]))
	h.model = h.RoundModel.new(puzzle)
	var state: Dictionary = h.model.state
	for i in entry[2].length(): state["values"][i] = int(entry[2][i])
	h.model.selected = int(entry[4])
	h.growth = preload("res://progression/growth.gd").new(h.data.duplicate(true),h.order.layouts,h.order.practice,h.growth.today)
	h.growth.begin(h.key,state)
	h.locked = 0
	h.elapsed = 0.0
	h.play()

func matches(s: Dictionary) -> bool:
	var entry: Array = fixture()
	return entry[0]==s.technique and int(entry[4])==s.target and int(entry[5])==s.result and entry[6].map(func(d): return int(d))==s.eliminate

func specified() -> int:
	var entry: Array = fixture()
	var initial: bool = "".join(h.model.state["values"].map(func(d): return str(d)))==entry[2]
	# lookup fixtures explicitly simulate exhaustion, without altering normal solving.
	h.proof = h.model.explain(false,initial and entry[0]=="lookup",true)
	if initial and entry[0]=="lookup":
		h.proof[0].why = L.t("预设推理上限为零，用于测试答案兜底。")
	var i := int(entry[3])
	if initial and i<h.proof.size() and matches(h.proof[i]): return i
	for j in h.proof.size():
		if matches(h.proof[j]): return j
	return -1

func switch_mode() -> void:
	targeted = not targeted
	h.play()

func controls(base: int) -> void:
	var y: int = h.panel_height()-94
	h.message.visible = false
	h.flat("上一题",24,y,144,78,launch.bind(current-1),"left",22,22)
	h.btn("指定技巧" if targeted else "普通提示",174,y,202,switch_mode,72,targeted,24)
	h.flat("重置",381,y,127,78,launch.bind(current),"swap",22,23)
	h.flat("下一题",518,y,164,78,launch.bind(current+1),"",24)
	var prefix := "%d / %d  ·  " % [current+1,cases.size()] if current<cases.size() else "6-4/63  ·  "
	h.clock.text = prefix+L.t(Lesson.NAMES[fixture()[0]])

func menu() -> void:
	h.screen("lab_menu")
	h.heading(L.say("推理题库","Hint lab"),h.play)
	h.label(L.t(Lesson.NAMES[fixture()[0]])+"   "+h.key,146)
	for i in 3: h.menu(Ratings[i],260+110*i,rate.bind(i))
	h.menu("重置",625,launch.bind(current))
	h.menu("继续游戏",744,h.play,true)
	h.menu("返回题库",866,list_cases)
	h.menu(L.say("返回调试中心","Back to DEV") if h.dev.active else L.t("退出调试"),980,exit)

func rate(i: int) -> void:
	var step := {}
	if h.proof_index<h.proof.size(): step = h.proof[h.proof_index]
	save_report(Ratings[i],step)
	list_cases()

func save_report(rating: String,step: Dictionary) -> String:
	var record := {"id":h.key,"values":h.model.state["values"].duplicate(),"rating":rating,
		"technique":step.get("technique",fixture()[0]),"index":h.proof_index+1,
		"target":step.get("target",h.model.selected),"eliminate":step.get("eliminate",[]),
		"result":step.get("result",0),"why":step.get("why",""),"day":h.growth.today}
	var k: String = "case"+str(current) if active else h.key+"-"+str(h.proof_index)+"-"+str(hash(record["values"]))
	reviews[k] = record
	if not h.preview:
		var file := FileAccess.open(report_file,FileAccess.WRITE)
		if file: file.store_string(JSON.stringify(reviews))
	return JSON.stringify(record)
