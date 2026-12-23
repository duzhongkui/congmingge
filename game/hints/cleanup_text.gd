extends RefCounted
## Explain only visible notes in the stored preview. A replay uses the original
## values and the same cuts, even if the player changed preferences later.
const L = preload("res://locale.gd")
const Lesson = preload("res://hints/lesson.gd")

static func digits(bits: int,n: int) -> Array:
	var result := []
	for d in range(1,n+1):
		if bits & (1<<d): result.append(d)
	return result

static func cuts(m,cleanup: Dictionary) -> Dictionary:
	var result := {}
	for group in [cleanup.lines,cleanup.regions]:
		for i in group:
			if not result.has(i): result[i] = []
			result[i].append_array(digits(group[i],m.n))
	return result

static func lines(m,s: Dictionary,cells: Array) -> String:
	var across := []
	var down := []
	for i in cells:
		if i/m.n==s.target/m.n: across.append(i)
		else: down.append(i)
	var parts := []
	if across: parts.append(L.say("同行的 %s","%s in the same row") % Lesson.cells(m,across))
	if down: parts.append(L.say("同列的 %s","%s in the same column") % Lesson.cells(m,down))
	return L.say(" 和 "," and ").join(parts)

static func placement(m,s: Dictionary) -> String:
	return L.say("%s 填 %d 后，","After entering %d at %s, ") % ([s.result,Lesson.cell(m,s.target)] if L.english else [Lesson.cell(m,s.target),s.result])

static func equation(m,cage: Array,row: Array) -> String:
	var op: String = cage[0].right(1)
	var cells: Array = cage[1].duplicate()
	var values := row.duplicate()
	if op in ["−","÷"] and values[0]<values[1]:
		values.reverse()
		cells.reverse()
	var sep := " "+op+" "
	return "%s = %s = %s" % [sep.join(cells.map(func(i): return Lesson.cell(m,i))),sep.join(values),cage[0].left(-1)]

# Each lost assignment must either disagree with the new digit in this cage
# or put the same digit in a peer. A stale note may have had no support at all.
static func region(m,s: Dictionary,cage: Array,removed: Dictionary) -> Dictionary:
	var cells: Array = cage[1]
	var clue: String = cage[0]
	var rows := []
	m.enumerate_cage(cage,m.state["values"].duplicate(),0,rows)
	var blocked := []
	var lost := []
	var support := {}
	for row in rows:
		var relevant := false
		for k in cells.size():
			var j: int = cells[k]
			if not removed.has(j) or row[k] not in removed[j]: continue
			support[j] = support.get(j,0) | (1<<row[k])
			relevant = true
		if not relevant: continue
		lost.append(row)
		if s.target in cells: continue
		for k in cells.size():
			var j: int = cells[k]
			if row[k]==s.result and m.peer(j,s.target) and j not in blocked: blocked.append(j)
	blocked.sort()
	var edits := []
	var stale := []
	for i in removed:
		var ds := Lesson.names(removed[i])
		edits.append(L.say("%s 的 %s","%s at %s") % ([ds,Lesson.cell(m,i)] if L.english else [Lesson.cell(m,i),ds]))
		for d in removed[i]:
			if not (support.get(i,0) & (1<<d)): stale.append("%s (%d)" % [Lesson.cell(m,i),d])
	var action := L.say("划掉 %s。","remove %s.") % Lesson.names(edits)
	var cause: String
	var intro: String
	if lost.is_empty():
		cause = L.say("原本就没有可行搭配","no previous combination worked")
		intro = L.say("对照原来的填数，这些笔记本就凑不出 %s。","These notes could not satisfy %s even before this move.") % clue
	elif s.target in cells:
		cause = L.say("%s 已定为 %d","%s is fixed at %d") % [Lesson.cell(m,s.target),s.result]
		intro = cause+L.say("。",".")
	else:
		cause = L.say("%s 不能填 %d","%s cannot take %d") % [Lesson.cells(m,blocked),s.result]
		intro = placement(m,s)+L.say("%s 不能再填 %d。","%s cannot repeat %d.") % [lines(m,s,blocked),s.result]
	var short_text := clue+L.say("　","  ")+cause+L.say("，",", so ")+action
	var text := intro
	if lost:
		if edits.size()==1 and removed.values()[0].size()==1 and lost.size()==1:
			var cell: int = removed.keys()[0]
			text += L.say("\n%s 若填 %d，原本只有一种搭配。","\nOnly one arrangement allowed %s to take %d.") % [Lesson.cell(m,cell),removed[cell][0]]
		else:
			text += L.say("\n这些搭配因此失效。","\nThis rules out these arrangements.")
		for k in mini(3,lost.size()): text += "\n"+equation(m,cage,lost[k])
		if lost.size()>3: text += L.say("\n另有 %d 种搭配也有相同冲突。","\n%d more arrangements have the same conflict.") % (lost.size()-3)
		if stale: text += L.say("\n%s 原本就没有可行搭配。","\n%s already had no valid arrangement.") % Lesson.names(stale)
	text += "\n"+L.say("所以","So ")+action
	return {"title":L.say("区域联动","Cage cleanup")+" · "+clue,"summary":short_text,"text":text,"cells":cells,"cut":removed}

static func sections(m,s: Dictionary) -> Array:
	var parts := []
	var cleanup: Dictionary = s.cleanup
	if cleanup.lines:
		var direct := {}
		for i in cleanup.lines: direct[i] = [s.result]
		var peers := lines(m,s,direct.keys())
		var summary := L.say("%s 自动划掉 %d。","Auto-remove %d from %s.") % ([s.result,peers] if L.english else [peers,s.result])
		var text := placement(m,s)+L.say("%s 不能再填 %d，自动划掉这个数。","%s cannot repeat %d. Remove that note.") % [peers,s.result]
		parts.append({"title":L.say("行列排除","Row and column"),"summary":summary,"text":text,"cells":direct.keys(),"cut":direct})
	var groups := {}
	for i in cleanup.regions:
		var id: int = m.group[i][1][0]
		if not groups.has(id): groups[id] = {}
		groups[id][i] = digits(cleanup.regions[i],m.n)
	for id in groups: parts.append(region(m,s,m.group[id],groups[id]))
	return parts
