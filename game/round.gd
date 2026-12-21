extends RefCounted

const L = preload("res://locale.gd")

var n: int
var answer: Array
var cages: Array
var group := {}
var state: Dictionary
var selected := 0
var pencil := false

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
	selected = max(0,state["values"].find(0))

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

func snapshot() -> Array:
	return [state["values"].duplicate(),state.notes.duplicate(),selected,state.automatic.duplicate()]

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

func enter(d: int, clean: bool) -> void:
	if fixed(selected): return
	var before := snapshot()
	var v: Array = state["values"]
	if pencil and d:
		if not v[selected]:
			state.notes[selected] ^= 1 << d
			state.automatic[selected] &= ~(1 << d)
	else:
		if d and d != v[selected] and d != answer[selected]: state.errors += 1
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

func auto_notes() -> void:
	var before := snapshot()
	var masks := candidates()
	for i in n*n:
		var manual: int = state.notes[i] & ~state.automatic[i]
		state.automatic[i] = masks[i] & ~manual
		state.notes[i] = manual | masks[i]
	record(before)

func clear_notes(all_notes: bool) -> void:
	var before := snapshot()
	for i in n*n:
		state.notes[i] = 0 if all_notes else state.notes[i] & ~state.automatic[i]
		state.automatic[i] = 0
	record(before)

func explain() -> Array:
	state.hints += 1
	pencil = false
	var v: Array = state["values"]
	for i in n*n:
		if v[i] and v[i] != answer[i]:
			return [{"technique":"correct","source_cells":group[i][1],"target":i,
				"why":L.t("此格与唯一解不符。可以先擦除，再从区域条件推导。"),"result":0,"eliminate":[]}]
	if v == answer: return []
	var engine = preload("res://reasoner.gd").new(n,cages)
	var proof: Array = engine.next(v)
	if proof.is_empty() or not proof.back().result:
		# An unfinished search is not a proof. Mark any answer lookup explicitly.
		var i := v.find(0)
		proof.append({"technique":"lookup","source_cells":group[i][1],"target":i,
			"why":L.t("推理预算内未能证明下一步。继续会直接查看题库答案。"),"result":answer[i],"eliminate":[]})
	return proof
