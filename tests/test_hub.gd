extends SceneTree

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var ui = preload("res://main.tscn").instantiate()
	ui.preview = true
	root.add_child(ui)
	await process_frame
	var hub = ui.hub
	hub.profile()
	await process_frame
	hub.levels()
	hub.rules()
	hub.wardrobe()
	hub.tasks()
	hub.history()
	hub.calendar("2028-02")
	hub.p.months = {"2026-01":31,"2026-03":14,"2026-02":7,"2026-04":21}
	hub.cups()
	await process_frame
	for a in ui.growth.catalog:
		hub.detail(a,false)
		hub.p.earned[a.id]="2026-01-01"
		hub.detail(a,false)
	for i in 10:
		hub.select_tab(i)
		await process_frame
	ui.guide()
	ui.lesson()
	await process_frame
	print("PASS hub")
	quit()
