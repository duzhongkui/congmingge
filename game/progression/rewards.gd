extends RefCounted

const L = preload("res://locale.gd")
const ICONS := {3:"pen-tool",5:"pencil",8:"grid-3x3",15:"sparkles",25:"star",40:"crosshair",50:"award",60:"waves",70:"orbit",80:"flame",90:"sun",100:"crown"}
const NOTES := {
	15:["星星点亮时，撒下缤纷的彩纸。","A burst of confetti as the stars light up."],
	25:["每次填入数字，星光从格子里散开。","Stardust follows each digit you enter."],
	40:["加深选中格的纯色底色。","Use a stronger solid fill for the selected cell."],
	50:["为成就中心的勋章添上镀金底座。","A gold stand for your badge in Achievements."],
	60:["通关时，主题音乐的主音奏出一组和弦。","A victory chord tuned to your theme."],
	70:["流星滑过画面，逐颗点亮通关星星。","Shooting stars light up your score."],
	80:["完成传奇难度的 9×9 棋盘，点亮双侧金色光环。","Clear a 9×9 Legend puzzle to light the golden halo."],
	90:["成就中心的称号随光影变换。","Your title glows in Achievements."],
	100:["永久获得王者勋章与满级称号。可单独关闭通关皇冠。","Keep the badge and title forever. Toggle the victory crown separately."]}
var h

func _init(host) -> void:
	h = host

func active(item: Dictionary) -> bool:
	return h.skins.id==item.skin if item.skin else h.growth.enabled(item.lv)

func list_view(offset: int) -> void:
	var hub = h.hub
	hub.page("等级奖励",hub.profile)
	var c: Dictionary = h.colors
	h.sheet(36,101,648,139,28,0,c.peer)
	h.label("Lv.%d   ·   %d EXP" % [hub.g.level,hub.p.xp],108,53,29)
	h.label(hub.next_reward(),158,49,24)
	h.sheet(84,215,552,9,5,0,c.edge)
	var progress: float = 1 if hub.g.level==100 else float(hub.g.progress)/(50+20*hub.g.level)
	if progress: h.sheet(84,215,maxf(9,552*progress),9,5,0,c.key)
	var area: ScrollContainer = hub.begin_list(263)
	var top := 0
	var next := true
	for item in hub.reward_list():
		var lit: bool = item.got
		var focus: bool = not lit and next
		var ink: Color = c.key if lit or focus else c.soft
		if focus: next = false
		if item.lv<100: h.sheet(85,top+42,5,117,2,0,c.key if lit else c.edge)
		h.sheet(48,top+19,79,79,40,0,c.key if lit else c.peer)
		h.label(L.say("首胜","Win") if item.skin=="handheld" else str(item.lv),top+19,79,23 if item.skin=="handheld" else 29,48,79).add_theme_color_override("font_color",c.onkey if lit else c.ink)
		h.sheet(145,top+4,535,104,23,0,c.peer if focus else c.card)
		if item.skin:
			var art := preload("res://themes/gallery.gd").Cover.new()
			art.id = item.skin
			art.size = Vector2(316,196)
			art.scale = Vector2.ONE*.32
			art.position = Vector2(155,top+23)
			art.clip_contents = true
			art.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.panel.add_child(art)
		else: h.picture("insignia/"+ICONS[item.lv]+".svg",178,top+29,54,54).modulate = ink
		var title = h.label(item.name,top+5,57,27,269,350)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var status := L.say("已启用","Active") if active(item) else L.say("已解锁","Unlocked")
		if not lit and item.skin=="handheld": status = L.say("通关任意一题","Solve any puzzle")
		elif not lit:
			status = L.say("还差 %d EXP","%d XP to go") % (hub.g.required_xp(item.lv)-hub.p.xp)
		var info = h.label(status,top+56,43,22,269,350)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		info.add_theme_color_override("font_color",ink)
		h.label("›",top+4,104,36,607,69).add_theme_color_override("font_color",ink)
		h.flat("",32,top,651,111,select.bind(item,area)).accessibility_name = (L.say("首胜","First win") if item.skin=="handheld" else "Lv.%d" % item.lv)+"  "+item.name+"  "+status
		top += 117
	h.label(L.say("各级称号","Level titles"),top+26,78,28)
	top += 110
	for i in hub.g.STEPS.size():
		if i%2==0: h.sheet(38,top,644,70,19,0,c.peer)
		var lv: int = hub.g.STEPS[i]
		h.label("Lv.%d   %s   ·   %d EXP   %s" % [lv,L.t(hub.g.TITLES[i]),hub.g.required_xp(lv),L.t("已达成") if lv<=hub.g.level else ""],top,70,25)
		top += 76
	hub.end_list(area,top,offset)
	h.flat("成长规则",530,5,162,77,hub.rules.bind(area),"",22)

func select(item: Dictionary,area: ScrollContainer) -> void:
	detail(item,h.hub.levels.bind(area.scroll_vertical))

func detail(item: Dictionary,back: Callable) -> void:
	var lv: int = item.lv
	if item.skin:
		h.gallery.reward(item.skin,back)
		return
	h.hub.page(item.name,back)
	var c: Dictionary = h.colors
	var top: int = 222+(h.panel_height()-1280)/3
	h.label("Lv.%d    ·    %d EXP" % [lv,h.growth.required_xp(lv)],114,69,27)
	h.sheet(44,top,632,500,37,0,c.peer)
	var action := detail.bind(item,back)
	var text := L.say("更换棋盘的大数字字体，题面和笔记保持清晰。","Change the large digits, keeping clues and notes clear.")
	if NOTES.has(lv): text = NOTES[lv][int(L.english)]
	if lv in h.growth.FONTS or lv in [25,40]:
		sample_board(lv,top)
	elif lv==50 or lv==90:
		h.hub.medal(h.growth.by_id.summit_100,238,top+54,244)
		if lv==50: stand(360,top+287,1.45)
		var title = h.label(h.growth.title(),top+354,92,37)
		if lv==90: shimmer(title)
	else:
		h.picture("insignia/"+ICONS[lv]+".svg",246,top+100,228,228).modulate = c.key
		h.label(L.say("点击观看通关演示","Tap to preview victory"),top+362,72,26)
		action = h.preview_finish.bind(h.skins.id,action,3,"reward"+str(lv))
	h.flat("",44,top,632,500,action).accessibility_name = L.say("预览","Preview")
	h.label(text,top+516,110,26,62,596)
	var y: int = h.panel_height()-324
	var warning := ""
	if lv==60 and (not h.data.sound or h.data.sound_volume<=0): warning = L.say("音效已关闭","Sound effects muted")
	elif lv in [15,25,70,80,90] and (not h.growth.p.effects or h.data.effects_strength<=0):
		warning = L.say("界面动效已关闭","Motion disabled")
	if not item.got: warning = L.say("还差 %d EXP 解锁","%d XP to unlock") % (h.growth.required_xp(lv)-h.growth.p.xp)
	h.label(warning,y-26,59,24)
	h.menu(L.say("播放预览","Preview"),y+41,action)
	var title := L.say("停用","Disable") if active(item) else L.say("启用","Enable")
	if lv==100: title = L.say("关闭通关皇冠","Hide crown") if active(item) else L.say("开启通关皇冠","Show crown")
	h.menu(title if item.got else L.say("尚未解锁","Locked"),y+163,toggle.bind(item,back),true).disabled = not item.got

func sample_board(lv: int,top: int) -> void:
	var board = h.Board.new()
	var m = h.preview_model("4-2/148")
	m.state["values"] = m.answer.duplicate()
	m.selected = 5
	board.model = m
	board.skin = h.Kit.board_colors(h.colors)
	board.prefs = h.data
	board.typeface = h.growth.FONTS.find(lv) if lv in h.growth.FONTS else h.growth.p.font
	board.size = Vector2.ONE*648
	board.scale = Vector2.ONE*428/648
	board.position = Vector2(146,top+36)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var moving: bool = h.growth.p.effects and h.data.effects_strength>0
	board.trail = lv==25 and moving
	board.glow = lv==40
	h.panel.add_child(board)
	if board.trail:
		var tween = board.create_tween().set_loops()
		tween.tween_callback(board.pulse.bind(5))
		tween.tween_interval(1.05)

func toggle(item: Dictionary,back: Callable) -> void:
	if not item.got or not h.growth.set_reward(item.lv,not active(item)): return
	h.persist()
	detail(item,back)

func stand(x: int,y: int,factor:=1.0) -> void:
	for i in 3:
		var width := (123+22*i)*factor
		h.sheet(x-width/2,y+8*i*factor,width,10*factor,4,0,Color(["ffe7a6","bd762e","ffcf64"][i]))
	h.sheet(x-13,y+4*factor,26,13,6,0,Color("ac5a28"))

func shimmer(title: Label) -> void:
	if not h.growth.p.effects or h.data.effects_strength<=0: return
	var original := title.get_theme_color("font_color")
	var gold := Color("ffdd85") if original.get_luminance()>0.52 else Color("a85409")
	var tween := title.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween.tween_method(func(t: float): title.add_theme_color_override("font_color",original.lerp(gold,t)),0.0,1.0,1.3)
	tween.tween_method(func(t: float): title.add_theme_color_override("font_color",original.lerp(gold,t)),1.0,0.0,1.3)
