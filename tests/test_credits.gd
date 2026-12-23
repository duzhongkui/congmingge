extends SceneTree
## Run with -- --capture under a windowed renderer to save the small-screen views.
const Credits = preload("res://ui/credits.gd")
var ui
var view: SubViewport

func _init() -> void:
	run.call_deferred()

func frame(key: String) -> void:
	await process_frame
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var output := ProjectSettings.globalize_path("res://../build/credits-"+key+".png")
		assert(view.get_texture().get_image().save_png(output)==OK)

func press(name: String) -> void:
	for child in ui.panel.get_children():
		if not child is Button: continue
		if child.text==name or child.accessibility_name.begins_with(name+" · "):
			var bounds: Rect2 = child.get_global_rect()
			assert(ui.safe_rect.grow(0.1).encloses(bounds))
			child.pressed.emit()
			return
	assert(false,"Button missing: "+name)

func escape() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	ui._unhandled_key_input(event)

func run() -> void:
	view = SubViewport.new()
	view.size = Vector2i(320,568)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	ui.data.merge({"lang":"zh","intro":true,"music":false,"sound":false,"ambience":false},true)
	view.add_child(ui)
	if "--capture" in OS.get_cmdline_user_args(): OS.low_processor_usage_mode = false
	ui.data.completed = 1
	ui.growth.p.xp = ui.growth.required_xp(30)
	ui.growth.update_level()
	ui.skins.unlock()
	for english in [false,true]:
		ui.L.english = english
		for skin in ui.Kit.IDS:
			assert(ui.skins.apply(skin))
			ui.settings()
			var suffix: String = skin+("-en" if english else "")
			if skin=="south": await frame("settings-"+suffix)
			press(ui.L.say("关于","About"))
			assert(ui.page=="credits" and ui.colors.id==skin)
			await frame("about-"+suffix)
			var found := false
			for node in ui.panel.get_children():
				if node is Label and node.text.contains(ui.L.say("虚构设计","fictional")):
					found = true
					assert(node.get_rect().end.y<=ui.panel_height()-170)
			assert(found)
			press(ui.L.say("第三方许可","Third-party licenses"))
			await frame("licenses-"+suffix)
			escape()
			escape()
			assert(ui.page=="settings")
	assert(ui.skins.apply("south"))
	ui.start("6-4/63")
	ui.pause_game()
	ui.settings(true)
	var state: Dictionary = ui.model.state.duplicate(true)
	# Simulate a 42-pixel camera inset when testing the settings footer.
	ui.dev.active = true
	ui.dev.sim_top = 42
	ui.fit_panel()
	ui.dev.active = false
	assert(ui.safe_rect.position.y==42 and ui.safe_rect.end==Vector2(320,568))
	press("About")
	press("Third-party licenses")
	assert(Credits.DOCUMENTS.size()==8)
	for i in Credits.DOCUMENTS.size():
		var doc: Array = Credits.DOCUMENTS[i]
		var original := FileAccess.get_file_as_string(doc[3])
		assert(not original.is_empty(),doc[3])
		press(doc[1])
		assert(ui.music.muted)
		await frame("text-"+str(i))
		var area: ScrollContainer = ui.panel.find_children("*","ScrollContainer",false,false)[0]
		var pieces: PackedStringArray = []
		for node in area.get_child(0).get_children(): pieces.append(node.text)
		assert("\n".join(pieces)==original)
		var bar := area.get_v_scroll_bar()
		assert(bar.max_value>bar.page and bar.page>0)
		if i==1:
			var seek: HSlider = ui.panel.find_children("*","HSlider",false,false)[0]
			seek.ratio = 0.5
			await process_frame
			assert(absf(area.scroll_vertical-(bar.max_value-bar.page)/2)<2)
			await frame("middle")
		area.scroll_vertical = ceili(bar.max_value)
		await process_frame
		assert(area.scroll_vertical>0 and area.scroll_horizontal==0)
		if i==1: await frame("last")
		press("Back to top")
		assert(area.scroll_vertical==0)
		if i%2: escape()
		else: press("All licenses")
	assert(ui.model.state==state)
	assert(ui.music.muted)
	# The production Android handler intentionally ignores preview notifications.
	ui.preview = false
	ui._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	ui._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	ui.preview = true
	assert(ui.page=="options" and ui.preferences.paused and ui.music.muted)
	assert(ui.model.state==state)
	view.queue_free()
	await process_frame
	await process_frame
	print("PASS Credits: bilingual notices, offline licenses and paused navigation")
	quit()
