extends SceneTree
## Use --capture to compare pixels at the physical display edge and the safe panel.
var ui
var view: SubViewport
var capture := false
const Gallery = preload("res://themes/gallery.gd")
const South = preload("res://themes/jiangnan.gd")

func _init() -> void:
	run.call_deferred()

func snap(key: String,edge:=false) -> void:
	await process_frame
	if not capture: return
	await RenderingServer.frame_post_draw
	var pixels := view.get_texture().get_image()
	var prefix := "p60-"
	assert(pixels.save_png(ProjectSettings.globalize_path("res://../build/"+prefix+key+".png"))==OK)
	if not edge: return
	var spread := 0.0
	var corner: Color = ui.colors.bg
	for x in range(15,pixels.get_width()-16,13):
		var p := pixels.get_pixel(x,4)
		spread = maxf(spread,absf(p.r-corner.r)+absf(p.g-corner.g)+absf(p.b-corner.b))
	assert(spread>0.02,key+": sky must extend above safe content")

func check_art(root_node: Node,month: int,night: bool) -> void:
	for image in root_node.find_children("*","TextureRect",true,false):
		if not image.has_meta("river_art"): continue
		assert(image.texture.resource_path==South.path(month,night))
		var frame: Vector2 = image.get_global_rect().size
		assert(is_equal_approx(frame.x/frame.y,1.6))
		return
	assert(false,"No river artwork")

func run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	view = SubViewport.new()
	view.size = Vector2i(1220,2700)
	view.size_2d_override = Vector2i(720,1593)
	view.size_2d_override_stretch = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.merge({"lang":"zh","intro":true,"music":false,"sound":false,"ambience":false},true)
	view.add_child(ui)
	ui.dev.open(false)
	ui.dev.fixtures.fresh("2026-12-23")
	ui.dev.hidden_until = Time.get_ticks_msec()+90000
	for id in ui.Kit.IDS: ui.skins.owned[id] = true
	ui.skins.apply("south")
	ui.dev.sim_top = 80
	ui.dev.season = 12
	ui.dev.hour = 21
	ui.data.home_size = 6
	seed(1357)
	ui.home()
	await snap("home",true)
	check_art(ui.panel,12,true)
	assert(ui.panel.get_global_rect().position.y>=79.99)
	assert(is_equal_approx(ui.panel.scale.x,1.0))
	ui.open_themes()
	await snap("gallery")
	var cover_found := false
	for card in ui.panel.find_children("*","Control",true,false):
		if card is Gallery.Cover and card.id=="south":
			cover_found = true
			assert(card.texture.resource_path==South.path(12,true))
			assert(is_equal_approx(card.size.aspect(),1.6))
	assert(cover_found)
	ui.gallery.try_skin("south")
	await snap("peek")
	check_art(ui.panel,12,true)
	ui.home()
	ui.start(ui.preview_key)
	await snap("play",true)
	assert(ui.panel.position.y>=79.99 and ui.board.get_global_rect().end.y<1593)
	ui.dev.season = 4
	ui.dev.hour = 12
	ui.play()
	await snap("spring",true)
	ui.leave()
	ui.home()
	check_art(ui.panel,4,false)
	ui.open_themes()
	ui.gallery.try_skin("south")
	check_art(ui.panel,4,false)
	ui.home()
	ui.river_album(12,true)
	await snap("album")
	check_art(ui.panel,12,true)
	for id in ["north","abyss","arcana","orbit","cafe","handheld"]:
		ui.skins.apply(id)
		ui.home()
		ui.start("6-4/63")
		await snap(id,id in ["north","abyss","arcana"])
		ui.leave()
	ui.skins.apply("south")
	ui.dev.sim_top = 140
	ui.dev.sim_height = 1280
	ui.home()
	check_art(ui.panel,4,false)
	assert(ui.panel.position.y>=139.99)
	ui.dev.exit()
	view.queue_free()
	await process_frame
	print("PASS Safe edges and artwork proportions")
	quit()
