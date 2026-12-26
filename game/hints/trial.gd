extends RefCounted

# Rebuild the proof from the verified candidate masks, never from handwritten
# notes or the answer key. Only materialize the pages of the path being read.
const Rules = preload("res://reasoner.gd")
const L = preload("res://locale.gd")
const Examples = preload("res://hints/trial_examples.gd")

var rules
var root: int
var example := ""

# A short summary for the solution card. The full tree was proved when
# selecting the move. Replay only the first level here, without branching.
static func summary(m,s: Dictionary) -> String:
	var worked := Examples.summary(m,s)
	if worked: return worked
	var r := Rules.new(m.n,m.cages)
	var at := r.location(s.target)
	var pivot := r.location(s.split)
	var digit: int = s.eliminate[0]
	var options := L.say("、",", ").join(s.choices)
	var lines := PackedStringArray()
	lines.append(L.say("假设 %s = %d，%s 只剩 %s。","Suppose %s = %d. That leaves %s with %s.") % [at,digit,pivot,options])
	var start: Array = s.get("trial_start",[]).duplicate()
	if start and s.choices.size()<=3:
		start[s.target] = 1<<digit
		r.probe(start,0)
		for d in s.choices:
			var test := start.duplicate()
			test[s.split] = 1<<d
			var conflict := r.probe(test,0)
			if conflict:
				lines.append(L.say("若 %s 填 %d，%s。","With %s = %d, %s.") % [pivot,d,conflict])
			else:
				var next := r.smallest(test)
				if next>=0:
					lines.append(L.say("若 %s 填 %d，还要检查 %s 的每个候选数。","With %s = %d, check each possibility at %s next.") % [pivot,d,r.location(next)])
	lines.append(L.say("%s 的每种填法都会出错，所以划掉 %s 的 %d。","Each choice at %s fails. At %s remove %d.") % [pivot,at,digit])
	return "\n".join(lines)

static func frames(m,s: Dictionary) -> Array:
	var lesson = new()
	lesson.rules = Rules.new(m.n,m.cages)
	lesson.root = s.target
	lesson.example = Examples.example(m,s)
	var d: int = s.eliminate[0]
	var domain: Array = s.get("trial_start",[]).duplicate()
	if domain.is_empty():
		# Older reviews did not store the candidate masks before the trial.
		for value in m.state["values"]:
			domain.append(1<<value if value else lesson.rules.full)
	domain[s.target] = 1<<d
	var tree := {"steps":[]}
	lesson.rules.budget = Rules.TRIAL_BUDGET
	tree.reason = lesson.rules.probe(domain,Rules.TRIAL_DEPTH,tree)
	if not tree.reason:
		return [{"text":L.say("这份旧记录缺少当时的候选数，无法重现完整推导。","The saved position lacks the candidates needed to replay this trial."),
			"focus":{"target":s.target,"source_cells":[],"eliminate":[]}}]
	return lesson.branch(tree,{s.target:d},{},[],{})

func names(items: Array) -> String:
	return L.say("、",", ").join(items)

func at(i: int) -> String:
	return rules.location(i)

func page(text: String, path: Dictionary, ghost: Dictionary, sources: Array, cuts: Dictionary, conflicts: Array=[]) -> Dictionary:
	var focus := {"target":root,"assume":root,"trial":true,"source_cells":sources,"eliminate":[],
		"ghost":ghost.duplicate(),"conflict":conflicts,"cut":cuts.duplicate(),"additions":{}}
	return {"text":text,"focus":focus,"path":path}

# Trace dependencies backwards from this fork or conflict. A reduction not
# needed here may still be needed in a child, so pass it along unrendered.
func branch(node: Dictionary,path: Dictionary,ghost: Dictionary,pending: Array,cuts: Dictionary) -> Array:
	var cell: int = path.keys().back()
	var digit: int = path[cell]
	var pages := []
	ghost[cell] = digit
	var intro := L.say("先假设 %s 填 %d，看看哪条规则会被打破。试填不会改动棋盘。","Try %s = %d and look for a broken rule. Your board stays unchanged.") % [at(cell),digit]
	if cell!=root:
		intro = L.say("保留前面的假设。这次试 %s 填 %d。","Keep the earlier assumptions. Now try %s = %d.") % [at(cell),digit]
	pages.append(page(intro,path,ghost,[cell],cuts))
	# A worked example can shorten an already proven tree. Never use it
	# to select the digit or decide whether a trial succeeds.
	if example:
		var worked := Examples.new(self,path,ghost,cuts,pages)
		if example=="b7": worked.b7()
		else: worked.a4()
		if cell==root: pages.append(fork_page(node,path,ghost,[],cuts))
		return pages
	var fork: bool = node.has("split")
	var needed: Array = [node.split] if fork else node.cells.duplicate()
	var events: Array = pending+node.steps
	# Show immediate forced digits before introducing another case.
	if fork and cell==root:
		for e in node.steps:
			for k in e.cells.size():
				if e.before[k]!=e.after[k] and rules.digits[e.after[k]].size()==1:
					needed.append(e.cells[k])
	var used := Rules.dependencies(events,needed)
	var deferred := []
	for j in events.size():
		if not used.has(j):
			deferred.append(events[j])
			continue
		var e: Dictionary = events[j]
		var text := deduction(e,ghost)
		for k in e.cells.size():
			if e.before[k]==e.after[k]: continue
			var i: int = e.cells[k]
			cuts[i] = cuts.get(i,[])+rules.digits[e.before[k] & ~e.after[k]]
			if rules.digits[e.after[k]].size()==1: ghost[i] = rules.digits[e.after[k]][0]
		pages.append(page(text,path,ghost,e.cells+e.get("sources",[]),cuts))
	if fork:
		pages.append(fork_page(node,path,ghost,deferred,cuts))
	else:
		var text: String = node.reason+L.say("。所以这次试填的 %s = %d 不成立。",". So %s = %d cannot work in this case.") % [at(cell),digit]
		pages.append(page(text,path,ghost,[],cuts,node.cells))
	return pages

func fork_page(node: Dictionary,path: Dictionary,ghost: Dictionary,pending: Array,cuts: Dictionary) -> Dictionary:
	var text := L.say("%s 只剩 %s。选一个，看看哪里会冲突。","%s can only take %s. Pick one to see where it fails.") % [at(node.split),names(node.choices)]
	var f := page(text,path,ghost,[node.split],cuts)
	f.focus.focus_digits = {node.split:node.choices}
	f.split = node.split
	f.options = node.choices
	var lesson := self
	f.expand = func(d): return lesson.expand(d,node,path,ghost,pending,cuts)
	return f

func expand(d: int,node: Dictionary,path: Dictionary,ghost: Dictionary,pending: Array,cuts: Dictionary) -> Array:
	var next := path.duplicate()
	next[node.split] = d
	return branch(node.children[d],next,ghost.duplicate(),pending,cuts.duplicate())

func deduction(e: Dictionary,ghost: Dictionary) -> String:
	if e.has("unit"):
		var i: int = e.cells[0]
		var taken := []
		for j in e.sources:
			var bit: int = e.before[0] & ~e.after[0]
			if ghost.has(j): taken.append("%s = %d" % [at(j),ghost[j]])
			elif e.sources.size()==1: taken.append("%s = %d" % [at(j),rules.digits[bit][0]])
			else: taken.append(at(j))
		var start := L.say("%s 已有 %s。%s 原本可填 %s，","In %s, %s. %s could take %s. ") % [rules.line_name(e.unit),names(taken),at(i),names(rules.digits[e.before[0]])]
		if not e.after[0]: return start+L.say("现在一个也不能填。","None fit now.")
		return start+L.say("现在只剩 %s。","That leaves %s.") % names(rules.digits[e.after[0]])
	var clue: String = rules.cages[e.cage][0]
	var left := []
	var fixed := []
	var other := []
	for k in e.cells.size():
		var digits: Array = rules.digits[e.after[k]]
		if rules.digits[e.before[k]].size()==1: fixed.append("%s = %d" % [at(e.cells[k]),digits[0]])
		if digits.size()==1: left.append(digits[0])
		if e.before[k]!=e.after[k]: other.append("%s (%s)" % [at(e.cells[k]),names(digits)])
	if left.size()==e.cells.size():
		var op := clue.right(1)
		if op in ["÷","−"]:
			left.sort()
			left.reverse()
		var eq := (" "+op+" ").join(left)+" = "+clue.left(-1)
		var places := []
		for k in e.cells.size():
			if e.before[k]!=e.after[k]: places.append("%s = %d" % [at(e.cells[k]),rules.digits[e.after[k]][0]])
		var lead := L.say("看 %s 区。","Look at the %s cage. ") % clue if not fixed else names(fixed)+L.say("。",". ")
		return lead+L.say("要满足 %s，只能填 %s。","To make %s, we need %s.") % [eq,names(places)]
	var before := []
	for k in e.cells.size(): before.append("%s (%s)" % [at(e.cells[k]),names(rules.digits[e.before[k]])])
	return L.say("看 %s 区的 %s。能凑出 %s 的搭配中，只剩 %s。","In the %s cage, check %s. Only these choices can make %s — %s.") % [clue,names(before),clue.left(-1),names(other)]
