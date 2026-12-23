extends Control

# The digit row is continuous in pencil mode. Keep the draft out of the
# round until release so autosaves never capture half a gesture.
var h
var cell := -1
var first := 0
var last := 0
var touched := 0
var original := 0

func _init(host) -> void:
	h = host
	name = "NoteStrip"

func reset() -> void:
	cell = -1
	touched = 0
	h.board.draft_notes = -1

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if cell<0: return
		if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			cancel()
		else: preview(event.position)
		accept_event()
		return
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT: return
	accept_event()
	if event.canceled:
		cancel()
	elif event.pressed:
		cell = h.model.selected
		original = h.model.visible_notes(cell,h.data.link_notes)
		first = digit_at(event.position.x)
		last = first
		touched = 0
		preview(event.position)
	elif cell>=0:
		preview(event.position)
		var draft: int = h.board.draft_notes
		reset()
		if draft<0: h.refresh()
		elif draft==original: h.input_digit(first)
		else: h.commit_notes(original ^ draft)

func digit_at(x: float) -> int:
	return clampi(floori(x*h.model.n/size.x)+1,1,h.model.n)

func cancel() -> void:
	reset()
	h.refresh()

func preview(at: Vector2) -> void:
	if cell!=h.model.selected or not Rect2(Vector2.ZERO,size).grow(14).has_point(at):
		h.board.draft_notes = -1
	else:
		var digit := digit_at(at.x)
		# A fast drag can jump over multiple keys between two touch events.
		for d in range(mini(last,digit),maxi(last,digit)+1): touched |= 1<<d
		last = digit
		var allowed: int = h.model.filtered.get(cell,-1) if h.data.link_notes else -1
		if h.model.state["values"][cell] or not (allowed & (1<<first)):
			h.board.draft_notes = original
		elif original & (1<<first): h.board.draft_notes = original & ~touched
		else: h.board.draft_notes = original | (touched & allowed)
	h.paint_digits()
	h.board.queue_redraw()
