extends RefCounted

const L = preload("res://locale.gd")
const Lesson = preload("res://hints/lesson.gd")
const Rules = preload("res://reasoner.gd")

static func count(s: Dictionary) -> int:
	var total := 0
	for ds in s.changes.values(): total += ds.size()
	return total

static func action(s: Dictionary) -> String:
	match s.technique:
		"correct": return L.say("擦除 %d 格","Erase %d") % s.changes.size()
		"complete_notes": return L.say("补全 %d 格","Complete %d cells") % s.changes.size()
		"review_notes": return L.say("恢复 %d 格","Restore %d cells") % s.changes.size()
		"stalled": return L.say("返回棋盘","Back to puzzle")
	if s.result: return L.say("填入 %d","Enter %d") % s.result
	var total := count(s)
	if total==1: return L.say("划掉 %d","Remove %d") % s.changes[s.target][0]
	return L.say("划掉 %d 个候选数","Remove %d notes") % total

static func edits(m,s: Dictionary) -> String:
	var parts := PackedStringArray()
	for i in s.changes: parts.append("%s (%s)" % [Lesson.cell(m,i),Lesson.names(s.changes[i])])
	return "  ".join(parts)

static func errors(m,s: Dictionary) -> String:
	var lines := PackedStringArray()
	if s.technique=="correct":
		lines.append(L.say("核对题库后，发现 %d 个错填。先擦除，保留其他数字。","Checked against the solution. Erase these %d incorrect entries and keep the rest.") % count(s))
		for i in s.changes:
			var d: int = s.changes[i][0]
			var reason: Dictionary = s.reasons[i]
			var text := L.say("与题库答案不符，暂未找到简短的推导。","The answer key disagrees. No short proof is available.")
			if reason.has("peer"):
				text = L.say("与 %s 的 %d 重复。","Repeats the %d at %s.") % ([d,Lesson.cell(m,reason.peer)] if L.english else [Lesson.cell(m,reason.peer),d])
			elif reason.has("cage"):
				text = L.say("这个区域无法满足 %s。","The cage cannot make %s.") % reason.cage
			elif reason.failure: text = L.say("保留这个数会导致%s。","Keeping this digit would cause a conflict. %s.") % reason.failure
			lines.append("%s = %d  ·  %s" % [Lesson.cell(m,i),d,text])
	elif s.technique=="review_notes":
		if s.restore: lines.append(L.say("划掉的区域组合挡住了必要候选。恢复相关组合和笔记。","A crossed-out combination hides a required note. Restore the affected combinations and notes."))
		for i in s.changes:
			lines.append(L.say("%s 若不保留 %s，%s。","Without %s at %s, %s.") % ([Lesson.names(s.changes[i]),Lesson.cell(m,i),s.reasons[i]] if L.english else [Lesson.cell(m,i),Lesson.names(s.changes[i]),s.reasons[i]]))
	else:
		var groups := {}
		for i in s.changes:
			for d in s.changes[i]:
				var j: int = s.reasons[i][d]
				var reason := L.say("填 %d 无法与其他格凑出 %s","Using %d cannot satisfy %s here") % [d,m.group[i][0]]
				if j>=0:
					var axis: int = i/m.n if j/m.n==i/m.n else m.n+i%m.n
					reason = L.say("%s 的 %s 已填 %d","In %s, %s already holds %d") % [Rules.axis_name(m.n,axis),Lesson.cell(m,j),d]
				if not groups.has(reason): groups[reason] = []
				groups[reason].append(i)
		for reason in groups:
			lines.append(L.say("%s，划掉 %s 中的这个数。","%s. Remove that note from %s.") % [reason,Lesson.cells(m,groups[reason])])
	return "\n".join(lines)

static func describe(m,s: Dictionary) -> String:
	var text := explanation(m,s)
	if not s.has("cleanup"): return text
	var cleanup: Dictionary = s.cleanup
	var groups := {}
	for cell in cleanup.regions:
		var key: int = m.group[cell][1][0]
		if not groups.has(key): groups[key] = []
		var removed := []
		for d in range(1,m.n+1):
			if cleanup.regions[cell] & (1<<d): removed.append(d)
		groups[key].append("%s (%s)" % [Lesson.cell(m,cell),Lesson.names(removed)])
	for id in groups:
		text += L.say("\n凑不出 %s，自动划掉 %s。","\nCannot make %s. Auto-remove %s.") % [m.group[id][0],Lesson.names(groups[id])]
	if cleanup.lines:
		text += L.say("\n行列去重，%s 自动划掉 %d。","\nTo avoid repeats, %s will lose %d.") % [Lesson.cells(m,cleanup.lines.keys()),s.result]
	return text

static func explanation(m,s: Dictionary) -> String:
	var at := Lesson.cell(m,s.target)
	var where := Lesson.cells(m,s.source_cells)
	var clue: String = m.group[s.target][0]
	var axis := Rules.axis_name(m.n,s.get("unit",0))
	var ds := Lesson.names(s.get("reserved",[]))
	var text := ""
	match s.technique:
		"correct","clean_notes","review_notes": return errors(m,s)
		"complete_notes":
			var list := []
			for d in range(1,m.n+1):
				if s.context[s.target] & (1<<d): list.append(d)
			return L.say("先补全 %d 格的候选数。以 %s 为例，排除同行、同列已有的数字，再检查 %s 区域的搭配，可保留 %s。蓝色虚线标出缺少的数字。","Complete notes in %d cells. At %s, remove digits already in its row and column, then check the %s cage. That leaves %s. Blue dashes show the missing notes.") % [s.changes.size(),at,clue,Lesson.names(list)]
		"line_single":
			return Lesson.line_single(m,s)[0].text+L.say("%s 只能填 %d。"," Only %d fits %s.") % ([s.result,at] if L.english else [at,s.result])
		"single":
			if s.source_cells.size()>1 and clue.ends_with("+"):
				var known: Array = s.source_cells.filter(func(j): return j!=s.target)
				var expr := clue.left(-1)+" − "+" − ".join(known.map(func(j): return str(m.state["values"][j])))
				return L.say("%s 区域只剩 %s 没填。%s = %d，所以 %s 只能填 %d。","The %s cage has one gap at %s. %s = %d, so %s must be %d.") % [clue,at,expr,s.result,at,s.result]
			return L.say("%s 只剩候选数 %d，只能填 %d。","%s has just one verified candidate left, %d. Enter %d.") % [at,s.result,s.result]
		"cage_single":
			var combos := Lesson.alternatives(s.rows,clue.right(1))
			if combos.length()<=54:
				return L.say("%s 要满足 %s，可用 %s。对照行列，%s 只能填 %d。","For %s to make %s, use %s. The rows and columns leave only %d at %s.") % ([where,clue,combos,s.result,at] if L.english else [where,clue,combos,at,s.result])
			return L.say("检查 %s 区域所有符合行列限制的搭配，%s 都只能填 %d。","Every valid arrangement for %s places %d at %s.") % ([clue,s.result,at] if L.english else [clue,at,s.result])
		"hidden_single":
			return L.say("%s 必须有一个 %d。其他位置都不符合行列或区域限制，所以 %s 只能填 %d。","%s needs a %d. All other positions are ruled out, so %s must be %d.") % [axis,s.result,at,s.result]
		"naked_2","naked_3":
			text = L.say("%s 的 %s 只能用 %s。它们恰好占满这些数字，其他格不能再用。","In %s, %s can use only %s. These digits fill those cells and cannot appear elsewhere in the line.") % [axis,where,ds]
		"hidden_2","hidden_3":
			text = L.say("%s 中的 %s 只能放在 %s。这几格必须留给这些数字，划掉格内其他候选数。","In %s, %s can only go in %s. Reserve those cells and remove their other notes.") % [axis,ds,where]
		"propagation":
			text = L.say("对照 %s 区域现有的候选数，标红的数字无法与其他格搭配凑出 %s。","Given the notes in the %s cage, the red digits cannot combine with the other cells to make %s.") % [clue,clue]
		"lock":
			text = L.say("%s 区域的每种可行搭配都需要在%s使用 %s。该行或列的其他格不能再用这些数。","Every arrangement of the %s cage uses %s in %s. Remove them from the rest of that line.") % ([m.group[s.source_cells[0]][0],ds,axis] if L.english else [m.group[s.source_cells[0]][0],axis,ds])
		"sum":
			text = s.why+L.say("标红的数无法与其余候选数组成这个和。"," The red digits cannot make that total with the other candidates.")
		"parity":
			text = s.why+L.say("使用标红的数会使总和的奇偶性不符。"," The red digits would give the sum the wrong parity.")
		"joint":
			text = L.say("同时检查 %s 和 %s 两个区域。用任一标红的候选数，另一边所有搭配都会与它所在区域的数字同行或同列重复。","Compare the %s and %s cages. Each red candidate forces a repeat in a shared row or column for every arrangement of the other cage.") % [m.group[s.left[0]][0],m.group[s.right[0]][0]]
		"contradiction": text = s.why
		"stalled":
			return L.say("暂时没有找到能证明的新一步。已保留现有笔记。","No further move was proved. Your notes are unchanged.")
	if not s.result: text += "\n"+L.say("划掉 ","Remove ")+edits(m,s)
	return text

static func marks(s: Dictionary) -> Dictionary:
	var f := s.duplicate()
	f.confirmed = []
	f.conflict = []
	f.cut = {}
	f.additions = {}
	if s.technique=="correct": f.conflict = s.changes.keys()
	elif s.technique in ["complete_notes","review_notes"]: f.additions = s.changes
	elif s.result: f.focus_digits = {s.target:[s.result]}
	elif s.technique!="stalled":
		f.cut = s.changes
		if s.has("reserved"):
			f.focus_digits = {}
			for i in s.source_cells:
				f.focus_digits[i] = s.reserved.filter(func(d): return s.context.get(i,0) & (1<<d))
	return f

static func frames(m,s: Dictionary) -> Array:
	var pages := []
	if s.technique in ["correct","review_notes","clean_notes","complete_notes","single","stalled"]:
		var text := describe(m,s)
		if s.technique=="complete_notes": text += "\n"+L.say("补入 ","Add ")+edits(m,s)
		return [{"text":text,"focus":marks(s)}]
	if s.technique=="hidden_single":
		var reasons := PackedStringArray()
		for i in s.evidence:
			var ref: int = s.evidence[i]
			if ref>=0:
				reasons.append(L.say("%s 不能填 %d，会与 %s 重复。","%s cannot take %d because it would repeat %s.") % [Lesson.cell(m,i),s.result,Lesson.cell(m,ref)])
			elif ref==-1:
				reasons.append(L.say("%s 填 %d 时，%s 区域没有合规搭配。","%s = %d leaves no valid arrangement for the %s cage.") % [Lesson.cell(m,i),s.result,m.group[i][0]])
			else: reasons.append(L.say("%s 已经排除了 %d。","%s already ruled out %d.") % [Lesson.cell(m,i),s.result])
		if reasons: pages.append({"text":"\n".join(reasons),"focus":marks(s)})
	elif s.technique in ["joint","sum","propagation"]:
		for i in s.changes:
			var part := s.duplicate()
			part.target = i
			part.eliminate = s.changes[i]
			part.remaining = Lesson.allowed(m,s,i).filter(func(d): return d not in part.eliminate)
			if s.technique=="joint" and i in s.right:
				part.left = s.right
				part.right = s.left
				part.left_rows = s.right_rows
				part.right_rows = s.left_rows
				part.links = s.links.map(func(pair): return [pair[1],pair[0]])
			pages.append_array(Lesson.frames(m,part))
	else: pages = Lesson.frames(m,s)
	pages.append({"text":describe(m,s),"focus":marks(s)})
	return pages
