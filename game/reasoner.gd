extends RefCounted

const L = preload("res://locale.gd")
# Each step removes candidates at one cell, or proves one placement.
# No answer key is passed to the engine.
var n: int
var full: int
var units := []
var peers := []
var digits := []
var cages: Array
var patterns := []
var owner := []
var values: Array
var masks := []
var options := []
var trace := []
var subsets := [[],[],[],[]]
var budget := 0
# The offline ranking and lesson fixtures keep their original, stable ordering.
var teaching := false
var prefer_short := false
const TRIAL_DEPTH := 6
const TRIAL_BUDGET := 240
var odd_mask := 0

func _init(size_: int, groups: Array) -> void:
	n = size_
	cages = groups
	full = (2 << n)-2
	for d in range(1,n+1,2): odd_mask |= 1<<d
	for bits in (2 << n):
		var ds := []
		for d in range(1,n+1):
			if bits & (1<<d): ds.append(d)
		digits.append(ds)
		if bits%2 == 0 and ds.size() in [2,3]: subsets[ds.size()].append(bits)
	for axis in 2:
		for a in n:
			var line := []
			for b in n: line.append(a*n+b if axis == 0 else b*n+a)
			units.append(line)
	owner.resize(n*n)
	for i in n*n:
		var p: Array = units[i/n]+units[n+i%n]
		p.erase(i)
		p.erase(i)
		peers.append(p)
	for g in cages.size():
		for i in cages[g][1]: owner[i] = g
		patterns.append([])
		_generate(g,[])

func _generate(g: int, row: Array) -> void:
	var cells: Array = cages[g][1]
	var k := row.size()
	if k < cells.size():
		for d in range(1,n+1):
			var ok := true
			for j in k:
				if row[j] == d and cells[j] in peers[cells[k]]: ok = false
			if ok: _generate(g,row+[d])
		return
	var clue: String = cages[g][0]
	var result: int = row[0]
	if k > 1:
		match clue.right(1):
			"+","×":
				for j in range(1,k):
					result = result+row[j] if clue.ends_with("+") else result*row[j]
			"−": result = abs(row[0]-row[1])
			"÷":
				var a: int = row.max()
				var b: int = row.min()
				if a%b: return
				result = a/b
		clue = clue.left(-1)
	if result == int(clue): patterns[g].append(row)

static func coordinate(size_: int,i: int) -> String:
	return String.chr(65+i%size_)+str(i/size_+1)

static func axis_name(size_: int,u: int) -> String:
	if u<size_: return L.say("第 %d 行","row %d") % (u+1)
	return L.say("%s 列","column %s") % String.chr(65+u-size_)

func location(i: int) -> String:
	return coordinate(n,i)

func line_name(u: int) -> String:
	return axis_name(n,u)

func step(rule: String, rank: int, src: Array, i: int, keep: int, why: String, fill:=0, inspect: Array=[], unit:=-1, reserved:=0) -> Dictionary:
	var before: int = masks[i]
	var context := {}
	for j in src if inspect.is_empty() else inspect:
		if values[j]: continue
		var bits: int = masks[j] if rule != "line_single" and rule != "cage_single" else full
		for p in peers[j]: bits &= ~(1 << values[p])
		context[j] = bits
	context[i] = before
	masks[i] &= keep
	var item := {"technique":rule,"rank":rank,"source_cells":src,"target":i,
		"eliminate":digits[before & ~keep],"remaining":digits[masks[i]],"result":fill,"why":why,
		"context":context}
	if teaching and rule in ["cage_single","propagation","lock"]:
		var g: int = owner[src[0]]
		item.rows = options[g]
		item.cells = cages[g][1]
	if teaching:
		if unit>=0: item.unit = unit
		if reserved: item.reserved = digits[reserved]
		if rule=="single":
			for j in range(trace.size()-1,-1,-1):
				if trace[j].target==i:
					item.previous = trace[j].eliminate
					break
	trace.append(item)
	return item

func allowed(g: int, domain: Array) -> Array:
	var cells: Array = cages[g][1]
	var viable := []
	for row in patterns[g]:
		var ok := true
		for k in cells.size():
			if not (domain[cells[k]] & (1<<row[k])):
				ok = false
				break
		if ok: viable.append(row)
	return viable

func project(g: int, rows: Array) -> Array:
	var out := []
	out.resize(cages[g][1].size())
	out.fill(0)
	for row in rows:
		for j in row.size(): out[j] |= 1 << row[j]
	return out

func next(v: Array) -> Array:
	trace = []
	values = v
	masks.resize(n*n)
	options.resize(cages.size())
	var direct := -1
	var effort := 2*n
	for i in n*n:
		if v[i]:
			masks[i] = 1 << v[i]
			continue
		var m := full
		for j in peers[i]: m &= ~(1 << v[j])
		masks[i] = m
		if digits[m].size() == 1:
			if not prefer_short:
				step("line_single",0,peers[i],i,m,L.t("同行和同列已经用掉了其他数字。"),digits[m][0])
				return trace
			var count := 0
			for p in peers[i]:
				if v[p]: count += 1
			if count<effort:
				effort = count
				direct = i
	if direct>=0:
		var used: Array = peers[direct].filter(func(j): return v[j]!=0)
		step("line_single",0,used,direct,masks[direct],L.t("同行和同列已经用掉了其他数字。"),digits[masks[direct]][0])
		return trace
	var easiest := {}
	for g in cages.size():
		options[g] = allowed(g,masks)
		var bits := project(g,options[g])
		for k in bits.size():
			var i: int = cages[g][1][k]
			if not v[i] and digits[bits[k]].size() == 1:
				var why := L.say("满足 %s 时，%s 只能填 %d。","To satisfy %s, %s must be %d.") % [cages[g][0],location(i),digits[bits[k]][0]]
				if not prefer_short:
					step("cage_single",0,cages[g][1],i,bits[k],why,digits[bits[k]][0])
					return trace
				var cost: int = options[g].size()*10+cages[g][1].size()
				if easiest.is_empty() or cost<easiest.cost:
					easiest = {"cost":cost,"g":g,"cell":i,"before":masks[i],"why":why}
			masks[i] = bits[k]
	if not easiest.is_empty():
		var i: int = easiest.cell
		var keep: int = masks[i]
		masks[i] = easiest.before
		step("cage_single",0,cages[easiest.g][1],i,keep,easiest.why,digits[keep][0])
		return trace
	budget = 240
	while true:
		for i in n*n:
			if not v[i] and digits[masks[i]].size() == 1:
				step("single",1,cages[owner[i]][1],i,masks[i],L.t("经过排除，此格只剩一个候选数。"),digits[masks[i]][0])
				return trace
		if hidden_single(): return trace
		if propagate() or subset(2) or lock() or line_math() or subset(3) or joint() or contradiction():
			continue
		return trace

	return trace

func hidden_single() -> bool:
	for u in units.size():
		var repeated := 0
		var seen := 0
		for i in units[u]:
			repeated |= seen & masks[i]
			seen |= masks[i]
		for d in digits[seen & ~repeated]:
			for i in units[u]:
				if not values[i] and masks[i] & (1<<d):
					step("hidden_single",1,units[u],i,1<<d,L.t("%s的其他格都不能放 %d。") % [line_name(u),d],d,[],u)
					return true
	return false

func propagate(focus:=-1) -> bool:
	for g in cages.size():
		options[g] = allowed(g,masks)
		var bits := project(g,options[g])
		for k in bits.size():
			var i: int = cages[g][1][k]
			if (focus<0 or i==focus) and bits[k] != masks[i]:
				step("propagation",2,cages[g][1],i,bits[k],L.say("再看 %s，%s 的选择也少了。","Recheck %s. The choices for %s have narrowed too.") % [cages[g][0],location(i)])
				return true
	return false

func subset(count: int,focus:=-1) -> bool:
	for u in units.size():
		var line: Array = units[u]
		if focus>=0 and focus not in line: continue
		var available := 0
		for i in line:
			if not values[i]: available |= masks[i]
		for bits in subsets[count]:
			if bits & available != bits: continue
			var inside := []
			var intersects := []
			for i in line:
				if masks[i] & bits:
					intersects.append(i)
					if (masks[i] & ~bits) == 0: inside.append(i)
			if inside.size() == count:
				for i in intersects:
					if (focus<0 or focus==i) and i not in inside:
						step("naked_"+str(count),count,inside,i,~bits,L.t("%s高亮的 %d 格占用 %s。") % [line_name(u),count,digits[bits]],0,[],u,bits)
						return true
			if intersects.size() == count:
				for i in intersects:
					if (focus<0 or focus==i) and masks[i] & ~bits:
						step("hidden_"+str(count),count,intersects,i,bits,L.t("%s中的 %s 只能放在这 %d 格。") % [line_name(u),digits[bits],count],0,line,u,bits)
						return true
	return false

func lock(focus:=-1) -> bool:
	for g in cages.size():
		var cells: Array = cages[g][1]
		if cells.size() < 2: continue
		for axis in 2:
			var visited := []
			for cell in cells:
				var u: int = cell/n if axis == 0 else n+cell%n
				if u in visited: continue
				visited.append(u)
				var forced := full
				for row in options[g]:
					var bits := 0
					for k in cells.size():
						if cells[k] in units[u]: bits |= 1<<row[k]
					forced &= bits
					if not forced: break
				for i in units[u]:
					if (focus<0 or focus==i) and i not in cells and masks[i] & forced:
						step("lock",2,cells,i,~forced,L.t("%s 区所有排列都在%s占用 %s。") % [cages[g][0],line_name(u),digits[forced]],0,[],u,forced)
						return true
	return false

func line_math(focus:=-1) -> bool:
	for u in units.size():
		var line: Array = units[u]
		if focus>=0 and focus not in line: continue
		var left := n*(n+1)/2
		var rest := []
		var used := []
		for i in line:
			var g: int = owner[i]
			if g in used: continue
			var cells: Array = cages[g][1]
			if cages[g][0].ends_with("+") and cells.all(func(j): return j in line):
				used.append(g)
				left -= int(cages[g][0].left(-1))
			elif values[i]: left -= values[i]
			else: rest.append(i)
		if rest.is_empty(): continue
		var parity := left%2
		var mixed := []
		for i in rest:
			if masks[i] & odd_mask and masks[i] & ~odd_mask: mixed.append(i)
			elif masks[i] & odd_mask: parity ^= 1
		if mixed.size() == 1 and (focus<0 or focus==mixed[0]):
			step("parity",3,line,mixed[0],odd_mask if parity else full & ~odd_mask,L.say("%s剩下的格子合计 %d。","The remaining cells in %s total %d.") % [line_name(u),left],0,[],u)
			return true
		if used.is_empty() or rest.size() > 3: continue
		for i in rest:
			if focus>=0 and i!=focus: continue
			var keep := 0
			for bits in subsets[rest.size()] if rest.size()>1 else [1<<left]:
				var total := 0
				for d in digits[bits]: total += d
				if total != left: continue
				for d in digits[bits]:
					var ok := true
					for j in rest:
						if j != i and not (masks[j] & bits & ~(1<<d)): ok = false
					if ok: keep |= 1<<d
			if masks[i] & ~keep:
				step("sum",3,line,i,keep,L.say("%s剩下的格子合计 %d。","The remaining cells in %s total %d.") % [line_name(u),left],0,[],u)
				return true
	return false

func joint(focus:=-1) -> bool:
	var best := {}
	for a in cages.size():
		if options[a].size() < 2: continue
		var ca: Array = cages[a][1]
		if focus>=0 and focus not in ca: continue
		for b in cages.size():
			if a == b or options[b].size() < 2: continue
			var cb: Array = cages[b][1]
			var links := []
			for k in ca.size():
				for j in cb.size():
					if cb[j] in peers[ca[k]]: links.append([k,j])
			if links.size() < 2: continue
			var good := []
			for x in options[a]:
				for y in options[b]:
					var ok := true
					for link in links:
						if x[link[0]] == y[link[1]]:
							ok = false
							break
					if ok:
						good.append(x)
						break
			if good.size() == options[a].size(): continue
			var bits := project(a,good)
			for k in ca.size():
				if (focus<0 or focus==ca[k]) and masks[ca[k]] & ~bits[k]:
					var effort := 0
					if prefer_short:
						for row in options[a]:
							if not bits[k] & (1<<row[k]): effort += options[b].size()
					if best.is_empty() or effort<best.cost:
						best = {"a":a,"b":b,"i":ca[k],"keep":bits[k],"links":links,"count":good.size(),"cost":effort}
					if not prefer_short: return explain_joint(best)
	return false if best.is_empty() else explain_joint(best)

func explain_joint(best: Dictionary) -> bool:
	var left: Array = cages[best.a]
	var right: Array = cages[best.b]
	var entry := step("joint",3,left[1]+right[1],best.i,best.keep,L.say("一起看 %s 和 %s，检查相同行或列里重复的数。","Check %s and %s for repeats in shared rows or columns.") % [left[0],right[0]])
	if teaching:
		entry.left = left[1]
		entry.right = right[1]
		entry.left_rows = options[best.a]
		entry.right_rows = options[best.b]
		entry.links = best.links
	return true

# A search can run with no reporting, a small summary, or a full trace on
# demand. Never accept a partial split as proof, even on budget exhaustion.
# Trace only deductions used by this conflict or case split. The chooser
# and the walkthrough use the same measure of explanation length.
static func dependencies(events: Array,targets: Array) -> Dictionary:
	var needed := targets.duplicate()
	var used := {}
	for j in range(events.size()-1,-1,-1):
		var e: Dictionary = events[j]
		for k in e.cells.size():
			if e.before[k]==e.after[k] or e.cells[k] not in needed: continue
			used[j] = true
			for i in e.get("sources",e.cells):
				if i not in needed: needed.append(i)
			break
	return used

func probe(domain: Array, depth: int, report: Variant=null) -> String:
	budget -= 1
	var tracing: bool = report!=null and report.has("steps")
	var changed := true
	while changed:
		changed = false
		for g in cages.size():
			var viable := allowed(g,domain)
			var cells: Array = cages[g][1]
			if viable.is_empty():
				if report!=null: report.cells = cells
				var clue: String = cages[g][0]
				if cells.size()==2 and digits[domain[cells[0]]].size()==1 and digits[domain[cells[1]]].size()==1:
					var a: int = digits[domain[cells[0]]][0]
					var b: int = digits[domain[cells[1]]][0]
					if a==b and cells[0] in peers[cells[1]]:
						return duplicate_reason(cells[0],cells[1],a)
					return L.say("%s 和 %s 得到 %d %s %d，凑不出要求的 %s","%s and %s give %d %s %d, which cannot make %s") % [location(cells[0]),location(cells[1]),maxi(a,b),clue.right(1),mini(a,b),clue.left(-1)]
				var choices := PackedStringArray()
				for i in cells:
					choices.append("%s (%s)" % [location(i),L.say("、",", ").join(digits[domain[i]])])
				return L.say("%s 的剩余数字无法满足 %s","No combination of %s satisfies %s") % [L.say("、",", ").join(choices),clue]
			var bits := project(g,viable)
			var logged := false
			for k in bits.size():
				var i: int = cells[k]
				if domain[i]==bits[k]: continue
				if tracing and not logged:
					report.steps.append({"cage":g,"cells":cells,"before":cells.map(func(j): return domain[j]),"after":bits})
					logged = true
				domain[i] = bits[k]
				changed = true
		for u in units.size():
			var fixed := 0
			var union := 0
			for i in units[u]:
				union |= domain[i]
				if digits[domain[i]].size() == 1:
					if fixed & domain[i]:
						var other: int = units[u].filter(func(j): return j!=i and domain[j]==domain[i])[0]
						if report!=null: report.cells = [other,i]
						return duplicate_reason(other,i,digits[domain[i]][0])
					fixed |= domain[i]
			if union != full:
				if report!=null: report.cells = units[u]
				return L.say("%s 没有空位能填 %d","%s has no place for %d") % [line_name(u),digits[full & ~union][0]]
			for i in units[u]:
				if digits[domain[i]].size()<=1 or not domain[i] & fixed: continue
				var before: int = domain[i]
				domain[i] &= ~fixed
				if tracing:
					var taken: Array = units[u].filter(func(j): return i!=j and digits[domain[j]].size()==1 and domain[j] & before & fixed)
					report.steps.append({"unit":u,"cells":[i],"sources":taken,"before":[before],"after":[domain[i]]})
				if not domain[i]:
					if report!=null: report.cells = [i]
					return L.say("%s 没有可填的数字","%s has no digit left") % location(i)
				changed = true
	if depth<=0: return ""
	var i := smallest(domain)
	if i<0: return ""
	var children := {}
	var choices: Array = digits[domain[i]]
	for d in choices:
		if budget<=0: return ""
		var child := domain.duplicate()
		child[i] = 1<<d
		var detail: Variant = {"steps":[]} if tracing else null
		var failure := probe(child,depth-1,detail)
		if failure.is_empty(): return ""
		if tracing:
			detail.reason = failure
			children[d] = detail
	if report!=null:
		report.split = i
		report.choices = choices
		if tracing: report.children = children
	return L.say("%s 只剩 %s，逐一试填都无法满足棋盘规则","%s can only take %s, and each choice breaks a rule") % [location(i),L.say("、",", ").join(choices)]

func duplicate_reason(a: int,b: int,d: int) -> String:
	var unit := a/n if a/n==b/n else n+a%n
	return L.say("%s 的 %s 和 %s 都要填 %d，同一行或列不能重复","In %s, %s and %s would both need %d") % [line_name(unit),location(a),location(b),d]

# Save only the starting domains. The detailed view can replay the same
# deterministic proof, including after a language change or a finished game.
func attach_trial(entry: Dictionary, start: Array, report: Dictionary, reason: String) -> void:
	entry.trial_start = start
	entry.failure = reason
	entry.failure_cells = report.get("cells",[])
	if report.has("split"):
		entry.split = report.split
		entry.choices = report.choices

func trial_step(i: int,d: int,reason: String,report: Dictionary) -> void:
	var start := masks.duplicate() if teaching else []
	var entry := step("contradiction",4,[i],i,~(1<<d),L.say("如果 %s 填 %d，%s。","If %s is %d, %s.") % [location(i),d,reason])
	if teaching:
		attach_trial(entry,start,report,reason)
		entry.trials = report.get("trials",1)

func smallest(domain: Array) -> int:
	var best := -1
	for i in domain.size():
		var count: int = digits[domain[i]].size()
		if count > 1 and (best < 0 or count < digits[domain[best]].size()): best = i
	return best

func contradiction(focus:=-1) -> bool:
	var i := focus if focus>=0 else smallest(masks)
	if i < 0: return false
	# Split the search budget so a hard first candidate cannot starve the others.
	var per_digit: int = budget / maxi(1,digits[masks[i]].size())
	var best := {}
	for d in digits[masks[i]]:
		if focus>=0: budget = per_digit
		if budget <= 0: break
		var domain := masks.duplicate()
		domain[i] = 1<<d
		var report := {}
		var remaining := budget
		var reason := probe(domain,TRIAL_DEPTH,report)
		if reason.is_empty(): continue
		report.trials = remaining-budget
		# Prefer a direct contradiction and then smaller trees. Keep
		# digit order stable when two proofs take similar amounts of work.
		var cost := 1+int(report.trials)/8 if report.has("split") else 0
		if best.is_empty() or cost<best.cost:
			best = {"d":d,"reason":reason,"report":report,"cost":cost}
		if focus<0 or cost==0: break
	if best.is_empty(): return false
	trial_step(i,best.d,best.reason,best.report)
	return true
