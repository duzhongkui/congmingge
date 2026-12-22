extends RefCounted

const L = preload("res://locale.gd")
const Kit = preload("res://themes/collection.gd")
var h
var paused := false

func _init(host) -> void:
	h = host

func back() -> void:
	h.settings(paused)

func open(pause_route: bool) -> void:
	paused = pause_route
	h.screen("options" if paused else "settings")
	var c: Dictionary = h.colors
	var d: Dictionary = h.data
	h.heading("游戏设置",h.pause_game if paused else h.home)
	h.mascot(535,4,139,84)
	h.flat("",535,4,139,84,h.surprise).accessibility_name = Kit.title(c.id)
	if OS.is_debug_build():
		h.lab.taps = 0
		h.flat("",189,3,342,80,h.lab.tap.bind(paused))
	var names := ["检查方式","自动清理同行列笔记",L.say("自动跳格（优先同区）","Auto-advance within cage first"),"显示计时",
		L.say("顶部运算提示","Show target"),L.say("区域计算过程","Cage arithmetic"),L.say("区域组合联动笔记","Link notes to combinations"),L.say("背景音乐","Music"),"输入音效","手机振动",
		L.say("外观","Appearance"),"语言"]
	var keys := ["mode","clean","advance","timer","show_target","region","link_notes","music","sound","buzz","appearance","lang"]
	var appearances := [L.say("浅色","Light"),L.say("深色","Dark"),L.say("跟随系统","System")]
	var values := {0:h.CHECKS[d.mode],10:appearances[d.appearance],11:"简体中文" if L.english else "English"}
	var row: int = (h.panel_height()-570)/12
	var y := 98
	for section in 2:
		var count := 5 if section else 7
		h.sheet(36,y,648,62+count*row,29,7,c.card)
		var cap = h.label("显示与声音" if section else "解题偏好",y,56,24,72,540)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		cap.add_theme_color_override("font_color",c.key)
		h.sheet(46,y+17,7,24,4,0,c.pop)
		y += 53
		for offset in count:
			var i := section*7+offset
			var k: String = keys[i]
			if offset: h.sheet(66,y,588,1,0,0,c.edge)
			var action: Callable = h.language.bind(paused) if k=="lang" else h.toggle.bind(k,paused)
			if k in ["music","sound"]:
				audio_row(k,names[i],y,row,action)
				y += row
				continue
			h.flat("",38,y,644,row,action).accessibility_name = L.t(names[i])
			h.label(names[i],y,row,26,68,426).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			if values.has(i):
				var choice = h.label(values[i],y,row,24,338,308)
				choice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				choice.add_theme_color_override("font_color",c.key)
			else: h.switch_at(591,y+(row-34)/2,d[k])
			y += row
		y += 30
		if section==0:
			var warning: String = ["即时纠错会影响独立解题星","仅显示规则冲突，错填仍计入错误","只在通关时检查，错填仍计入错误"][d.mode]
			h.label(warning,y-15,55,22,42,636).add_theme_color_override("font_color",c.error if d.mode==0 else c.soft)
			y += 51
	var labels := [L.say("显示与动效","Display & motion"),L.say("存档备份","Save backups"),"主题馆","玩法说明"]
	var actions := [comfort,h.dev.backups.bind(back),h.gallery.open.bind(back),guide]
	for i in 4:
		h.btn(labels[i],36+i%2*334,y+i/2*84,314,actions[i],72,i==0,26)
	h.flat("继续游戏" if paused else "返回首页",140,y+169,440,76,h.play if paused else h.home,"play" if paused else "home")

func audio_row(key: String, title: String, y: int, row: int, toggle: Callable) -> void:
	var volume := key+"_volume"
	var on: bool = h.data[key]
	var color: Color = h.colors.key
	h.label(title,y,row,26,68,168).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	h.flat("",39,y,190,row,toggle).accessibility_name = L.t(title)
	h.flat("",568,y,108,row,toggle).accessibility_name = L.t(title)
	var status = h.label("",y,row,24,476,103)
	var track = h.sheet(241,y+row/2-4,225,8,4,0,h.colors.edge)
	var fill = h.sheet(241,y+row/2-4,225,8,4,0,color)
	var knob = h.sheet(226,y+row/2-15,30,30,15,4,color)
	var pill = h.sheet(591,y+row/2-17,56,34,17,0,color)
	var dot = h.sheet(594,y+row/2-14,28,28,14,0,Color.WHITE)
	var slider := HSlider.new()
	slider.position = Vector2(240,y)
	slider.size = Vector2(227,row)
	slider.scrollable = false
	slider.accessibility_name = L.t(title)
	slider.value = roundi(h.data[volume]*100) if on else 0
	for style in ["slider","grabber_area","grabber_area_highlight","focus"]:
		slider.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	for icon in ["grabber","grabber_highlight"]:
		slider.add_theme_icon_override(icon,PlaceholderTexture2D.new())
	h.panel.add_child(slider)
	var display := func(value):
		status.text = str(int(value))+"%" if value else L.say("已关闭","Off")
		fill.size.x = track.size.x*value/100.0
		knob.position.x = 226+fill.size.x
		dot.position.x = 616 if value else 594
		pill.get_theme_stylebox("panel").bg_color = color if value else h.colors.soft.lerp(h.colors.bg,0.45)
	display.call(slider.value)
	slider.value_changed.connect(func(value):
		display.call(value)
		h.data[key] = value>0
		if value>0: h.data[volume] = value/100.0
		if key=="music": h.music.scene("settings")
		else:
			h.set_audio()
			if value>0 and not h.sound_note.playing: h.sound_note.play()
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): h.persist()
	)
	slider.drag_ended.connect(func(_changed): h.persist())

func comfort() -> void:
	h.screen("comfort")
	h.heading(L.say("显示与动效","Display & motion"),back)
	var d: Dictionary = h.data
	var c: Dictionary = h.colors
	var side: int = mini(435,h.panel_height()-924)
	var example = h.RoundModel.new(h.library.get_puzzle("6-4",63))
	example.selected = 15
	example.auto_notes()
	example.state["values"][10] = example.answer[10]
	var grid = h.Board.new()
	grid.skin = Kit.board_colors(c)
	grid.model = example
	grid.prefs = d
	grid.typeface = h.growth.p.font
	grid.size = Vector2.ONE*648
	grid.scale = Vector2.ONE*side/648.0
	grid.position = Vector2((720-side)/2,104)
	grid.picked.connect(func(i): example.selected = i; grid.queue_redraw())
	h.panel.add_child(grid)
	var y := 124+side
	var row: int = (h.panel_height()-y-142)/8
	h.sheet(31,y,658,8*row,26,7,c.card)
	var names := [L.say("候选字号","Note size"),L.say("格线强度","Grid lines"),L.say("关联行列","Highlight peers"),
		L.say("动效强度","Animation"),L.say("振动强度","Vibration"),L.say("专注模式","Focus mode"),L.say("跟随系统明暗","System colors")]
	var keys := ["note_scale","line_scale","peers","effects_strength","buzz_strength","focus","appearance"]
	for i in keys.size():
		var k: String = keys[i]
		h.label(names[i],y,row,26,59,280).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		if i: h.sheet(59,y,600,1,0,0,c.edge)
		if i in [2,5,6]:
			h.switch_at(579,y+(row-34)/2,d[k]==2 if i==6 else d[k])
			h.flat("",40,y,640,row,adjust.bind(k,0)).accessibility_name = names[i]
		else:
			var value: float = d[k]
			var on: bool = (i!=3 or h.growth.p.effects) and (i!=4 or d.buzz)
			h.btn("−",336,y+7,76,adjust.bind(k,-1),row-14,false,30)
			h.label("%d%%" % roundi(value*100) if on else L.say("已关闭","Off"),y,row,26,414,149)
			h.btn("+",566,y+7,76,adjust.bind(k,1),row-14,false,30)
		y += row
	h.flat(L.say("数字样式与奖励动效","Digits and reward effects"),40,y,640,row,h.hub.wardrobe.bind(comfort),"brush",25,29)
	y += row
	h.btn(L.say("恢复默认","Defaults"),37,y+26,308,reset,83)
	h.btn(L.say("完成","Done"),367,y+26,316,back,83,true)

func adjust(k: String,delta: int) -> void:
	var d: Dictionary = h.data
	match k:
		"appearance": d.appearance = 0 if d.appearance==2 else 2
		"focus","peers": d[k] = not d[k]
		"note_scale": d[k] = clampf(d[k]+delta*0.05,0.90,1.12)
		"line_scale": d[k] = clampf(d[k]+delta*0.1,0.8,1.4)
		_:
			d[k] = clampf(d[k]+delta*0.1,0.0,1.0)
			match k:
				"effects_strength": h.growth.p.effects = d[k]>0
				"buzz_strength":
					d.buzz = d[k]>0
					h.vibrate(54)
	h.persist()
	comfort()

func reset() -> void:
	for k in ["appearance","note_scale","line_scale","peers","effects_strength","buzz_strength","focus"]:
		h.data[k] = h.DEFAULTS[k]
	h.growth.p.effects = true
	h.persist()
	comfort()

func guide() -> void:
	h.screen("guide")
	h.heading("玩法说明",back)
	h.flat("简体中文" if L.english else "English",544,6,157,76,h.language.bind(paused),"",23)
	h.mascot(212 if paused else 111,93,298,171)
	var paragraphs := [
		[L.say("每行每列不重复","One of each"),L.say("4×4 用 1 到 4，6×6 用 1 到 6。每行、每列都要用到每个数字一次。","Use 1–4 on a 4×4 board, 1–6 on a 6×6. Each digit appears once per row and column.")],
		[L.say("粗线围出运算区","Follow the bold lines"),L.say("7+ 的两格可以填 3 和 4。6× 的两格可以填 2 和 3。减法、除法用大数减或除以小数。","Two cells marked 7+ can hold 3 and 4. For 6× try 2 and 3. For − and ÷, start with the larger digit.")],
		[L.say("落笔前先试一试","Try possibilities"),L.say("点空格再点数字。双击空格切换笔记，长按数字锁定。自动笔记和区域组合不扣星。","Tap a cell, then a digit. Double-tap an empty cell for notes. Hold a digit to lock it. Notes and combinations cost no stars.")],
		[L.say("三颗星各有来由","How stars work"),L.say("完成、零错误、独立解题各得一星。查看推理、结论、答案或开启即时纠错会影响独立解题星。","Earn one star each for finishing, no mistakes and independence. Detailed hints, reveals, answer checks or instant correction affect independence.")]
	]
	var y := 268
	var step: int = (h.panel_height()-y-154)/4
	for row in paragraphs:
		h.sheet(36,y,648,step-13,24,4,h.colors.card)
		var heading = h.label(row[0],y+4,56,28,62,601)
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		heading.add_theme_color_override("font_color",h.colors.key)
		h.label(row[1],y+55,step-80,25,62,597).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		y += step
	if not paused:
		h.icon(h.btn("推理精选",405,142,252,h.practice,78,false,26),"bulb",28)
	h.btn(L.say("重新显示引导","Show in-game guide"),35,y+17,383,restart_guide,90,true,27)
	h.btn("返回",438,y+17,246,back,90,false,27)

func restart_guide() -> void:
	h.data.intro = false
	for state in h.data.games.values():
		state.erase("teaching")
	h.persist()
	if paused:
		h.onboarding = true
		h.lesson_step = 0
		h.play()
	else: h.home()
