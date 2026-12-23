extends SceneTree

const River = preload("res://themes/river_scene.gd")
const Friend = preload("res://themes/river_friend.gd")
const South = preload("res://themes/jiangnan.gd")
const STEP := 1.0/30

func _init() -> void:
	run.call_deferred()

func press(pet: Friend,point: Vector2,mouse:=false) -> void:
	var before := pet.at
	var depth := pet.dive
	var lift := pet.lift
	var event = InputEventMouseButton.new() if mouse else InputEventScreenTouch.new()
	if mouse: event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = point*pet.size/Friend.CANVAS
	pet.touch(event)
	assert(pet.at==before and pet.dive==depth and pet.lift==lift)

func tick(pet: Friend,boat: River) -> void:
	var before := pet.at
	var dive := pet.dive
	var facing := pet.facing
	pet._process(STEP)
	boat._process(STEP)
	var p := pet.at
	assert(before.distance_to(p)<19 and absf(dive-pet.dive)<0.13)
	if facing!=pet.facing: assert(pet.dive==1)
	# Bound the swimming silhouette including the hat, lifted head and fins.
	var width := lerpf(62,55,pet.afloat)
	var up := lerpf(53,47,pet.afloat)
	var swimmers := Rect2(p-Vector2(width,up),Vector2(2*width,up+lerpf(48,32,pet.afloat)))
	var craft := boat.position_on_river()
	var hull := Rect2(craft-Vector2(94,71),Vector2(188,77))
	assert(not hull.intersects(swimmers))
	assert(swimmers.position.y>=River.hull_limit(p.x,pet.month,width)-0.01)
	assert(swimmers.end.y<450)
	if pet.month==3: assert(swimmers.position.x>209)
	if pet.month==6: assert(swimmers.position.x>191)
	if pet.month==12:
		assert(swimmers.position.x>202 and swimmers.end.x<656)
		assert(swimmers.end.y<312+0.4*swimmers.position.x)
	if pet.month==7:
		assert(swimmers.position.x>240 and swimmers.end.x<612)
	if pet.captioned:
		assert(not swimmers.intersects(Rect2(33,384,340,49)))

func check(month: int,captioned: bool,night: bool) -> void:
	var state := South.sample(month,night)
	var pet := Friend.new(month,state.hour,"",night,1,captioned)
	var boat := River.new(state,1)
	pet.size = Friend.CANVAS if captioned else Vector2(624,390)
	boat.size = pet.size
	press(pet,Vector2(321,148))
	if month==3: press(pet,Vector2(147,286))
	if month==6: press(pet,Vector2(24,361))
	if month==12:
		press(pet,Vector2(138,378))
		press(pet,Vector2(708,351))
	if month==7: press(pet,Vector2(131,353))
	assert(pet.duration==0)
	# Cover a full transit including wraparound. Clicking either boat does
	# not start a swim, even if the click lands on the bottom of the hull.
	for i in 110:
		boat.time = i
		press(pet,boat.position_on_river()+Vector2(0,5),true)
		assert(pet.duration==0)
	press(pet,pet.home)
	for i in 22: tick(pet,boat)
	assert(pet.afloat>0.8)
	var points := [Vector2(14,311),Vector2(280,315),Vector2(374,429),Vector2(668,412),Vector2(345,306)]
	for point in points:
		press(pet,point,true)
		for i in 42: tick(pet,boat)
		press(pet,pet.at)
		for i in 72: tick(pet,boat)
	# Taps during strokes, while submerged, and on the way back to the rock.
	for i in 3200:
		if i%19<3: press(pet,Vector2((193*i)%720,305+(i*23)%140),i%2==0)
		if i%73==0: press(pet,pet.at)
		tick(pet,boat)
	press(pet,Vector2(300,347))
	var lifted := false
	for i in 210:
		tick(pet,boat)
		lifted = lifted or pet.lift>0.95
	assert(lifted and pet.at==pet.home and pet.afloat==0 and pet.dive==0 and pet.lift==0)
	pet.free()
	boat.free()

func run() -> void:
	for captioned in [true,false]:
		for month in range(1,14):
			for dark in [false,true]:
				check(month,captioned,dark)
	var quiet := Friend.new(12,14,"",false,0)
	quiet.size = Friend.CANVAS
	press(quiet,quiet.home)
	assert(quiet.duration==0)
	quiet.free()
	if OS.get_cmdline_user_args().has("--capture"):
		await capture()
	print("PASS River swim, moving boats, banks, tea table, captions, rapid taps and return")
	quit()

func capture() -> void:
	var view := SubViewport.new()
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	for month in [12,7,6]:
		var state := South.sample(month,month==12)
		view.size = Vector2i(624,390) if month==7 else Vector2i(720,450)
		var art := TextureRect.new()
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.size = view.size
		art.texture = load(state.texture)
		view.add_child(art)
		var boat := River.new(state,1)
		if month==6: boat.time = 79.0
		var pet := Friend.new(month,state.hour,"",state.night,1,month!=7)
		for child in [boat,pet]:
			child.size = art.size
			art.add_child(child)
			child.set_process(false)
		press(pet,Vector2(250,368) if month==12 else Vector2(273,329))
		for i in 160:
			tick(pet,boat)
			if i in [1,15,38,54,71,89,110,139]:
				await process_frame
				await RenderingServer.frame_post_draw
				var file := "res://../build/river-swim-%d-%d.png" % [month,i]
				view.get_texture().get_image().save_png(ProjectSettings.globalize_path(file))
		art.free()
	view.free()
