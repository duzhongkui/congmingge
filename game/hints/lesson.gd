extends RefCounted

const L = preload("res://locale.gd")
const Rules = preload("res://reasoner.gd")
const NAMES := {
	"line_single":"行列排除","cage_single":"区域唯一候选","single":"唯一候选","hidden_single":"唯一位置",
	"propagation":"区域传播","naked_2":"裸数对","hidden_2":"隐性数对","naked_3":"裸三数组","hidden_3":"隐性三数组",
	"lock":"区域锁定","parity":"奇偶性","sum":"行列总和","joint":"跨区域推理","contradiction":"假设反证",
	"clean_notes":"清理冲突候选","complete_notes":"补全候选数","review_notes":"恢复必要候选","stalled":"暂未找到新一步",
	"correct":"检查错格","lookup":"查看答案","unknown":"暂未证明"
}

static func cell(m,i: int) -> String:
	return Rules.coordinate(m.n,i)

static func names(items: Array) -> String:
	return L.say("、",", ").join(items)

static func cells(m,positions: Array) -> String:
	return names(positions.map(func(i): return cell(m,i)))

static func allowed(m,s: Dictionary,i: int) -> Array:
	var filled: int = m.state["values"][i]
	if filled: return [filled]
	var mask: int = s.get("context",{}).get(i,0)
	var digits := []
	for d in range(1,m.n+1):
		if mask & (1<<d): digits.append(d)
	return digits

static func axis(m,s: Dictionary) -> int:
	if s.has("unit"): return s.unit
	# A saved explanation from before unit metadata was added.
	for i in s.source_cells:
		if i==s.target: continue
		if i/m.n==s.target/m.n: return i/m.n
		if i%m.n==s.target%m.n: return m.n+i%m.n
	return s.target/m.n

static func on_line(m,i: int,u: int) -> bool:
	return i/m.n==u if u<m.n else m.n+i%m.n==u

static func direction(m,s: Dictionary) -> String:
	var at := cell(m,s.target)
	var line := Rules.axis_name(m.n,axis(m,s))
	if s.has("spots"):
		return L.say("看看%s。哪些位置能填 %d？它们属于同一个区域吗？","Check %s. Which cells allow %d? Are they in one cage?") % [line,s.reserved[0]]
	if s.has("bounds"):
		var clue: String = m.group[s.target][0]
		if s.bounds.upper:
			return L.say("看 %s 所在的 %s 区。其他格都取最大值时，能凑到目标吗？","Look at %s in the %s cage. Can the other cells reach the target even at their maximum?") % [at,clue]
		return L.say("看 %s 所在的 %s 区。如果其他格都取最小值，会超过目标吗？","Look at %s in the %s cage. Would even the smallest other digits overshoot the target?") % [at,clue]
	if s.has("bridge"):
		return L.say("把%s的总和与 %s 区比较。两边都用了哪些格子？","Compare %s with the %s cage. Which cells do they share?") % [line,m.group[s.bridge.extra][0]]
	match s.technique:
		"complete_notes":
			return L.say("先检查 %s 的笔记。对照行、列和运算区，把空格里漏写的候选数补齐，再比较每个数字能放在哪里。","Check the notes at %s. Use the row, column and cage to complete missing notes before comparing possible positions.") % at
		"clean_notes":
			return L.say("看看 %s 所在的 %s 区域。逐个试试候选数，哪些会与行列重复，或让区域算不出目标？","Check the %s cell’s %s cage. Which notes would repeat a digit or make the target impossible?") % [at,m.group[s.target][0]]
		"review_notes":
			return L.say("回看 %s 所在区域划掉的组合和笔记。留下的数字还能满足行列和区域条件吗？","Revisit crossed-out combinations and notes in the cage containing %s. Can the remaining digits satisfy every constraint?") % at
		"correct": return L.say("先检查已经填过的数字。同行、同列有没有重复？每个框的算式还能成立吗？","Check the filled digits for repeats in each line. Can each cage still reach its total?")
		"lookup": return L.say("先试试空格最少的一行。继续查看结论会直接给出题库答案。","Try the row with the fewest gaps. The conclusion will reveal an answer from the puzzle key.")
		"joint":
			var boxes := [m.group[s.left[0]][0],m.group[s.right[0]][0]]
			return L.say("看看 %s 和 %s 两个框。哪些格子在同一行或同一列，不能用相同的数字？","Compare the %s and %s cages. Which cells share a row or column and cannot repeat a digit?") % boxes
		"lock":
			var clue: String = m.group[s.source_cells[0]][0]
			var shared: Array = s.source_cells.filter(func(i): return on_line(m,i,axis(m,s)))
			if shared.size()==s.source_cells.size():
				return L.say("%s 都在 %s。要满足 %s，哪些数一定会用到？","%s share %s. Which digits does the %s cage always need?") % [cells(m,shared),line,clue]
			return L.say("看看 %s 框里的 %s。哪些数一定会落在 %s？","Look at %s, especially %s. Which digits must appear in %s?") % [clue,cells(m,shared),line]
		"cage_single","propagation":
			return L.say("看看 %s 所在的 %s 框。有哪些数能凑出目标？再查查相邻格的行和列。","Look at %s in the %s cage. Which digits fit the clue? Check the other cells’ rows and columns.") % [at,m.group[s.target][0]]
		"parity": return L.say("看%s。哪些格子只能填奇数，哪些只能填偶数？","Check %s. Which cells can take only odd digits or only even digits?") % line
		"sum": return L.say("算算%s的总和。哪些加法框完整地落在里面？","Find the total of %s. Which addition cages fit entirely inside it?") % line
		"hidden_2","hidden_3","hidden_single": return L.say("在%s里，试着逐个数一数，每个数字还有几个位置能放？","In %s, count how many places each missing digit has left.") % line
		"naked_2","naked_3": return L.say("看看 %s 的候选数。合起来一共有几种不同的数字？","Look at the candidates in %s. How many distinct digits are there?") % cells(m,s.source_cells)
		"single": return L.say("数一数 %s 里还剩几个候选数。","How many candidates remain at %s?") % at
		"contradiction","unknown":
			if s.has("query"):
				return L.say("先假设 %s 填 %d。顺着框里的算式往下推，看看会不会有数字重复，或者有格子无数可填。","Try %s = %d. Follow the cage clues and watch for a repeat or a cell with no choices left.") % [at,s.query]
			return L.say("先在 %s 试一个候选数，看看其他格子还能不能填。","Try a candidate in %s and see whether every other cell still has a choice.") % at
	return L.say("看 %s 所在的行和列。已经出现了哪些数？","Check the row and column through %s. Which digits are already in use?") % at

static func outcome(m,s: Dictionary) -> String:
	var at := cell(m,s.target)
	if s.technique=="unknown": return L.say("还不能排除 %s 的 %d，先保留这条笔记。","We cannot rule out %s = %d yet. Keep this note for now.") % [at,s.query]
	if s.technique=="correct": return L.say("擦掉 %s 的 %d，先把这一格留空。","Erase %s = %d and leave it empty for now.") % [at,m.state["values"][s.target]]
	if s.technique=="lookup": return L.say("题库答案为 %s = %d。","The answer key gives %s = %d.") % [at,s.result]
	if s.result: return L.say("%s 填 %d。","%s must be %d.") % [at,s.result]
	var text := L.say("%s 划掉 %s。","%s cannot be %s.") % [at,names(s.eliminate)]
	if not s.has("query") and s.remaining:
		text += L.say("还剩 %s。"," Remaining choices are %s.") % names(s.remaining)
	return text

static func book_example(m,s: Dictionary) -> bool:
	return m.n==6 and s.technique=="joint" and s.target==15 and s.eliminate==[5] and m.state["values"][12]==3 and m.group[15]==["9+",[10,15,16]] and m.group[13]==["30×",[13,14,19]]

# A frame always starts from the original proof. Ghost digits never become
# entries in the player's grid. Candidates can be shown without crossing
# anything out until the conclusion.
static func frame(s: Dictionary,text: String,marks: Dictionary={}) -> Dictionary:
	var focus := s.merged(marks,true)
	focus.eliminate = []
	# Distinguish a digit the player should rule out from a useful candidate.
	if not s.result and marks.get("focus_digits",{}).has(s.target):
		focus.to_exclude = s.eliminate
	focus.remove = marks.get("remove",false)
	return {"text":text,"focus":focus}

static func five(m,s: Dictionary) -> Array:
	return [
		frame(s,L.say("先假设 D3 填 5。9 − 5 = 4，E2 和 E3 同列，不能都填 2，只能用 1 和 3。","Assume D3 = 5. That leaves 9 − 5 = 4. E2 and E3 share a column, so 2 + 2 is out. They need 1 and 3."),{"source_cells":[10,16],"ghost":{15:5},"assume":15}),
		frame(s,L.say("A3 已有 3，同一行的 E3 不能再填 3。所以 E3 填 1，E2 填 3。","A3 already has 3, so E3 cannot repeat it in the same row. That puts 1 in E3 and 3 in E2."),{"source_cells":[10,16],"confirmed":[12,16],"ghost":{15:5,16:1,10:3},"assume":15}),
		frame(s,L.say("30× 一定用到 5。D3 占了第 3 行的 5，只能让 B4 填 5。B3 和 C3 相乘得 6，有哪些搭配？","30× needs a 5. D3 uses it in row 3, so B4 must be 5. Which pairs in B3 and C3 give 6?"),{"source_cells":[13,14,19],"confirmed":[19],"ghost":{15:5,16:1,10:3,19:5,13:"?",14:"?"},"assume":15}),
		frame(s,L.say("B3 和 C3 用 1 × 6 会和 E3 的 1 重复，用 2 × 3 会和 A3 的 3 重复。交换顺序也不行。","In B3 and C3, 1 × 6 repeats the 1 in E3. The pair 2 × 3 repeats the 3 in A3. Swapping the digits cannot help."),{"source_cells":[13,14,19],"conflict":[12,16],"ghost":{15:5,16:1,10:3,19:5,13:"?",14:"?"},"assume":15}),
		frame(s,L.say("两种搭配都不行。撤回试填，D3 可以排除 5。","Neither pair works. Undo the trial and rule out 5 at D3."),{"remove":true,"focus_digits":{15:[5]}})
	]

static func peer_with(m,i: int,d: int) -> int:
	for j in m.n*m.n:
		if j!=i and m.state["values"][j]==d and m.peer(i,j): return j
	return -1

static func line_single(m,s: Dictionary) -> Array:
	var used := []
	var evidence := []
	for i in s.source_cells:
		var d: int = m.state["values"][i]
		if d and d not in used:
			used.append(d)
			evidence.append(i)
	used.sort()
	return [frame(s,L.say("%s 所在的行和列已经用过 %s，不能再重复。","The row and column through %s already use %s. None of those digits can repeat.") % [cell(m,s.target),names(used)],{"confirmed":evidence})]

static func alternatives(rows: Array,op: String) -> String:
	var options := []
	for row in rows:
		var sorted: Array = row.duplicate()
		sorted.sort()
		if op in ["−","÷"]: sorted.reverse()
		var part := (" "+op+" ").join(sorted)
		if part not in options: options.append(part)
	return L.say(" 或 "," or ").join(options)

static func extremes(m,s: Dictionary) -> Array:
	var b: Dictionary = s.bounds
	var clue: String = m.group[s.target][0]
	var high: bool = b.upper
	var trial: int = s.eliminate.max() if high else s.eliminate.min()
	var limits := []
	var total := trial
	for i in b.parts:
		var d: int = b.parts[i]
		limits.append((L.say("%s 最多是 %d","%s is at most %d") if high else L.say("%s 至少是 %d","%s is at least %d")) % [cell(m,i),d])
		total = total+d if clue.ends_with("+") else total*d
	var eq := (" "+clue.right(1)+" ").join([trial]+b.parts.values())+" = "+str(total)
	var intro := L.say("看 %s 区。","In the %s cage, ") % clue+L.say("，",", ").join(limits)+L.say("。",".")
	var reason := L.say("如果 %s 填 %d，最多得到 %s，达不到 %s。","If %s = %d, the upper bound is %s, short of %s.") if high else L.say("如果 %s 填 %d，至少得到 %s，已经超过 %s。","If %s = %d, the lower bound is %s, above %s.")
	var body := reason % [cell(m,s.target),trial,eq,clue.left(-1)]
	if s.eliminate.size()>1: body += L.say("更小的数也不行。","Smaller digits also fail.") if high else L.say("更大的数也不行。","Larger digits also fail.")
	return [frame(s,intro,{"source_cells":b.parts.keys()}),frame(s,body,{"ghost":{s.target:trial},"assume":s.target})]

static func bridge(m,s: Dictionary) -> Array:
	var b: Dictionary = s.bridge
	var total: int = m.n*(m.n+1)/2
	var x: int = b.rest.filter(func(i): return i not in b.shared)[0]
	var y: int = b.extra
	var eq := " − ".join([total]+b.terms)+" = "+str(b.left)
	var first := L.say("%s的总和是 %d。扣掉已知的部分，%s 合计 %s。","The total for %s is %d. Subtract the known terms. The sum of %s is %s.") % [Rules.axis_name(m.n,s.unit),total,cells(m,b.rest),eq]
	var relation := cell(m,y)+" = "+cell(m,x)
	if b.delta: relation += (" + " if b.delta>0 else " − ")+str(absi(b.delta))
	var second := L.say("%s 区和上式都有 %s。两边去掉相同的格子，得到 %s。","The %s cage and the previous sum share %s. Cancel those cells to get %s.") % [m.group[y][0],cells(m,b.shared),relation]
	var last := L.say("%s 只能填 %s。按 %s，%s 只能填 %s。","%s allows %s. Using %s, %s is limited to %s.") % [cell(m,b.other),names(allowed(m,s,b.other)),relation,cell(m,s.target),names(s.remaining)]
	return [frame(s,first,{"source_cells":b.rest}),frame(s,second,{"source_cells":b.shared}),frame(s,last,{"source_cells":[x,y]})]

static func cage(m,s: Dictionary) -> Array:
	var at := cell(m,s.target)
	var clue: String = m.group[s.target][0]
	var places := cells(m,s.source_cells)
	var pages := []
	var rows: Array = s.get("rows",[])
	if s.source_cells.size()==2 and rows and (s.technique=="propagation" or rows.size()==1):
		var k: int = s.source_cells.find(s.target)
		var j: int = s.source_cells[1-k]
		var other := cell(m,j)
		var options := allowed(m,s,j)
		if s.technique=="propagation":
			var text := L.say("%s 只能用 %s。再看连接 %s 和 %s 的 %s 框。","%s can only use %s. Recheck the cage joining %s and %s with clue %s.") % [other,names(options),other,at,clue]
			pages.append(frame(s,text,{"remove":true,"focus_digits":{j:options}}))
			var branches := []
			for d in options:
				var possible := []
				for row in rows:
					if row[1-k]==d: possible.append(row[k])
				if possible:
					branches.append(L.say("%s 填 %d 时，%s 可填 %s。","With %s = %d, %s can take %s.") % [other,d,at,names(possible)])
			pages.append(frame(s," ".join(branches),{"remove":true,"focus_digits":{j:options,s.target:s.remaining}}))
			return pages
		var pair: Array = rows[0].duplicate()
		pair.sort()
		var text := L.say("%s 的 %s 框只能用 %s。","The cells %s with clue %s need %s.") % [places,clue,names(pair)]
		if clue.ends_with("+"):
			text = L.say("%s 和 %s 相加等于 %d，只能用 %d 和 %d。","%s and %s add up to %d. The only possible pair is %d and %d.") % [at,other,int(clue.left(-1)),pair[0],pair[1]]
		var marks := {}
		for index in [s.target,j]:
			var valid := allowed(m,s,index)
			marks[index] = pair.filter(func(d): return d in valid)
		pages.append(frame(s,text,{"source_cells":[j],"focus_digits":marks,"remove":true}))
		var occupied := peer_with(m,j,s.result)
		if m.state["values"][j]:
			text = L.say("%s 已填了 %d，另一个数留给 %s。","%s already has %d, leaving the other digit for %s.") % [other,rows[0][1-k],at]
		elif occupied>=0:
			text = L.say("%s 已有 %d，%s 不能再填 %d，所以 %s 只能填 %d。","%s already has %d. %s cannot repeat %d, so %s needs %d.") % [cell(m,occupied),s.result,other,s.result,other,rows[0][1-k]]
		else:
			text = L.say("对照行和列，%s 只能用 %s，余下的数留给 %s。","Checking the rows and columns leaves %s with %s. The other digit goes in %s.") % [other,names([rows[0][1-k]]),at]
		pages.append(frame(s,text,{"confirmed":[occupied] if occupied>=0 else [],"ghost":{j:rows[0][1-k]}}))
		return pages
	# Collapse permutations to arithmetic, keeping the constraints on the
	# other cells visible. A valid cage can contain identical off-line digits.
	var others := s.source_cells.duplicate() as Array
	others.erase(s.target)
	var evidence := []
	for i in others: evidence.append("%s (%s)" % [cell(m,i),names(allowed(m,s,i))])
	pages.append(frame(s,L.say("看 %s 框。先记下其他格能用的数，%s。","Check the %s cage. The other cells can use %s.") % [clue,names(evidence)],{"remove":true,"note_cells":others}))
	var combos := alternatives(rows,clue.right(1))
	if combos and combos.length()<92:
		var text := L.say("能凑出 %s 的搭配是 %s。","The combinations that fit %s are %s.") % [clue,combos]
		pages.append(frame(s,text,{"remove":true}))
	var options := []
	for d in s.remaining:
		var example := rows.filter(func(row): return row[s.source_cells.find(s.target)]==d)
		if example:
			var row: Array = example[0]
			options.append(L.say("%s 用 %d 时，其余格可依次填 %s。","For %s = %d, the other cells can take %s in order.") % [at,d,names(others.map(func(i): return row[s.source_cells.find(i)]))])
	if options: pages.append(frame(s," ".join(options),{"remove":true,"focus_digits":{s.target:s.remaining}}))
	return pages

static func subsets(m,s: Dictionary) -> Array:
	var line := Rules.axis_name(m.n,axis(m,s))
	var at := cell(m,s.target)
	var where := cells(m,s.source_cells)
	if s.technique=="hidden_single":
		var text := L.say("%s必须有一个 %d。看其他空格的候选数，都没有 %d，只有 %s 能放。","%s needs a %d. No other open cell allows %d, so only %s can take it.") % [line,s.result,s.result,at]
		return [frame(s,text,{"remove":true,"focus_digits":{s.target:[s.result]},"note_cells":s.source_cells})]
	var reserved: Array = s.get("reserved",[])
	var hidden: bool = s.technique.begins_with("hidden_")
	if not reserved:
		for d in range(1,m.n+1):
			var possible: Array = s.context.keys().filter(func(j): return d in allowed(m,s,j))
			if possible and (possible.all(func(j): return j in s.source_cells) if hidden else possible.any(func(j): return j in s.source_cells)): reserved.append(d)
	var focus := {}
	for i in s.source_cells: focus[i] = allowed(m,s,i).filter(func(d): return d in reserved)
	var first := L.say("看%s。%s 的候选数合起来只有 %s。","Look at %s. Together, %s can use only %s.") % [line,where,names(reserved)]
	var last := L.say("这些数刚好够填满 %s。%s 也在%s，不能再用 %s。","These digits fill %s. Since %s is also in %s, it cannot use %s.") % [where,at,line,names(s.eliminate)]
	if hidden:
		first = L.say("在%s里，%s 只能放进 %s。","In %s, the only places for %s are %s.") % [line,names(reserved),where]
		last = L.say("这些数刚好占满 %s。要是 %s 填了别的数，它们就会少一个位置。","Those digits fill %s. A different digit in %s would leave one of them without a place.") % [where,at]
	return [frame(s,first,{"remove":true,"focus_digits":focus}),frame(s,last,{"remove":true,"focus_digits":{s.target:s.eliminate}})]

static func lock(m,s: Dictionary) -> Array:
	var u := axis(m,s)
	var line := Rules.axis_name(m.n,u)
	if s.has("spots"):
		var d: int = s.reserved[0]
		var clue: String = m.group[s.target][0]
		var marks := {}
		for i in s.spots: marks[i] = [d]
		var first := L.say("%s只有 %s 能填 %d。它们都在 %s 区，因此这个区域必须在这些格子里用一次 %d。","In %s, only %s can take %d. The %s cage must use %d in one of those cells.") % [line,cells(m,s.spots),d,clue,d]
		var last := L.say("保留符合条件的搭配。%s 只能填 %s。","Keep the arrangements that meet this condition. %s can only take %s.") % [cell(m,s.target),names(s.remaining)]
		if s.rows.size()<=4:
			last = L.say("可用的组合有 %s。","The possible combinations are %s. ") % alternatives(s.rows,clue.right(1))+last
		return [frame(s,first,{"source_cells":s.spots,"focus_digits":marks}),frame(s,last)]
	var in_line: Array = s.source_cells.filter(func(i): return on_line(m,i,u))
	var clue: String = m.group[s.source_cells[0]][0]
	var combos := alternatives(s.get("rows",[]),clue.right(1))
	var first := L.say("看看 %s 的 %s 框，哪几个数每次都得用到？","Which digits must appear in %s with clue %s?") % [cells(m,s.source_cells),clue]
	if combos and combos.length()<=94:
		first = L.say("%s 要凑出 %s，可以选 %s。","To make %s with clue %s, use %s.") % [cells(m,s.source_cells),clue,combos]
	var anchors := {}
	for i in in_line: anchors[i] = allowed(m,s,i).filter(func(d): return d in s.eliminate)
	var last := L.say("无论怎么放，%s 都要用到 %s。%s 和它们同在%s，不能再用这些数。","In every case, %s use %s. The cell %s is also in %s, so it cannot repeat those digits.") % [cells(m,in_line),names(s.eliminate),cell(m,s.target),line]
	return [frame(s,first,{"remove":true}),frame(s,last,{"source_cells":in_line,"remove":true,"focus_digits":anchors})]

static func arithmetic(m,s: Dictionary) -> Array:
	var total: int = m.n*(m.n+1)/2
	var line := Rules.axis_name(m.n,axis(m,s))
	var at := cell(m,s.target)
	var taken := []
	var rest := []
	var formula := str(total)
	for i in s.source_cells:
		if i in taken: continue
		var group: Array = m.group[i]
		if group[0].ends_with("+") and group[1].all(func(j): return j in s.source_cells):
			taken.append_array(group[1])
			formula += " − "+group[0].left(-1)
			total -= int(group[0].left(-1))
		elif m.state["values"][i]:
			taken.append(i)
			total -= m.state["values"][i]
			formula += " − "+str(m.state["values"][i])
		else: rest.append(i)
	var pages := []
	var digits := range(1,m.n+1)
	if taken:
		var text := L.say("%s的总和是 %s = %d。扣掉 %s，剩下 %s 合计 %s = %d。","The total for %s is %s = %d. After subtracting %s, the cells %s need %s = %d.") % [line," + ".join(digits),m.n*(m.n+1)/2,cells(m,taken),cells(m,rest),formula,total]
		pages.append(frame(s,text,{"confirmed":taken,"source_cells":rest}))
	rest.erase(s.target)
	if s.technique=="parity":
		var odd := rest.filter(func(i): return allowed(m,s,i)[0]%2==1)
		var even := rest.filter(func(i): return i not in odd)
		var target_odd: bool = s.remaining[0]%2==1
		var parity := L.say("奇数","odd") if target_odd else L.say("偶数","even")
		var text := ""
		if not taken:
			var used := even if target_odd else odd
			var occupied := digits.filter(func(d): return d%2!=int(target_odd))
			var group := L.say("偶数","even") if target_odd else L.say("奇数","odd")
			text = L.say("%s要用到的%s是 %s。%s 都只能填%s，正好占满这些位置。","The %s digits in %s are %s. Only %s digits fit in %s, using all those positions.") % ([group,line,names(occupied),group,cells(m,used)] if L.english else [line,group,names(occupied),cells(m,used),group])
		else:
			var other_parity := L.say("奇数","odd") if odd.size()%2==1 else L.say("偶数","even")
			if odd: text += L.say("%s 只能填奇数。","%s can only be odd. ") % cells(m,odd)
			if even: text += L.say("%s 只能填偶数。","%s can only be even. ") % cells(m,even)
			if rest: text += L.say("这几格相加是%s。要凑成 %d，","Their sum is %s. To reach %d, ") % [other_parity,total]
		text += L.say("%s 只能填%s。","%s must be %s.") % [at,parity]
		pages.append(frame(s,text,{"source_cells":rest,"remove":true,"note_cells":rest}))
	else:
		for d in s.eliminate:
			var left: int = total-d
			var text := L.say("如果 %s 填 %d，%s 就得凑出 %d − %d = %d。","If %s = %d, %s would need %d − %d = %d.") % [at,d,cells(m,rest),total,d,left]
			if not rest:
				text = L.say("只剩 %s 这一个空格，必须补足 %d。","Only %s is empty. It must supply the full %d.") % [at,total]
			elif rest.size()==1:
				if d==left: text += L.say("这样同一行或列就有两个 %d。","That repeats %d in the same line.") % d
				else: text += L.say("可 %s 只能填 %s。","But %s can take only %s.") % [cells(m,rest),names(allowed(m,s,rest[0]))]
			else:
				var possible := []
				for i in digits:
					if i!=d and left-i>i and left-i<=m.n and left-i!=d: possible.append([i,left-i])
				if possible:
					text += L.say("只能选 %s，和两格的候选数对不上。","Only %s fit the sum, but neither cell order works.") % alternatives(possible,"+")
				else: text += L.say("找不到两个不同的数，既能凑出这个和，又能避开 %d。","No two distinct digits make that sum without reusing %d.") % d
			pages.append(frame(s,text,{"ghost":{s.target:d},"assume":s.target,"source_cells":rest,"remove":true,"note_cells":rest}))
			if not rest: break
	return pages

static func overlap(m,s: Dictionary,d: int,trials: Array) -> Array:
	# Try to explain a whole family of assignments with one shared row or
	# column. Check every pair of real cage possibilities before doing so.
	for u in 2*m.n:
		var a: Array = s.left.filter(func(i): return on_line(m,i,u))
		var b: Array = s.right.filter(func(i): return on_line(m,i,u))
		if not a or not b: continue
		var same := true
		var reasons := []
		for other in s.right_rows:
			var values: Array = b.map(func(i): return other[s.right.find(i)])
			values.sort()
			if values in reasons: continue
			for row in trials:
				if not a.any(func(i): return row[s.left.find(i)] in values):
					same = false
					break
			if not same: break
			reasons.append(values)
		if not same: continue
		var at := cell(m,s.target)
		var line := Rules.axis_name(m.n,u)
		var left: String = m.group[s.target][0]
		var right: String = m.group[s.right[0]][0]
		var others: Array = s.left.duplicate()
		others.erase(s.target)
		var combos := alternatives(trials.map(func(row): return others.map(func(i): return row[s.left.find(i)])),left.right(1))
		var first := L.say("假设 %s 填 %d。看 %s 框，%s 只能用 %s。","Assume %s = %d. In the %s cage, %s must use %s.") % [at,d,left,cells(m,others),combos]
		if left.ends_with("×") and others.size()>1:
			first = L.say("假设 %s 填 %d。%s 的乘积就是 %d ÷ %d = %d，只能用 %s。","Assume %s = %d. The product in %s is %d ÷ %d = %d, so use %s.") % [at,d,cells(m,others),int(left.left(-1)),d,int(left.left(-1))/d,combos]
		var marks := {"ghost":{s.target:d},"assume":s.target,"source_cells":others}
		var pages := [frame(s,first,marks)]
		var used: Array = a.map(func(i): return trials[0][s.left.find(i)])
		used.sort()
		var identical := trials.all(func(row):
			var current: Array = a.map(func(i): return row[s.left.find(i)])
			current.sort()
			return current==used)
		if identical and a.size()+b.size()==m.n and right.ends_with("+") and s.right.size()==b.size()+1:
			var spare := range(1,m.n+1).filter(func(n): return n not in used)
			var outside: int = s.right.filter(func(i): return i not in b)[0]
			var required := int(right.left(-1))
			for v in spare: required -= v
			if required<1 or required>m.n:
				var text := L.say("%s的 %s 已经用掉 %s，所以 %s 只剩 %s。","In %s, %s use %s. That leaves %s with %s.") % [line,cells(m,a),names(used),cells(m,b),names(spare)]
				pages.append(frame(s,text,marks.merged({"source_cells":a+b},true)))
				text = L.say("要凑出 %s，%s 必须填 %s − %s = %d。可这题只用 1 到 %d，所以试填的 %d 不成立。","To make %s, %s would need %s − %s = %d. The digits only run from 1 to %d, so the trial %d fails.") % [right,cell(m,outside),right.left(-1)," − ".join(spare),required,m.n,d]
				pages.append(frame(s,text,marks.merged({"source_cells":b,"conflict":[outside]},true)))
				return pages
		var sets := []
		for group in reasons: sets.append(L.say("和"," and ").join(group))
		var text := L.say("要满足 %s，%s 只能用 %s。","To satisfy %s, %s can only use %s.") % [right,cells(m,b),L.say(" 或 "," or ").join(sets)]
		pages.append(frame(s,text,marks.merged({"source_cells":s.right},true)))
		for group in reasons:
			var conflict := a.filter(func(i): return trials.any(func(row): return row[s.left.find(i)] in group))
			var why := L.say("%s 如果用 %s，就会和%s的 %s 重复。","If %s use %s, a digit repeats in %s at %s.") % [cells(m,b),names(group),line,cells(m,conflict)]
			pages.append(frame(s,why,marks.merged({"conflict":conflict,"source_cells":b},true)))
		return pages
	return []

static func joint(m,s: Dictionary) -> Array:
	if book_example(m,s): return five(m,s)
	var pages := []
	if not s.has("left"): return [frame(s,s.why)]
	for d in s.eliminate:
		var trials: Array = s.left_rows.filter(func(row): return row[s.left.find(s.target)]==d)
		var shared := overlap(m,s,d,trials)
		if shared:
			pages.append_array(shared)
			continue
		# When two or more lines matter, show each trial and the exclusions
		# it forces in the other cage, instead of counting failed arrangements.
		for row in trials:
			var ghost := {}
			var trial := []
			for k in row.size():
				ghost[s.left[k]] = row[k]
				trial.append("%s = %d" % [cell(m,s.left[k]),row[k]])
			var blocked := {}
			var conflict := []
			for pair in s.links:
				var j: int = s.right[pair[1]]
				var digit: int = row[pair[0]]
				if not s.right_rows.any(func(other): return other[pair[1]]==digit): continue
				if not blocked.has(j): blocked[j] = []
				if digit not in blocked[j]: blocked[j].append(digit)
				if j not in conflict: conflict.append(j)
			var restrictions := []
			for i in blocked:
				restrictions.append(L.say("%s 不能填 %s","%s cannot use %s") % [cell(m,i),names(blocked[i])])
			var text := L.say("试填 %s。同行或同列不能重复，所以%s。这样凑不出 %s。","Try %s. To avoid a repeat, %s. That makes %s impossible.") % [names(trial),names(restrictions),m.group[s.right[0]][0]]
			pages.append(frame(s,text,{"ghost":ghost,"assume":s.target,"conflict":conflict,"remove":true}))
	return pages

static func contradiction(m,s: Dictionary) -> Array:
	return preload("res://hints/trial.gd").frames(m,s)

static func correction(m,s: Dictionary) -> Array:
	var value: int = m.state["values"][s.target]
	var i := peer_with(m,s.target,value)
	var at := cell(m,s.target)
	if i>=0:
		var text := L.say("%s 和 %s 都填了 %d，同一行或列不能重复。","%s and %s both contain %d. A digit cannot repeat in one line.") % [at,cell(m,i),value]
		return [frame(s,text,{"conflict":[i,s.target]})]
	var clue: String = m.group[s.target][0]
	var goal := int(clue.left(-1))
	if clue.ends_with("+") and value+s.source_cells.size()-1>goal:
		return [frame(s,L.say("%s 已经填了 %d，其他格最少都要填 1，总和会超过 %d。","%s has %d. Even using 1 in each remaining cell would exceed %d.") % [at,value,goal])]
	return [frame(s,L.say("核对题库答案后，发现 %s 的 %d 填错了。先擦掉它，再根据 %s 重新判断。","The answer key shows that %s = %d is incorrect. Erase it and recheck the %s clue.") % [at,value,clue])]

static func frames(m,s: Dictionary) -> Array:
	if s.has("bounds"): return extremes(m,s)
	if s.has("bridge"): return bridge(m,s)
	match s.technique:
		"line_single": return line_single(m,s)
		"cage_single","propagation": return cage(m,s)
		"single":
			var text := L.say("%s 只剩一个候选数。","%s has just one candidate left.") % cell(m,s.target)
			if s.has("previous"): text = L.say("%s 排除 %s 后，只剩一个候选数。","Ruling out %s at %s leaves just one choice.") % ([names(s.previous),cell(m,s.target)] if L.english else [cell(m,s.target),names(s.previous)])
			return [frame(s,text,{"remove":true,"focus_digits":{s.target:s.remaining}})]
		"hidden_single","naked_2","naked_3","hidden_2","hidden_3": return subsets(m,s)
		"lock": return lock(m,s)
		"sum","parity": return arithmetic(m,s)
		"joint": return joint(m,s)
		"contradiction": return contradiction(m,s)
		"correct": return correction(m,s)
		"lookup": return [frame(s,L.say("暂时找不到能证明下一步的推法。点「查看结论」会直接显示 %s 的题库答案。","There is no proof of a next move yet. Show conclusion reveals the answer key for %s.") % cell(m,s.target))]
	return [frame(s,L.say("试填 %s = %d 后还没有找到矛盾。现在不能确定它一定对，也不能把它划掉。","Trying %s = %d has not exposed a conflict. This neither proves the digit nor rules it out.") % [cell(m,s.target),s.query])]

static func brief(m,s: Dictionary) -> String:
	return frames(m,s)[0].text

# Only line and cage constraints are available to this query. No solution lookup.
static func candidate(m,i: int,d: int,linked:=true) -> Dictionary:
	var v: Array = m.state["values"]
	var solver := preload("res://hints/next_move.gd").new(m,linked)
	var start := solver.verified_masks().duplicate()
	var domain := start.duplicate()
	domain[i] = 1<<d
	solver.budget = Rules.TRIAL_BUDGET
	var report := {}
	var reason := solver.probe(domain,Rules.TRIAL_DEPTH,report)
	if reason and book_example(m,{"technique":"joint","target":i,"eliminate":[d]}) and v.count(0)==34:
		for step in solver.next(v):
			if book_example(m,step):
				step.query = d
				return step
	var why := L.say("暂时不能排除 %s 的 %d。","Cannot rule out %s = %d yet.") % [cell(m,i),d]
	if reason: why = L.say("如果 %s 填 %d，%s。","If %s = %d, %s.") % [cell(m,i),d,reason]
	var step := {"target":i,"source_cells":m.group[i][1],"technique":"contradiction" if reason else "unknown",
		"eliminate":[d] if reason else [],"remaining":[],"why":why,"result":0,
		"context":{i:m.state.notes[i]},"query":d}
	if reason: solver.attach_trial(step,start,report,reason)
	return step
