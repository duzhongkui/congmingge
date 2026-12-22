extends RefCounted

const L = preload("res://locale.gd")
const CARD := Vector2i(640,772)
var h
var message: Label
var saving := false

func _init(host) -> void:
	h = host

func open(week: String="") -> void:
	var current: String = h.growth.monday(h.today())
	if not week: week = current
	h.hub.page(L.say("每周解题报告","Weekly report"),h.hub.stats)
	var reports: Dictionary = h.growth.p.weeks
	var weeks: Array = reports.keys()
	if not weeks.has(current): weeks.append(current)
	weeks.sort()
	var index := weeks.find(week)
	var prev = h.flat("",29,103,91,80,open.bind(weeks[maxi(0,index-1)]),"left")
	prev.disabled = index<=0
	var next = h.flat("",600,103,91,80,open.bind(weeks[mini(index+1,weeks.size()-1)]),"left")
	next.disabled = index>=weeks.size()-1
	next.pivot_offset = next.size/2
	next.rotation = PI
	h.label(week+"   –   "+h.growth.shift(week,6),104,78,26,121,478)
	if not reports.has(week):
		h.hub.empty_state(L.say("本周还没有通关记录。完成一局就会生成报告。","Finish a puzzle this week to start your report."),h.home)
		return
	var card := build_card(week)
	card.position = Vector2(40,211)
	h.panel.add_child(card)
	h.menu(L.say("保存为图片","Save as image"),1012,choose.bind(week),true)
	message = h.label("",1105,74,23,45,630)

# On-screen and saved cards are rendered from the same data at different
# resolutions, without capturing toolbars, notifications or OS overlays.
func build_card(week: String) -> Control:
	var report: Dictionary = h.growth.p.weeks[week]
	var card := Control.new()
	card.theme = h.theme
	card.size = CARD
	var start: int = h.panel.get_child_count()
	h.sheet(0,0,CARD.x,CARD.y,0,0,h.colors.card)
	h.hub.month_art(week.left(7),0,0,CARD.x,230)
	h.sheet(28,204,584,104,23,0,h.colors.peer)
	h.label(L.say("晴格漫游  ·  每周解题报告","SumSkies  ·  Weekly report"),213,47,29,43,554)
	h.label(week+"   –   "+h.growth.shift(week,6),258,41,23,43,554)
	h.label(L.say("本周通关","This week's wins"),332,54,27,23,594)
	h.label(str(report.count),380,99,68,23,594).add_theme_color_override("font_color",h.colors.key)
	for i in 2:
		var x := 39+i*288
		h.sheet(x,495,274,125,20,0,h.colors.peer)
		h.label(L.say("独立解题","Independent") if i==0 else L.say("零错误通关","No mistakes"),500,53,24,x,274)
		h.label(str(report.independent if i==0 else report.clean),550,66,36,x,274)
	var first: Array = []
	for n in report.first: first.append(L.t(h.LEVELS[n-3]))
	if first:
		h.label(L.say("首次通关  ·  ","First wins  ·  ")+" / ".join(first),628,118,24,35,570)
	else:
		h.picture("icons/trophy.svg",294,658,52,52).modulate = h.colors.key
	h.sheet(0,CARD.y-12,CARD.x,12,0,0,h.colors.key)
	for item in h.panel.get_children().slice(start): item.reparent(card,false)
	return card

func choose(week: String) -> void:
	if saving or h.preview: return
	var dialog := FileDialog.new()
	h.panel.add_child(dialog)
	dialog.title = L.say("保存周报","Save weekly report")
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = true
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	dialog.add_filter("*.png","PNG")
	dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	dialog.current_file = "CG-"+week+".png"
	dialog.file_selected.connect(save.bind(week))
	dialog.file_selected.connect(func(_path): dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered_ratio(0.88)

func save(path: String,week: String) -> void:
	if saving: return
	saving = true
	var viewport := SubViewport.new()
	viewport.size = CARD*2
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	viewport.disable_3d = true
	h.panel.add_child(viewport)
	viewport.canvas_transform = Transform2D.IDENTITY.scaled(Vector2.ONE*2)
	viewport.add_child(build_card(week))
	await RenderingServer.frame_post_draw
	saving = false
	if not is_instance_valid(viewport): return
	if path.get_extension().to_lower()!="png": path += ".png"
	var result := viewport.get_texture().get_image().save_png(path)
	viewport.queue_free()
	if is_instance_valid(message):
		message.text = L.say("周报图片已保存","Report saved") if result==OK else L.say("保存失败，请选择其他位置。","Could not save. Try another folder.")
