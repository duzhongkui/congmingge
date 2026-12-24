extends Control

const L = preload("res://locale.gd")
var h
var badge: Button
var popup: Control
var down := false
var dragged := false
var origin := Vector2.ZERO
var offset := Vector2.ZERO
var note: Label
var inspector = preload("res://dev/inspector.gd").new()
var sample_time := 0.0

func _init(host) -> void:
	h = host
	name = "DeveloperOverlay"
	size = h.panel.size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 100
	h.panel.add_child(self)
	badge = h.btn("DEV",0,0,91,func(): pass,58,true,21)
	badge.reparent(self,false)
	badge.gui_input.connect(pointer)
	if h.dev.dock.is_finite():
		dock(h.dev.dock)
	elif h.page=="home" and h.dev.scene.begins_with("arrival/"):
		badge.position = Vector2(629,205)
	elif h.page=="teaching":
		badge.position = Vector2(629,size.y-64)
	elif h.page=="play":
		var top := preload("res://themes/scenery.gd").board_top(size.y)
		badge.size.y = 47 if h.data.show_target else 40
		badge.position = Vector2(629,top-badge.size.y-11)
	else:
		badge.position = Vector2(629,14 if h.page in ["lab","result_info"] else 118)
	if h.dev.hidden_until>Time.get_ticks_msec():
		hide()
		get_tree().create_timer((h.dev.hidden_until-Time.get_ticks_msec())/1000.0).timeout.connect(show)

func pointer(event: InputEvent) -> void:
	var cursor := get_local_mouse_position()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			down = true
			dragged = false
			origin = cursor
			offset = cursor-badge.position
		elif down:
			down = false
			if dragged: dock(badge.position)
			else: expand()
	if event is InputEventMouseMotion and down:
		if (cursor-origin).length()>10: dragged = true
		if dragged: badge.position = (cursor-offset).clamp(Vector2.ZERO,size-badge.size)

func dock(pos: Vector2) -> void:
	badge.position = Vector2(0 if pos.x<310 else 629,clampf(pos.y,8,size.y-66))
	h.dev.dock = badge.position

func _process(delta: float) -> void:
	if not h.dev.show_bounds or is_instance_valid(popup): return
	sample_time += delta
	if sample_time>=0.33:
		sample_time = 0.0
		queue_redraw()

func _draw() -> void:
	if h.dev.show_bounds: inspector.paint(self,h)

func collapse() -> bool:
	if not is_instance_valid(popup): return false
	popup.queue_free()
	popup = null
	badge.show()
	return true

func expand() -> void:
	if is_instance_valid(popup): return
	badge.hide()
	popup = Control.new()
	popup.size = size
	popup.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(popup)
	var top := int((size.y-1124)/2)
	h.sheet(14,top,692,1120,34,18,h.colors.card).reparent(popup,false)
	var title: String = "DEV  ·  "+h.dev.title(h.dev.scene)+"  ·  "+h.page
	h.label(title,top+16,62,28,50,620).reparent(popup,false)
	h.label(h.dev.metrics(),top+78,100,22,52,616).reparent(popup,false)
	var y := top+186
	if h.page=="play":
		row(y,[L.say("切换主题","Theme"),L.say("选格增强","Stronger fill"),L.say("关联底色","Peers"),L.say("候选风格","Notes")],[switch_skin,toggle.bind("debug_frame"),toggle.bind("peers"),toggle.bind("debug_classic")])
	elif h.page=="teaching":
		row(y,[L.say("切换主题","Theme"),L.say("教学步骤","Steps"),L.say("设备模拟","Device"),L.say("界面检查","Inspect UI")],[switch_skin,h.dev.select.bind(1),h.dev.select.bind(6),bounds])
	else:
		row(y,[L.say("界面检查","Inspect UI"),L.say("模拟后台","Background"),L.say("恢复前台","Resume")],[bounds,background.bind(false),background.bind(true)])
	var recent: bool = h.dev.scene.get_slice("/",0) in ["slots","finish","scenic"]
	var effects_case: bool = recent or h.dev.scene.get_slice("/",0) in ["solid","arrival","notes","song"]
	var replay := L.say("重播效果","Replay") if effects_case else L.say("重置本场景","Reset case")
	var presets := L.say("效果预览","Previews") if effects_case else L.say("换预设","Presets")
	row(y+82,[replay,presets,L.say("收藏切换","Favorite")],[h.dev.reset_scene,h.dev.run.bind("showcase" if recent else "effects") if effects_case else h.dev.select.bind(2),favorite])
	row(y+164,[L.say("收起","Collapse"),L.say("隐藏 8 秒","Hide for 8s"),L.say("调试中心","DEV center")],[collapse,temporarily_hide,h.dev.center],2)
	if h.page=="play" and h.lab.active:
		row(y+246,[L.say("界面检查","Inspect UI")],[bounds])
	elif h.page=="play":
		row(y+246,[L.say("普通提示","Normal hint"),L.say("指定步骤","Choose step"),L.say("界面检查","Inspect UI")],[h.hint,steps,bounds])
	else:
		h.label(L.say("本机测试记录","Local test notes"),y+260,62,26).reparent(popup,false)
	var ratings: Array = h.dev.ratings()
	var actions := []
	for i in ratings.size(): actions.append(rate.bind(i))
	row(y+332,ratings,actions,h.dev.rating())
	field(y+418,L.say("预期","Expected"),"expected")
	field(y+502,L.say("实际","Observed"),"actual")
	if h.page=="play":
		row(y+598,[L.say("复制复现信息","Copy report"),L.say("评分依据","Scoring rules"),L.say("模拟后台","Background")],[copy,score,background.bind(false)])
	else:
		row(y+598,[L.say("复制复现信息","Copy report"),L.say("查看评分依据","Scoring rules")],[copy,score])
	if h.page=="play":
		row(y+686,["A · "+L.say("原版","Original"),"B · "+L.say("轻线","Light"),"C · "+L.say("聚焦","Focus"),"D · "+L.say("底色","Tint")],[grid.bind(0),grid.bind(1),grid.bind(2),grid.bind(3)],h.data.get("debug_grid",2))
	note = h.label(h.dev.reason(),y+763,146,23,52,616)
	note.reparent(popup,false)
	if h.dev.show_bounds:
		note.text = L.say("红色重叠 · 紫色文字溢出 · 橙色越界 · 蓝色对齐线","Red overlap · Pink text · Orange bounds · Blue guides")
		if inspector.issues: note.text += "\n"+"\n".join(inspector.issues.slice(0,2))
		else: note.text += L.say("\n未检出异常","\nNo issues detected")


func grid(index: int) -> void:
	h.data.debug_grid = index
	h.board.queue_redraw()
	h.dev.save()
	collapse()

func field(y: int, caption: String, key: String) -> void:
	h.label(caption,y,70,23,40,138).reparent(popup,false)
	var value := LineEdit.new()
	value.max_length = 160
	value.position = Vector2(185,y)
	value.size = Vector2(480,70)
	value.add_theme_font_size_override("font_size",24)
	value.text = h.dev.entry().get(key,"")
	value.text_changed.connect(h.dev.edit_report.bind(key))
	popup.add_child(value)

func row(y: int, titles: Array, actions: Array, selected: int=-1) -> void:
	var w := 640/titles.size()
	for i in titles.size():
		h.btn(titles[i],45+i*w,y,w-10,actions[i],70,i==selected,23).reparent(popup,false)

func steps() -> void:
	# Listing the choices must not increment hints or trigger the scoring rules.
	var previous: int = h.model.state.hints
	var proof: Array = h.model.explain(true)
	h.model.state.hints = previous
	if proof.is_empty(): return
	collapse()
	badge.hide()
	var top := int((size.y-1040)/2)
	popup = Control.new()
	popup.size = size
	add_child(popup)
	h.sheet(22,top,676,1040,34,18,h.colors.card).reparent(popup,false)
	h.label(L.say("选择要查看的推理步骤","Select a deduction"),top+20,72,30).reparent(popup,false)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(40,top+102)
	scroll.size = Vector2(640,798)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	popup.add_child(scroll)
	var content := Control.new()
	content.custom_minimum_size = Vector2(600,proof.size()*84)
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(content)
	for i in proof.size():
		var step: Dictionary = proof[i]
		var cell: int = step.target
		var name_: String = L.t(h.coach.Lesson.NAMES[step.technique])
		var text := "%02d  ·  %s   R%d C%d" % [i+1,name_,cell/h.model.n+1,cell%h.model.n+1]
		var button = h.btn(text,9,i*84,586,show_step.bind(i),74,false,26)
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		button.reparent(content,false)
	h.btn(L.say("取消","Cancel"),56,top+927,608,collapse,80,true,26).reparent(popup,false)

func show_step(index: int) -> void:
	h.coach.begin(true)
	if h.page=="hint" and index<h.proof.size(): h.show_hint(3,index)

func temporarily_hide() -> void:
	collapse()
	h.dev.hidden_until = Time.get_ticks_msec()+8000
	hide()
	get_tree().create_timer(8.0).timeout.connect(show)

func favorite() -> void:
	h.dev.favorite(h.dev.scene)
	note.text = L.say("已收藏","Added") if h.dev.scene in h.dev.meta.favorites else L.say("已取消收藏","Removed")

func rate(value: int) -> void:
	h.dev.edit_report(value,"rating")
	collapse()
	expand()

func score() -> void:
	note.text = L.say("完成 1 星，零错误和独立解题各 1 星。自动笔记、组合和观察提示只影响无辅助资格。","One star each for completion, no errors and independent play. Auto notes, combinations and observing hints only affect aid-free eligibility.")

func copy() -> void:
	note.text = h.dev.copy_report()

func bounds() -> void:
	h.dev.show_bounds = not h.dev.show_bounds
	queue_redraw()
	collapse()

func background(resume: bool) -> void:
	collapse()
	h._notification(NOTIFICATION_APPLICATION_RESUMED if resume else NOTIFICATION_APPLICATION_PAUSED)

func toggle(key: String) -> void:
	h.data[key] = not h.data.get(key,false)
	h.persist()
	h.play()

func switch_skin() -> void:
	var ids: Array = h.Kit.HOMES.keys()
	var next: String = ids[(ids.find(h.skins.id)+1)%ids.size()]
	h.skins.owned[next] = true
	h.skins.apply(next)
	h.persist()
	if h.page=="teaching": h.teaching.open(h.teaching.from_home,h.teaching.step)
	else: h.play()
