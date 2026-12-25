extends RefCounted

const L = preload("res://locale.gd")
const NextMove = preload("res://hints/next_move.gd")

var n: int
var answer: Array
var cages: Array
var group := {}
var state: Dictionary
# Only an intentional selection asks for a deduction about this cell.
# The opening cursor and auto-advance should still offer the easiest board move.
var hint_focus := -1
var selected := 0:
	set(cell):
		if selected!=cell: hint_focus = -1
		selected = cell
var pencil := false
# Derived only. Undo and older saves keep the original hand and auto masks.
var filtered := {}

func _init(puzzle: Array, saved: Dictionary = {}) -> void:
	answer = puzzle[0].map(func(x): return int(x))
	n = int(sqrt(answer.size()))
	cages = puzzle[1].duplicate(true)
	var initial := []
	initial.resize(n*n)
	initial.fill(0)
	for cage in cages:
		cage[1] = cage[1].map(func(x): return int(x))
		for i in cage[1]:
			group[i] = cage
			if cage[1].size() == 1:
				initial[i] = answer[i]
	state = saved
	if saved.is_empty():
		var notes := initial.duplicate()
		notes.fill(0)
		state.merge({"values":initial, "notes":notes, "past":[], "future":[],
			"time":0.0, "errors":0, "hints":0})
	# Treat notes in older saves as handwritten.
	if not state.has("automatic"):
		state.automatic = state.notes.duplicate()
		state.automatic.fill(0)
	selected = clampi(state.get("cursor",maxi(0,state["values"].find(0))),0,n*n-1)
	pencil = state.get("pencil",false)
	state.merge({"excluded":{},"strikes":{},"premises":{},"omitted":{}})
	if not state.has("edited_notes"): state.edited_notes = handwritten_cells()
	rebuild_filter()

func remember() -> void:
	state.cursor = selected
	state.pencil = pencil

func next_blank() -> int:
	# Stay in this cage, even when its next blank lies above or to the left.
	# Equal distances use the same reading order as the cross-cage fallback.
	var best := selected
	var score := 3*n*n*n
	for cell: int in group[selected][1]:
		if cell==selected or state["values"][cell]: continue
		var distance := absi(cell/n-selected/n)+absi(cell%n-selected%n)
		var rank := distance*n*n+posmod(cell-selected,n*n)
		if rank<score:
			score = rank
			best = cell
	if best!=selected: return best
	for offset in range(1,n*n):
		var cell := (selected+offset)%(n*n)
		if not state["values"][cell]: return cell
	return selected

func progress() -> String:
	var blanks := 0
	var filled := 0
	for i in n*n:
		if fixed(i): continue
		blanks += 1
		if state["values"][i]: filled += 1
	return "%d / %d" % [filled,blanks]

func dismiss(i: int,removed: Array) -> void:
	if fixed(i) or state["values"][i]: return
	var before := snapshot()
	var mask := 0
	for d in removed: mask |= 1<<d
	exclude(i,mask)
	record(before)

func exclude(i: int,mask: int) -> void:
	for d in range(1,n+1):
		if mask & (1<<d): state.premises[i*10+d] = state["values"].duplicate()
	state.excluded[i] = state.excluded.get(i,0) | mask
	state.notes[i] &= ~mask
	state.automatic[i] &= ~mask
	forget_omission(i,mask)

func forget_omission(i: int,mask: int) -> void:
	if not state.omitted.has(i): return
	state.omitted[i] &= ~mask
	if not state.omitted[i]: state.omitted.erase(i)

func wrong_values() -> Array:
	var wrong := []
	for i in n*n:
		if not fixed(i) and state["values"][i] and state["values"][i]!=answer[i]: wrong.append(i)
	return wrong

func select_cell(cell: int) -> void:
	selected = cell
	hint_focus = cell

func next_hint(linked:=true) -> Dictionary:
	return NextMove.new(self,linked).choose(wrong_values())

# One history entry for the entire proof, including edits in multiple cages.
func apply_changes(move: Dictionary,linked:=true) -> void:
	var before := snapshot()
	for id in move.get("restore",{}):
		for text in move.restore[id]: state.strikes[id].erase(text)
		if not state.strikes[id]: state.strikes.erase(id)
	if move.has("restore"): rebuild_filter()
	for i in move.changes:
		if fixed(i): continue
		var mask := 0
		for d in move.changes[i]: mask |= 1<<d
		if move.technique=="correct":
			if state["values"][i] and mask & (1<<state["values"][i]):
				invalidate(i)
				state["values"][i] = 0
			continue
		if state["values"][i]: continue
		if move.technique in ["complete_notes","review_notes"]:
			mask &= ~int(state.notes[i])
			state.notes[i] |= mask
			state.automatic[i] |= mask
			forget_omission(i,mask)
		elif move.technique=="clean_notes":
			state.notes[i] &= ~mask
			state.automatic[i] &= ~mask
		else:
			mask &= visible_notes(i,linked)
			if mask: exclude(i,mask)
	record(before)

func affected(i: int, j: int) -> bool:
	for cell in group[i][1]:
		if cell==j or peer(cell,j): return true
	return false

func invalidate(j: int) -> void:
	# A proof still holds after adding or retracting unrelated later placements.
	if state["values"][j]:
		for code in state.premises.keys():
			if state.premises[code][j]:
				var cell: int = code/10
				var bit: int = 1<<(code%10)
				state.excluded[cell] &= ~bit
				# Recheck a previous deletion on the new board before suggesting a refill.
				if not state["values"][cell]:
					state.omitted[cell] = state.omitted.get(cell,0) | bit
				state.premises.erase(code)
	for i in state.strikes.keys():
		if affected(i,j):
			state.strikes.erase(i)
			for cell in group[i][1]: filtered.erase(cell)

func peer(i: int, j: int) -> bool:
	return i != j and (i/n == j/n or i%n == j%n)

func fixed(i: int) -> bool:
	return group[i][1].size() == 1

func valid(cage: Array, v: Array) -> bool:
	var a: int = v[cage[1][0]]
	if cage[1].size() == 1:
		return a == int(cage[0])
	var b: int = v[cage[1][1]]
	var target := int(cage[0].left(-1))
	match cage[0].right(1):
		"−": return abs(a-b) == target
		"÷": return min(a,b)*target == max(a,b)
		"+":
			var total := 0
			for i in cage[1]: total += v[i]
			return total == target
		"×":
			var product := 1
			for i in cage[1]: product *= v[i]
			return product == target
	return false

func conflicts(mode: int) -> Dictionary:
	var bad := {}
	var v: Array = state["values"]
	if mode == 2: return bad
	for i in n*n:
		if not v[i]: continue
		if mode == 0 and v[i] != answer[i]: bad[i] = true
		for j in i:
			if peer(i,j) and v[j] == v[i]:
				bad[i] = true
				bad[j] = true
	for cage in cages:
		if cage[1].all(func(i): return v[i] != 0) and not valid(cage,v):
			for i in cage[1]: bad[i] = true
	return bad

# Older saves and undo entries only recorded the origin of remaining digits.
func handwritten_cells() -> Dictionary:
	var cells := {}
	for i in n*n:
		if state.notes[i] & ~state.automatic[i]: cells[i] = true
	return cells

func snapshot() -> Array:
	return [state["values"].duplicate(),state.notes.duplicate(),selected,state.automatic.duplicate(),state.excluded.duplicate(),state.strikes.duplicate(true),state.premises.duplicate(),state.edited_notes.duplicate(),state.omitted.duplicate()]

func record(before: Array) -> void:
	var after := snapshot()
	if before.size()>9: after.append(pencil)
	if before==after: return
	state.past.append(before)
	if state.past.size() > 150: state.past.pop_front()
	state.future.clear()

func history(undo: bool) -> void:
	var src: Array = state.past if undo else state.future
	var dst: Array = state.future if undo else state.past
	if src.is_empty(): return
	dst.append(snapshot()+[pencil] if src.back().size()>9 else snapshot())
	load_position(src.pop_back())

func load_position(item: Array) -> void:
	hint_focus = -1
	state["values"] = item[0]
	state.notes = item[1]
	selected = item[2]
	if item.size()>3: state.automatic = item[3]
	else: state.automatic.fill(0)
	state.excluded = item[4] if item.size()>4 else {}
	state.strikes = item[5] if item.size()>5 else {}
	state.premises = item[6] if item.size()>6 else {}
	state.edited_notes = item[7] if item.size()>7 else handwritten_cells()
	state.omitted = item[8] if item.size()>8 else {}
	if item.size()>9: pencil = item[9]
	rebuild_filter()

# Only board data travels with a checkpoint. Scores and history stay in the run.
const RECOVERY := 3

func save_slot(slot: int) -> void:
	if slot<0 or slot>RECOVERY: return
	store_position(slot,snapshot())

func store_position(slot: int,position: Array) -> void:
	if not state.has("slots"): state.slots = {}
	state.slots[slot] = {"position":position.duplicate(true)+[pencil],"time":state.time}

func restore_slot(slot: int) -> bool:
	var before := snapshot()+[pencil]
	if before==state.slots[slot].position: return false
	load_position(state.slots[slot].position.duplicate(true))
	record(before)
	remember()
	return true

func protect_notes(before: Array) -> void:
	if before[1].any(func(bits): return bits!=0) or before[7] or before[8]:
		store_position(RECOVERY,before)

# All missing numbers must be forced in both directions. Never reveal which
# cell is incorrect, and never fill from the answer array.
func last_singles() -> Dictionary:
	if n<7: return {}
	var rows := {}
	var cols := {}
	var v: Array = state["values"]
	for i in v.size():
		if v[i]:
			if v[i]!=answer[i]: return {}
			continue
		if rows.has(i/n) or cols.has(i%n): return {}
		rows[i/n] = i
		cols[i%n] = i
	# A single remaining cell is also eligible. The player may finish it with the same shortcut.
	var moves := {}
	for i in rows.values():
		var row := n*(n+1)/2
		var col := row
		for j in n:
			row -= int(v[i/n*n+j])
			col -= int(v[j*n+i%n])
		if row!=col or row!=answer[i]: return {}
		moves[i] = row
	return moves

# A single key and a swept row of keys share one undoable edit.
func toggle_notes(bits: int) -> void:
	if not bits or state["values"][selected]: return
	var before := snapshot()
	state.edited_notes[selected] = true
	var removed: int = state.notes[selected] & bits
	if removed: state.omitted[selected] = state.omitted.get(selected,0) | removed
	forget_omission(selected,bits & ~removed)
	state.notes[selected] ^= bits
	state.automatic[selected] &= ~bits
	if state.excluded.has(selected): state.excluded[selected] &= ~bits
	for d in range(1,n+1):
		if bits & (1<<d): state.premises.erase(selected*10+d)
	record(before)

func enter(d: int, clean: bool,clean_cage:=clean) -> void:
	if fixed(selected): return
	if pencil and d:
		toggle_notes(1<<d)
		return
	var before := snapshot()
	_enter_value(selected,d,clean,clean_cage)
	record(before)

# Apply one popup choice as a single edit. Keep the long-pressed cell
# selected, including when several other cells are determined.
func fill_cage(cell: int, as_notes: bool, clean: bool, clean_cage: bool) -> void:
	var options := cage_options(cell)
	var before := snapshot()
	if as_notes:
		if not options.notes: return
		for i in options.notes:
			write_auto_note(i,options.notes[i])
		state.pencil_used = true
	else:
		for i in options.forced:
			_enter_value(i,options.forced[i],clean,clean_cage)
	record(before)

func _enter_value(i: int, d: int, clean: bool, clean_cage: bool) -> void:
	var v: Array = state["values"]
	if d and d != v[i] and d != answer[i]: state.errors += 1
	if v[i]!=d: invalidate(i)
	if d:
		state.omitted.erase(i)
		state.edited_notes.erase(i)
	elif not v[i] and state.notes[i]:
		state.edited_notes[i] = true
	v[i] = d
	state.notes[i] = 0
	state.automatic[i] = 0
	if d and (clean or clean_cage):
		var cleanup := cleanup_after(i,d,clean,clean_cage)
		for removals in cleanup.values():
			for j in removals:
				state.notes[j] &= ~removals[j]
				state.automatic[j] &= ~removals[j]

# The hint preview and actual placement share this calculation. A preview never
# changes the board, even when the player decides to solve the step by hand.
func cleanup_after(cell: int,d: int,clean: bool,clean_cage: bool) -> Dictionary:
	var lines := {}
	var regions := {}
	var feasible := candidates(cell,d) if clean_cage and state.automatic.any(func(bits): return bits!=0) else []
	for j in n*n:
		if j==cell or not state.notes[j]: continue
		var repeated: int = (state.notes[j] & (1<<d)) if peer(cell,j) else 0
		if clean and repeated: lines[j] = repeated
		# A placement can be wrong. Don't blank a whole cage with no solution.
		if feasible.is_empty() or not feasible[j]: continue
		var invalid: int = state.automatic[j] & ~feasible[j] & ~repeated
		if invalid: regions[j] = invalid
	return {"lines":lines,"regions":regions}

# Enumerate legal assignments in one cage, respecting all placed row/column digits.
func enumerate_cage(cage: Array, v: Array, k: int, out: Array) -> void:
	if k == cage[1].size():
		if valid(cage,v): out.append(cage[1].map(func(j): return v[j]))
		return
	var i: int = cage[1][k]
	var old: int = v[i]
	for d in range(1,n+1):
		if old and old != d: continue
		var allowed := true
		for j in n*n:
			if peer(i,j) and v[j] == d:
				allowed = false
				break
		if allowed:
			v[i] = d
			enumerate_cage(cage,v,k+1,out)
	v[i] = old

# Keep each assignment, not just the sorted digits: the same digit can still
# be legal in one cell and ruled out in another by its row or column.
func combinations_for(i: int) -> Dictionary:
	var rows := []
	enumerate_cage(group[i],state["values"].duplicate(),0,rows)
	var by_digits := {}
	for row in rows:
		var digits: Array = row.duplicate()
		digits.sort()
		var text := ", ".join(digits.map(func(d): return str(d)))
		if not by_digits.has(text): by_digits[text] = []
		by_digits[text].append(row)
	return by_digits

# A sorted combination may allow different digits in each position.
# Aggregate the actual placements, never the digits in its display label.
func cage_masks(cells: Array, combos: Dictionary, marks: Array) -> Dictionary:
	var masks := {}
	for i in cells: masks[i] = 0
	for text in combos:
		if text in marks: continue
		for row in combos[text]:
			for k in cells.size(): masks[cells[k]] |= 1<<row[k]
	return masks

func cage_options(cell: int) -> Dictionary:
	var cells: Array = group[cell][1]
	var marks: Array = state.strikes.get(cells[0],[])
	var combos := combinations_for(cell)
	# A proven exclusion invalidates the entire placement, including the
	# positions of the other digits. Handwritten notes are not constraints.
	for text in combos.keys():
		combos[text] = combos[text].filter(func(row):
			for k in cells.size():
				if state.excluded.get(cells[k],0) & (1<<row[k]): return false
			return true)
		if not combos[text]: combos.erase(text)
	var masks := cage_masks(cells,combos,marks)
	var forced := {}
	var notes := {}
	for i in cells:
		if state["values"][i] or not masks[i]: continue
		var bits: int = masks[i]
		for digit in range(1,n+1):
			if bits==(1<<digit): forced[i] = digit
		if protected_notes(i): continue
		var allowed := auto_note_mask(i,bits,false)
		if allowed & ~int(state.notes[i]):
			# Keep existing notes hidden by a strike so restoring it still works.
			notes[i] = allowed | int(state.notes[i])
	return {"groups":combos.keys(),"marks":marks,"forced":forced,"notes":notes}

func rebuild_filter() -> void:
	filtered.clear()
	for id in state.strikes:
		var marks: Array = state.strikes[id]
		if marks.is_empty(): continue
		var combos := combinations_for(id)
		if not combos.keys().any(func(text): return text in marks): continue
		filtered.merge(cage_masks(group[id][1],combos,marks))

func visible_notes(i: int, linked:=true) -> int:
	return state.notes[i] & int(filtered.get(i,-1)) if linked else state.notes[i]

func strike(i: int,text: String) -> void:
	var before := snapshot()
	var marks: Array = state.strikes.get(i,[])
	if text.is_empty(): marks.clear()
	elif text in marks: marks.erase(text)
	else: marks.append(text)
	if marks.is_empty(): state.strikes.erase(i)
	else: state.strikes[i] = marks
	rebuild_filter()
	record(before)

func candidates(changed: int = -1,digit: int = 0) -> Array:
	var masks := []
	masks.resize(n*n)
	masks.fill(0)
	var placed: Array = state["values"].duplicate()
	if changed>=0: placed[changed] = digit
	for cage in cages:
		if changed>=0 and (not affected(cage[1][0],changed) or not cage[1].any(func(i): return state.automatic[i]!=0)): continue
		var out := []
		enumerate_cage(cage,placed,0,out)
		for row in out:
			for k in row.size():
				var i: int = cage[1][k]
				if not state["values"][i]: masks[i] |= 1 << row[k]
	return masks

# An entirely erased cell is eligible for automatic notes again.
func protected_notes(i: int) -> bool:
	return state.notes[i]!=0 and (state.edited_notes.has(i) or (state.notes[i] & ~state.automatic[i])!=0)

# Proven exclusions survive even an explicit rebuild.
func auto_note_mask(i: int, bits: int, rebuild: bool) -> int:
	bits &= ~int(state.excluded.get(i,0))
	if rebuild or not state.notes[i]: return bits
	return bits & ~int(state.omitted.get(i,0))

func write_auto_note(i: int, bits: int) -> void:
	if not state.notes[i]:
		state.edited_notes.erase(i)
		state.omitted.erase(i)
	state.notes[i] = bits
	state.automatic[i] = bits

func auto_notes(rebuild:=false) -> Dictionary:
	var before := snapshot()
	var masks := candidates()
	var updated := 0
	var kept := 0
	for i in n*n:
		if state["values"][i]: continue
		var edited := protected_notes(i)
		if edited and not rebuild:
			kept += 1
			continue
		var bits := auto_note_mask(i,masks[i],rebuild)
		if edited or state.notes[i]!=bits: updated += 1
		write_auto_note(i,bits)
	if rebuild:
		if updated: protect_notes(before)
		state.edited_notes.clear()
		state.omitted.clear()
	record(before)
	return {"updated":updated,"kept":kept}

# Explain an apparently empty cell without changing the protection rules.
# This keeps manual deletions and hint exclusions intact while allowing the UI
# to tell the player why a candidate is not visible.
func note_gaps() -> Dictionary:
	var out := {"protected":0,"excluded":0,"linked":0,"empty":0}
	for i in n*n:
		if state["values"][i]: continue
		if protected_notes(i): continue
		if state.excluded.has(i) and state.excluded[i]:
			out.excluded += 1
		elif state.notes[i] and visible_notes(i,true)==0:
			out.linked += 1
		elif state.notes[i]==0:
			out.empty += 1
	return out

func clear_notes(all_notes: bool) -> void:
	var before := snapshot()
	if all_notes:
		protect_notes(before)
		state.edited_notes.clear()
		state.omitted.clear()
	for i in n*n:
		state.notes[i] = 0 if all_notes else state.notes[i] & ~state.automatic[i]
		state.automatic[i] = 0
	record(before)

func explain(teaching:=false,limit_for_test:=false,capture:=false) -> Array:
	var v: Array = state["values"]
	for i in n*n:
		if v[i] and v[i] != answer[i]:
			return [{"technique":"correct","source_cells":group[i][1],"target":i,
				"why":L.t("此格与唯一解不符。可以先擦除，再从区域条件推导。"),"result":0,"eliminate":[]}]
	if v == answer: return []
	var engine = preload("res://reasoner.gd").new(n,cages)
	engine.teaching = teaching or capture
	engine.prefer_short = teaching
	var proof: Array = [] if limit_for_test else engine.next(v)
	if proof.is_empty() or not proof.back().result:
		# An unfinished search is not a proof. Mark any answer lookup explicitly.
		var i := v.find(0)
		proof.append({"technique":"lookup","source_cells":group[i][1],"target":i,
			"why":L.t("推理预算内未能证明下一步。继续会直接查看题库答案。"),"result":answer[i],"eliminate":[]})
	return proof
