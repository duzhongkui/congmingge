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
	budget = TRIAL_BUDGET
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
	if s.has("bounds") or s.has("bridge") or s.has("spots"): return {s.target:s.eliminate}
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

# Compare candidate explanations on the SAME verified position. A proposal
# edits one mask via step(), so restore that mask before considering another.
func offer(best: Dictionary, effort: int) -> void:
	var s: Dictionary = trace.pop_back()
	var i: int = s.target
	var prior: int = s.context[i]
	masks[i] = prior
	var removed: int = prior & visible[i] & ~bits_for(s.remaining)
	if not removed: return
	var score: int = effort + 2*s.source_cells.size() - mini(3,digits[removed].size())
	if s.remaining.size()==1: score -= 5
	if best.is_empty() or score<best.score:
		best.score = score
		best.move = s

func bits_for(items: Array) -> int:
	var bits := 0
	for d in items: bits |= 1<<d
	return bits

# Independent extremes are safe bounds even if two maxima cannot coexist.
# The actual elimination has also been checked by projecting all placements.
func bound(g: int,i: int,removed: int) -> Dictionary:
	var clue: String = cages[g][0]
	var op := clue.right(1)
	if op not in ["+","×"]: return {}
	var goal := int(clue.left(-1))
	for upper in [true,false]:
		var parts := {}
		var limit := 0 if op=="+" else 1
		for j in cages[g][1]:
			if j==i: continue
			var choices: Array = digits[masks[j]]
			if not choices: return {}
			var d: int = choices.back() if upper else choices.front()
			parts[j] = d
			limit = limit+d if op=="+" else limit*d
		var gone := 0
		for d in digits[removed]:
			var total: int = limit+d if op=="+" else limit*d
			if (upper and total<goal) or (not upper and total>goal): gone |= 1<<d
		if gone:
			return {"parts":parts,"upper":upper,"removed":gone}
	return {}

func local_logic(focus: int) -> bool:
	var best := {}
	for g in cages.size():
		var cells: Array = cages[g][1]
		if cells.size()<2: continue
		options[g] = allowed(g,masks)
		if (focus>=0 and focus not in cells) or options[g].is_empty(): continue
		var bits := project(g,options[g])
		for k in cells.size():
			var i: int = cells[k]
			if focus>=0 and i!=focus: continue
			var removed: int = masks[i] & visible[i] & ~bits[k]
			if not removed: continue
			var bounds := bound(g,i,removed)
			var keep: int = masks[i] & ~bounds.removed if bounds else bits[k]
			var s := step("propagation",2,cells,i,keep,"")
			if bounds: s.bounds = bounds
			offer(best,1 if bounds else 4+mini(12,options[g].size()))
	if subset(2,focus): offer(best,6)
	if lock(focus): offer(best,10)
	if best.is_empty():
		if line_in_cage(focus): return true
		if subset(3,focus): offer(best,14)
		if line_math(focus): offer(best,16)
		compare_line_sums(best,focus)
	return accept_offer(best)

func accept_offer(best: Dictionary) -> bool:
	if not best: return false
	var chosen: Dictionary = best.move
	masks[chosen.target] = bits_for(chosen.remaining)
	trace.append(chosen)
	return true

# If every possible location for a digit in a line belongs to one cage,
# that cage must use it on the line. Filter its placements before projecting.
func line_in_cage(focus: int) -> bool:
	var best := {}
	for u in units.size():
		var line: Array = units[u]
		for d in range(1,n+1):
			var spots := []
			var g := -1
			for j in line:
				if not (masks[j] & (1<<d)): continue
				if g>=0 and owner[j]!=g:
					g = -1
					break
				g = owner[j]
				spots.append(j)
			if g<0 or spots.size()<2: continue
			var cells: Array = cages[g][1]
			if focus>=0 and focus not in cells: continue
			var indices := spots.map(func(i): return cells.find(i))
			var good: Array = options[g].filter(func(row): return indices.any(func(k): return row[k]==d))
			if not good or good.size()==options[g].size(): continue
			var bits := project(g,good)
			for k in cells.size():
				var i: int = cells[k]
				if focus>=0 and i!=focus: continue
				if not (masks[i] & visible[i] & ~bits[k]): continue
				var s := step("lock",2,cells,i,bits[k],"",0,[],u,1<<d)
				s.spots = spots
				s.rows = good
				offer(best,8+good.size())
	return accept_offer(best)

# Group only immediate consequences of this deduction. Compare the supported
# placements before and after it so unrelated stale notes are untouched.
func linked_removals(s: Dictionary,before: Array) -> void:
	if s.technique in ["contradiction","propagation","joint"]: return
	var updated := before.duplicate()
	var touched := {}
	for i in s.changes:
		updated[i] &= ~bits_for(s.changes[i])
		if digits[updated[i]].size()==1: return
		touched[owner[i]] = true
	var follow := []
	for g in touched:
		var cells: Array = cages[g][1]
		var old := allowed(g,before)
		var now := allowed(g,updated)
		if not now or old.size()==now.size(): continue
		var was := project(g,old)
		var left := project(g,now)
		var gone := {}
		for k in cells.size():
			var j: int = cells[k]
			var lost: int = was[k] & updated[j] & visible[j] & ~left[k]
			if lost: gone[j] = digits[lost]
		if gone:
			var cause := {}
			for i in cells:
				if s.changes.has(i): cause[i] = s.changes[i]
			var effect := {"cells":cells,"cause":cause,"changes":gone}
			if old.size()-now.size()<=2:
				effect.lost = old.filter(func(row): return row not in now)
			follow.append(effect)
	if not follow: return
	s.primary = s.changes.duplicate()
	s.follow = follow
	for f in follow:
		for i in f.changes:
			s.changes[i] = s.changes.get(i,[])+f.changes[i]
			s.context[i] = before[i]
	s.eliminate = s.changes[s.target]
	s.remaining = digits[before[s.target] & ~bits_for(s.eliminate)]

# Cancel the shared terms of a line total and a crossing sum cage. When
# each has one extra cell, the difference between those cells is known.
func compare_line_sums(best: Dictionary,focus: int) -> void:
	for u in units.size():
		var line: Array = units[u]
		var left := n*(n+1)/2
		var rest := []
		var terms := []
		for i in line:
			var cage: Array = cages[owner[i]]
			if cage[0].ends_with("+") and cage[1].all(func(j): return j in line):
				if i!=cage[1][0]: continue
				terms.append(int(cage[0].left(-1)))
			elif values[i]: terms.append(values[i])
			else:
				rest.append(i)
				continue
			left -= int(terms.back())
		if rest.size()<2 or rest.size()>3: continue
		for x in rest:
			var shared := rest.duplicate()
			shared.erase(x)
			var cage: Array = cages[owner[shared[0]]]
			if not cage[0].ends_with("+") or cage[1].size()!=rest.size(): continue
			if not shared.all(func(j): return j in cage[1]): continue
			var outside: Array = cage[1].filter(func(j): return j not in line)
			if outside.size()!=1: continue
			var y: int = outside[0]
			var delta := int(cage[0].left(-1))-left
			for i in [x,y]:
				if values[i] or (focus>=0 and i!=focus): continue
				var other: int = y if i==x else x
				var diff: int = delta if i==y else -delta
				var keep: int = masks[other]<<diff if diff>=0 else masks[other]>>(-diff)
				if not (masks[i] & keep) or not (masks[i] & visible[i] & ~keep): continue
				var s := step("sum",3,rest+[y],i,keep,"",0,[],u)
				s.bridge = {"terms":terms,"rest":rest,"shared":shared,"extra":y,"left":left,"delta":delta,"other":other}
				offer(best,15+terms.size())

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
	budget = TRIAL_BUDGET
	if local_logic(i) or joint(i) or contradiction(i):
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
		var original := masks.duplicate()
		var chosen := selected_move(focus)
		if chosen:
			if chosen.has("split"):
				# Offer a simpler move from the same position, never from
				# the unconfirmed outcome of the user's requested trial.
				masks = original
				trace.clear()
				var other := placement(immediate) if immediate else whole_board(false)
				if other: chosen.alternative = other
			return chosen
		if immediate: return placement(immediate)
	return whole_board(true)

func whole_board(allow_split: bool) -> Dictionary:
	var fill := direct()
	# Unit uniqueness depends on comparing notes across cells. First give
	# the player a chance to write the same candidates the solver can see.
	if fill and (fill.technique in ["line_single","cage_single"] or (fill.technique=="single" and visible[fill.target]==masks[fill.target])):
		return placement(fill)
	var missing := missing_notes()
	if missing: return missing
	if fill: return placement(fill)
	budget = TRIAL_BUDGET
	# When a deduction only validates a mark the player already removed,
	# accept the proof internally and look for the first visible action.
	while true:
		var before := masks.duplicate()
		if not (finish_pair() or short_exit() or local_logic(-1) or joint()):
			if not simple_trial() and (not allow_split or not contradiction()): break
		var s: Dictionary = trace.back()
		var changes := group_changes(s,before)
		if not changes:
			if before==masks: break
			var next_fill := direct()
			if next_fill: return placement(next_fill)
			continue
		var move := elimination(s,before,changes)
		linked_removals(move,before)
		return move
	return record_move("stalled",{order[0]:[]}) if allow_split else {}

func short_exit() -> bool:
	# After five note-only actions, try to settle a pair with at most three
	# deductions. Never branch here or spend the main search budget on it.
	var past: Array = model.state.past
	if past.size()<5: return false
	for idx in range(1,6):
		if past[-idx][0]!=values: return false
	var saved := budget
	var found := simple_trial(true)
	budget = saved
	return found

func simple_trial(short_only:=false) -> bool:
	var limit := maxi(0,budget-(10 if short_only else 32))
	for count in [2,3]:
		if short_only and count>2: break
		for i in order:
			if digits[masks[i]].size()!=count: continue
			for d in digits[masks[i]]:
				if budget<=limit: return false
				if not (visible[i] & (1<<d)): continue
				var trial := masks.duplicate()
				trial[i] = 1<<d
				var report := {}
				var reason := probe(trial,0,report)
				if not reason: continue
				if short_only:
					var detail := {"steps":[]}
					trial = masks.duplicate()
					trial[i] = 1<<d
					probe(trial,0,detail)
					if dependencies(detail.steps,detail.cells).size()>3: continue
				trial_step(i,d,reason,report)
				return true
	return false
