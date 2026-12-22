extends RefCounted

const L = preload("res://locale.gd")
const Kit = preload("res://themes/collection.gd")
const Prize = preload("res://ui/prize.gd")
const Grid = preload("res://board.gd")
const Scene = preload("res://themes/scenery.gd")
var h
var prize: Control
var grid: Control
var shield: Button
var bar: Panel
var body := []
var points := []
var transition: Tween
var previous: Control
var r: Dictionary
var back: Callable
var theme_id := ""
var scenario := ""
var speed := 1.0
var sample := false
var sound_once := false
var time := 0.0
var target := Vector2.ZERO
var origin := Vector2.ZERO
var fraction := 0.0
var initial := 0.0
var rate_button: Button
var pause_button: Button

func _init(host) -> void:
	h = host

func show_result(first: bool) -> void:
	sample = false
	sound_once = first
	speed = 1.6 if h.last_result.replay else 1.0
	scenario = ""
	r = h.last_result
	create(h.skins.id,h.model,first and h.growth.p.effects and h.data.effects_strength>0)

func preview(k: String,ret: Callable,stars: int,kind: String,rate: float) -> void:
	sample = true
	back = ret
	scenario = kind
	speed = rate
	var id: String = h.daily_id() if kind=="daily" else "6-4/63"
	var m = h.preview_model(id)
	m.state["values"] = m.answer.duplicate()
	m.selected = m.state["values"].size()/2
	var xp := roundi(h.growth.BASE_XP[m.n-3]*(1.0+0.2*(stars-1)+0.5*int(kind=="daily")))
	r = {"key":id,"new_independent":kind=="independent",
		"first_size":kind=="first","first_daily":kind=="daily","daily_count":7,"weekly_count":3,
		"stars":stars,"clean":stars>=2,"independent":stars==3,"hints":int(stars!=3),"time":577.0,
		"errors":int(stars==1),"xp":xp,"before_xp":616,"before_level":6,"replay":false}
	create(k,m,h.growth.p.effects and h.data.effects_strength>0)

func close_preview() -> void:
	if back.is_valid(): back.call()
	else: h.home()

func headline(n: int) -> String:
	if r.new_independent or r.get("first_independent",false):
		return L.say("第一次独立解开%s题！","First solo %s clear!") % L.t(h.LEVELS[n-3])
	if r.first_size: return L.say("第一次解开 %d × %d！","First %d × %d clear!") % [n,n]
	if r.first_daily: return L.say("又点亮了一天！","Daily stamp earned!")
	if r.clean: return L.say("零失误，解开了！","A flawless finish!")
	match theme_id:
		"orbit": return L.say("又抵达一颗星！","Touchdown!")
		"handheld": return L.say("挑战成功！","Stage clear!")
		_: return L.say("这一页，完成了！","Page complete!")

func create(k: String,m,animated: bool) -> void:
	if transition and transition.is_valid(): transition.kill()
	theme_id = k
	var dev_preview: bool = sample and h.dev.active and h.dev.scene.begins_with("result/")
	previous = null
	if animated and not sample and h.page=="play":
		previous = h.panel
		h.panel = null
		h.board.visible = false
	h.screen("preview_end" if sample else "win",k if sample else "")
	var c: Dictionary = h.colors
	var height: int = h.panel_height()
	var extra := height-1280
	var off := int(extra*0.32)
	var daily: bool = r.key.count("/")==2
	var old: bool = m.n==3
	var lv: int = h.growth.level if not sample else (7 if scenario in ["level","many"] else 6)
	var progress: int = h.growth.progress if not sample else 46
	var leveled: bool = lv>r.before_level
	var has_review: bool = not sample and m.state.has("review")
	prize = Prize.new(c,r)
	prize.position.y = 20+off
	prize.more = h.growth.level>=15 and h.growth.p.get("confetti",false)
	prize.special = leveled or r.first_size or r.new_independent or r.get("first_independent",false)
	prize.boost = h.data.effects_strength
	h.panel.add_child(prize)
	target = Vector2(112,124+off)
	origin = Vector2(36,Scene.board_top(height))
	var title = h.label(headline(m.n),509+off,85,46,35,650)
	while title.get_line_count()>1 and title.get_theme_font_size("font_size")>29:
		title.add_theme_font_size_override("font_size",title.get_theme_font_size("font_size")-2)
	var detail := L.say("%s  ·  错误 %d  ·  提示 %d","%s  ·  Errors %d  ·  Hints %d") % [h.time_text(r.time) if h.data.timer else L.t(h.LEVELS[m.n-3]),r.errors,r.hints]
	var line = h.label(detail,596+off,52,26)
	line.add_theme_color_override("font_color",c.soft)
	var summary := L.say("本周已完成 %d 局","%d puzzles finished this week") % r.weekly_count
	if daily: summary = L.say("%s  ·  本月完成 %d 天","%s  ·  %d days this month") % [r.key.get_slice("/",2),r.daily_count]
	elif r.independent: summary = L.say("独立解出  ·  %d × %d","Solved independently  ·  %d × %d") % [m.n,m.n]
	elif r.clean: summary = L.say("%d × %d  ·  每一格都填对了","%d × %d  ·  Every entry was correct") % [m.n,m.n]
	var tag = h.label(summary,647+off,51,25)
	tag.add_theme_color_override("font_color",c.key)
	body = [title,line,tag]
	var start: int = h.panel.get_child_count()
	var y := 717+int(extra*0.5)
	h.sheet(53,y,614,188,26,0,c.peer)
	var xp = h.label(L.say("本局 +%d 经验","+%d XP earned") % r.xp,y+5,72,34,77,347)
	xp.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var level := (L.say("升级  ","Level up  ") if leveled else "")+"Lv.%d" % lv
	h.label(level,y+5,72,27,407,230).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.sheet(81,y+83,554,17,9,0,c.card)
	fraction = 1 if lv>=100 else float(progress)/(50+20*lv)
	initial = fraction if lv==100 or not r.xp else (0.0 if leveled else maxf(0,fraction-float(r.xp)/(50+20*lv)))
	bar = h.sheet(81,y+83,554*fraction,17,9,0,c.key)
	var next: String = h.hub.next_reward() if not sample else L.say("下一站  ·  Lv.8 等宽数字","Up next  ·  Lv.8 monospaced digits")
	h.label(next,y+108,67,24,70,580)
	var awards: int = r.get("award_count",0) if not sample else (4 if scenario=="many" else int(leveled))
	var rewards := L.say("成绩明细","Score details")
	if awards>0: rewards = L.say("明细与奖励  ·  %d 项","Details  ·  %d rewards") % awards
	var controls_y := y+197+extra/8
	h.flat(rewards,44,controls_y,380,77,details,"trophy" if awards else "list",25,30)
	if not old: h.flat(L.say("题目收藏","Save puzzle"),422,controls_y,251,77,save_puzzle,"bookmark",25,29)
	var bottom := height-258
	if has_review:
		h.flat("回看这一步",141,bottom-36,438,71,h.coach.review,"bulb",25)
	elif r.get("unlocked",[]):
		h.flat(L.say("看看新主题","View new theme"),135,bottom-36,450,71,unlocks,"palette",25)
	elif leveled and not sample:
		h.label(L.say("新等级  ·  ","New level  ·  ")+h.growth.title(),bottom-32,64,24).add_theme_color_override("font_color",c.key)
	var next_action: Callable = h.hub.after_daily.bind(r.key) if daily else (h.home if old else h.quick)
	h.btn(L.say("返回日历","Back to calendar") if daily else ("返回首页" if old else "再来一题"),61,bottom+48,598,next_action,101,true,34)
	if not old:
		h.flat(L.say("重玩本题","Play again"),56,bottom+157,300,84,h.start.bind(r.key),"swap",26,32)
		h.flat("返回首页",364,bottom+157,300,84,h.home,"home",26,32)
	points = h.panel.get_children().slice(start)
	if previous:
		previous.reparent(h.panel,false)
		previous.position = Vector2.ZERO
		previous.scale = Vector2.ONE
		previous.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	grid = Grid.new()
	grid.model = m
	grid.prefs = h.data
	grid.skin = Kit.board_colors(c)
	grid.preview_mode = true
	grid.typeface = h.growth.p.font
	grid.size = Vector2.ONE*648
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.panel.add_child(grid)
	shield = h.flat("",0,0,720,height,skip)
	shield.accessibility_name = L.say("跳过动画","Skip animation")
	if sample:
		if dev_preview: controls()
		else: h.gallery.preview_controls()
	time = 0
	if animated:
		frame(0.0,false)
		if not sample: h.music.dim = 1.9/speed
		transition = h.panel.create_tween().set_speed_scale(speed)
		transition.tween_method(frame,0.0,1.8,1.8)
	else:
		frame(1.8,false)
		if sound_once and h.data.sound and not sample:
			h.music.dim = 0.88
			h.sound_win.play()

func frame(t: float,audible:=true) -> void:
	var before := time
	time = t
	if not is_instance_valid(grid): return
	var shrink := smoothstep(0.65,1.05,t)
	grid.position = origin.lerp(target,shrink)
	grid.scale = Vector2.ONE*lerpf(1.0,210.0/648.0,shrink)
	grid.wave = (t-0.25)/0.40 if t>=0.25 and t<0.65 else -1
	grid.waves_from = grid.model.selected
	grid.queue_redraw()
	if is_instance_valid(previous):
		previous.modulate.a = 1.0-smoothstep(0.25,0.8,t)
		if t>=0.8:
			previous.queue_free()
			previous = null
	prize.time = t
	prize.modulate.a = shrink
	prize.queue_redraw()
	for node in body: node.modulate.a = smoothstep(1.0,1.26,t)
	for node in points: node.modulate.a = smoothstep(1.43,1.7,t)
	bar.size.x = lerpf(initial,fraction,smoothstep(1.49,1.8,t))*554
	if audible and not h.music.background:
		if before<1.0 and t>=1.0:
			if h.data.sound: h.sound_note.play()
			if not sample: h.vibrate(45)
		if h.data.sound:
			for i in r.stars:
				var beat: float = 1.07+i*0.14
				if before<beat and t>=beat:
					h.sound_win.stream = h.tone([Kit.META[theme_id][7]*[1.0,1.25,1.5][i]],0.18,theme_id)
					h.sound_win.play()
	if t>=1.8:
		shield.visible = sample
		if not sample: h.sound_win.stream = h.skin_tone(theme_id,2)

func skip() -> void:
	if transition and transition.is_valid(): transition.kill()
	frame(1.8,false)
	h.music.dim = 0

func controls() -> void:
	h.sheet(6,4,708,83,17,9,h.colors.card)
	h.flat(L.say("预览 · 返回","Preview · Back"),8,5,172,76,close_preview,"",22)
	pause_button = h.flat(L.say("暂停","Pause"),183,5,126,76,toggle_pause,"",22)
	rate_button = h.flat("%.1f×" % speed,311,5,105,76,rate,"",24)
	h.flat(L.say("重播","Replay"),420,5,145,76,replay,"",22)
	h.flat(L.say("跳过","Skip"),568,5,139,76,skip,"",22)

func replay() -> void:
	preview(theme_id,back,r.stars,scenario,speed)

func rate() -> void:
	speed = 0.25 if speed==1.0 else 1.0
	if transition and transition.is_valid(): transition.set_speed_scale(speed)
	rate_button.text = str(speed)+"×"

func toggle_pause() -> void:
	if not transition or not transition.is_valid(): return
	if transition.is_running():
		transition.pause()
		pause_button.text = L.say("继续","Resume")
	else:
		transition.play()
		pause_button.text = L.say("暂停","Pause")

func save_puzzle() -> void:
	if not sample: h.hub.bookmark(r.key,h.results)

func details() -> void:
	if sample: return
	h.screen("result_info")
	h.heading(L.say("成绩明细","Score details"),h.results)
	h.label(h.description(r.key),108,82,31)
	for i in 3:
		var earned: bool = [true,r.clean,r.independent][i]
		var reason := L.t("已达成") if earned else L.t("关卡记录不全" if h.model.state.get("legacy",false) else "有错填记录")
		if not earned and i==2: reason = " · ".join(r.reasons.map(L.t))
		var title := ("★  " if earned else "☆  ")+L.t(["完成挑战","准确解题","独立解题"][i])
		h.label(title,193+i*89,87,25,55,222).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		h.label(reason,193+i*89,87,23,285,376).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var xp: int = h.growth.BASE_XP[int(r.key[0])-3]
	var bonus := roundi(xp*0.50) if r.first_daily else 0
	var values := [r.play_xp-bonus,bonus,r.task_xp,r.badge_xp,r.xp]
	var names := [L.say("重玩经验","Replay") if r.replay else L.say("难度与星级","Difficulty and stars"),L.say("每日首次完成","Daily bonus"),L.say("每日任务","Tasks"),L.say("成就奖励","Achievements"),L.say("本局合计","Total")]
	h.sheet(50,481,620,352,25,0,h.colors.peer)
	for i in 5:
		h.label(names[i],494+i*65,65,26,82,367).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		h.label("+%d EXP" % values[i],494+i*65,65,26,406,228).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.reading(h.reward_text,862,h.panel_height()-1020)
	if r.get("unlocked",[]):
		h.btn(L.say("看看新主题","View new theme"),100,h.panel_height()-137,520,unlocks,88,true,27)
	elif h.model.state.has("review"): h.btn("回看这一步",100,h.panel_height()-137,520,h.coach.review,88,true,27)
	else: h.btn("返回",100,h.panel_height()-137,520,h.results,88,true,27)

func unlocks() -> void:
	h.screen("result_info")
	h.heading(L.say("新主题","New themes"),details)
	for i in r.unlocked.size():
		var k: String = r.unlocked[i]
		h.btn(Kit.title(k),58,120+108*i,604,h.gallery.reward.bind(k,unlocks),90,false,29)
