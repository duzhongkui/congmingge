extends RefCounted

const SAMPLE := "6-4/63"
const DENSE := "9-5/40"
const STARTER := "4-0/0"
const L = preload("res://locale.gd")
var h
var rewards

func _init(host) -> void:
	h = host
	rewards = preload("res://dev/rewards.gd").new(h)

func fresh(day: String="",intro:=true,keep_skin:=false) -> void:
	h.dev.date = day
	var data := {"intro":intro,"lang":h.data.lang,"home_layout":6,"mode":1}
	# Keep comparison controls stable while resetting game and progression data.
	for pref in ["music","sound","ambience","ambient_volume","music_volume","sound_volume","south_score","north_score","north_volume","north_ambience","appearance","focus","region","combo_bubble","link_notes","note_scale","line_scale","peers","show_target","debug_grid","debug_frame","debug_classic","grace_ms"]:
		if h.data.has(pref): data[pref] = h.data[pref]
	var skin: String = h.skins.id
	h.reload_profile(data)
	if skin in h.Kit.HOMES:
		if h.dev.active and keep_skin: h.skins.owned[skin] = true
		h.skins.apply(skin)

func round_for(id: String):
	var parts := id.split("/")
	return h.RoundModel.new(h.library.get_puzzle(parts[0],int(parts[1])))

func place(m, count: int) -> void:
	for i in m.answer.size():
		if count<=0: break
		if m.fixed(i): continue
		m.state["values"][i] = m.answer[i]
		count -= 1
	m.selected = maxi(0,m.state["values"].find(0))

func install(id: String, m) -> void:
	h.growth.begin(id,m.state)
	h.data.games[id] = m.state
	h.data.visit = h.data.get("visit",0)+1
	m.state.recent = h.data.visit
	m.state.played = h.today()
	m.remember()

func launch_board(id: String, preset: String) -> void:
	var m = round_for(id)
	match preset:
		"compare","dense","notes":
			m.auto_notes()
			h.growth.begin(id,m.state)
			h.growth.assist(m.state,"自动笔记")
			if preset=="compare": m.selected = 15
		"half": place(m,m.state["values"].count(0)/2)
		"line","cage","wrong":
			if not conflict(m,preset):
				h.dev.status = L.say("该题没有这种冲突样本，请换一题。","No suitable example on this puzzle.")
				h.dev.center()
				return
		"last": place(m,m.state["values"].count(0)-1)
	install(id,m)
	h.start(id)

# Construct each kind of error with the same checks used by the live board.
func conflict(m,preset: String) -> bool:
	var v: Array = m.state["values"]
	var original := v.duplicate()
	for i in m.answer.size():
		if m.fixed(i): continue
		m.selected = i
		if preset=="line":
			var j: int = (i+m.n)%m.answer.size()
			v[j] = m.answer[j]
			v[i] = v[j]
			return true
		if preset=="cage":
			for j in m.group[i][1]: v[j] = m.answer[j]
		for d in range(1,m.n+1):
			if d==m.answer[i]: continue
			v[i] = d
			var clashes: bool = m.conflicts(1).has(i)
			if preset=="wrong" and not clashes: return true
			if preset=="cage" and clashes and not m.valid(m.group[i],v):
				var duplicate := false
				for j in v.size():
					if m.peer(i,j) and v[j]==d: duplicate = true
				if not duplicate: return true
		v.assign(original)
	return false

func multiple() -> void:
	fresh()
	var daily: String = h.daily_id(h.today())
	var regular: String = h.growth.base(daily)
	var other: String = h.pools[int(regular[0])][0]
	if other==regular: other = h.pools[int(regular[0])][1]
	var count := 0
	for id in [h.pools[3][0],daily,other,regular]:
		var m = round_for(id)
		count += 1
		place(m,mini(count,m.state["values"].count(0)-1))
		m.state.time = count*71.0
		m.state.notes[m.selected] = 1<<m.answer[m.selected]
		m.state.pencil = count%2==1
		if count==1: m.state.legacy = true
		install(id,m)
	h.data.by_size[int(regular[0])] = regular
	h.data.home_size = int(regular[0])
	h.data.last = regular
	h.home()

func legacy() -> void:
	h.dev.date = ""
	var id: String = h.pools[3][0]
	var m = round_for(id)
	place(m,1)
	m.remember()
	m.state.erase("automatic")
	var data := {"games":{},"last":id,"lang":h.data.lang,"music":h.data.music,"sound":h.data.sound,"completed":1,"wins":{},"days":{},"home_layout":6}
	data.games[id] = m.state
	data.wins[STARTER] = 76.0
	data.days[h.today()] = true
	h.reload_profile(data)
	h.open_games()

func complete(id: String, i: int) -> void:
	var m = round_for(id)
	place(m,999)
	m.state.time = 73.0+i*13
	m.state.errors = i%3
	install(id,m)
	h.growth.settle(id,m.state,h.today())

func records(count: int) -> void:
	# Replays deliberately repeat one base key. Entries still count as separate wins.
	for i in count:
		var id: String = h.pools[4+i%5][i]
		if i==count-1 and i>1: id = h.pools[4][0]
		complete(id,i)
	h.skins.unlock()
	h.growth.notices.clear()

func finish_flow(kind: String) -> void:
	fresh()
	var id := SAMPLE
	match kind:
		"replay": complete(id,0)
		"badge": records(4)
		"level","unlock":
			var goal: int = 12 if kind=="unlock" else 2
			h.growth.p.xp = h.growth.required_xp(goal)-1
			h.growth.update_level()
			h.data.completed = 1
			h.skins.unlock(false)
		"daily_last": id = h.daily_id(h.today())
	h.growth.notices.clear()
	launch_board(id,"last")

func themes(kind: String) -> void:
	fresh()
	var level: int = {"default":1,"new":1,"some":12,"all":100}[kind]
	h.data.completed = int(kind!="default")
	h.growth.p.xp = h.growth.required_xp(level)
	h.growth.evaluate()
	h.skins.unlock(kind=="new")
	h.growth.notices.clear()
	h.open_themes()

func mark_days(month: String, count: int) -> void:
	for day in range(1,count+1):
		var date := month+"-%02d" % day
		h.data.days[date] = true
		h.growth.p.day_stars[date] = 1+(day%3)
		h.growth.count_month(date)
	h.growth.p.stats.daily = h.data.days.size()

func badge_case(kind: String) -> void:
	if not h.dev.active: return
	var year: int = h.dev.ui.year if h.dev.ui.year else int(h.today().left(4))
	var chosen := "%04d-%02d" % [year,h.dev.ui.month]
	var whole := kind in ["year","finale","all"]
	var day := "%04d-12-31" % year if whole else chosen+"-%02d" % h.growth.month_size(chosen)
	fresh(day,true,true)
	if kind=="reset":
		h.hub.profile()
		return
	var pending := kind in ["last","finale"]
	for i in range(1,13):
		var month := "%04d-%02d" % [year,i]
		if whole or month==chosen:
			mark_days(month,h.growth.month_size(month)-int(pending and month==chosen))
	if kind=="all":
		for a in h.growth.catalog:
			h.growth.p.earned[a.id] = day
			if h.growth.p.pins.size()<3: h.growth.p.pins.append(a.id)
		h.growth.p.xp = h.growth.required_xp(100)
		h.growth.update_level()
		h.data.completed = 1
		h.skins.unlock(false)
	h.growth.evaluate()
	h.growth.notices.clear()
	if pending:
		launch_board(h.daily_id(chosen+"-%02d" % h.growth.month_size(chosen)),"last")
	elif kind=="all": h.hub.profile()
	elif whole: h.hub.cups(year)
	else: h.hub.journal.collection(chosen,h.hub.cups.bind(year))

func calendar(kind: String) -> void:
	var day: String = {
		"start":"2026-03-01","first":"2026-04-01","almost":"2026-04-07",
		"full":"2026-04-30","again":"2026-04-09","four":"2021-02-28",
		"five":"2026-04-23","six":"2026-03-31","past":"2026-03-02",
		"leap":"2024-02-29","year":"2026-12-31"}[kind]
	fresh(day,true,true)
	match kind:
		"first","again":
			var id: String = h.daily_id(day)
			complete(id,0)
			if kind=="again":
				var m = round_for(id)
				place(m,3)
				install(id,m)
				h.data.last = id
		"almost": mark_days("2026-04",6)
		"full": mark_days("2026-04",30)
		"past": mark_days("2026-02",27)
		"year":
			for i in range(1,13):
				var month := "2026-%02d" % i
				mark_days(month,h.growth.month_size(month))
	h.growth.notices.clear()
	if kind=="year": h.hub.cups(2026)
	else: h.hub.calendar("2026-02" if kind=="past" else day.left(7))

func journeys() -> void:
	if not h.dev.active: return
	rewards.reset_at(h.growth.required_xp(20))
	h.skins.apply("south")
	for i in 3: complete("4-0/"+str(i),i)
	h.skins.apply("north")
	for i in 2: complete("4-0/"+str(i+3),i)
	h.growth.notices.clear()
	launch_board(SAMPLE,"last")

func preview_arrival(arg: String) -> void:
	fresh()
	h.skins.apply("cafe")
	if arg=="first":
		launch_board(SAMPLE,"last")
		h.input_digit(h.model.answer[h.model.selected])
		return
	var g = h.growth
	var goal: String = arg if arg in h.Kit.IDS else "handheld"
	if arg=="near": goal = "north"
	var xp: int = g.required_xp(h.Kit.META[goal][5])
	g.p.xp = maxi(0,xp-1)
	g.update_level()
	h.data.completed = int(goal!="handheld" or arg in ["month","year"])
	h.skins.unlock(false)
	if arg in ["month","year","batch"]:
		var year: String = h.today().left(4)
		var month: String = h.today().left(7)
		if arg=="year":
			for i in range(1,12):
				var past := year+"-%02d" % i
				mark_days(past,g.month_size(past))
			g.p.pending_collect.clear()
			g.p.new_backdrops.clear()
			month = year+"-12"
		mark_days(month,g.month_size(month))
		if arg=="year": g.seen_collectible(month)
	if arg!="near":
		h.data.completed = 1
		g.p.xp = xp
		g.update_level()
		h.skins.unlock()
	if arg=="still": h.data.effects_strength = 0.0
	g.notices.clear()
	h.home()

func note_protection() -> void:
	var id := "4-4/203"
	var m = round_for(id)
	# Row one: handwritten, reduced automatic, deliberately emptied, untouched.
	m.pencil = true
	m.selected = 0
	m.enter(1,true)
	m.enter(3,true)
	var masks: Array = m.candidates()
	for i in [1,2,4]:
		m.state.notes[i] = masks[i]
		m.state.automatic[i] = masks[i]
	m.selected = 1
	m.enter(2,true)
	m.selected = 2
	m.enter(0,true)
	m.pencil = false
	m.selected = 0
	m.state.past.clear()
	install(id,m)
	m.state.pencil_used = true
	h.start(id)
	h.refresh(L.say("点自动笔记，首行前三格应保持原样，第四格会补齐。","Tap Auto notes. Only the last cell in row one should fill."))

# Restore the board, not a prepared explanation. Hint uses the live solver.
func trial_example(kind: String) -> void:
	fresh("",true,true)
	var first := kind=="b7"
	var id := "9-5/18" if first else "9-5/2"
	var m = round_for(id)
	var placed := [15,24] if first else [38,47,54,55,72,73]
	for i in placed: m.state["values"][i] = m.answer[i]
	m.auto_notes()
	var excluded := {72:[3,9],76:[3,9],78:[3],79:[9],69:[4],70:[6]} if first else {
		1:[3,7],19:[3,7],46:[3,7],64:[3],6:[1,5],24:[1,7],33:[1,7],60:[5],27:[2,4,8,9]}
	for i in excluded: m.dismiss(i,excluded[i])
	m.state.past.clear()
	m.selected = 55 if first else 27
	install(id,m)
	h.start(id)
	h.model.select_cell(m.selected)
	h.hint()

# Replay only the prefix in the sandbox. Keep undo history because the
# live chooser accounts for consecutive note-only actions.
func long_path(id: String,branch: bool) -> void:
	fresh("",true,true)
	var meta: Array = h.dev.ui.path_cases()[id]
	var m = round_for(id)
	m.auto_notes()
	for k in int(meta[2] if branch else meta[0]):
		m.selected = m.state["values"].find(0)
		m.hint_focus = -1
		var s: Dictionary = m.next_hint()
		if not s or s.technique=="stalled": break
		if s.result:
			m.selected = s.target
			m.enter(s.result,true)
		else: m.apply_changes(s)
	m.selected = maxi(0,m.state["values"].find(0))
	install(id,m)
	h.start(id)
	h.model.hint_focus = -1
	h.hint()

func move_example(kind: String) -> void:
	fresh("",true,true)
	var id := "9-5/70" if kind in ["legend","marks","cage","last_gap"] else "5-4/181"
	var m = round_for(id)
	if kind=="marks":
		m.state["values"][45] = 7
	elif kind in ["legend","cage","last_gap"]:
		for i in [4,13,19,22,28,29,36,37,38,45,64,73,74]: m.state["values"][i] = m.answer[i]
	if kind=="last_gap":
		for i in [0,1,2,3,9,10,11,12,16,17,21,23,26,30]: m.state["values"][i] = m.answer[i]
	if kind!="marks": m.auto_notes()
	match kind:
		"cage":
			for i in [0,1,2,9,10]:
				m.selected = i
				m.enter(m.answer[i],true)
		"last_gap":
			var stale := {27:8,48:3,57:7,58:8,76:7}
			for i in stale: m.state.notes[i] |= 1<<stale[i]
		"legend":
			m.dismiss(3,[2])
			m.dismiss(7,[3])
			m.selected = 3
			m.enter(6,false)
		"partial":
			m.pencil = true
			m.selected = 4
			m.enter(3,true)
			m.pencil = false
		"single": m.apply_changes(m.next_hint())
		"complete":
			for i in [0,3,4]:
				m.state.notes[i] = 0
				m.state.automatic[i] = 0
			m.state.notes[0] = 4
			m.state.edited_notes[0] = true
		"bad":
			for i in [0,1,3,4]: m.state.notes[i] = (2<<m.n)-2
		"values":
			for i in [0,1,3]:
				m.selected = i
				m.enter(m.answer[i]%m.n+1,false)
	m.selected = {"marks":36,"legend":3,"last_gap":48,"cage":11}.get(kind,0)
	m.state.past.clear()
	install(id,m)
	if kind!="marks": h.growth.assist(m.state,"自动笔记")
	h.start(id)

func preview_notes(arg: String) -> void:
	fresh()
	if arg=="protect":
		note_protection()
		return
	h.start("4-2/148" if arg=="pair" else (SAMPLE if arg=="cross" else "4-4/203"))
	if arg=="hand":
		h.pick(0)
		h.toggle_pen()
		h.input_digit(1)
		h.input_digit(3)
	h.coach.begin(true)
	h.show_hint(3,int(arg=="cross"))
	if arg in ["sum","hand"]: h.coach.render(1)

func snapshot_case(arg: String) -> void:
	fresh("",true,true)
	var id := DENSE if arg=="dense" else SAMPLE
	var m = round_for(id)
	if arg!="empty":
		m.auto_notes()
		m.state.time = 78.0
		m.save_slot(0)
		for i in 5:
			m.selected = i
			m.enter(m.answer[i],true)
		m.state.time = 152.0
		m.selected = 15
		m.toggle_notes(1<<m.answer[15])
		m.save_slot(1)
		for i in [5,6,7]:
			m.selected = i
			m.enter(m.answer[i],true)
		m.selected = 0
		m.enter(0,true)
		m.toggle_notes(1<<m.answer[0])
		m.state.time = 203.0
		if arg=="full": m.save_slot(2)
		if arg=="restore":
			m.state.errors = 2
			m.state.hints = 1
		m.selected = 15
		m.state.past.clear()
	install(id,m)
	if arg!="empty":
		m.state.pencil_used = true
		h.growth.assist(m.state,"自动笔记")
	if arg=="restore": h.growth.assist(m.state,"检查答案")
	h.start(id)
	if arg=="diff": h.snapshots.detail(1,true,true)
	elif arg!="empty": h.snapshots.open()

func finish_case(arg: String) -> void:
	fresh("",true,true)
	var side := int(arg) if arg.is_valid_int() else 9
	var id: String = h.pools[side][0]
	var m = round_for(id)
	m.state["values"] = m.answer.duplicate()
	var holes := []
	var cols := {}
	for row in side:
		for col in side:
			var i := row*side+col
			if m.fixed(i) or cols.has(col): continue
			holes.append(i)
			cols[col] = true
			m.state["values"][i] = 0
			break
		if arg=="last" and holes: break
	m.selected = holes.front()
	if arg in ["wrong","double"]:
		for i in side*side:
			if i in holes or m.fixed(i): continue
			if arg=="double" and i/side!=m.selected/side: continue
			m.state["values"][i] = 0 if arg=="double" else m.answer[i]%side+1
			break
	m.state.time = 385.0
	install(id,m)
	h.start(id)

func scenic_case(arg: String) -> void:
	fresh("2026-12-31",true,true)
	if arg in ["album","view"]:
		h.skins.owned.south = true
		h.skins.apply("south")
		h.home()
		h.river_album(2,true)
		if arg=="view": h.view_scene("2026-02",h.home,true,true)
		return
	if arg=="locked":
		mark_days("2026-04",18)
		h.hub.preview_backdrop("2026-04",h.dev.ui.showcase)
		return
	var start := 1 if arg=="year" else 12
	for i in range(start,13):
		var month := "2026-%02d" % i
		mark_days(month,h.growth.month_size(month)-int(i==12 and arg!="owned"))
	h.growth.p.pending_collect.clear()
	h.growth.p.new_backdrops.clear()
	h.growth.notices.clear()
	h.data.completed = h.data.days.size()
	h.skins.unlock(false)
	if arg=="owned": h.hub.preview_backdrop("2026-12",h.dev.ui.showcase)
	else: launch_board(h.daily_id("2026-12-31"),"last")

func run(id: String) -> void:
	var kind := id.get_slice("/",0)
	var arg := id.get_slice("/",1)
	match kind:
		"showcase": h.dev.ui.showcase()
		"slots": snapshot_case(arg)
		"finish": finish_case(arg)
		"scenic": scenic_case(arg)
		"effects": h.dev.ui.effects()
		"arrival": preview_arrival(arg)
		"solid":
			fresh()
			h.skins.owned[arg] = true
			h.skins.apply(arg)
			h.start(SAMPLE)
			h.pick(15)
		"notes": preview_notes(arg)
		"move": move_example(arg)
		"trial": trial_example(arg)
		"chain","branch": long_path(id.substr(kind.length()+1),kind=="branch")
		"song":
			fresh()
			h.skins.owned.south = true
			h.skins.apply("south")
			if h.data.music_volume<=0: h.data.music_volume = 0.40
			h.settings()
			h.preferences.preview_song("whisper")
		"first","skipped","interrupted","tutorial":
			fresh("",kind=="skipped",true)
			if kind=="first":
				h.dev.show_bounds = true
				h.landing("",STARTER)
			else:
				h.start(STARTER)
				if kind=="interrupted":
					h.teaching.show_step(1)
					h.pause_game()
				elif kind=="tutorial":
					h.teaching.show_step(int(arg)-1)
		"compare","dense":
			fresh()
			launch_board(SAMPLE if id=="compare" else DENSE,id)
		"board":
			fresh()
			launch_board(h.dev.puzzle,arg)
		"combo": combo_bubble(arg)
		"last","replay","level","unlock","badge","daily_last": finish_flow(kind)
		"multiple": multiple()
		"legacy": legacy()
		"new":
			fresh("",false)
			h.home()
		"history","stats":
			fresh()
			records(int(arg))
			if kind=="history": h.hub.history()
			else: h.stats()
		"journeys": journeys()
		"rewards": rewards.show()
		"theme": themes(arg)
		"calendar": calendar(arg)
		"month": badge_case(arg)
		"result":
			h.preview_finish(h.skins.id,h.dev.center,int(arg) if arg.is_valid_int() else 3,"" if arg.is_valid_int() else arg)
		"home": h.home()
		"settings": h.settings()
		"gallery": h.open_themes()
		"profile": h.hub.profile()
		"guide": h.guide()
		"badges": h.hub.achievements()
		"daily": h.hub.calendar()
		"play","pause","reset":
			h.start(h.data.last if h.data.games.has(h.data.last) else SAMPLE)
			if kind=="pause": h.pause_game()
			elif kind=="reset": h.confirm_reset()
		"surprise":
			h.home()
			h.surprise()

func combo_bubble(arg: String) -> void:
	fresh("",true,true)
	h.data.combo_bubble = true
	var id: String = {"6":SAMPLE,"marked":SAMPLE,"9":DENSE}.get(arg,"4-4/203")
	var m = round_for(id)
	var cell: int = {"6":10,"marked":10,"9":27}.get(arg,0)
	match arg:
		"4":
			for i in [4,8,12]: m.state["values"][i] = m.answer[i]
		"marked":
			m.strike(cell,m.combinations_for(cell).keys()[0])
			m.state.past.clear()
		"none":
			m.state["values"][0] = 1
			m.state["values"][2] = 1
		"full": place(m,2)
	m.selected = cell
	install(id,m)
	h.start(id)
	h.show_region_bubble(cell)
