extends SceneTree

# Exercise the live, player-facing solver, without an intentional cell focus.
# Record proposed edits before applying them. An independent program checks
# every digit against its own unique solution.
const Board = preload("res://round.gd")

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var ids = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var bank = JSON.parse_string(FileAccess.get_file_as_string("res://bank.json"))
	var file := FileAccess.open(args[1],FileAccess.WRITE)
	for id in ids:
		var parts: PackedStringArray = id.split("/")
		var m := Board.new(bank[parts[0]][int(parts[1])])
		m.auto_notes()
		var moves := []
		var values: Array = m.state["values"]
		while values.has(0) and moves.size()<m.n*m.n*(m.n+1):
			m.selected = values.find(0)
			m.hint_focus = -1
			var s := m.next_hint()
			if not s or s.technique=="stalled": break
			moves.append([s.technique,s.target,s.result,s.changes,s.get("choices",[]).size(),
				s.source_cells.size(),s.get("trials",0),s.has("bounds"),s.has("bridge")])
			if s.technique=="correct": break
			if s.result:
				m.selected = s.target
				m.enter(s.result,true)
			else: m.apply_changes(s)
		file.store_line(JSON.stringify([id,moves,not values.has(0)]))
	file.close()
	print("PASS paths ",ids.size())
	quit()
