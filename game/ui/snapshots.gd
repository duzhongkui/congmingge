extends RefCounted

const L = preload("res://locale.gd")
const Grid = preload("res://board.gd")
const RoundModel = preload("res://round.gd")
const RECOVERY := RoundModel.RECOVERY
var h
var current := -1
var compare := false
var result: Label
var down := -1
var saving := false

func _init(host) -> void:
	h = host

func slots() -> Dictionary:
	return h.model.state.get("slots",{})

func free_slot() -> int:
	for i in RECOVERY:
		if not slots().has(i): return i
	return -1

func count() -> int:
	return slots().size()-int(slots().has(RECOVERY))

func title(i: int) -> String:
	if i==RECOVERY: return L.say("笔记操作前","Before note changes")
	return L.say("快照 %d","Snapshot %d") % (i+1)

func sample(i: int):
	var parts: PackedStringArray = h.key.split("/")
	var m = RoundModel.new(h.library.get_puzzle(parts[0],int(parts[1])))
	m.load_position(slots()[i].position.duplicate(true))
	return m

func grid(m,x: int,y: int,w: int,axes: bool) -> Control:
	var b := Grid.new()
	b.model = m
	b.prefs = h.data
	b.typeface = h.growth.p.font
	b.skin = h.Kit.board_colors(h.colors)
	b.mode = 2
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.coordinates = axes
	b.mini = not axes
	b.position = Vector2(x,y)
	b.size = Vector2.ONE*648
	b.scale = Vector2.ONE*w/648.0
	h.panel.add_child(b)
	return b

func quick() -> void:
	down = -1
	var i := free_slot()
	if i<0:
		open()
		return
	save(i)

func save(i: int) -> void:
	h.model.save_slot(i)
	h.persist()
	h.play()
	h.refresh(L.say("已保存到快照 %d","Saved to snapshot %d") % (i+1))

func open() -> void:
	current = -1
	compare = false
	var y: int = h.bottom_card(h.game_header("snapshots"),L.say("棋盘快照","Board snapshots"),"notes",h.play)
	for i in RECOVERY:
		var x := 43+i*213
		var used := slots().has(i)
		var b = h.btn("",x,y+87,205,detail.bind(i) if used else save.bind(i),209)
		b.accessibility_name = title(i) if used else L.say("新建快照 %d","Save slot %d") % (i+1)
		if used:
			var m = sample(i)
			grid(m,x+42,y+99,121,false)
			h.label(title(i)+"  ·  "+h.time_text(slots()[i].time),y+224,33,20,x,205)
			h.label(L.t("已填 %s") % m.progress(),y+255,34,20,x,205).add_theme_color_override("font_color",h.colors.key)
		else:
			h.label("＋",y+110,86,56,x,205).add_theme_color_override("font_color",h.colors.key)
			h.label(L.say("保存到这里","Save here"),y+195,59,23,x,205)
	if slots().has(RECOVERY):
		h.flat(L.say("查看笔记操作前的局面","Before note changes")+"   "+h.time_text(slots()[RECOVERY].time)+"  ›",45,y+305,630,72,detail.bind(RECOVERY),"",24)
	else:
		var tip := L.say("点快照可对比、恢复或覆盖。","Tap a snapshot to compare, restore or replace.") if count()==3 else L.say("长按「快照」可快速保存。通关后自动清除。","Hold Snap to save. Snapshots clear on completion.")
		h.label(tip,y+303,65,22,45,630).add_theme_color_override("font_color",h.colors.soft)

func changes(m) -> Dictionary:
	var diff := {}
	var live = h.model
	for i in m.n*m.n:
		var then: int = m.state["values"][i]
		var now: int = live.state["values"][i]
		if then!=now: diff[i] = 0 if not then else 2
		elif m.visible_notes(i,h.data.link_notes)!=live.visible_notes(i,h.data.link_notes): diff[i] = 1
	return diff

func detail(i: int,only_changes:=false,live:=false) -> void:
	current = i
	compare = only_changes
	h.screen("snapshot_detail")
	h.heading(title(i),open)
	var m = sample(i)
	var diff := changes(m)
	var extra: int = (h.panel_height()-1280)/3
	var y := 190+extra
	h.sheet(29,y-36,662,666,19,6,h.colors.card)
	var b = grid(h.model if live else m,74,y+9,603,true)
	if only_changes:
		b.differences = diff
		b.dim_unchanged = true
	for j in 2:
		h.btn([L.say("保存时","Saved board"),L.say("当前盘面","Current board")][j],65+j*300,86+extra,290,detail.bind(i,only_changes,j==1),56,live==(j==1),23)
	y += 646
	var legend := [L.say("新增数字","Added"),L.say("笔记变化","Notes"),L.say("改填或擦除","Changed / erased")]
	for j in 3:
		var x := 42+213*j
		h.sheet(x,y+11,19,19,6,0,[b.skin.digit,b.skin.pop,b.skin.error][j])
		var mark = h.label(legend[j]+"  "+str(diff.values().count(j)),y,42,21,x+27,191)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var toggle := L.say("查看全部","Show all") if only_changes else L.say("仅看变化","Changes only")
	h.btn(toggle,42,y+55,308,detail.bind(i,not only_changes,live),73,only_changes,25).disabled = diff.is_empty()
	h.btn(L.say("保存快照图片","Export PNG"),370,y+55,308,choose.bind(i),73,false,25)
	result = h.label(L.say("恢复仅改变盘面，计时、错误与提示次数保留。","Time, errors and hints are kept when restoring."),y+132,70,22)
	result.add_theme_color_override("font_color",h.colors.soft)
	h.btn(L.say("恢复此快照","Restore snapshot"),42,y+207,636,restore.bind(i),87,true,30)
	var w := 636 if i==RECOVERY else 308
	if i!=RECOVERY: h.btn(L.say("用当前盘面覆盖","Replace with current"),42,y+310,308,confirm.bind(i,false),76,false,24)
	h.btn(L.say("删除快照","Delete snapshot"),678-w,y+310,w,confirm.bind(i,true),76,false,24)

func confirm(i: int,remove: bool) -> void:
	h.modal_page("snapshot_confirm")
	var action := L.say("删除","Delete") if remove else L.say("覆盖","Replace")
	var text := L.say("删除后无法找回此快照。当前盘面不变。","This cannot be undone. Your board stays as it is.") if remove else L.say("将用当前盘面替换这份快照，原快照无法找回。","This permanently replaces the snapshot with your current board.")
	h.confirmation(action+" "+title(i),text,detail.bind(i,compare),delete.bind(i) if remove else save.bind(i),action)

func back() -> void:
	match h.page:
		"snapshot_confirm": detail(current,compare)
		"snapshot_detail": open()
		_: h.play()

func delete(i: int) -> void:
	slots().erase(i)
	h.persist()
	open()

func restore(i: int) -> void:
	var changed: bool = h.model.restore_slot(i)
	h.proof = []
	h.persist()
	h.play()
	h.refresh(L.say("已恢复快照，可撤销","Snapshot restored · Undo available") if changed else L.say("已是快照中的盘面","Already at this snapshot"))

func choose(i: int) -> void:
	if saving or h.preview: return
	var dialog := FileDialog.new()
	h.panel.add_child(dialog)
	dialog.title = L.say("保存棋盘图片","Save board image")
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.use_native_dialog = true
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	dialog.add_filter("*.png","PNG")
	dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	dialog.current_file = "SumSkies-"+h.key.replace("/","-")+"-"+str(i+1)+".png"
	dialog.file_selected.connect(export_png.bind(i))
	dialog.file_selected.connect(func(_path): dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered_ratio(0.88)

func export_png(path: String,i: int) -> void:
	if saving: return
	saving = true
	var view := SubViewport.new()
	view.size = Vector2i(1440,1800)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.disable_3d = true
	h.panel.add_child(view)
	view.canvas_transform = Transform2D.IDENTITY.scaled(Vector2.ONE*2)
	var start: int = h.panel.get_child_count()
	h.sheet(0,0,720,900,0,0,h.colors.bg)
	h.label(h.description(h.key),14,80,32)
	h.sheet(22,106,676,676,22,8)
	grid(sample(i),71,156,608,true)
	h.label(L.say("晴格漫游","SumSkies")+"   ·   "+h.Kit.title(h.colors.id),803,70,29).add_theme_color_override("font_color",h.colors.key)
	for node in h.panel.get_children().slice(start): node.reparent(view,false)
	await h.get_tree().process_frame
	saving = false
	if not is_instance_valid(view) or not view.is_inside_tree(): return
	RenderingServer.force_draw(false)
	if not path.begins_with("content://") and path.get_extension().to_lower()!="png": path += ".png"
	var image := view.get_texture().get_image()
	var ok := image!=null and image.save_png(path)==OK
	view.queue_free()
	if is_instance_valid(result):
		result.text = L.say("棋盘图片已保存","Board image saved") if ok else L.say("未能保存，请更换位置重试。","Could not save. Try another folder.")
