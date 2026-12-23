extends "res://reasoner.gd"
## Live hints work from one snapshot. The lesson/ranking solver retains its full trace.
## Every domain is a superset of the legal digits. Unwritten notes are not evidence.
var base := []
var visible := []
var line_masks := []
var pending := {}
var order := []
var linked := true
var model

func _init(board,link: bool) -> void:
	super(board.n,board.cages)
	model = board
	linked = link
	values = model.state["values"]
	teaching = true
	prefer_short = true
	options.resize(cages.size())
	for i in values.size():
		var bits := full
		for j in peers[i]: bits &= ~(1<<values[j])
		line_masks.append(bits)
		masks.append(1<<values[i] if values[i] else bits)
		visible.append(model.visible_notes(i,linked))
		if not values[i]: order.append(i)
	for g in cages.size():
		options[g] = allowed(g,masks)
		var bits := project(g,options[g])
		for k in bits.size(): masks[cages[g][1][k]] = bits[k]
	base = masks.duplicate()
	order.sort_custom(func(a,b):
		var pa := priority(a)
		var pb := priority(b)
		return pa<pb if pa!=pb else a<b)

func priority(i: int) -> int:
	var focus: int = model.selected
	if i==focus: return 0
	if owner[i]==owner[focus]: return 1
	if i in peers[focus]: return 2
	return 3

func record_move(kind: String,targets: Dictionary) -> Dictionary:
	var i: int = targets.keys()[0]
	return {"technique":kind,"target":i,"source_cells":[],"result":0,"eliminate":[],
		"remaining":[],"why":"","context":{},"changes":targets,"live":true}

func mistakes(wrong: Array) -> Dictionary:
	var changes := {}
	var reasons := {}
	var sources := []
	var clean := values.duplicate()
	for i in wrong: clean[i] = 0
	var domain := []
	for d in clean: domain.append(1<<d if d else full)
	budget = 100
	for i in wrong:
		var d: int = values[i]
		changes[i] = [d]
		var line: Array = peers[i].filter(func(j): return clean[j]==d)
		if line:
			reasons[i] = {"peer":line[0]}
			sources.append(line[0])
			continue
		var trial := domain.duplicate()
		trial[i] = 1<<d
		if allowed(owner[i],trial).is_empty():
			reasons[i] = {"cage":model.group[i][0]}
		else:
			var why := probe(trial,6) if budget>0 else ""
			reasons[i] = {"failure":why}
	var move := record_move("correct",changes)
	move.reasons = reasons
	move.source_cells = sources
	return move

func bad_notes() -> Dictionary:
	var changes := {}
	var reasons := {}
	var sources := []
	for i in order:
		var invalid: int = visible[i] & ~base[i]
		if not invalid: continue
		changes[i] = digits[invalid]
		reasons[i] = {}
		for d in changes[i]:
			var conflicts_here: Array = peers[i].filter(func(j): return values[j]==d)
			if conflicts_here:
				reasons[i][d] = conflicts_here[0]
				if conflicts_here[0] not in sources: sources.append(conflicts_here[0])
			else: reasons[i][d] = -1
	if not changes: return {}
	var move := record_move("clean_notes",changes)
	move.reasons = reasons
	move.source_cells = sources
	return move

# Only explicitly crossed-out notes are tested. Never treat a partial handwritten
# list as a proof, and never use another unverified deletion to justify this one.
func verified_masks() -> Array:
	var state: Dictionary = model.state
	for i in order:
		masks[i] &= ~int(state.excluded.get(i,0))
	teaching = false
	budget = 240
	for i in order:
		var erased: int = state.omitted.get(i,0)
		if linked: erased |= ~int(model.filtered.get(i,-1))
		erased &= masks[i]
		for d in digits[erased]:
			var trial := masks.duplicate()
			trial[i] = 1<<d
			if budget>0 and not probe(trial,6).is_empty():
				masks[i] &= ~(1<<d)
			else:
				pending[i] = int(pending.get(i,0)) | (1<<d)
	teaching = true
	return masks

func missing_notes() -> Dictionary:
	var changes := {}
	for i in order:
		var missing: int = masks[i] & ~visible[i] & ~int(pending.get(i,0))
		if missing: changes[i] = digits[missing]
	if changes.is_empty(): return {}
	var move := record_move("complete_notes",changes)
	for i in changes: move.context[i] = masks[i]
	move.source_cells = cages[owner[move.target]][1]
	return move

func only_position(i: int,u: int,d: int) -> Dictionary:
	var move := step("hidden_single",1,units[u],i,1<<d,"",d,[],u)
	var evidence := {}
	for j in units[u]:
		if j==i or values[j]: continue
		var taken: Array = peers[j].filter(func(k): return values[k]==d)
		if taken: evidence[j] = taken[0]
		elif not (base[j] & (1<<d)): evidence[j] = -1
		else: evidence[j] = -2
	move.evidence = evidence
	return move

# A written singleton is only decisive if the board also proves it.
# Prefer a cage with one gap, which the player can check in one calculation.
func obvious_single() -> Dictionary:
	var first := -1
	for i in order:
		if visible[i]!=masks[i] or digits[masks[i]].size()!=1: continue
		if first<0: first = i
		var cells: Array = cages[owner[i]][1]
		if cells.all(func(j): return i==j or values[j]!=0):
			return step("single",1,cells,i,masks[i],"",digits[masks[i]][0])
		if i==model.hint_focus: break
	if first<0: return {}
	return step("single",1,[first],first,masks[first],"",digits[masks[first]][0])

func direct(focus:=-1) -> Dictionary:
	var unit_counts := []
	for line in units:
		var seen := 0
		var repeat := 0
		for j in line:
			repeat |= seen & masks[j]
			seen |= masks[j]
		unit_counts.append(seen & ~repeat)
	for i in order:
		if focus>=0 and i!=focus: continue
		if digits[masks[i]].size()==1:
			var d: int = digits[masks[i]][0]
			if visible[i]==masks[i] or base[i]!=masks[i]:
				return step("single",1,[i],i,masks[i],"",d)
			if digits[line_masks[i]].size()==1:
				var used: Array = peers[i].filter(func(j): return values[j]!=0)
				return step("line_single",0,used,i,masks[i],"",d)
			var g: int = owner[i]
			var move := step("cage_single",0,cages[g][1],i,masks[i],"",d)
			for j in cages[g][1]:
				if not values[j]: move.context[j] = line_masks[j]
			return move
		for u in [i/n,n+i%n]:
			var bits: int = unit_counts[u] & masks[i]
			if bits:
				var d: int = digits[bits][0]
				return only_position(i,u,d)
	return {}

# Gather only the consequences of the selected reason, using the domains as
# they were BEFORE the first elimination. No propagation or fills in this batch.
func group_changes(s: Dictionary, before: Array) -> Dictionary:
	var keep := {}
	match s.technique:
		"naked_2","naked_3","hidden_2","hidden_3","lock":
			var reserved := 0
			for d in s.reserved: reserved |= 1<<d
			var hidden: bool = s.technique.begins_with("hidden_")
			for i in units[s.unit]:
				if (i in s.source_cells)==hidden: keep[i] = reserved if hidden else ~reserved
		"propagation":
			var g: int = owner[s.target]
			var bits := project(g,options[g])
			for k in bits.size(): keep[cages[g][1][k]] = bits[k]
		"sum":
			var total := n*(n+1)/2
			var rest := []
			var used := []
			for i in units[s.unit]:
				var g: int = owner[i]
				if g in used: continue
				if cages[g][0].ends_with("+") and cages[g][1].all(func(j): return j in units[s.unit]):
					used.append(g)
					total -= int(cages[g][0].left(-1))
				elif values[i]: total -= values[i]
				else: rest.append(i)
			for i in rest: keep[i] = 0
			sum_options(rest,0,total,0,[],before,keep)
		"joint":
			for i in s.source_cells: keep[i] = 0
			for left in s.left_rows:
				for right in s.right_rows:
					if s.links.any(func(pair): return left[pair[0]]==right[pair[1]]): continue
					for k in left.size(): keep[s.left[k]] |= 1<<left[k]
					for k in right.size(): keep[s.right[k]] |= 1<<right[k]
		_:
			keep[s.target] = masks[s.target]
	var changes := {}
	for i in keep:
		if values[i]: continue
		var removed: int = before[i] & ~keep[i] & visible[i]
		if removed: changes[i] = digits[removed]
	return changes

func sum_options(rest: Array,k: int,total: int,used: int,row: Array,before: Array,keep: Dictionary) -> void:
	if k==rest.size():
		if total==0:
			for j in row.size(): keep[rest[j]] |= 1<<row[j]
		return
	for d in digits[before[rest[k]] & ~used]:
		if d<=total: sum_options(rest,k+1,total-d,used | (1<<d),row+[d],before,keep)

# Restore a strike only if no other combination can supply the required
# digit. A failed or unfinished search must not undo the player's other marks.
func required_combo(i: int,d: int) -> String:
	var cells: Array = model.group[i][1]
	var id: int = cells[0]
	var combos: Dictionary = model.combinations_for(id)
	var pos := cells.find(i)
	var found := ""
	for text in model.state.strikes.get(id,[]):
		for row in combos.get(text,[]):
			if row[pos]!=d: continue
			var trial := masks.duplicate()
			var fits := true
			for k in cells.size():
				trial[cells[k]] &= 1<<row[k]
				if not trial[cells[k]]:
					fits = false
					break
			if not fits or (budget>0 and probe(trial,6)): continue
			if found: return ""
			found = text
			break
	return found

func review_pending() -> Dictionary:
	var changes := {}
	var restore := {}
	var reasons := {}
	budget = 160
	for i in pending:
		var required := 0
		for d in digits[pending[i]]:
			var trial := masks.duplicate()
			trial[i] &= ~(1<<d)
			var why := L.say("这格将没有候选数","the cell would have no candidates") if not trial[i] else (probe(trial,6) if budget>0 else "")
			if why:
				required |= 1<<d
				reasons[i] = why
		if not required: continue
		var hidden: int = required & ~int(model.filtered.get(i,-1)) if linked else 0
		for d in digits[hidden]:
			var id: int = model.group[i][1][0]
			var text := required_combo(i,d)
			if not text:
				required &= ~(1<<d)
				continue
			if not restore.has(id): restore[id] = []
			if text not in restore[id]: restore[id].append(text)
		if required: changes[i] = digits[required]
	if not changes: return {}
	var move := record_move("review_notes",changes)
	move.reasons = reasons
	move.restore = restore
	return move

func finish_pair() -> bool:
	# Keep a partly completed pair together even if the first manual erasure
	# also unlocked a different cage deduction.
	if not model.state.omitted: return false
	var original := masks.duplicate()
	if not subset(2): return false
	var pair: Dictionary = trace.back()
	var hidden: bool = pair.technique=="hidden_2"
	for i in units[pair.unit]:
		if (i in pair.source_cells)!=hidden: continue
		for d in digits[int(model.state.omitted.get(i,0)) & base[i] & ~original[i]]:
			if (d in pair.reserved)!=hidden: return true
	masks = original
	trace.pop_back()
	return false

func placement(s: Dictionary) -> Dictionary:
	s.live = true
	s.eliminate = []
	s.changes = {s.target:[s.result]}
	return s

# Filter the reason, not its consequences. A pair chosen for one cell can
# still remove notes from several other cells in the same step.
func elimination(s: Dictionary,before: Array,changes: Dictionary) -> Dictionary:
	s.live = true
	s.changes = changes
	if not changes.has(s.target): s.target = changes.keys()[0]
	for i in changes: s.context[i] = before[i]
	s.eliminate = changes[s.target]
	s.remaining = digits[before[s.target]].filter(func(d): return d not in s.eliminate)
	return s

func selected_move(i: int) -> Dictionary:
	var missing := missing_notes()
	var fill := direct(i)
	if fill and (fill.technique in ["line_single","cage_single"] or (fill.technique=="single" and visible[i]==masks[i])): return placement(fill)
	if missing: return missing
	if fill: return placement(fill)
	# Do not use a pending handwritten deletion as evidence or ask the
	# player to remove a candidate that is already gone.
	if masks[i]!=visible[i]: return {}
	var before := masks.duplicate()
	budget = 240
	if propagate(i) or subset(2,i) or lock(i) or line_math(i) or subset(3,i) or joint(i) or contradiction(i):
		var s: Dictionary = trace.back()
		return elimination(s,before,group_changes(s,before))
	return {}

func choose(wrong: Array) -> Dictionary:
	if wrong: return mistakes(wrong)
	if not order: return {}
	var focus: int = model.hint_focus
	if focus not in order: focus = -1
	var immediate := obvious_single()
	if immediate and (focus<0 or immediate.target==focus): return placement(immediate)
	var invalid := bad_notes()
	if invalid: return invalid
	verified_masks()
	if pending:
		var restore := review_pending()
		if restore: return restore
	if focus>=0:
		var chosen := selected_move(focus)
		if chosen: return chosen
		if immediate: return placement(immediate)
	var fill := direct()
	# Unit uniqueness depends on comparing notes across cells. First give
	# the player a chance to write the same candidates the solver can see.
	if fill and (fill.technique in ["line_single","cage_single"] or (fill.technique=="single" and visible[fill.target]==masks[fill.target])):
		return placement(fill)
	var missing := missing_notes()
	if missing: return missing
	if fill: return placement(fill)
	budget = 240
	# When a deduction only validates a mark the player already removed,
	# accept the proof internally and look for the first visible action.
	while true:
		var before := masks.duplicate()
		if not (finish_pair() or propagate() or subset(2) or lock() or line_math() or subset(3) or joint() or contradiction()):
			break
		var s: Dictionary = trace.back()
		var changes := group_changes(s,before)
		if not changes:
			if before==masks: break
			var next_fill := direct()
			if next_fill: return placement(next_fill)
			continue
		return elimination(s,before,changes)
	return record_move("stalled",{order[0]:[]})
