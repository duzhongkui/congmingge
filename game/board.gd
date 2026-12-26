extends Control

signal picked(index: int)
signal region_hold(index: int)
signal selection_preview

const HOLD_MS := 500
const HOLD_DISTANCE := 16.0
const MOUSE := -1
var model
var prefs := {}
var slide_select := false
var drag_cell := -1
var did_slide := false
var draft_notes := -1
var pointer := MOUSE
var hold_origin := Vector2.ZERO
var hold_deadline := 0
var region_visible := false
var mode := 1
var skin: Dictionary
var mini := false
var preview_mode := false
var typeface := 0
var number_font: Font
var note_font: Font = preload("res://themes/fonts/outfit.ttf")
var note_changes := {}
var note_phase := 1.0
var note_tween: Tween

func animate_notes(previous: Dictionary,moving: bool) -> void:
	if note_tween: note_tween.kill()
	note_changes.clear()
	for i in previous:
		var changed: int = previous[i]^model.visible_notes(i,prefs.get("link_notes",true))
		if changed: note_changes[i] = changed
	note_phase = 1.0
	if moving and note_changes:
		note_phase = 0.0
		note_tween = create_tween()
		note_tween.tween_method(func(t: float):
			note_phase = t
			queue_redraw(),0.0,1.0,0.28)
	queue_redraw()

var wave := -1.0
var waves_from := -1
var landing := 0.0
var trail := false
var glow := false
var flash := 0.0
var lit := []
var animation: Tween

func _ready() -> void:
	set_process(false)
	number_font = get_theme_default_font()
	if typeface==1:
		var variant := FontVariation.new()
		variant.base_font = number_font
		variant.variation_embolden = 0.8
		number_font = variant
	elif typeface==2: number_font = preload("res://themes/fonts/spacemono.ttf")
	elif typeface==3: number_font = preload("res://themes/fonts/fredoka.ttf")

func pulse(i: int,whole:=false) -> void:
	var cage: Array = model.group[i]
	lit = cage[1] if whole or cage[1].all(func(j): return model.state["values"][j]!=0) else [i]
	if animation: animation.kill()
	animation = create_tween()
	animation.tween_method(fade,0.38*prefs.get("effects_strength",1.0),0.0,0.45)

func fade(amount: float) -> void:
	flash = amount
	queue_redraw()

var focus_step := {}
var show_removals := false
var coordinates := false
var differences := {}
var dim_unchanged := false
var coordinate_links: Array[int] = []
var named_axes: Array[int] = []
var pointed := -1
var point_strength := 0.0
var pointing: Tween
var reveal := 1.0
var demonstration: Tween
var hint_motion := false

const SIDE := 648.0

func show_hint_marks(moving: bool) -> void:
	hint_motion = moving
	if not moving or focus_step.is_empty(): return
	reveal = 0.0
	demonstration = create_tween()
	demonstration.tween_method(func(t: float):
		reveal = t
		queue_redraw(),0.0,1.0,0.46)

func finish_marks() -> void:
	if demonstration: demonstration.kill()
	reveal = 1.0
	queue_redraw()

func point_to(i: int) -> void:
	if not coordinates or i<0 or i>=model.n*model.n: return
	finish_marks()
	if pointing: pointing.kill()
	pointed = i
	point_strength = 1.0
	pointing = create_tween()
	pointing.tween_interval(.24 if hint_motion else .85)
	if hint_motion:
		pointing.tween_method(func(t: float):
			point_strength = t
			queue_redraw(),1.0,0.0,.64)
	pointing.tween_callback(func():
		pointed = -1
		point_strength = 0.0
		queue_redraw())

func draw_axes(n: int, step: float, ink: Color, base: Color) -> void:
	var target: int = focus_step.get("target",-1)
	var active := pointed if pointed>=0 else target
	var accent: Color = skin.digit.lerp(ink,.27)
	for axis in 2:
		for k in n:
			var center := (k+.5)*step
			var at := Vector2(center,-23) if axis==0 else Vector2(-23,center)
			var label := String.chr(65+k) if axis==0 else str(k+1)
			var strong := active>=0 and (active%n if axis==0 else active/n)==k
			var linked := (k if axis==0 else n+k) in named_axes
			for i in coordinate_links:
				if (i%n if axis==0 else i/n)==k:
					linked = true
					break
			if strong or linked:
				draw_circle(at,16,accent if strong else base.lerp(accent,.13),true,-1,true)
			var color := base if strong else (accent if linked else ink.lerp(base,.28))
			draw_string(note_font,at+Vector2(-19,8),label,HORIZONTAL_ALIGNMENT_CENTER,38,23,color)

# A drag is just a preview until release. A successful hold consumes that
# gesture immediately, even when the popup captures the eventual release.
func active_cell() -> int:
	return drag_cell if drag_cell>=0 else model.selected

func _gui_input(event: InputEvent) -> void:
	var touch := event is InputEventScreenTouch or event is InputEventScreenDrag
	if not touch and not event is InputEventMouse: return
	if event.device==InputEvent.DEVICE_ID_EMULATION: return
	var id: int = event.index if touch else MOUSE
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT: return
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if drag_cell<0 or pointer!=id: return
		if not touch and not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			cancel_drag()
		else:
			track_cell(event.position)
	elif coordinates:
		if event.pressed: finish_marks()
	elif event.pressed:
		if drag_cell>=0: return
		pointer = id
		did_slide = false
		hold_origin = event.position
		track_cell(event.position)
		if not slide_select:
			finish_pick()
		elif drag_cell>=0 and prefs.get("combo_bubble",true) and region_hold.has_connections():
			hold_deadline = Time.get_ticks_msec()+HOLD_MS
			set_process(true)
	elif drag_cell>=0 and pointer==id:
		if event.canceled:
			cancel_drag()
		else:
			track_cell(event.position)
			finish_pick()
	accept_event()

func _process(_delta: float) -> void:
	if Time.get_ticks_msec()<hold_deadline: return
	var cell := drag_cell
	set_process(false)
	drag_cell = -1
	if cell>=0: region_hold.emit(cell)
	queue_redraw()

func cancel_drag() -> void:
	set_process(false)
	drag_cell = -1
	did_slide = false
	selection_preview.emit()
	queue_redraw()

func track_cell(at: Vector2) -> void:
	if at.distance_to(hold_origin)>HOLD_DISTANCE: set_process(false)
	if not Rect2(Vector2.ZERO,Vector2.ONE*SIDE).has_point(at): return
	var p: Vector2 = at*model.n/SIDE
	var cell: int = int(p.y)*model.n+int(p.x)
	if drag_cell==cell: return
	if drag_cell>=0:
		did_slide = true
		set_process(false)
	drag_cell = cell
	selection_preview.emit()
	queue_redraw()

func finish_pick() -> void:
	set_process(false)
	var cell := drag_cell
	drag_cell = -1
	if cell>=0: picked.emit(cell)
	did_slide = false
	queue_redraw()

# Hint marks never feed the player's notes or the undo stack.
func display_notes(i: int) -> int:
	var bits: int = model.visible_notes(i,prefs.get("link_notes",true))
	if focus_step.is_empty(): return bits
	if focus_step.get("live",false):
		for d in focus_step.get("additions",{}).get(i,[]): bits |= 1<<d
		return bits
	if i in focus_step.get("note_cells",[]) or (show_removals and i==focus_step.target and focus_step.eliminate):
		bits |= int(focus_step.get("context",{}).get(i,0))
	for digit in focus_step.get("focus_digits",{}).get(i,[]): bits |= 1<<int(digit)
	return bits

func _draw() -> void:
	var n: int = model.n
	var step := SIDE/n
	var dense := n>=7
	var v: Array = model.state["values"]
	var sel := active_cell()
	var trial: bool = focus_step.get("trial",false)
	var bad: Dictionary = {} if preview_mode or coordinates else model.conflicts(mode)
	var ink: Color = skin.ink
	var base: Color = skin.card
	var accent: Color = skin.digit
	var style: int = prefs.get("debug_grid",2) if not preview_mode else 0
	var highlight := style==2 and focus_step.is_empty() and not mini and not coordinates
	var stronger: bool = glow or prefs.get("debug_frame",false)
	var bounds := Rect2(Vector2.ZERO,Vector2.ONE*SIDE)
	draw_rect(bounds,base)
	if coordinates: draw_axes(n,step,ink,base)

	var font := get_theme_default_font()
	for i in n*n:
		var origin := Vector2(i%n,i/n)*step
		var cage: Array = model.group[i]
		var bg := Color.TRANSPARENT
		var same: bool = cage==model.group[sel]
		if prefs.get("peers",false) and model.peer(i,sel): bg = base.lerp(skin.peer,0.8)
		if region_visible and same: bg = skin.peer
		if style==3:
			var tint: Color = [accent,skin.pop,ink][cage[1][0]%3]
			if bg.a==0: bg = base.lerp(tint,0.045+0.04*(cage[1][0]%2))
		if highlight and same: bg = base.lerp(accent,0.075)
		if i == sel: bg = skin.sel.lerp(accent,.15) if stronger else skin.sel
		if coordinates: bg = Color.TRANSPARENT
		if differences.has(i):
			var tint: Color = [skin.digit,skin.pop,skin.error][differences[i]]
			bg = base.lerp(tint,0.24)
		if not focus_step.is_empty():
			bg = Color.TRANSPARENT
			var contrast := .65 if skin.dark else 1.0
			if i in focus_step.source_cells: bg = base.lerp(Color("65cf91" if focus_step.get("live",false) else "78bfff"),0.38*contrast)
			if i in focus_step.get("confirmed",[]): bg = base.lerp(Color("5fcf8f"),0.42*contrast)
			if i == focus_step.target: bg = base.lerp(Color("ffbf39"),0.51*contrast)
			if focus_step.has("cut") and not trial:
				if focus_step.cut.has(i) or i in focus_step.conflict: bg = base.lerp(skin.error,0.10)
				if focus_step.additions.has(i): bg = base.lerp(Color("5ea8ff"),0.14)
		if i in focus_step.get("conflict",[]):
			var pulse := 0.16*smoothstep(.2,.8,reveal)
			if trial: pulse += 0.18*sin(PI*reveal)+0.05
			bg = base.lerp(skin.error,pulse)
		if i==pointed: bg = (base if bg.a==0 else bg).lerp(accent,.34*point_strength)
		var light := 0.0
		if wave>=0 and waves_from>=0:
			var dist: int = i/n if skin.id=="handheld" else absi(i/n-waves_from/n)+absi(i%n-waves_from%n)
			var max_dist: int = n-1 if skin.id=="handheld" else maxi(waves_from/n,n-1-waves_from/n)+maxi(waves_from%n,n-1-waves_from%n)
			light = maxf(0,1.0-absf(wave*(max_dist+2.0)-dist-1.0)/1.6)
			if light: draw_rect(Rect2(origin,Vector2.ONE*step),base.lerp(Color("93dcff" if skin.id=="orbit" else "ffce65"),light*0.58))
		if i in lit and i!=sel: bg = (base if bg.a==0 else bg).lerp(accent,flash*0.5)
		if preview_mode and skin.has("fixed_bg") and model.fixed(i):
			draw_rect(Rect2(origin,Vector2.ONE*step),skin.fixed_bg)
		if bg.a and not preview_mode: draw_rect(Rect2(origin,Vector2.ONE*step),bg)
		var conflict: bool = i in focus_step.get("conflict",[])
		if i in focus_step.get("confirmed",[]) and not (focus_step.get("ghost",{}).has(i) and model.visible_notes(i,prefs.get("link_notes",true))):
			var mark := origin+Vector2(step-20,15)
			draw_polyline([mark+Vector2(-6,0),mark+Vector2(-2,5),mark+Vector2(7,-5)],Color("128555"),3,true)
		if bad.has(i) or (conflict and v[i]):
			draw_line(origin+Vector2(step*0.34,step*0.87),origin+Vector2(step*0.66,step*0.87),skin.error,3.0,true)

		var clue: bool = i==cage[1][0] and not model.fixed(i)
		var ghost: bool = focus_step.get("ghost",{}).has(i)
		var written: int = model.visible_notes(i,prefs.get("link_notes",true)) if not v[i] and not preview_mode else 0
		if i==model.selected and draft_notes>=0: written = draft_notes
		var badge: bool = ghost and written!=0
		var radius := clampf(step*.115,9,17)
		var emphasize: bool = same and not preview_mode and not coordinates and focus_step.is_empty()
		if clue:
			var fs := clampi(roundi(step*0.23),18,31)
			if preview_mode or mini: fs = clampi(roundi(step*0.26),21,36)
			var margin := 6 if dense else 9
			while fs>13 and font.get_string_size(cage[0],0,-1,fs).x>step-2*margin-(2*radius if badge else 0.0): fs-=1
			draw_string(font,origin+Vector2(margin,fs+(2 if dense else 5)),cage[0],0,-1,fs,ink if emphasize else skin.get("clue",ink))
		if badge:
			# Keep the pencil marks legible even on a cell used for a trial digit.
			var origin_badge := origin+Vector2(step-radius-5,radius+4)
			var assumed: bool = i==focus_step.get("assume",-1)
			var fill: Color = Color("ad5813") if assumed else accent
			if not conflict or trial: draw_circle(origin_badge,radius,skin.error if conflict else fill,true,-1,true)
			var tint: Color = Color.WHITE if assumed else base
			if conflict: tint = Color.WHITE if trial else skin.error
			draw_string(number_font,origin_badge+Vector2(-radius,radius*.53),str(focus_step.ghost[i]),1,2*radius,int(radius*1.6),tint)
		if focus_step.get("live",false) and i==focus_step.target and focus_step.get("result",0) and not v[i] and not (written & (1<<focus_step.result)):
			draw_string(number_font,origin+Vector2(0,step*0.75),str(focus_step.result),1,step,int(step*0.47),accent)
		elif ghost and not badge and not v[i]:
			var assumed: bool = i==focus_step.get("assume",-1)
			if assumed:
				var box := Rect2(origin+Vector2.ONE*9,Vector2.ONE*(step-18))
				var points := [box.position,box.position+Vector2.RIGHT*box.size.x,box.end,box.position+Vector2.DOWN*box.size.y]
				for edge in 4: draw_dashed_line(points[edge],points[(edge+1)%4],Color("ad5813"),3,7)
				if not dense and not clue: draw_string(font,origin+Vector2(0,27),preload("res://locale.gd").t("假设"),1,step,17,ink)
			var alpha := smoothstep(0.0 if assumed else .18,.65,reveal)
			var tint := Color(ink,.72*alpha) if assumed else Color(accent,alpha)
			draw_string(number_font,origin+Vector2(0,step*0.76),str(focus_step.ghost[i]),1,step,int(step*0.41),skin.error if conflict else tint)
		elif v[i]:
			var paint: Color = skin.error if bad.has(i) or conflict else (ink if model.fixed(i) else accent)
			var bump := (landing if i==waves_from else 0.0)+0.14*light
			if bump>0:
				var center := origin+Vector2(step*0.5,step*0.58)
				draw_set_transform(-center*bump,0,Vector2.ONE*(1+bump))
			draw_string(number_font,origin+Vector2(0,step*0.75),str(v[i]),1,step,int(step*0.47),paint)
			if bump>0: draw_set_transform(Vector2.ZERO)
		elif not preview_mode:
			var cols := 2 if n<=4 else 3
			var notes := display_notes(i) if coordinates else written
			var changed: int = note_changes.get(i,0) if note_phase<1 else 0
			var marked: Array = focus_step.get("focus_digits",{}).get(i,[])
			for k in n:
				var removed: bool = show_removals and focus_step.target == i and k+1 in focus_step.eliminate
				if focus_step.has("cut"): removed = k+1 in focus_step.cut.get(i,[])
				if trial and not written & (2<<k): removed = false
				if removed or (notes|changed) & (2 << k):
					var width := (step-10)/cols
					var top := (23.0 if n==9 else 25.0) if dense else step*0.33
					var row_height := (step-top-4.0)/(3 if dense else 2)
					var pos := origin+Vector2(5+width*(k%cols),top+row_height*(k/cols+0.81))
					var note_size := mini(floori(row_height*1.16),roundi(clampf(step*0.187,16,31)*prefs.get("note_scale",1.0)))
					if prefs.get("debug_classic",false):
						row_height = (step-(30 if clue else 12))/3
						if dense: pos.y = origin.y+step-9-row_height*(2-k/3)
						note_size = int(width*(0.8 if clue else 0.95)) if dense else clampi(int(step*0.21),21,33)
					var color: Color = skin.note.lerp(ink,0.26 if emphasize else 0.0)
					if coordinates and not (written & (2<<k)): color = accent
					if changed & (2<<k):
						if notes & (2<<k): color = Color("12904d").lerp(color,note_phase)
						else: color = Color(skin.error,1.0-smoothstep(0.32,1.0,note_phase))
					if k+1 in focus_step.get("additions",{}).get(i,[]):
						color = Color("8bcdff" if skin.dark else "095ab5")
						var line := pos+Vector2(2,note_size*.12)
						draw_dashed_line(line,line+Vector2.RIGHT*(width-4),color,1.7,3.0)
					elif k+1 in marked and i==focus_step.target and k+1 in focus_step.get("to_exclude",[]):
						color = skin.error
						draw_circle(pos+Vector2(width*0.5,-note_size*0.34),note_size*0.54,color,false,1.6,true)
					elif k+1 in marked and not removed:
						draw_circle(pos+Vector2(width*0.5,-note_size*0.34),note_size*0.53,accent)
						color = base
					draw_string(note_font,pos,str(k+1),1,width,note_size,skin.error if removed else color)
					if removed:
						var dy := -note_size*0.35
						var strike := smoothstep(.35,1.0,reveal)
						draw_line(pos+Vector2(3,dy),pos+Vector2(3+(width-6)*strike,dy),skin.error,2 if dense else 3)
		if trial and not ghost and not conflict and i!=pointed and i not in focus_step.source_cells:
			draw_rect(Rect2(origin,Vector2.ONE*step),Color(base,0.26))
		if dim_unchanged and not differences.has(i): draw_rect(Rect2(origin,Vector2.ONE*step),Color(base,0.77))
	var smooth: bool = style!=0 or skin.get("antialias_grid",false)
	var strength: float = prefs.get("line_scale",1.0)
	var thick := (3.7 if dense else 4.7)*strength
	var thin := 1.45*strength
	var boundary: Color = skin.line
	var grid: Color = skin.frame
	if style:
		thick = (1.65 if style==3 else 2.5)*strength
		thin = 1.0*strength
		boundary = boundary.lerp(base,0.31 if style==3 else 0.12)
		grid = grid.lerp(base,0.16)
	# The selection is a solid fill. Cage boundaries never change on selection.
	for i in n*n:
		var origin := Vector2(i%n,i/n)*step
		var cage: Array = model.group[i]
		var left: bool = i%n == 0 or model.group[i-1] != cage
		var top: bool = i < n or model.group[i-n] != cage
		if i%n:
			draw_line(origin,origin+Vector2.DOWN*step,boundary if left else grid,thick if left else thin,smooth)
		if i>=n:
			draw_line(origin,origin+Vector2.RIGHT*step,boundary if top else grid,thick if top else thin,smooth)
	draw_rect(bounds,boundary,false,2.6*strength if style else thick,smooth)
	if trail and flash>0.0:
		var f := clampf(1.0-flash/maxf(0.01,0.38*prefs.get("effects_strength",1.0)),0,1)
		for i in lit:
			if i==sel: continue
			var center := (Vector2(i%n,i/n)+Vector2.ONE*0.5)*step
			for j in 6:
				var pt := center+Vector2.from_angle(TAU*j/6+f*0.37)*step*(0.24+0.24*f)
				var side := step*(0.18-0.07*f)
				var ink_star := Color("ffb628") if j%2==0 else accent
				draw_texture_rect(preload("res://themes/insignia/sparkle.svg"),Rect2(pt-Vector2.ONE*side/2,Vector2.ONE*side),false,Color(ink_star,1.0-f))
