extends RefCounted
## Local notices are shown as plain text in their original language.
const L = preload("res://locale.gd")
const Kit = preload("res://themes/collection.gd")
const DOCUMENTS := [
	["Godot Engine","Godot Engine","MIT","res://licenses/Godot.txt"],
	["Godot 第三方库","Godot libraries","","res://licenses/Godot-thirdparty.txt"],
	["Lucide","Lucide","ISC","res://themes/insignia/LICENSE.txt"],
	["Feather","Feather","MIT","res://licenses/Feather.txt"],
	["Outfit","Outfit","SIL OFL 1.1","res://themes/fonts/outfit-OFL.txt"],
	["Fredoka","Fredoka","SIL OFL 1.1","res://themes/fonts/fredoka-OFL.txt"],
	["Space Mono","Space Mono","SIL OFL 1.1","res://themes/fonts/spacemono-OFL.txt"],
	["Ma Shan Zheng","Ma Shan Zheng","SIL OFL 1.1","res://themes/fonts/mashanzheng-OFL.txt"]
]
var h
var return_to: Callable

func _init(host) -> void:
	h = host

func back() -> void:
	return_to.call()

func page(title: String, go_back: Callable) -> void:
	# Keeping a separate page preserves pause audio and avoids calendar gestures.
	h.screen("credits")
	return_to = go_back
	h.heading(title,back)

func open() -> void:
	page(L.say("关于","About"),h.preferences.back)
	var c: Dictionary = h.colors
	var height: int = h.panel_height()
	var top := roundi(height*0.43)
	h.mascot(75,100,570,top-281)
	h.label(L.say("晴格漫游","SumSkies"),top-174,88,56)
	h.sheet(210,top-78,300,51,26,0,c.card.lerp(c.key,0.12))
	h.label(Kit.title(c.id),top-79,51,26,210,300).add_theme_color_override("font_color",c.key)
	h.sheet(36,top,648,height-top-170,30,8,c.card)
	h.picture("icons/brush.svg",73,top+37,36,36).modulate = c.key
	var title = h.label(L.say("艺术创作说明","About the artwork"),top+20,70,32,127,510)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.add_theme_color_override("font_color",c.key)
	h.sheet(72,top+107,576,2,0,0,c.edge)
	var inspiration := L.say("游戏中的场景取材于自然风光与传统文化，经过艺术化创作，部分建筑与地名为虚构设计。",
		"The artwork draws on natural landscapes and cultural traditions. Some buildings and place names are fictional.")
	var note := L.say("场景不代表真实地点，也不表示与景区或活动主办方有合作关系。",
		"The scenes do not depict actual places or imply a partnership with any tourist attraction or event organizer.")
	var body = h.label(inspiration+"\n\n"+note,top+114,height-top-307,32,74,572)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	body.add_theme_constant_override("line_spacing",6)
	h.icon(h.btn(L.say("第三方许可","Third-party licenses"),36,height-137,648,licenses,94,true,31),"list",35)

func licenses() -> void:
	page(L.say("第三方许可","Third-party licenses"),open)
	var c: Dictionary = h.colors
	var groups := [[L.say("游戏引擎","Game engine"),2],[L.say("图标","Icons"),2],[L.say("字体","Fonts"),4]]
	var y := 98
	var index := 0
	var row: int = (h.panel_height()-y-90-groups.size()*86)/DOCUMENTS.size()
	for group in groups:
		h.sheet(36,y,648,68+row*group[1],28,7,c.card)
		var title = h.label(group[0],y+8,59,26,72,574)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title.add_theme_color_override("font_color",c.key)
		h.sheet(46,y+23,7,27,4,0,c.pop)
		y += 60
		for offset in group[1]:
			var doc: Array = DOCUMENTS[index]
			var name := L.say(doc[0],doc[1])
			var kind: String = doc[2] if doc[2] else L.say("多种许可","Various")
			if offset: h.sheet(70,y,576,1,0,0,c.edge)
			h.label(name,y,row,30,70,352).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			var subtitle = h.label(kind,y,row,25,419,180)
			subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			subtitle.add_theme_color_override("font_color",c.soft)
			var arrow = h.picture("icons/left.svg",618,y+(row-31)/2,31,31)
			arrow.flip_h = true
			arrow.modulate = c.key
			h.flat("",36,y,648,row,document.bind(index)).accessibility_name = name+" · "+kind
			index += 1
			y += row
		y += 26
	h.label(L.say("许可与版权声明原文可离线阅读","License texts and copyright notices are available offline."),y,66,24,36,648)

func document(index: int) -> void:
	var doc: Array = DOCUMENTS[index]
	page(L.say(doc[0],doc[1]),licenses)
	var height: int = h.panel_height()
	h.sheet(36,99,648,height-244,28,7,h.colors.card)
	var area := ScrollContainer.new()
	area.position = Vector2(65,126)
	area.size = Vector2(603,height-297)
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	area.scroll_deadzone = 8
	h.panel.add_child(area)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",3)
	area.add_child(body)
	var text := FileAccess.get_file_as_string(doc[3])
	if text.is_empty(): text = L.say("无法读取此文件。","Unable to read this file.")
	# Bound the cost of redrawing the engine's long third-party notice while scrolling.
	var start := 0
	while start<text.length():
		var end := text.find("\n",start+3500)
		if end<0: end = text.length()
		var label := Label.new()
		label.text = text.substr(start,end-start)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_override("font",h.UI_FONT)
		label.add_theme_font_size_override("font_size",28)
		label.add_theme_constant_override("line_spacing",3)
		label.add_theme_color_override("font_color",h.colors.ink)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(label)
		start = end+1
	var bar := area.get_v_scroll_bar()
	var percent = h.label("0%",height-117,82,25,288,144)
	if text.length()>12000:
		area.size.y -= 61
		add_seek_bar(bar,height-216)
	bar.value_changed.connect(func(value):
		percent.text = "%d%%" % roundi(value*100.0/maxf(1.0,bar.max_value-bar.page))
	)
	h.flat(L.say("回到顶部","Back to top"),36,height-117,241,82,func(): area.scroll_vertical = 0)
	h.btn(L.say("返回目录","All licenses"),442,height-117,242,licenses,82,true,27)

# A thumb-sized handle lets readers jump through thousands of lines on a phone.
func add_seek_bar(bar: VScrollBar, y: int) -> void:
	h.sheet(86,y+30,548,8,4,0,h.colors.edge)
	var fill = h.sheet(86,y+30,0,8,4,0,h.colors.key)
	var thumb = h.sheet(68,y+16,36,36,18,4,h.colors.key)
	var seek := HSlider.new()
	seek.accessibility_name = L.say("阅读位置","Reading position")
	seek.position = Vector2(86,y)
	seek.size = Vector2(548,68)
	seek.scrollable = false
	seek.max_value = 1
	seek.step = 0
	for style in ["slider","grabber_area","grabber_area_highlight"]:
		seek.add_theme_stylebox_override(style,StyleBoxEmpty.new())
	for icon in ["grabber","grabber_highlight"]:
		seek.add_theme_icon_override(icon,PlaceholderTexture2D.new())
	h.panel.add_child(seek)
	seek.value_changed.connect(func(value): bar.value = value*(bar.max_value-bar.page))
	bar.value_changed.connect(func(value):
		seek.set_value_no_signal(value/maxf(1.0,bar.max_value-bar.page))
		fill.size.x = 548*seek.value
		thumb.position.x = 68+fill.size.x
	)
