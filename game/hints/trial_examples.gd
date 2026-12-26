extends RefCounted

# Two worked examples, like the illustrated D3 lesson. The live solver must
# already have proved the elimination and the exact split. Match all premises
# used below before replacing a longer search with a shorter human proof.
const L = preload("res://locale.gd")

static func matches(m,values: Dictionary,groups: Dictionary) -> bool:
	if m.state["values"].count(0)!=81-values.size(): return false
	for i in values:
		if m.state["values"][i]!=values[i]: return false
	for clue in groups:
		var cells: Array = groups[clue]
		if m.group[cells[0]]!=[clue,cells]: return false
	return true

static func example(m,s: Dictionary) -> String:
	if m.n!=9 or not s.has("split"): return ""
	if s.target==55 and s.eliminate==[3] and s.split==69 and s.choices==[2,3]:
		if matches(m,{9:7,15:1,24:7,30:6,75:1,77:6,80:2},{
			"3÷":[0,1],"18×":[6,7],"6×":[27,36],"6+":[33,34],"8+":[16,25],
			"19+":[42,43,51],"7+":[69,78],"15+":[70,79]}) and m.group[73]==["3÷",[73,74]]:
			return "b7"
	if s.target==27 and s.eliminate==[5] and s.split==0 and s.choices==[1,2]:
		if matches(m,{10:6,11:2,38:1,42:4,44:5,47:8,48:1,51:6,54:3,55:1,57:2,72:6,73:2},{
			"13+":[0,1,2],"21+":[3,4,13],"4−":[5,6],"7−":[7,8],"15+":[9,18,27],
			"21×":[28,37],"20+":[36,45,46],"11+":[30,39]}) and m.group[63]==["4−",[63,64]] and m.group[19]==["15+",[19,20,29]] and m.group[32]==["13+",[32,41]]:
			return "a4"
	return ""

static func summary(m,s: Dictionary) -> String:
	match example(m,s):
		"b7":
			return L.say("假设 B7 = 3，G8 只剩 2 和 3。\n若 G8 填 2，G4、H4 要用 2 和 4，却都不能填 2。\n若 G8 填 3，G1 和 G7 就得同填 9。\n两种填法都不行，划掉 B7 的 3。","Suppose B7 = 3. G8 must be 2 or 3.\nWith G8 = 2, neither G4 nor H4 can take the 2 needed for 6+.\nWith G8 = 3, G1 and G7 both need 9.\nNeither works. Remove 3 at B7.")
		"a4":
			return L.say("假设 A4 = 5，A1 只剩 1 和 2。\n若 A1 填 1，E2 至少要填 10，超过上限 9。\n若 A1 填 2，C4 需要 3 或 4，但这一行已用掉这两个数。\n所以划掉 A4 的 5。","Suppose A4 = 5. A1 must be 1 or 2.\nWith A1 = 1, E2 needs at least 10, above the limit of 9.\nWith A1 = 2, C4 needs 3 or 4, but both are taken in that row.\nRemove 5 at A4.")
	return ""

var lesson
var path: Dictionary
var ghost: Dictionary
var cuts: Dictionary
var pages: Array

func _init(host,assumptions: Dictionary,digits: Dictionary,removed: Dictionary,result: Array) -> void:
	lesson = host
	path = assumptions
	ghost = digits
	cuts = removed
	pages = result

func show(text: String, cells: Array, forced: Dictionary={}, conflicts: Array=[]) -> void:
	ghost.merge(forced,true)
	pages.append(lesson.page(text,path,ghost,cells,cuts,conflicts))

func b7() -> void:
	if path.size()==1:
		cuts[73] = [3]
		show(L.say("第 9 行已有 1、2、6，B9 和 C9 的 3÷ 区只能用 3 和 9。B7 试了 3，同列的 B9 就只能填 9。","Row 9 already has 1, 2 and 6. The 3÷ cage needs 3 and 9. With B7 = 3, B9 must be 9."),[55,73,74,75,77,80],{73:9})
		cuts[74] = [9]
		show(L.say("B9 = 9。要满足 3÷，只能是 9 ÷ 3 = 3，所以 C9 填 3。","B9 = 9. The only way to get 3 is 9 ÷ 3 = 3, so C9 = 3."),[73,74],{74:3})
		show(L.say("看左上角的 3÷ 区。B 列已经用了 3 和 9，B1 只能填 1、2 或 6。","Look at the 3÷ cage at the top left. Column B already uses 3 and 9, leaving 1, 2 or 6 for B1."),[0,1,55,73])
		show(L.say("如果 B1 填 2 或 6，A1 和 B1 就会用掉 2 和 6。这样同一行的 18× 区既不能用 2 × 9，也不能用 3 × 6。","If B1 were 2 or 6, A1 and B1 would take both. The 18× cage in that row would lose both 2 × 9 and 3 × 6."),[0,1,6,7])
		show(L.say("所以 B1 只能填 1，A1 填 3。第 1 行已有 3，G1 和 H1 只能用 2 × 9。","That leaves B1 = 1 and A1 = 3. With 3 taken in row 1, G1 and H1 must use 2 × 9."),[0,1,6,7],{1:1,0:3})
		show(L.say("现在 G1 需要 2 或 9。看看同列的 G8 会占用哪个数。第 9 行只缺 4、5、7、8，G8 + G9 = 7，只能用 2 + 5 或 3 + 4。","G1 needs 2 or 9. Check G8 in the same column. Row 9 lacks 4, 5, 7 and 8, so G8 + G9 = 7 requires 2 + 5 or 3 + 4."),[6,69,78])
	elif path[69]==2:
		show(L.say("如果 G8 = 2，G1 就只能填 9，H1 填 2。","With G8 = 2, G1 must be 9 and H1 must be 2."),[6,7,69],{6:9,7:2})
		left_product()
		show(L.say("A4 已用掉 1。G4 和 H4 要凑成 6，只能用 2 和 4。但 G8 和 H1 分别占了两列的 2，两个位置都不能填 2。","G4 and H4 cannot use 1, so they need 2 and 4. G8 and H1 block 2 in both columns."),[27,69,7],{},[33,34])
	else:
		show(L.say("G8 = 3，G9 只能填 4，因为 3 + 4 = 7。","G8 = 3 forces G9 = 4 because 3 + 4 = 7."),[69,78],{78:4})
		left_product()
		show(L.say("A4 已用掉 1。G4 和 H4 要凑成 6，只能用 2 和 4。G9 已经是 4，所以 G4 = 2，H4 = 4。","A4 uses 1, so the 6+ cage needs 2 and 4. G9 already has 4, forcing G4 = 2 and H4 = 4."),[27,33,34,78],{33:2,34:4})
		show(L.say("G4 用掉了 2。第 1 行的 2 × 9 只能是 G1 = 9、H1 = 2。","G4 takes 2. The 2 × 9 pair in row 1 must be G1 = 9 and H1 = 2."),[6,7,33],{6:9,7:2})
		show(L.say("第 9 行已有 6 和 9，H8 + H9 = 15 只能用 7 和 8。H 列已有 2 和 7，H2 + H3 = 8 只能用 3 和 5。","Row 9 has 6 and 9, so H8 + H9 needs 7 and 8. With 2 and 7 taken in column H, H2 + H3 needs 3 and 5."),[7,16,25,70,79,73,77])
		show(L.say("H 列只剩 1、6、9。若 H5 填 1，G5 和 G6 就得同时填 9，同列重复。A5 又占用了 6，所以 H5 只能填 9。","Column H lacks 1, 6 and 9. H5 cannot be 1 because G5 and G6 cannot both be 9. A5 takes 6, so H5 = 9."),[36,42,43,51],{43:9})
		show(L.say("G 列总和是 45。扣掉 9、1、7、2、3、4，得到 G5 + G6 + G7 = 19。","Column G totals 45. Subtract 9, 1, 7, 2, 3 and 4 to get G5 + G6 + G7 = 19."),[6,15,24,33,42,51,60,69,78])
		show(L.say("19+ 区给出 G5 + G6 + H5 = 19。两边减去相同的 G5 和 G6，得到 G7 = H5 = 9。可 G1 已经是 9，同列重复了。","The cage gives G5 + G6 + H5 = 19. Cancel the shared terms. G7 = H5 = 9 repeats G1 in column G."),[42,43,51],{60:9},[6,60])

func left_product() -> void:
	show(L.say("A1 已经是 3，A4 × A5 不能用 2 × 3，只能用 1 × 6。D4 已经是 6，所以 A4 = 1，A5 = 6。","A1 uses 3, so A4 × A5 needs 1 × 6 instead of 2 × 3. D4 takes 6, forcing A4 = 1 and A5 = 6."),[0,27,30,36],{27:1,36:6})

func a4() -> void:
	if path.size()==1:
		show(L.say("看第 1 行的 13+ 区。B4 × B5 = 21，已经给 3 和 7 留了位置。B 列还有 1、2、6，所以 B1 只能填 4、5、8、9。","In the 13+ cage, check B1. B4 × B5 reserves 3 and 7. Column B also has 1, 2 and 6, leaving 4, 5, 8 or 9."),[0,1,2,10,28,37,55,73])
		show(L.say("C 列已有 1、2，C1 至少是 3。于是 A1 最多是 13 − 4 − 3 = 6。A 列已有 3、6，试填的 A4 又用了 5。","Column C has 1 and 2. C1 is at least 3, so A1 is at most 13 − 4 − 3 = 6. Column A uses 3, 6 and the trial 5."),[0,1,2,11,27,38,54,72])
		cuts[0] = [4]
		show(L.say("若 A1 填 4，B1 和 C1 要凑 9。B1 填 4 或 5 会让这行出现两个 4，填 8 或 9 又会让 C1 只剩 1 或 0。故 A1 只剩 1、2。","If A1 = 4, B1 and C1 must total 9. B1 = 4 or 5 repeats 4, while 8 or 9 makes C1 equal 1 or 0. That leaves 1 and 2 for A1."),[0,1,2,38])
		return
	if path[0]==1:
		show(L.say("H1 与 I1 相差 7，只能用 1 和 8，或 2 和 9。A1 占用了 1，所以只能用 2 和 9。","H1 and I1 differ by 7. With 1 taken at A1, only 2 and 9 work."),[0,7,8])
		show(L.say("第 1 行总和是 45。扣掉左边的 13+ 区和右边的 2、9，中间四格合计 45 − 13 − 2 − 9 = 21。","Row 1 totals 45. The four middle cells add up to 45 − 13 − 2 − 9 = 21."),[3,4,5,6])
		show(L.say("D1 + E1 + F1 + G1 = 21。\nD1 + E1 + E2 也等于 21。\n两边去掉 D1 和 E1，得到 E2 = F1 + G1。","D1 + E1 + F1 + G1 = 21.\nD1 + E1 + E2 = 21 as well.\nCancel D1 and E1 to get E2 = F1 + G1."),[3,4,5,6,13])
		show(L.say("F1 和 G1 相差 4。第 1 行已有 1、2。\n最小的一对是 3 和 7。E2 至少是 10，超过上限 9。","F1 and G1 differ by 4. With 1 and 2 taken, the smallest pair is 3 and 7. E2 would need at least 10, above the maximum of 9."),[0,5,6,7,8],{},[13])
		return
	show(L.say("A1 占用了 2。H1 和 I1 相差 7，只能用 1 和 8。中间四格合计 45 − 13 − 1 − 8 = 23。","A1 takes 2. H1 and I1 differ by 7, so they use 1 and 8. The four middle cells total 45 − 13 − 1 − 8 = 23."),[0,3,4,5,6,7,8])
	show(L.say("D1 + E1 + F1 + G1 = 23。\nD1 + E1 + E2 = 21。\n相减得到 F1 + G1 = E2 + 2，最多是 11。","D1 + E1 + F1 + G1 = 23.\nD1 + E1 + E2 = 21.\nSubtract to get F1 + G1 = E2 + 2, at most 11."),[3,4,5,6,13])
	show(L.say("F1 与 G1 相差 4。不能用 1、2、8，总和又不能超过 11，只能用 3 和 7。B1 与 C1 要凑 11，只剩 5 和 6。B2 已是 6。","F1 and G1 differ by 4. Without 1, 2 or 8 and with a sum at most 11, they need 3 and 7. B1 and C1 must total 11, leaving 5 and 6. B2 takes 6."),[0,1,2,5,6,10],{1:5,2:6})
	show(L.say("A2 + A3 = 15 − 5 = 10。A 列已经用了 2、3、5、6，只能用 1 和 9。A5、A6、A8 就只剩 4、7、8。","A2 + A3 = 15 − 5 = 10. Column A already uses 2, 3, 5 and 6, leaving 1 and 9. A5, A6 and A8 must use 4, 7 and 8."),[0,9,18,27,36,45,54,63,72])
	show(L.say("B 列给 3、7 留位后，B6 可用 4、8、9。C6 占了 8。若 B6 填 4，20+ 区最多得到 8 + 7 + 4 = 19。所以 B6 填 9。","B6 could take 4, 8 or 9, but C6 uses 8. With 4 at B6, the 20+ cage reaches at most 8 + 7 + 4 = 19. So B6 = 9."),[36,45,46,47],{46:9})
	show(L.say("A5 和 A6 要凑 11，只能用 4 和 7。G5 已有 4，所以 A5 填 7，A6 填 4，A8 留下 8。","A5 and A6 need 4 and 7 to total 11. G5 uses 4, forcing A5 = 7, A6 = 4 and A8 = 8."),[36,42,45,63],{36:7,45:4,63:8})
	show(L.say("A8 与 B8 相差 4，所以 B8 填 4。A5 占了 7，B5 只能填 3，B4 填 7。B 列最后缺的 8 放在 B3。","A8 and B8 differ by 4, so B8 = 4. A5 uses 7, leaving B5 = 3 and B4 = 7. The last digit in column B is B3 = 8."),[19,28,36,37,63,64],{64:4,37:3,28:7,19:8})
	show(L.say("第 5 行只缺 2、6、8、9。D7 已用 2，所以 D4 和 D5 不能用 2 + 9。D5 填 6 又会让 D4 与 A4 同为 5，只能填 8。","Row 5 needs 2, 6, 8 and 9. D7 blocks 2 + 9 in the 11+ cage. D5 = 6 would repeat A4 = 5 at D4, leaving D5 = 8."),[27,30,39,57],{39:8,30:3})
	show(L.say("F5 只剩 2、6、9。它与 F4 要凑 13，填 2 太小，填 6 会让 F4 与 B4 同为 7。只能 F5 填 9，F4 填 4。","F5 has 2, 6 or 9. To make 13, 2 is too small and 6 repeats B4 = 7 at F4. That forces F5 = 9 and F4 = 4."),[28,32,41],{41:9,32:4})
	show(L.say("C3 + C4 = 15 − 8 = 7。\nC 列已有 1、2，两格只能用 3 和 4。\n但 D4 和 F4 已占用 3 和 4，C4 无数可填。","C3 + C4 = 15 − 8 = 7. Column C already has 1 and 2, so only 3 and 4 fit. D4 and F4 take both, leaving C4 empty."),[11,19,20,30,32,38],{},[29])
