extends RefCounted
## Logical panel coordinates, including nested scrolling, scales and rotated arrows.
const L = preload("res://locale.gd")
const TEAL := Color("00b3b2",0.84)
const PINK := Color("eb30a6")
const RED := Color("fa4235")
const GOLD := Color("f1981c")
var issues: Array[String] = []

func rect_in(view: Control,node: Control) -> Rect2:
	var transform := view.get_global_transform().affine_inverse()*node.get_global_transform()
	return transform*Rect2(Vector2.ZERO,node.size)

func caption(node: Control) -> String:
	if node is Label or node is Button:
		if node.text: return node.text.left(36)
	if node.accessibility_name: return node.accessibility_name.left(36)
	return str(node.name)

func overflow(node: Control) -> bool:
	if node is Label:
		return node.get_visible_line_count()<node.get_line_count() or (node.autowrap_mode==TextServer.AUTOWRAP_OFF and node.get_minimum_size().x>node.size.x+1)
	if not node is Button or not node.text: return false
	var font: Font = node.get_theme_font("font")
	var fs: int = node.get_theme_font_size("font_size")
	var available: float = node.size.x-node.get_theme_stylebox("normal").get_minimum_size().x
	if node.icon: available -= node.get_theme_constant("icon_max_width")+node.get_theme_constant("h_separation")
	for line in node.text.split("\n"):
		if font.get_string_size(line,0,-1,fs).x>available+1: return true
	return false

func paint(view: Control,h) -> void:
	issues.clear()
	var area := Rect2(Vector2.ZERO,view.size)
	view.draw_rect(area.grow(-2),TEAL,false,3)
	if h.dev.sim_top: view.draw_rect(Rect2(0,-h.dev.sim_top,area.size.x,h.dev.sim_top),Color(0.85,0.3,0.2,0.3))
	for x in [36,360,684]:
		view.draw_dashed_line(Vector2(x,0),Vector2(x,area.size.y),Color("1487ff",0.55),1.5,9)
	for y in [88,area.size.y/2,area.size.y-36]:
		view.draw_dashed_line(Vector2(0,y),Vector2(area.size.x,y),Color("1487ff",0.55),1.5,9)
	var buttons := {}
	var daily := h.panel.get_node_or_null("DailySheet") as Control
	var behind := h.panel.get_node_or_null("BehindSheet") as Control
	var overlay := h.panel.get_node_or_null("DeveloperOverlay") as Control
	for node in h.panel.find_children("*","Control",true,false):
		if not (node is Label or node is BaseButton or node is Slider): continue
		if view.is_ancestor_of(node) or not node.is_visible_in_tree(): continue
		if behind and behind.is_ancestor_of(node): continue
		if overlay and overlay.is_ancestor_of(node): continue
		if daily and not daily.is_ancestor_of(node): continue
		var rect := rect_in(view,node)
		var visible := area
		var parent: Node = node.get_parent()
		var cropped := false
		var passive: bool = node.mouse_filter==Control.MOUSE_FILTER_IGNORE
		while parent and parent!=h.panel:
			if parent is Control:
				if parent.clip_contents:
					visible = visible.intersection(rect_in(view,parent))
					cropped = true
				if parent.mouse_behavior_recursive==Control.MOUSE_BEHAVIOR_DISABLED: passive = true
			parent = parent.get_parent()
		if not cropped and not area.grow(1).encloses(rect):
			issues.append(L.say("越界 ","Bounds ")+caption(node))
			view.draw_rect(rect,GOLD,false,3)
		rect = rect.intersection(visible)
		if not rect.has_area(): continue
		if overflow(node):
			view.draw_rect(rect,PINK,false,4)
			issues.append(L.say("文字溢出 ","Text ")+caption(node))
		if node is Label or passive or (node is BaseButton and node.disabled): continue
		view.draw_rect(rect,TEAL,false,1.5)
		if rect.size==view.size: continue
		for button in buttons:
			if node.is_ancestor_of(button) or button.is_ancestor_of(node): continue
			var hit := rect.intersection(buttons[button])
			if hit.size.x>3 and hit.size.y>3:
				view.draw_rect(hit,Color(RED,0.44))
				view.draw_rect(hit,RED,false,2)
				issues.append(L.say("热区重叠 ","Overlap ")+caption(button)+" / "+caption(node))
		buttons[node] = rect
	if is_instance_valid(h.board) and h.board.get_parent()==h.panel:
		view.draw_rect(rect_in(view,h.board),GOLD,false,2)
	if h.dev.touch.x>=0: view.draw_circle(h.dev.touch,18,GOLD,false,4)
	var label := L.say("重叠 / 溢出 / 越界","Overlap / text / bounds") + "   ·   %d" % issues.size()
	view.draw_rect(Rect2(178,0,364,30),Color("101927",0.95))
	view.draw_string(view.get_theme_default_font(),Vector2(180,22),label,1,360,19,Color.WHITE)
