extends RefCounted

const L = preload("res://locale.gd")

var n: int
var answer: Array
var cages: Array
var group := {}
var state: Dictionary
var selected := 0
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
	state.merge({"excluded":{},"strikes":{},"premises":{}})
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
	for d in removed:
		state.premises[i*10+d] = state["values"].duplicate()
	state.excluded[i] = state.excluded.get(i,0) | mask
	state.notes[i] &= ~mask
	state.automatic[i] &= ~mask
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
				state.excluded[code/10] &= ~(1<<(code%10))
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
	return [state["values"].duplicate(),state.notes.duplicate(),selected,state.automatic.duplicate(),state.excluded.duplicate(),state.strikes.duplicate(true),state.premises.duplicate(),state.edited_notes.duplicate()]

func record(before: Array) -> void:
	if before == snapshot(): return
	state.past.append(before)
	if state.past.size() > 150: state.past.pop_front()
	state.future.clear()

func history(undo: bool) -> void:
	var src: Array = state.past if undo else state.future
	var dst: Array = state.future if undo else state.past
	if src.is_empty(): return
	dst.append(snapshot())
	var item: Array = src.pop_back()
	state["values"] = item[0]
	state.notes = item[1]
	selected = item[2]
	if item.size()>3: state.automatic = item[3]
	else: state.automatic.fill(0)
	state.excluded = item[4] if item.size()>4 else {}
	state.strikes = item[5] if item.size()>5 else {}
	state.premises = item[6] if item.size()>6 else {}
	state.edited_notes = item[7] if item.size()>7 else handwritten_cells()
	rebuild_filter()

func enter(d: int, clean: bool) -> void:
	if fixed(selected): return
	var before := snapshot()
	var v: Array = state["values"]
	if pencil and d:
		if not v[selected]:
			state.edited_notes[selected] = true
			state.notes[selected] ^= 1 << d
			state.automatic[selected] &= ~(1 << d)
			if state.excluded.has(selected): state.excluded[selected] &= ~(1<<d)
			state.premises.erase(selected*10+d)
	else:
		if d and d != v[selected] and d != answer[selected]: state.errors += 1
		if v[selected]!=d: invalidate(selected)
		if d:
			state.edited_notes.erase(selected)
		elif not v[selected] and state.notes[selected]:
			state.edited_notes[selected] = true
		v[selected] = d
		state.notes[selected] = 0
		state.automatic[selected] = 0
		if clean and d:
			for j in n*n:
				if peer(selected,j):
					state.notes[j] &= ~(1 << d)
					state.automatic[j] &= ~(1 << d)
	record(before)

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

func rebuild_filter() -> void:
	filtered.clear()
	for id in state.strikes:
		var marks: Array = state.strikes[id]
		if marks.is_empty(): continue
		var combos := combinations_for(id)
		if not combos.keys().any(func(text): return text in marks): continue
		var cells: Array = group[id][1]
		var available := {}
		for cell in cells: available[cell] = 0
		for text in combos:
			if text in marks: continue
			for row in combos[text]:
				for k in cells.size(): available[cells[k]] |= 1<<row[k]
		for cell in cells: filtered[cell] = available[cell]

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

func candidates() -> Array:
	var masks := []
	masks.resize(n*n)
	masks.fill(0)
	for cage in cages:
		var out := []
		enumerate_cage(cage,state["values"].duplicate(),0,out)
		for row in out:
			for k in row.size():
				var i: int = cage[1][k]
				if not state["values"][i]: masks[i] |= 1 << row[k]
	return masks

# Protection belongs to the cell, even after its last note was erased.
# Keep per-digit provenance separately for "Clear auto notes".
func auto_notes(rebuild:=false) -> Dictionary:
	var before := snapshot()
	var masks := candidates()
	var updated := 0
	var kept := 0
	for i in n*n:
		if state["values"][i]: continue
		var edited: bool = state.edited_notes.has(i) or (state.notes[i] & ~state.automatic[i])!=0
		if edited and not rebuild:
			kept += 1
			continue
		var bits: int = masks[i] & ~int(state.excluded.get(i,0))
		if edited or state.notes[i]!=bits: updated += 1
		state.automatic[i] = bits
		state.notes[i] = bits
	if rebuild: state.edited_notes.clear()
	record(before)
	return {"updated":updated,"kept":kept}

func clear_notes(all_notes: bool) -> void:
	var before := snapshot()
	if all_notes: state.edited_notes.clear()
	for i in n*n:
		state.notes[i] = 0 if all_notes else state.notes[i] & ~state.automatic[i]
		state.automatic[i] = 0
	record(before)

func explain(teaching:=false,limit_for_test:=false,capture:=false) -> Array:
	state.hints += 1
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
