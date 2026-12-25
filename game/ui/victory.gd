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
const DURATION := 3.0
const Arrival = preload("res://themes/arrival.gd")
const Month = preload("res://progression/month_art.gd")
const Seal = preload("res://progression/calendar_badge.gd")
const JiangnanSeal = preload("res://progression/jiangnan_seal.gd")
const Jiangnan = preload("res://themes/jiangnan.gd")
var origin := Vector2.ZERO
var badges: Array[Control] = []
var xp_label: Label
var level_label: Label
var level_info: Label
var final_level: int
var ribbon: Control
var reward_icon: Control
var reward_index := 0
var swipe_start := Vector2.INF
var items := []
var ribbon_y := 0
var star_labels := []
var actions := []
var scene_art: Control
var stat_lines := []
var rate_button: Button
var pause_button: Button

func _init(host) -> void:
	h = host

func show_result(first: bool) -> void:
	sample = false
	sound_once = first
	speed = 1.85 if h.last_result.replay and not h.last_result.has("month") else 1.0
	scenario = ""
	r = h.last_result
	create(h.skins.id,h.model,first and h.growth.p.effects and h.data.effects_strength>0)

func preview(k: String,ret: Callable,stars: int,kind: String,rate: float) -> void:
	sample = true
	back = ret
	scenario = kind
	speed = rate
	var id: String = h.daily_id() if kind in ["daily","month","year"] else ("9-5/40" if kind in ["legend","reward80"] else "6-4/63")
	if kind=="trial":
		var puzzle: Array = h.gallery.SAMPLES[h.gallery.demo.n]
		id = "%s/%d" % puzzle
	var m = h.preview_model(id)
	m.state["values"] = m.answer.duplicate()
	m.selected = m.state["values"].size()/2
	var xp := roundi(h.growth.BASE_XP[m.n-3]*(1.0+0.2*(stars-1)+0.5*int(kind=="daily")))
	r = {"key":id,"new_independent":kind=="independent",
		"first_size":kind=="first","first_daily":kind=="daily","daily_count":7,"weekly_count":3,
		"stars":stars,"clean":stars>=2,"independent":stars==3,"hints":int(stars!=3),"time":577.0,
		"errors":int(stars==1),"xp":xp,"before_xp":616,"before_level":6,"replay":false}
	r.before_xp = 670 if kind in ["level","many"] else 550
	if kind in ["month","year"]:
		r.month = h.today().left(7)
		if kind=="year": r.year = r.month.left(4)
	if kind=="record":
		r.record = true
		r.previous_best = 613.0
	if kind=="many":
		r.medals = h.growth.by_id.keys().slice(0,4)
		r.award_count = 4
	create(k,m,h.growth.p.effects and h.data.effects_strength>0)
	if kind=="reward60" and (not h.growth.p.effects or h.data.effects_strength<=0) and h.data.sound: play_chime()

func close_preview() -> void:
	if back.is_valid(): back.call()
	else: h.home()

func headline(n: int) -> String:
	if r.has("year"): return r.year+L.say("  年度大师","  Year master")
	if r.has("month"): return r.month+L.say("  月度全勤","  Full month")
	if r.get("record",false) and r.get("previous_best",-1)>r.time and h.data.timer:
		return L.say("刷新个人纪录！","New personal best!")
	if r.new_independent or r.get("first_independent",false):
		return L.say("第一次独立解开%s题！","First solo %s clear!") % L.t(h.LEVELS[n-3])
	if r.first_size: return L.say("第一次解开 %d × %d！","First %d × %d clear!") % [n,n]
	if r.first_daily: return L.say("又点亮了一天！","Daily stamp earned!")
	if r.stars==3: return L.say("三星通关！","Three stars!")
	if r.clean: return L.say("零失误，解开了！","A flawless finish!")
	match theme_id:
		"orbit": return L.say("又抵达一颗星！","Touchdown!")
		"handheld": return L.say("挑战成功！","Stage clear!")
		_: return L.say("这一页，完成了！","Page complete!")

func effect(lv: int) -> bool:
	if sample and scenario.begins_with("reward"): return scenario=="reward"+str(lv)
	return h.growth.enabled(lv)

func play_chime() -> void:
	var pitch: float = Kit.META[theme_id][7]
	h.sound_win.stream = h.tone([pitch,pitch*1.5,pitch*2.0],0.21,theme_id,true)
	h.sound_win.play()

func create(k: String,m,animated: bool) -> void:
	if transition and transition.is_valid(): transition.kill()
	theme_id = k
	var dev_preview: bool = sample and (scenario.begins_with("reward") or h.gallery.current!=k or (h.dev.active and h.dev.scene.begins_with("result/")))
	previous = null
	if animated and not sample and h.page=="play":
		previous = h.panel
		h.panel = null
		h.board.visible = false
	h.screen("preview_end" if sample else "win",k if sample else "")
	var c: Dictionary = h.colors
	var height: int = h.panel_height()
	var extra := height-1280
	var off := int(extra*0.24)
	var daily: bool = r.key.count("/")==2
	var old: bool = m.n==3
	var metrics_y := 543+int(extra*0.43)
	var award_y := 786+int(extra*0.61)
	var buttons_y := height-358
	final_level = h.growth.level if not sample else (7 if r.before_xp+r.xp>=h.growth.required_xp(7) else 6)
	var scene := Jiangnan.context(h) if k=="south" else {}
	if k=="north": scene = preload("res://themes/prairie.gd").gallery(h)
	prize = Prize.new(c,r,scene)
	prize.position.y = off
	prize.more = effect(15)
	prize.comet = effect(70)
	prize.finale = effect(80) and m.n==9
	prize.coronation = effect(100) and not r.has("month")
	prize.special = final_level>r.before_level or r.first_size or r.new_independent or r.get("first_independent",false) or m.n>=8 or r.has("month")
	prize.boost = h.data.effects_strength
	h.panel.add_child(prize)
	badges.clear()
	scene_art = null
	if r.has("month"): ceremony(off)
	origin = Vector2(36,Scene.board_top(height))
	var title = h.label(headline(m.n),9+off,79,46,36,648)
	fit(title)
	var subline := "%s   ·   %d × %d" % [L.t(h.LEVELS[m.n-3]),m.n,m.n]
	if r.has("month"):
		subline = L.say("解锁背景 · ","Backdrop · ")+Month.title(r.get("year",r.month),theme_id)
	elif r.first_daily:
		var total: int = h.growth.month_size(r.key.get_slice("/",2).left(7))
		subline = L.say("本月挑战  %d → %d 天   ·   再完成 %d 天解锁背景","Month  %d → %d days   ·   %d more for the scene") % [r.daily_count-1,r.daily_count,total-r.daily_count]
	elif h.data.timer and r.get("record",false) and r.get("previous_best",-1)>r.time:
		subline = L.say("原纪录 %s    快了 %.2f 秒","Previous %s    %.2f s faster") % [h.time_text(r.previous_best),r.previous_best-r.time]
	elif daily: subline = r.key.get_slice("/",2)+"   ·   "+subline
	elif r.get("first_perfect",false): subline += L.say("   ·   首次三星","   ·   First 3 stars")
	var caption = h.label(subline,90+off,49,25)
	caption.add_theme_color_override("font_color",c.key)
	fit(caption)
	body = [title,caption]
	star_labels.clear()
	for i in 3:
		var line = h.label([L.say("完成","Solved"),L.say("零失误","Flawless"),L.say("独立","Solo")][i],481+off,48,24,113+168*i,158)
		line.add_theme_color_override("font_color",c.key if [true,r.clean,r.independent][i] else c.soft)
		star_labels.append(line)
	var start: int = h.panel.get_child_count()
	h.sheet(44,metrics_y,632,110,26,0,c.peer)
	for i in 3:
		if i: h.sheet(44+i*211,metrics_y+25,2,60,1,0,Color(c.soft,0.24))
		var name: String = [L.say("用时","Time") if h.data.timer else L.say("难度","Level"),L.say("失误","Errors"),L.say("提示","Hints")][i]
		var value: String = [h.time_text(r.time) if h.data.timer else L.t(h.LEVELS[m.n-3]),str(r.errors),str(r.hints)][i]
		h.label(name,metrics_y+6,42,22,44+i*211,210).add_theme_color_override("font_color",c.soft)
		var metric = h.label(value,metrics_y+44,59,36,44+i*211,210)
		metric.add_theme_font_override("font",h.font_bold)
	stat_lines = h.panel.get_children().slice(start)
	start = h.panel.get_child_count()
	var y := metrics_y+119+extra/14
	xp_label = h.label("",y,56,32,58,321)
	xp_label.add_theme_font_override("font",h.font_bold)
	xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	level_label = h.label("",y,56,27,379,280)
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	level_label.add_theme_color_override("font_color",c.key)
	h.sheet(58,y+59,604,15,8,0,c.edge)
	bar = h.sheet(58,y+59,0,15,8,0,c.key)
	var upcoming: String = h.skins.next_theme() if not sample else ""
	var info: String = h.hub.next_reward() if not sample else L.say("下一站 · Lv.8 等宽数字","Up next · Lv.8 monospaced digits")
	if upcoming and upcoming!="handheld":
		info = h.Kit.title(upcoming)+"  ·  "+h.skins.condition(upcoming)
		h.sheet(58,y+115,604,5,2,0,c.edge)
		h.sheet(58,y+115,604*h.skins.progress(upcoming),5,2,0,c.pop)
	level_info = h.label(info,y+75,40,22)
	fit(level_info)
	points = h.panel.get_children().slice(start)
	ribbon_y = award_y
	reward_index = 0
	items = r.get("medals",[]).filter(func(id): return h.growth.by_id.has(id))
	items.sort_custom(func(a,b): return h.growth.by_id[a].rarity>h.growth.by_id[b].rarity)
	for id in r.get("unlocked",[]): items.push_front(id)
	if r.has("month"): items.push_front(r.month)
	if r.has("year"): items.push_front(r.year)
	ribbon = Control.new()
	ribbon.position.y = ribbon_y
	ribbon.size = Vector2(720,124)
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.panel.add_child(ribbon)
	show_award(0)
	start = h.panel.get_child_count()
	var count: int = r.get("award_count",0)
	var rewards := L.say("成绩明细","Score details") if not count else L.say("明细与奖励 · %d 项","Details · %d rewards") % count
	h.flat(rewards,40,buttons_y,345,82,details,"trophy" if count else "list",24,28)
	if not old:
		var saved: bool = not sample and h.data.favorites.has(h.growth.base(r.key))
		h.flat(L.say("已收藏","Saved") if saved else L.say("题目收藏","Save puzzle"),394,buttons_y,278,82,save_puzzle,"saved" if saved else "bookmark",25,29)
	var next_action: Callable = h.hub.after_daily.bind(r.key) if daily else (h.home if old else h.quick)
	h.btn(L.say("返回日历","Back to calendar") if daily else ("返回首页" if old else "再来一题"),44,height-256,632,next_action,102,true,34)
	if not old:
		var review: bool = not sample and m.state.has("review")
		var unlock: bool = not r.get("unlocked",[]).is_empty()
		var split: bool = review or unlock
		h.flat(L.say("重玩本题","Play again"),36,height-130,210 if split else 315,90,h.start.bind(r.key),"swap",24,27)
		if split: h.flat("回看这一步" if review else L.say("新主题","New theme"),248,height-130,224,90,h.coach.review if review else unlocks,"bulb" if review else "palette",24,26)
		h.flat("返回首页",474 if split else 370,height-130,210 if split else 315,90,h.home,"home",24,27)
	actions = h.panel.get_children().slice(start)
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
		if sound_once and h.data.sound and not sample: h.music.dim = DURATION/speed
		transition = h.panel.create_tween().set_speed_scale(speed)
		transition.tween_method(frame,0.0,DURATION,DURATION)
	else:
		frame(DURATION,false)
		if sound_once and h.data.sound and not sample:
			h.music.dim = 0.88
			if effect(60): play_chime()
			else:
				h.sound_win.stream = h.skin_tone(theme_id,2)
				h.sound_win.play()

func fit(label: Label) -> void:
	var font: Font = label.get_theme_font("font")
	var fs := label.get_theme_font_size("font_size")
	while fs>18 and font.get_string_size(label.text,0,-1,fs).x>label.size.x: fs -= 1
	label.add_theme_font_size_override("font_size",fs)

func ceremony(off: int) -> void:
	var annual := r.has("year")
	var period: String = r.get("year",r.month)
	scene_art = Month.new(period,theme_id,31,true,h.colors.dark)
	scene_art.backdrop = true
	scene_art.size = Vector2(620,187)
	scene_art.position = Vector2(50,145+off)
	scene_art.pivot_offset = scene_art.size/2
	h.panel.add_child(scene_art)
	var year := int(period.left(4))
	for i in (13 if annual else 1):
		var center := (annual and i==12) or not annual
		var number := (0 if annual else int(period.right(2))) if center else i+1
		var seal: Control = JiangnanSeal.edition_mark(year,number,true) if theme_id=="south" else Seal.new(year,number,true)
		var side := 167 if center else 62
		seal.size = Vector2.ONE*side
		seal.pivot_offset = seal.size/2
		seal.position = Vector2(360,239+off)-seal.pivot_offset if center else Vector2(57+(i/6)*400+i%3*70,167+off+(i%6/3)*78)
		seal.set_meta("rest",seal.position)
		h.panel.add_child(seal)
		badges.append(seal)

func show_award(delta: int) -> void:
	for node in ribbon.get_children(): node.free()
	var c: Dictionary = h.colors
	var start: int = h.panel.get_child_count()
	h.sheet(44,0,632,122,27,0,c.card.lerp(c.key,0.075))
	var title := L.say("本周完成 %d 局","%d puzzles this week") % r.weekly_count
	var desc := L.say("结算预览","Preview") if sample else L.say("已记录本局成绩","Result saved")
	if r.has("month"):
		title = L.say("年度限定背景","Annual backdrop") if r.has("year") else L.say("月度全勤","Full month")
		desc = Month.title(r.get("year",r.month),theme_id)
	elif r.first_daily:
		title = L.say("每日挑战","Daily challenge")
		desc = L.say("本月已完成 %d 天","%d days this month") % r.daily_count
	elif final_level>r.before_level:
		title = L.say("等级提升","Level up")
		desc = "Lv.%d   →   Lv.%d" % [r.before_level,final_level]
	if items:
		reward_index = posmod(reward_index+delta,items.size())
		var id: String = items[reward_index]
		if h.growth.by_id.has(id):
			var medal: Dictionary = h.growth.by_id[id]
			reward_icon = h.hub.medal(medal,64,10,100)
			title = L.say("新成就 · ","New · ")+L.t(medal.name)+("   +%d EXP" % medal.xp if medal.xp else "")
			desc = L.t(medal.description)
		else:
			reward_icon = Arrival.thumbnail(h,id,104,80)
			reward_icon.position = Vector2(56,21)
			if id in h.Kit.IDS:
				title = L.say("新主题 · ","New theme · ")+h.Kit.title(id)
			else:
				title = L.say("新背景 · ","Backdrop · ")+Month.title(id,theme_id)
			desc = L.say("已收藏，回首页点调色盘可切换","Saved! Tap the palette on Home to switch")
		if items.size()>1:
			h.label("%d / %d" % [reward_index+1,items.size()],17,50,22,571,90)
			h.label(L.say("滑动","Swipe"),61,43,20,571,90).add_theme_color_override("font_color",c.soft)
	else:
		reward_icon = h.picture("icons/trophy.svg",78,22,76,76)
		reward_icon.modulate = c.pop
	reward_icon.pivot_offset = reward_icon.size/2
	var w := 393 if items.size()>1 else 470
	var caption = h.label(title,5,47,27,174,w)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	caption.add_theme_color_override("font_color",c.key)
	caption.add_theme_font_override("font",h.font_bold)
	fit(caption)
	var subline = h.label(desc,48,64,22,174,w)
	subline.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	while subline.get_line_count()>2 and subline.get_theme_font_size("font_size")>17:
		subline.add_theme_font_size_override("font_size",subline.get_theme_font_size("font_size")-1)
	for node in h.panel.get_children().slice(start): node.reparent(ribbon,false)
	if items.size()>1:
		ribbon.mouse_filter = Control.MOUSE_FILTER_STOP
		if not ribbon.gui_input.is_connected(award_input): ribbon.gui_input.connect(award_input)
	if delta and h.growth.p.effects and h.data.effects_strength>0:
		ribbon.create_tween().tween_property(ribbon,"modulate:a",1.0,0.17).from(0.45)

func award_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT: return
	if event.pressed: swipe_start = event.position
	elif swipe_start.is_finite():
		var direction: int = -1 if event.position.x>swipe_start.x+32 else 1
		swipe_start = Vector2.INF
		show_award(direction)

func experience(t: float) -> void:
	var f := smoothstep(2.06,2.72,t)
	var lv: int = r.before_level
	var xp: int = r.before_xp+roundi(r.xp*f)
	var progress := 0.0
	if final_level>lv and f<0.50:
		var old: float = float(r.before_xp-h.growth.required_xp(lv))/(50+20*lv)
		progress = lerpf(old,1.0,minf(1.0,f/0.39))
	else:
		if final_level>lv:
			lv = final_level
			xp = roundi(lerpf(h.growth.required_xp(lv),r.before_xp+r.xp,(f-0.50)*2))
		progress = 1.0 if lv==100 else float(xp-h.growth.required_xp(lv))/(50+20*lv)
	bar.size.x = 604*clampf(progress,0,1)
	xp_label.text = "+%d EXP" % roundi(r.xp*f)
	level_label.text = (L.say("升级  ","Level up  ") if lv>r.before_level else "")+"Lv.%d" % lv
	level_label.pivot_offset = Vector2(level_label.size.x-50,28)
	level_label.scale = Vector2.ONE*(1.0+0.19*sin(PI*smoothstep(0.5,1.0,f))) if lv>r.before_level else Vector2.ONE

func frame(t: float,audible:=true) -> void:
	var before := time
	time = t
	if not is_instance_valid(grid): return
	var shrink := smoothstep(0.70,1.06,t)
	grid.modulate.a = 1.0-shrink
	grid.scale = Vector2.ONE*(1.0-0.40*shrink)
	grid.position = origin+Vector2(130,-54)*shrink
	grid.wave = (t-0.22)/0.55 if t>=0.22 and t<0.77 else -1
	grid.landing = 0.26*sin(PI*smoothstep(0.0,0.31,t))
	grid.waves_from = grid.model.selected
	grid.visible = t<1.06
	if theme_id=="south" and not r.has("month"):
		# Settle the solved board into the paper before the spindles separate.
		var fold := smoothstep(0.53,1.02,t)
		var center := (origin+Vector2.ONE*324).lerp(prize.position+Vector2(360,239),fold)
		var unroll := smoothstep(0.99,1.36,t)
		var edge := lerpf(648,158,fold)
		grid.scale = Vector2.ONE*edge/648.0
		grid.position = center-Vector2.ONE*edge/2
		grid.modulate = Color.WHITE.lerp(Color("ead7ae",0.0),unroll)
		grid.visible = t<1.36
	grid.queue_redraw()
	if is_instance_valid(previous):
		previous.modulate.a = 1.0-smoothstep(0.3,0.88,t)
		if t>=0.88:
			previous.queue_free()
			previous = null
	if scene_art:
		scene_art.scale.x = maxf(0.01,smoothstep(0.77,1.14,t))
		scene_art.modulate.a = smoothstep(0.75,1.07,t)
	for i in badges.size():
		var badge := badges[i]
		var start := 0.94+0.034*i
		if i==12: start = 1.63
		if badges.size()==13 and i!=12:
			var merge := sin(PI*smoothstep(1.36,2.03,t))
			badge.position = Vector2(badge.get_meta("rest")).lerp(scene_art.position+scene_art.size/2-badge.pivot_offset,merge)
		var amount := smoothstep(start,start+0.31,t)
		badge.modulate.a = amount
		badge.rotation = (amount-1.0)*0.8
		badge.scale = Vector2.ONE*(0.45+0.55*amount+0.42*sin(amount*PI))
	prize.time = t
	prize.modulate.a = smoothstep(0.76,1.10,t)
	prize.queue_redraw()
	for node in body: node.modulate.a = smoothstep(0.91,1.18,t)
	for i in 3: star_labels[i].modulate.a = smoothstep(1.30+i*0.26,1.52+i*0.26,t)
	for node in stat_lines: node.modulate.a = smoothstep(1.74,2.06,t)
	for node in points: node.modulate.a = smoothstep(2.00,2.19,t)
	experience(t)
	var reveal := smoothstep(2.52,2.90,t)
	ribbon.modulate.a = reveal
	ribbon.position.y = ribbon_y+24*(1.0-reveal)
	reward_icon.rotation = (reveal-1.0)*1.65
	reward_icon.scale = Vector2.ONE*(0.45+0.55*reveal+0.38*sin(PI*reveal))
	for node in actions: node.modulate.a = smoothstep(2.74,DURATION,t)
	if audible and not h.music.background:
		if before<0.12 and t>=0.12 and not sample: h.vibrate(32)
		if h.data.sound:
			for i in 3:
				var beat := 1.30+0.26*i
				if before<beat and t>=beat and [true,r.clean,r.independent][i]:
					h.sound_win.stream = h.tone([Kit.META[theme_id][7]*[1.0,1.25,1.5][i]],0.22,theme_id)
					h.sound_win.play()
			if before<2.11 and t>=2.11 and effect(60):
				play_chime()
			elif before<2.11 and t>=2.11 and r.stars==3:
				h.sound_win.stream = h.tone([Kit.META[theme_id][7]],0.57,theme_id,true)
				h.sound_win.play()
			if before<2.57 and t>=2.57 and (items or final_level>r.before_level): h.sound_note.play()
	if t>=DURATION:
		shield.visible = sample
		if sample:
			# Keep preview actions inert while allowing medal swipes.
			shield.position.y = h.panel_height()-358
			shield.size.y = 358
		if not sample: h.sound_win.stream = h.skin_tone(theme_id,2)

func skip() -> void:
	if transition and transition.is_valid(): transition.kill()
	frame(DURATION,false)
	h.music.dim = 0

func controls() -> void:
	var children: Array = h.panel.get_children()
	var frame := Control.new()
	frame.size = h.panel.size
	var scale: float = (frame.size.y-102)/frame.size.y
	frame.scale = Vector2.ONE*scale
	frame.position = Vector2(360*(1.0-scale),98)
	frame.clip_contents = true
	h.panel.add_child(frame)
	for child in children: child.reparent(frame,false)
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
	h.label(h.description(r.key),108,82,26,44,419)
	h.flat(L.say("查看题面","View grid"),466,107,213,80,finished_grid,"grid",23,28)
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

func finished_grid() -> void:
	h.screen("result_info")
	h.panel.set_meta("back_to_details",true)
	h.heading(L.say("完成的题面","Solved grid"),details)
	h.label(h.description(r.key),115,83,28)
	var tile = Grid.new()
	tile.model = h.model
	tile.prefs = h.data
	tile.preview_mode = true
	tile.typeface = h.growth.p.font
	tile.skin = Kit.board_colors(h.colors)
	tile.position = Vector2(36,(h.panel_height()-648)/2)
	tile.size = Vector2.ONE*648
	h.panel.add_child(tile)
	h.menu("返回",h.panel_height()-140,details,true)

func unlocks() -> void:
	h.screen("result_info")
	h.panel.set_meta("back_to_details",true)
	h.heading(L.say("新主题","New themes"),details)
	for i in r.unlocked.size():
		var k: String = r.unlocked[i]
		h.btn(Kit.title(k),58,120+108*i,604,h.gallery.reward.bind(k,unlocks),90,false,29)
