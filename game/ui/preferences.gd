extends RefCounted

const L = preload("res://locale.gd")
const Kit = preload("res://themes/collection.gd")
const Jiangnan = preload("res://themes/jiangnan.gd")
var h
var paused := false
var list_offset := 0
var credits

func _init(host) -> void:
	h = host
	credits = preload("res://ui/credits.gd").new(host)

func back() -> void:
	open(paused,true)

func open(pause_route: bool,returning:=false) -> void:
	if not returning and h.page not in ["settings","options"]: list_offset = 0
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
	var area: ScrollContainer = h.hub.begin_list(90,100)
	area.name = "SettingsList"
	var help := {
		"mode":L.t(["即时纠错会影响独立解题星","仅显示规则冲突，错填仍计入错误","只在通关时检查，错填仍计入错误"][d.mode]),
		"clean":L.say("填数后，删除同行、同列的相同笔记，含手写。","Remove matching notes in the row and column."),
		"clean_cage":L.say("按区域算式清理失效的自动笔记，保留手写。","Clear invalid auto notes. Keep handwritten notes."),
		"advance":L.say("填数后，优先选中同一区域最近的空格。","Select the nearest blank in the same cage first."),
		"show_target":L.say("在棋盘上方显示当前区域的目标和运算符。","Show the cage target and operator above the grid."),
		"region":L.say("显示加法、乘法区已填的数字和剩余目标。","Show progress in addition and product cages."),
		"combo_bubble":L.say("长按看组合，可填入确定数字或补充候选数。","Hold a cage to fill digits or add notes."),
		"link_notes":L.say("划掉组合时隐藏对应笔记，取消划线后恢复。","Hide notes for crossed-out combinations until restored.")}
	var names := ["检查方式",L.say("清理行列笔记","Clear row and column notes"),L.say("清理区域笔记","Clear cage notes"),L.say("自动跳格","Auto-advance"),"显示计时",
		L.say("顶部运算提示","Show target"),L.say("区域计算过程","Cage arithmetic"),L.say("长按显示区域组合","Long-press cage combinations"),L.say("组合联动笔记","Link notes to combinations"),L.say("背景音乐","Music"),"输入音效","手机振动",
		L.say("外观","Appearance"),"语言"]
	var keys := ["mode","clean","clean_cage","advance","timer","show_target","region","combo_bubble","link_notes","music","sound","buzz","appearance","lang"]
	var split := keys.find("music")
	if c.id in ["south","north"]:
		var ambient := keys.find("sound")+1
		keys.insert(ambient,ambient_key())
		names.insert(ambient,ambient_title())
		keys.insert(split+1,"songbook")
		names.insert(split+1,music_title())
	var appearances := [L.say("浅色","Light"),L.say("深色","Dark"),L.say("跟随系统","System")]
	var values := {"mode":h.CHECKS[d.mode],"appearance":appearances[d.appearance],"lang":"简体中文" if L.english else "English"}
	var y := 9
	for section in 2:
		var count := keys.size()-split if section else split
		var card = h.sheet(36,y,648,62,29,7,c.card)
		var cap = h.label("显示与声音" if section else "解题偏好",y,56,24,72,540)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		cap.add_theme_color_override("font_color",c.key)
		h.sheet(46,y+17,7,24,4,0,c.pop)
		y += 53
		for offset in count:
			var i := section*split+offset
			var k: String = keys[i]
			var row := 92 if help.has(k) else 72
			if offset: h.sheet(66,y,588,1,0,0,c.edge)
			if k=="songbook":
				h.label(names[i],y,row,26,68,218).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
				var current := song_title(h.music.selection())
				var entry = h.label(current+"  ›",y,row,24,286,361)
				entry.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				entry.add_theme_color_override("font_color",c.key)
				h.flat("",38,y,644,row,songbook).accessibility_name = names[i]+"  "+current
				y += row
				continue
			var action: Callable = h.language.bind(paused) if k=="lang" else h.toggle.bind(k,paused)
			if k in ["music","sound","ambience","north_ambience"]:
				audio_row(k,names[i],y,row,action)
				y += row
				continue
			var hit = h.flat("",38,y,644,row,action)
			hit.accessibility_name = L.t(names[i])
			var top := y+6 if help.has(k) else y
			var height := 42 if help.has(k) else row
			h.label(names[i],top,height,27,68,470).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			if help.has(k):
				var detail = h.label(help[k],y+46,36,22,68,515 if k!="mode" else 581)
				detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
				detail.add_theme_color_override("font_color",c.error if k=="mode" and d.mode==0 else c.soft.lerp(c.ink,0.18))
				h.victory.fit(detail)
				hit.accessibility_description = help[k]
			if values.has(k):
				var choice = h.label(values[k],top,height,24,338,308)
				choice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				choice.add_theme_color_override("font_color",c.key)
			else: h.switch_at(591,y+(row-34)/2,d[k])
			y += row
		card.size.y = y-card.position.y+10
		y += 34
	var labels := [L.say("显示与动效","Display & motion"),L.say("存档备份","Save backups"),"主题馆","玩法说明"]
	var actions := [comfort,h.dev.backups.bind(back),h.gallery.open.bind(back),guide]
	for i in 4:
		h.btn(labels[i],36+i%2*334,y+i/2*84,314,actions[i],72,i==0,26)
	h.hub.end_list(area,y+156,list_offset)
	var content_height := y+182
	var scale: float = area.size.y/content_height
	var thumb = h.sheet(694,area.position.y,5,area.size.y*scale,3,0,Color(c.key,0.32))
	thumb.visible = scale<1.0
	area.get_v_scroll_bar().value_changed.connect(func(value):
		if area.is_inside_tree():
			list_offset = int(value)
			thumb.position.y = area.position.y+value*scale)
	y = h.panel_height()-90
	h.sheet(40,y-9,640,1,0,0,c.edge)
	h.flat(L.say("关于","About"),36,y,314,76,credits.open,"badge")
	h.flat("继续游戏" if paused else "返回首页",370,y,314,76,h.play if paused else h.home,"play" if paused else "home")

func audio_row(key: String, title: String, y: int, row: int, toggle: Callable) -> void:
	var volume := "north_volume" if key=="north_ambience" else ("ambient_volume" if key=="ambience" else key+"_volume")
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
		if key in ["music","ambience","north_ambience"]:
			if h.page=="songbook" and key=="music" and not value:
				h.music.restore()
				songbook.call_deferred()
			else: h.music.scene(h.page)
		else:
			h.set_audio()
			if value>0 and not h.sound_note.playing: h.sound_note.play()
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): h.persist()
	)
	slider.drag_ended.connect(func(_changed): h.persist())

func ambient_key() -> String:
	return "north_ambience" if h.colors.id=="north" else "ambience"

func ambient_title() -> String:
	return L.say("山野环境音","Wild sounds") if h.colors.id=="north" else L.say("水乡环境音","Lake sounds")

func music_title() -> String:
	return L.say("塞北曲目","Prairie music") if h.colors.id=="north" else L.say("江南曲目","River music")

func song_title(id: String) -> String:
	if h.colors.id=="north":
		match id:
			"day": return L.say("草浪轻弦","Grass and strings")
			"night": return L.say("星野笛息","Flute at dusk")
			"home": return L.say("晚照归蹄","Homeward hooves")
	match id:
		"day": return L.say("日景原曲","Day theme")
		"night": return L.say("夜景原曲","Night theme")
		"whisper": return L.say("枕水轻吟","Canal Lullaby")
	return L.say("跟随昼夜","Follow day & night")

func songbook() -> void:
	h.screen("songbook")
	h.heading(music_title(),back)
	var c: Dictionary = h.colors
	var height: int = h.panel_height()
	var north: bool = c.id=="north"
	var visit := preload("res://themes/prairie.gd").context(h) if north else Jiangnan.context(h)
	var chosen: String = h.music.selection()
	var sample: String = h.music.sample_score
	var details := {
		"auto":L.say("随画卷切换日景、夜景","Switch with the scenery"),
		"day":L.say("晨光水巷 · 笛声与琵琶","Daylight · Dizi and pipa"),
		"night":L.say("灯影入河 · 二胡与筝","Lanterns · Erhu and zheng"),
		"whisper":L.say("琵琶、洞箫与女声轻吟","Pipa, xiao and soft vocals")}
	if north:
		details = {
			"auto":L.say("随山河切换日景、夜景","Switch with the scenery"),
			"day":L.say("远山牧野 · 弓弦与拨弦","Bowed and plucked strings"),
			"night":L.say("月下清风 · 笛音与铃声","Flute and bells"),
			"home":L.say("暮色渐暖 · 弓弦与笛音","Bowed strings and flute")}
	h.sheet(36,103,648,205,26,7,c.card)
	h.picture(visit.texture.trim_prefix("res://themes/"),53,120,272,170)
	var status := L.say("正在试听","Preview") if sample else L.say("当前选择","Selected")
	var title := song_title(sample if sample else chosen)
	h.label(status,123,43,23,335,330).add_theme_color_override("font_color",c.soft)
	h.label(title,162,67,32,335,330).add_theme_color_override("font_color",c.key)
	var note := L.say("原创曲目  ·  2 分 40 秒","Original score  ·  2:40")
	if sample and not h.data.music: note = L.say("仅试听，背景音乐已关","Preview only · Music is off")
	h.label(note,234,48,22,335,330)
	var y := 337
	var step: int = (height-803)/4
	h.sheet(36,y,648,step*4,26,7,c.card)
	for id in (h.music.PRAIRIE_SCORES if north else h.music.SCORES):
		var is_chosen: bool = chosen==id
		if id!="auto": h.sheet(65,y,590,1,0,0,c.edge)
		var mid := y+step/2
		h.sheet(62,mid-16,32,32,16,0,c.key if is_chosen else c.edge)
		if is_chosen: h.picture("icons/check.svg",66,mid-12,24,24).modulate = c.onkey
		else: h.sheet(66,mid-12,24,24,12,0,c.card)
		var name_label = h.label(song_title(id),mid-45,47,28,116,352)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		if is_chosen: name_label.add_theme_color_override("font_color",c.key)
		var description = h.label(details[id],mid+3,42,22,116,367)
		description.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		description.add_theme_color_override("font_color",c.soft)
		h.flat("",38,y,442,step,pick_song.bind(id)).accessibility_name = song_title(id)
		var preview := L.say("停止","Stop") if sample==id else L.say("试听","Preview")
		var play_button = h.btn(preview,491,mid-34,160,preview_song.bind(id),68,sample==id,24)
		play_button.accessibility_name = preview+" "+song_title(id)
		y += step
	y += 26
	h.sheet(36,y,648,200,26,7,c.card)
	for key in ["music",ambient_key()]:
		if key!="music": h.sheet(65,y,590,1,0,0,c.edge)
		audio_row(key,L.say("背景音乐","Music") if key=="music" else ambient_title(),y,100,toggle_song.bind(key))
		y += 100
	h.label(L.say("点曲名选用，试听不会改变当前选择。","Tap a title to select it. Preview keeps your choice."),y+5,72,23).add_theme_color_override("font_color",c.soft)
	h.btn(L.say("完成","Done"),36,height-118,648,back,85,true,29)

func pick_song(id: String) -> void:
	if h.music.playing_sample and h.music.sample_score!=id: h.music.restore()
	if h.colors.id=="north": h.data.north_score = id
	else: h.data.south_score = id
	if h.music.playing_sample: h.music.keep_preview()
	h.persist()
	songbook()

func preview_song(id: String) -> void:
	if h.music.sample_score==id: h.music.restore()
	else: h.music.audition(h.colors.id,false,id)
	songbook()

func toggle_song(key: String) -> void:
	h.switch_pref(key)
	if key=="music" and not h.data.music: h.music.restore()
	h.persist()
	songbook()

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
		[L.say("落笔前先试一试","Try possibilities"),L.say("滑动选格，双击空格切换笔记。滑过数字可批量添加或删除笔记。自动笔记和区域组合不扣星。","Slide to select. Double-tap a blank for notes, then swipe digits to add or remove notes. Notes and combinations cost no stars.")],
		[L.say("三颗星各有来由","How stars work"),L.say("完成、零错误、独立解题各得一星。只看方向不扣星。查看解法、检查答案或即时纠错会影响独立解题星。","Earn one star each for finishing, no mistakes and independence. Clues are free. Solutions, checks and instant corrections affect independence.")]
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
	h.btn(L.say("观看玩法教学","Watch tutorial"),35,y+17,383,restart_guide,90,true,27)
	h.btn("返回",438,y+17,246,back,90,false,27)

func restart_guide() -> void:
	h.onboarding = true
	h.teaching.open(not paused)
