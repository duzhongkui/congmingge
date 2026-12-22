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
var deductions := []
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

func location(i: int) -> String:
	return L.t("第%d行第%d列") % [i/n+1,i%n+1]

func line_name(u: int) -> String:
	if L.english: return ("row %d" if u<n else "column %d") % (u%n+1)
	return L.t("第%d%s") % [u%n+1,L.t("行") if u<n else L.t("列")]

func step(rule: String, rank: int, src: Array, i: int, keep: int, why: String, fill:=0, inspect: Array=[]) -> Dictionary:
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
				var why := L.t("%s 区有 %d 种合法排列，此格在每种排列中都相同。") % [cages[g][0],options[g].size()]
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
					step("hidden_single",1,units[u],i,1<<d,L.t("%s的其他格都不能放 %d。") % [line_name(u),d],d)
					return true
	return false

func propagate() -> bool:
	for g in cages.size():
		options[g] = allowed(g,masks)
		var bits := project(g,options[g])
		for k in bits.size():
			var i: int = cages[g][1][k]
			if bits[k] != masks[i]:
				step("propagation",2,cages[g][1],i,bits[k],L.t("%s 区按新候选重算，剩 %d 种排列。") % [cages[g][0],options[g].size()])
				return true
	return false

func subset(count: int) -> bool:
	for u in units.size():
		var line: Array = units[u]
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
					if i not in inside:
						step("naked_"+str(count),count,inside,i,~bits,L.t("%s高亮的 %d 格占用 %s。") % [line_name(u),count,digits[bits]])
						return true
			if intersects.size() == count:
				for i in intersects:
					if masks[i] & ~bits:
						step("hidden_"+str(count),count,intersects,i,bits,L.t("%s中的 %s 只能放在这 %d 格。") % [line_name(u),digits[bits],count],0,line)
						return true
	return false

func lock() -> bool:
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
					if i not in cells and masks[i] & forced:
						step("lock",2,cells,i,~forced,L.t("%s 区所有排列都在%s占用 %s。") % [cages[g][0],line_name(u),digits[forced]])
						return true
	return false

func line_math() -> bool:
	for u in units.size():
		var line: Array = units[u]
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
		if mixed.size() == 1:
			step("parity",3,line,mixed[0],odd_mask if parity else full & ~odd_mask,L.t("%s总和为 %d，扣除已知和后余 %d。其余候选奇偶性已定，此格为%s数。") % [line_name(u),n*(n+1)/2,left,L.t("奇") if parity else L.t("偶")])
			return true
		if used.is_empty() or rest.size() > 3: continue
		for i in rest:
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
				step("sum",3,line,i,keep,L.t("%s总和为 %d，扣除完整加法区和已填数字，余下 %d 格和为 %d。") % [line_name(u),n*(n+1)/2,rest.size(),left])
				return true
	return false

func joint() -> bool:
	var best := {}
	for a in cages.size():
		if options[a].size() < 2: continue
		var ca: Array = cages[a][1]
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
				if masks[ca[k]] & ~bits[k]:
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
	var entry := step("joint",3,left[1]+right[1],best.i,best.keep,L.t("%s 区与 %s 区共享行列，排除冲突后前者剩 %d 种排列。") % [left[0],right[0],best.count])
	if teaching:
		entry.left = left[1]
		entry.right = right[1]
		entry.left_rows = options[best.a]
		entry.right_rows = options[best.b]
		entry.links = best.links
	return true

# Empty reason means no contradiction was proved within this budget.
func probe(domain: Array, depth: int) -> String:
	budget -= 1
	if teaching and depth==6: deductions = []
	var changed := true
	while changed:
		changed = false
		for g in cages.size():
			var viable := allowed(g,domain)
			if viable.is_empty():
				return L.t("%s 的 %s 区没有合法排列") % [location(cages[g][1][0]),cages[g][0]]
			var bits := project(g,viable)
			for k in bits.size():
				var i: int = cages[g][1][k]
				if domain[i] != bits[k]:
					domain[i] = bits[k]
					if teaching and depth==6 and digits[bits[k]].size()==1:
						deductions.append([i,digits[bits[k]][0],cages[g][1],cages[g][0]])
					changed = true
		for u in units.size():
			var fixed := 0
			var union := 0
			for i in units[u]:
				union |= domain[i]
				if digits[domain[i]].size() == 1:
					if fixed & domain[i]: return L.t("%s数字 %d 重复") % [line_name(u),digits[domain[i]][0]]
					fixed |= domain[i]
			if union != full: return L.t("%s缺少 %s 的位置") % [line_name(u),digits[full & ~union]]
			for i in units[u]:
				if digits[domain[i]].size() > 1 and domain[i] & fixed:
					domain[i] &= ~fixed
					if not domain[i]: return location(i)+L.t("没有候选")
					if teaching and depth==6 and digits[domain[i]].size()==1:
						deductions.append([i,digits[domain[i]][0],units[u],line_name(u)])
					changed = true
	if depth > 0:
		var i := smallest(domain)
		if i >= 0:
			var branches := []
			for d in digits[domain[i]]:
				if budget <= 0: return ""
				var child := domain.duplicate()
				child[i] = 1<<d
				var failure := probe(child,depth-1)
				if failure.is_empty(): return ""
				if teaching and depth==6: branches.append("%d → %s" % [d,failure])
			if branches: return location(i)+" ("+", ".join(branches)+")"
			return location(i)+L.t("所有分支均矛盾")
	return ""

func smallest(domain: Array) -> int:
	var best := -1
	for i in domain.size():
		var count: int = digits[domain[i]].size()
		if count > 1 and (best < 0 or count < digits[domain[best]].size()): best = i
	return best

func contradiction() -> bool:
	var i := smallest(masks)
	if i < 0: return false
	for d in digits[masks[i]]:
		if budget <= 0: break
		var domain := masks.duplicate()
		domain[i] = 1<<d
		var reason := probe(domain,6)
		if not reason.is_empty():
			step("contradiction",4,[i],i,~(1<<d),L.t("假设此格填 %d，逐步排除后%s，故假设不成立。") % [d,reason])
			if teaching: trace.back().deductions = deductions
			return true
	return false
