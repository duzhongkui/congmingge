extends Control

# Each popup belongs to one play panel. Retiring it cannot affect its successor.
signal fill_requested(as_notes: bool)

const L = preload("res://locale.gd")
const Rules = preload("res://reasoner.gd")
const WIDTH := 504
const ROW := 58
const SPACING := 8
const GAP := 18
var card: Panel
var docked := false
var moving := false
var closing := false
var motion: Tween

func open(h, cell: int) -> void:
	name = "RegionBubble"
	size = h.panel.size
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 90
	var shade := ColorRect.new()
	shade.color = Color("141929",0.12)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.size = size
	add_child(shade)
	build_card(h,cell)
	moving = h.growth.p.effects and h.data.effects_strength>0
	if moving:
		modulate.a = 0
		card.scale = Vector2.ONE*0.96
		animate(1.0,1.0,0.16)

func build_card(h, cell: int) -> void:
	var cage: Array = h.model.group[cell]
	var options: Dictionary = h.model.cage_options(cell)
	var groups: Array = options.groups
	var count := groups.filter(func(text): return text not in options.marks).size()
	var filled := PackedStringArray()
	for i in cage[1]:
		var value: int = h.model.state["values"][i]
		if value: filled.append("%s = %d" % [Rules.coordinate(h.model.n,i),value])

	var title := L.say("%d 种组合","%d combinations") % count
	if count==1: title = L.say("1 种组合","1 combination")
	var status := ""
	if not groups:
		title = L.say("没有可行组合","No valid combination")
		status = L.say("请检查已填数字。","Check the digits you've entered.")
	elif filled.size()==cage[1].size():
		title = L.say("区域已完成","Cage complete")
		status = "    ".join(filled)
		groups = []
	elif not count:
		status = L.say("已全部划掉，可在「区域组合」中恢复。","All crossed out. Restore in Combinations.")
	elif not options.notes and not options.forced:
		status = L.say("无需补充，已保留现有笔记。","No notes to add. Your edits are kept.")
	elif filled:
		status = "    ".join(filled)

	var cols := mini(3,maxi(1,groups.size()))
	var rows := ceili(float(groups.size())/cols)
	var can_fill: bool = not options.notes.is_empty() or not options.forced.is_empty()
	var body := place_card(h,cell,rows,not status.is_empty(),can_fill)
	add_header(h,cage[0],title,status,body.position.y)
	if groups: add_groups(h,groups,options.marks,cage[0].right(1),cols,body)
	if can_fill: add_actions(h,options,body.end.y+12)

# Return the space for complete rows of combinations inside the card.
func place_card(h, cell: int, rows: int, has_status: bool, can_fill: bool) -> Rect2i:
	var cells: Array = h.model.group[cell][1]
	var area := cage_rect(h.board,cells,h.model.n)
	var header := 112 if has_status else 72
	var actions := 90 if can_fill else 12
	# Layout stays in panel coordinates, including on scaled or cutout screens.
	var top: float = h.clock.get_rect().end.y+10
	var above := area.position.y-GAP-top
	var below: float = h.board.get_rect().end.y-area.end.y-GAP
	var room := maxf(above,below)
	docked = room<header+actions+mini(rows,1)*ROW
	var dock: float = h.board.get_rect().end.y+GAP
	if docked:
		room = h.note_strip.position.y-dock-8
		if can_fill: header = 68
		actions = 80 if can_fill else 10
	var visible_rows := clampi((int(room)-header-actions+SPACING)/ROW,mini(rows,1),mini(rows,2))
	var list_height := maxi(0,visible_rows*ROW-SPACING)
	var height := header+list_height+actions
	var x := clampf(area.get_center().x-WIDTH/2,32,size.x-WIDTH-32)
	var y := area.position.y-GAP-height if above>=below else area.end.y+GAP
	if docked: y = dock
	card = h.sheet(roundf(x),roundf(y),WIDTH,height,24,16)
	card.reparent(self,false)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := card.get_theme_stylebox("panel") as StyleBoxFlat
	style.set_border_width_all(2)
	style.border_color = h.colors.card.lerp(h.colors.key,0.23)
	if not docked: add_arrow(h,cell,cells,y<area.position.y)
	else: card.pivot_offset = card.size/2
	return Rect2i(18,header,WIDTH-36,list_height)

func add_arrow(h, cell: int, cells: Array, above: bool) -> void:
	# Point to the nearest cell on the facing edge of an L-shaped cage.
	var n: int = h.model.n
	var edge_row: int = (cells.min() if above else cells.max())/n
	var edge: Array = cells.filter(func(i): return i/n==edge_row)
	var column := clampi(cell%n,edge.min()%n,edge.max()%n)
	var anchor: float = h.board.position.x+(column+0.5)*h.board.size.x/n
	var tip := clampf(anchor-card.position.x,32,WIDTH-32)
	card.pivot_offset = Vector2(tip,card.size.y if above else 0)
	var arrow := Polygon2D.new()
	arrow.position = card.pivot_offset
	arrow.polygon = PackedVector2Array([Vector2(-14,-3),Vector2(0,12),Vector2(14,-3)])
	if not above: arrow.scale.y = -1
	arrow.color = h.colors.card
	card.add_child(arrow)

func add_header(h, clue: String, title: String, status: String, header: int) -> void:
	var title_height := mini(header,72)
	var badge: Label = h.label(clue,(title_height-46)/2,46,28,20,90)
	badge.add_theme_stylebox_override("normal",h.Kit.box(h.colors.key,14))
	badge.add_theme_color_override("font_color",h.colors.onkey)
	badge.reparent(card,false)
	var heading: Label = h.label(title,0,title_height,28,128,WIDTH-198)
	heading.reparent(card,false)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var dismiss: Button = h.flat("",WIDTH-72,0,70,title_height,close,"cross",22,30)
	dismiss.accessibility_name = L.say("关闭区域组合","Close cage combinations")
	dismiss.reparent(card,false)
	if status and header>title_height:
		var info: Label = h.label(status,64,40,23,20,WIDTH-40)
		info.reparent(card,false)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		info.add_theme_color_override("font_color",h.colors.soft)
		h.victory.fit(info)

func add_actions(h, options: Dictionary, button_y: int) -> void:
	var both: bool = not options.notes.is_empty() and not options.forced.is_empty()
	var width := (WIDTH-48)/2 if both else WIDTH-36
	var button_height := 56 if docked else 64
	if options.notes:
		var notes: Button = h.btn(L.say("填入候选数","Fill candidates"),18,button_y,width,submit.bind(true),button_height,not both,25)
		h.icon(notes,"notes",27)
		notes.reparent(card,false)
	if options.forced:
		var digits: Button = h.btn(L.say("填入确定数字","Fill digits"),WIDTH-18-width,button_y,width,submit.bind(false),button_height,true,25)
		h.icon(digits,"check",27)
		digits.reparent(card,false)

func cage_rect(board: Control, cells: Array, n: int) -> Rect2:
	var step := board.size.x/n
	var bounds := Rect2()
	for i in cells:
		var rect := Rect2(board.position+Vector2(i%n,i/n)*step,Vector2.ONE*step)
		bounds = bounds.merge(rect) if bounds.has_area() else rect
	return bounds

func add_groups(h, groups: Array, marks: Array, op: String, cols: int, body: Rect2i) -> void:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.position = body.position
	scroll.size = body.size
	card.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = cols
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("v_separation",SPACING)
	grid.add_theme_constant_override("h_separation",10)
	scroll.add_child(grid)
	groups.sort()
	for text in groups:
		var digits: PackedStringArray = text.split(", ")
		if op in ["−","÷"]: digits.reverse()
		var expression := (" "+op+" ").join(digits)
		var item: Label = h.label(expression,0,ROW-SPACING,27)
		item.add_theme_stylebox_override("normal",h.Kit.box(h.colors.card.lerp(h.colors.peer,0.84),13))
		item.custom_minimum_size.y = ROW-SPACING
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.reparent(grid,false)
		if text in marks:
			item.modulate.a = 0.55
			var slash := ColorRect.new()
			slash.color = h.colors.error
			slash.mouse_filter = Control.MOUSE_FILTER_IGNORE
			item.add_child(slash)
			slash.set_anchors_preset(Control.PRESET_CENTER)
			var width := item.get_theme_font("font").get_string_size(expression,0,-1,item.get_theme_font_size("font_size")).x
			slash.offset_left = -width/2
			slash.offset_right = width/2
			slash.offset_top = -1
			slash.offset_bottom = 1

func animate(alpha: float, zoom: float, duration: float) -> void:
	if motion: motion.kill()
	motion = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD)
	motion.set_ease(Tween.EASE_IN if closing else Tween.EASE_OUT)
	motion.tween_property(self,"modulate:a",alpha,duration)
	motion.tween_property(card,"scale",Vector2.ONE*zoom,duration)

func submit(as_notes: bool) -> void:
	if closing: return
	close(false)
	fill_requested.emit(as_notes)

func close(animated:=true) -> void:
	if animated and closing: return
	closing = true
	if moving and animated:
		animate(0,0.96,0.12)
		motion.chain().tween_callback(retire)
	else:
		if motion: motion.kill()
		retire()

func retire() -> void:
	hide()
	queue_free()

func _gui_input(event: InputEvent) -> void:
	# The card stops events inside its own bounds. Only the backdrop gets here.
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		close()
	elif event is InputEventScreenTouch and event.pressed:
		accept_event()
		close()
