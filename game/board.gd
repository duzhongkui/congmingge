extends Control

signal picked(index: int)
var model
var mode := 1
var skin: Dictionary
var mini := false
var preview_mode := false
var paper: Texture2D
var typeface := 0
var number_font: Font
var flash := 0.0
var lit := []
var animation: Tween

func _ready() -> void:
	number_font = get_theme_default_font()
	if skin.id in ["paper","ink","chalk","wood"] and not mini:
		paper = load("res://themes/art/"+skin.id+"_grain.webp")
	if not typeface and skin.id in ["paper","chalk"]: number_font = load("res://themes/fonts/kalam.ttf")
	if typeface:
		var variant := FontVariation.new()
		var system := SystemFont.new()
		system.font_names = PackedStringArray(["monospace","Consolas","Roboto Mono"])
		variant.base_font = number_font if typeface==1 else system
		variant.variation_embolden = 0.8 if typeface==1 else 0.0
		number_font = variant

func pulse(i: int) -> void:
	var cage: Array = model.group[i]
	lit = cage[1] if cage[1].all(func(j): return model.state["values"][j]!=0) else [i]
	if animation: animation.kill()
	animation = create_tween()
	animation.tween_method(fade,0.38,0.0,0.45)

func fade(amount: float) -> void:
	flash = amount
	queue_redraw()

var focus_step := {}
var show_removals := false

const SIDE := 648.0

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var p: Vector2 = event.position * model.n / SIDE
		picked.emit(int(p.y)*model.n + int(p.x))
		accept_event()

func _draw() -> void:
	var n: int = model.n
	var step := SIDE/n
	var dense := n>=7
	var v: Array = model.state["values"]
	var sel: int = model.selected
	var bad: Dictionary = {} if preview_mode else model.conflicts(mode)
	var ink: Color = skin.ink
	var base: Color = skin.card
	var accent: Color = skin.digit
	var bounds := Rect2(Vector2.ZERO,Vector2.ONE*SIDE)
	draw_rect(bounds,base)
	if paper: draw_texture_rect(paper,bounds,false,Color(1,1,1,0.8))

	var font := get_theme_default_font()
	for i in n*n:
		var origin := Vector2(i%n,i/n)*step
		var cage: Array = model.group[i]
		var bg := Color.TRANSPARENT
		if model.peer(i,sel): bg = skin.peer
		if cage == model.group[sel]: bg = skin.peer.lerp(skin.sel,0.35)
		if v[i] and v[i] == v[sel]: bg = skin.peer.lerp(skin.sel,0.70)
		if i == sel: bg = skin.sel
		if not focus_step.is_empty():
			bg = Color.TRANSPARENT
			if i in focus_step.source_cells: bg = skin.sel
			if i == focus_step.target: bg = base.lerp(skin.pop,0.34)
		if bad.has(i): bg = base.lerp(skin.error,0.17)
		if i in lit: bg = (base if bg.a==0 else bg).lerp(accent,flash*0.5)
		if bg.a and not preview_mode: draw_rect(Rect2(origin,Vector2.ONE*step),bg)
		if not preview_mode and i == (sel if focus_step.is_empty() else focus_step.target):
			var inset := 4 if dense else 7
			draw_rect(Rect2(origin+Vector2.ONE*inset,Vector2.ONE*(step-2*inset)),accent,false,3 if dense else 4)
		if bad.has(i):
			draw_rect(Rect2(origin+Vector2.ONE*5,Vector2.ONE*(step-10)),skin.error,false,3)
			if not dense:
				var flag := origin+Vector2(step-18,18)
				draw_circle(flag,11,skin.error)
				draw_string(get_theme_default_font(),flag+Vector2(-3,6),"!",0,-1,17,base)

		var clue: bool = i==cage[1][0] and not model.fixed(i)
		if clue:
			var fs := clampi(int(step*0.25),24,36) if preview_mode or mini else clampi(int(step*0.22),22,30)
			if dense: fs = 22 if preview_mode else 18
			while fs>16 and font.get_string_size(cage[0],0,-1,fs).x>step-(41 if bad.has(i) and not dense else 20): fs-=1
			draw_string(font,origin+(Vector2(8,fs+3) if dense else Vector2(11,fs+6)),cage[0],0,-1,fs,ink)
		if v[i]:
			draw_string(number_font,origin+Vector2(0,step*(0.79 if clue else 0.68)),str(v[i]),1,step,int(step*(0.46 if clue else 0.50)),skin.error if bad.has(i) else (ink if model.fixed(i) else accent))
		elif not preview_mode:
			var cols := 2 if n<=4 else 3
			var notes: int = model.state.notes[i] if focus_step.is_empty() else 0
			if show_removals:
				notes = focus_step.get("context",{}).get(i,0)
			for k in n:
				var removed: bool = show_removals and focus_step.target == i and k+1 in focus_step.eliminate
				if removed or notes & (2 << k):
					var pos := origin + Vector2(k%cols*step/cols,step*(0.56+0.29*(k/cols)))
					var note_size := clampi(int(step*0.21),21,33)
					if dense:
						var spacing := (step-12)/3
						note_size = int(spacing*(0.8 if clue else 0.95))
						var row_height := (step-(30 if clue else 12))/3
						pos = origin+Vector2(6+spacing*(k%3),step-9-row_height*(2-k/3))
					var width := (step-12)/3 if dense else step/cols
					draw_string(font,pos,str(k+1),1,width,note_size,skin.error if removed else skin.note)
					if removed:
						var dy := -note_size*0.35
						draw_line(pos+Vector2(3,dy),pos+Vector2(width-3,dy),skin.error,2 if dense else 3)
	for i in n*n:
		var origin := Vector2(i%n,i/n)*step
		var cage: Array = model.group[i]
		var left: bool = i%n == 0 or model.group[i-1] != cage
		var top: bool = i < n or model.group[i-n] != cage
		var thick := 4 if dense else 6
		draw_line(origin,origin+Vector2.DOWN*step,skin.line if left else skin.frame,thick if left else 2)
		draw_line(origin,origin+Vector2.RIGHT*step,skin.line if top else skin.frame,thick if top else 2)
	draw_rect(Rect2(Vector2.ZERO,Vector2.ONE*SIDE),skin.line,false,6)

