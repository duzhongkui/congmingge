extends RefCounted

const L = preload("res://locale.gd")
const Rules = preload("res://reasoner.gd")
const NAMES := {
	"line_single":"行列排除","cage_single":"区域唯一候选","single":"唯一候选","hidden_single":"唯一位置",
	"propagation":"区域传播","naked_2":"裸数对","hidden_2":"隐性数对","naked_3":"裸三数组","hidden_3":"隐性三数组",
	"lock":"区域锁定","parity":"奇偶性","sum":"行列总和","joint":"跨区域推理","contradiction":"假设反证",
	"correct":"检查错格","lookup":"查看答案","unknown":"暂未证明"
}

static func direction(m,s: Dictionary) -> String:
	match s.technique:
		"correct","lookup": return method(s.technique)
		"joint":
			if book_example(m,s): return L.say("留意第 3 行中间的两个粗框。","Look at the two cages in the middle of row 3.")
			return L.say("蓝色的两个粗框在哪些行或列碰到了一起？","Which rows or columns do these two cages share?")
		"lock": return L.say("注意蓝色粗框中的数字，它们的位置会影响外面的哪些格子？","Look at the highlighted cage. Which cells outside depend on its digits?")
		"propagation","cage_single": return L.say("看看蓝色粗框的运算条件，再找找同行、同列已经出现的数。","Look at the cage clue and the digits already used in its rows and columns.")
		"parity","sum": return L.say("看看蓝色这一排，哪些数字的和已经知道了？","Which totals do you already know on the highlighted line?")
		"hidden_2","hidden_3","hidden_single": return L.say("看看蓝格所在的行或列。有没有数字只能放在很少的几个位置？","Check the highlighted line. Can any digits go in only a few places?")
	return L.say("看看蓝色格子所在的行、列和粗框，哪些数字的位置受到了限制？","Look at the highlighted cells. Which digits have limited positions in these lines and cages?")

static func method(rule: String) -> String:
	match rule:
		"line_single","single": return L.say("逐个划掉同行、同列已用的数，看看还缺什么。","Cross off digits used in this row and column. What remains?")
		"hidden_single": return L.say("逐个检查缺少的数字，看看哪个数只有一处能放。","Look for a missing digit with only one possible position.")
		"cage_single","propagation": return L.say("按粗框的运算列出组合，再用行列限制排除摆不下的排列。","List ways to satisfy the cage, then discard arrangements that repeat a digit in a line.")
		"naked_2","naked_3": return L.say("如果几格只能用同样多的数字，其他格就不能用这组数。","If a group of cells uses exactly as many digits as cells, reserve those digits for them.")
		"hidden_2","hidden_3": return L.say("找一组只能放进同样数量格子的数字。它们会占满这些格子。","Find a set of digits confined to the same number of cells. They will fill those cells.")
		"lock": return L.say("哪一个数字在所有排法里都会落在同一行或同一列？","Which digit stays in the same row or column in every arrangement?")
		"sum","parity": return L.say("每行、每列的总和固定。扣除已知部分，看看余数和奇偶性。","Each line has a fixed sum. Subtract known totals and check the remainder and parity.")
		"joint": return L.say("比较两个粗框必用的数字，看看哪些位置会在同一行或列相撞。","Compare the digits required by both cages. Where would a digit repeat in a row or column?")
		"contradiction": return L.say("临时试一个候选数，检查它是否让其他格子无数可填。","Try a candidate temporarily. Would any other cell run out of possibilities?")
	return L.say("先复核各行、列和运算区域，再决定是否查看详细信息。","Revisit the row, column and cage constraints before revealing details.")

static func cell(m,i: int) -> String:
	return L.t("第%d行第%d列") % [i/m.n+1,i%m.n+1]

static func outcome(m,s: Dictionary) -> String:
	if s.technique=="unknown": return s.why
	var at := cell(m,s.target)
	if s.has("query"): return L.say("可以从%s的笔记中划掉 %d。","You can remove %d from your notes at %s.") % ([s.query,at] if L.english else [at,s.query])
	if s.result:
		return (L.t("题库答案 · ") if s.technique=="lookup" else "")+L.t("%s填入 %d。") % [at,s.result]
	if s.technique=="correct": return L.t("擦除%s的错误数字。") % at
	return L.t(" %s排除 %s，剩 %s。") % [at,s.eliminate,s.remaining]

static func book_example(m,s: Dictionary) -> bool:
	return m.n==6 and s.technique=="joint" and s.target==15 and s.eliminate==[5] and m.state["values"][12]==3 and m.group[15]==["9+",[10,15,16]] and m.group[13]==["30×",[13,14,19]]

static func brief(m,s: Dictionary) -> String:
	if book_example(m,s):
		return L.say("假设黄格填 5，右边就必须填 1，左侧的 30× 就凑不出 30。","Putting 5 here forces 1 on its right, making the 30× cage impossible.")
	if s.technique=="hidden_single":
		return L.say("在蓝色这条线上，只有黄格的候选数里有 %d，其他位置都放不下。","Only the yellow cell on this line still allows %d.") % s.result
	if s.technique=="propagation":
		return L.say("按更新后的候选数重排 %s 区，黄格只出现过 %s。","Rebuild the %s cage using the revised candidates. Only %s occur here.") % [m.group[s.target][0],s.remaining]
	if s.technique.begins_with("hidden_"):
		return s.why+L.say("它们正好占满这些格子，其他数都要让位。"," Together they fill these cells, leaving no room for other digits.")
	if s.technique=="joint":
		return L.say("试填 %s 时，两个粗框无论怎么排都会在同行或同列重复。","Trying %s forces a duplicate in a shared row or column for every pair of arrangements.") % str(s.eliminate)
	if s.technique.begins_with("naked_"):
		var mask := 0
		for i in s.source_cells: mask |= int(s.context.get(i,0))
		var digits := []
		for d in range(1,m.n+1):
			if mask & (1<<d): digits.append(d)
		return L.say("蓝色的 %d 格只能填 %s，正好占满。同行或同列的黄格不能再用这组数。","The %d blue cells must use %s. The yellow cell on that line cannot use them.") % [s.source_cells.size(),digits]
	return s.why

static func frame(s: Dictionary,text: String,marks: Dictionary={}) -> Dictionary:
	return {"text":text,"focus":s.merged(marks,true)}

static func five(m,s: Dictionary) -> Array:
	return [
		frame(s,L.say("先假设黄格填 5。9 − 5 = 4。蓝色两格在同一列，不能都填 2，只能是 1 和 3。","Assume 5. That leaves 9 − 5 = 4. The two blue cells share a column, so 2 + 2 is out. Use 1 and 3."),{"source_cells":[10,16],"ghost":{15:5},"assume":15}),
		frame(s,L.say("第 3 行最左边已有 3。黄格右边只能是 1，它上面是 3。","Row 3 already has a 3 on the left. The cell on the right must be 1, leaving 3 above."),{"source_cells":[10,16],"confirmed":[12,16],"ghost":{15:5,16:1,10:3},"assume":15}),
		frame(s,L.say("30 = 1 × 5 × 6 或 2 × 3 × 5。第 3 行已有假设的 5，所以这两组的 5 都只能放下方。上面哪两数相乘得 6？","30 = 1 × 5 × 6 or 2 × 3 × 5. Row 3 already has our trial 5, so the other 5 must go below. Which pairs above multiply to 6?"),{"source_cells":[13,14,19],"confirmed":[19],"ghost":{15:5,16:1,10:3,19:5,13:"?",14:"?"},"assume":15}),
		frame(s,L.say("1 × 6 会重复右边的 1，2 × 3 会重复最左边的 3。交换顺序也一样。","1 × 6 repeats the 1 on the right. 2 × 3 repeats the 3 on the left. Neither order works."),{"source_cells":[13,14,19],"conflict":[12,16],"ghost":{15:5,16:1,10:3,19:5,13:"?",14:"?"},"assume":15}),
		frame(s,L.say("两种情况都不成立，撤回假设。","Neither pair works. Remove the assumption. ")+outcome(m,s),{"remove":true})
	]

static func arithmetic(m,s: Dictionary) -> Dictionary:
	var total: int = m.n*(m.n+1)/2
	var taken := []
	var rest := []
	var formula := str(total)
	for i in s.source_cells:
		if i in taken: continue
		var cage: Array = m.group[i]
		if cage[0].ends_with("+") and cage[1].all(func(j): return j in s.source_cells):
			taken.append_array(cage[1])
			formula += " − "+cage[0].left(-1)
			total -= int(cage[0].left(-1))
		elif m.state["values"][i]:
			taken.append(i)
			total -= m.state["values"][i]
			formula += " − "+str(m.state["values"][i])
		else: rest.append(i)
	var text := L.say("先扣掉带勾的部分。","Subtract the checked cells. ")+formula+" = "+str(total)
	if s.technique=="parity":
		var odd := 0
		for i in rest:
			if i!=s.target and s.context[i] & 0b1010101010: odd += 1
		text += L.say("。除黄格外，剩下的格子里有 %d 个奇数。",". Apart from the yellow cell, the remaining cells use %d odd digits.") % odd
	elif rest.size()==2:
		var pairs := []
		for d in s.remaining: pairs.append("%d + %d" % [d,total-d])
		text += L.say("。从黄格开始的配对有 ",". Pairs starting here are ")+", ".join(pairs)
	return frame(s,text,{"confirmed":taken,"source_cells":rest,"remove":true,"eliminate":[]})

static func frames(m,s: Dictionary) -> Array:
	if book_example(m,s): return five(m,s)
	if s.technique=="unknown": return [frame(s,method("contradiction")),frame(s,s.why)]
	if s.technique=="lookup":
		return [frame(s,s.why),frame(s,L.say("目前没有逻辑证明。点「查看结论」才会显示题库为黄格提供的答案。","There is no proof here. Show result reveals this cell from the answer key."))]
	var pages := [frame(s,method(s.technique))]
	if s.technique=="line_single":
		var seen := []
		var evidence := []
		for i in s.source_cells:
			var v = m.state["values"][i]
			if v and v not in seen:
				seen.append(v)
				evidence.append(i)
		seen.sort()
		pages.append(frame(s,L.say("带勾的格子已经用掉 %s，黄格都不能再填。","The checked cells use %s. None of these can go in the yellow cell.") % str(seen),{"confirmed":evidence}))
	elif s.technique in ["sum","parity"]:
		pages.append(arithmetic(m,s))
	elif s.technique in ["hidden_single","single","naked_2","naked_3","hidden_2","hidden_3"]:
		pages.append(frame(s,s.why,{"remove":true,"eliminate":[]}))
	if s.technique=="joint" and s.has("left"):
		# Each attempted assignment in the first cage must conflict with every
		# assignment of the second. Show witnesses from the actual domains.
		for row in s.left_rows:
			if row[s.left.find(s.target)] not in s.eliminate: continue
			var ghost := {}
			for j in row.size(): ghost[s.left[j]]=row[j]
			var counts := {}
			var red := []
			for other in s.right_rows:
				for link in s.links:
					if row[link[0]]!=other[link[1]]: continue
					var d: int = row[link[0]]
					counts[d]=counts.get(d,0)+1
					red.append(s.left[link[0]])
					red.append(s.right[link[1]])
					break
			var reasons := []
			for d in counts:
				reasons.append(L.say("%d 种会重复 %d","%d repeat %d") % [counts[d],d])
			var text := L.say("试填图中的数字。另一框共有 %d 种排法，%s。","Try the displayed digits. Of %d arrangements in the other cage, %s.") % [s.right_rows.size(),", ".join(reasons)]
			pages.append(frame(s,text,{"ghost":ghost,"assume":s.target,"conflict":red}))
	elif s.has("rows"):
		var choices := []
		for row in s.rows: choices.append(str(row))
		var positions := []
		for i in s.cells: positions.append(cell(m,i))
		var order := L.say("依次看 %s。符合限制的排列有\n","In order %s, valid arrangements are\n") % ", ".join(positions)
		pages.append(frame(s,order+"  ".join(choices),{"remove":true,"eliminate":[]}))
	elif s.technique=="contradiction":
		var ghost := {s.target:s.eliminate[0]}
		for row in s.get("deductions",[]):
			ghost[row[0]] = row[1]
			var reason := L.say("按 %s 的限制，%s只能填 %d。","With the %s constraint, %s must be %d.") % [row[3],cell(m,row[0]),row[1]]
			pages.append(frame(s,reason,{"ghost":ghost.duplicate(),"source_cells":row[2],"confirmed":[row[0]],"assume":s.target}))
		pages.append(frame(s,s.why,{"ghost":ghost,"assume":s.target}))
	pages.append(frame(s,brief(m,s)+" "+outcome(m,s),{"remove":true}))
	return pages

# Only line and cage constraints are available to this query. No solution lookup.
static func candidate(m,i: int,d: int) -> Dictionary:
	var v: Array = m.state["values"]
	var solver := Rules.new(m.n,m.cages)
	var domain := []
	for value in v: domain.append(1<<value if value else solver.full)
	domain[i] = 1<<d
	solver.budget = 240
	solver.teaching = true
	var reason := solver.probe(domain,6)
	if reason and book_example(m,{"technique":"joint","target":i,"eliminate":[d]}) and v.count(0)==34:
		for step in solver.next(v):
			if book_example(m,step):
				step.query = d
				return step
	var why := L.say("暂未找到排除 %d 的理由。","No proof that %d can be excluded yet.") % d
	if reason: why = L.t("假设此格填 %d，逐步排除后%s，故假设不成立。") % [d,reason]
	return {"target":i,"source_cells":m.group[i][1],"technique":"contradiction" if reason else "unknown",
		"eliminate":[d] if reason else [],"remaining":[],"why":why,"result":0,
		"context":{i:m.state.notes[i]},"query":d,"deductions":solver.deductions}
