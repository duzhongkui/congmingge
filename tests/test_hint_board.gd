extends SceneTree

var ui
var view: SubViewport
var capture := false

func _init() -> void:
	run.call_deferred()

func snap(name_: String) -> void:
	await process_frame
	if not capture: return
	RenderingServer.force_draw(false)
	var path := ProjectSettings.globalize_path("res://../build/"+name_+".png")
	assert(view.get_texture().get_image().save_png(path)==OK)
	print("Saved ",path)

func tap(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	view.push_input(motion,true)
	for down in [true,false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = pos
		view.push_input(click,true)

func run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	view = SubViewport.new()
	view.size = Vector2i(720,1280)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.merge({"lang":"zh","intro":true,"music":false,"sound":false,"ambience":false},true)
	view.add_child(ui)
	ui.dev.open(false)
	ui.dev.hidden_until = Time.get_ticks_msec()+90000
	ui.dev.season = 4
	ui.dev.hour = 14
	ui.dev.sim_height = 1280
	for id in ui.Kit.IDS:
		ui.skins.owned[id] = true
		ui.skins.apply(id)
		ui.start("6-4/63")
		assert(not ui.board.coordinates)
		var before = ui.model.snapshot()
		ui.bottom_card(ui.game_header("hint"),"D3","bulb",ui.play)
		ui.board.focus_step = {"target":15,"source_cells":[10,16],"ghost":{15:5},"assume":15,
			"focus_digits":{10:[1,3]},"conflict":[12]}
		var text := "E2 + E3 = 4。假设 D3 填 5，A3 已有 3。"
		ui.reading(text,927,142)
		var rich: RichTextLabel = ui.panel.find_child("HintText",true,false)
		await process_frame
		await process_frame
		assert(ui.board.coordinates and ui.board.coordinate_links==[10,16,15,12])
		assert(rich.get_parsed_text()==text and rich.get_content_height()>0)
		assert(ui.board.get_global_rect().end.y<ui.panel.get_node("BottomCard").get_global_rect().position.y)
		tap(rich.get_global_rect().position+Vector2(14,18))
		assert(ui.board.pointed==10 and ui.board.reveal==1.0)
		assert(ui.model.snapshot()==before)
		ui.play()
		assert(not ui.board.coordinates and ui.board.pointed==-1)
	ui.skins.apply("south")
	ui.data.music = true
	ui.data.ambience = true
	ui.settings()
	await snap("river-sound-settings")
	ui.preferences.songbook()
	ui.preferences.preview_song("whisper")
	await snap("river-songs")
	ui.L.english = true
	ui.preferences.songbook()
	await snap("river-songs-en")
	ui.L.english = false
	ui.preferences.back()
	ui.start("6-4/63")
	ui.fill_notes()
	ui.pick(15)
	ui.hint()
	assert(ui.proof.size()==1 and ui.proof[0].technique=="joint" and ui.proof[0].target==15)
	await snap("hint-first")
	ui.show_hint(3)
	assert(ui.coach.frame_index==0 and ui.coach.pages.size()==6)
	assert(15 in ui.board.coordinate_links)
	var board_frame: Rect2 = ui.board.get_rect()
	ui.board.finish_marks()
	await snap("hint-d3")
	for i in range(1,5):
		ui.coach.render(i)
		assert(ui.board.get_rect()==board_frame)
		ui.board.finish_marks()
		await snap("hint-d3-"+str(i+1))
	ui.show_hint(4)
	assert(ui.board.show_removals and ui.board.focus_step.eliminate==[5])
	ui.board.finish_marks()
	await snap("hint-d3-outcome")
	ui.coach.close()
	ui.data.appearance = 1
	ui.start("9-5/0")
	assert(ui.model.n==9)
	ui.data.effects_strength = 0.0
	ui.hint()
	ui.show_hint(3)
	assert(ui.board.coordinates and ui.board.reveal==1)
	await snap("hint-9")
	ui.dev.exit()
	view.queue_free()
	await create_timer(.5).timeout
	print("PASS Hint coordinates, links, small screens and board isolation")
	quit()
