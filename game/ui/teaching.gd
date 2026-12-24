extends RefCounted

## A read-only, step-by-step rules lesson. It never uses the active round or
## writes a move to the player's history.
const RoundModel = preload("res://round.gd")
const Rules = preload("res://reasoner.gd")
const L = preload("res://locale.gd")

var h
var demo
var board
var step := 0
var total := 7
var base_values: Array = []
var target := -1
var cage_cells: Array = []

func _init(host) -> void:
	h = host

func open() -> void:
	step = 0
	demo = RoundModel.new(h.library.get_puzzle("4-0",0))
	base_values = demo.state["values"].duplicate()
	target = _find_target()
	cage_cells = demo.group[target][1].duplicate() if target>=0 else []
	_apply_demo()
	render()

func _find_target() -> int:
	for i in demo.n*demo.n:
		if demo.fixed(i): continue
		var cage: Array = demo.group[i][1]
		if cage.size()>1: return i
	for i in demo.n*demo.n:
		if not demo.fixed(i): return i
	return 0

func _apply_demo() -> void:
	demo.state["values"] = base_values.duplicate()
	demo.state.notes.fill(0)
	demo.state.automatic.fill(0)
	demo.state.excluded.clear()
	demo.state.strikes.clear()
	demo.state.premises.clear()
	demo.state.edited_notes.clear()
	demo.state.omitted.clear()
	demo.selected = target
	demo.rebuild_filter()
	demo.auto_notes()

func _line_cells() -> Array:
	var cells := []
	if target<0: return cells
	for i in demo.n*demo.n:
		if i==target: continue
		if i/demo.n==target/demo.n or i%demo.n==target%demo.n:
			if demo.state["values"][i]: cells.append(i)
	return cells

func _focus() -> Dictionary:
	if target<0: return {}
	match step:
		1: return {"source_cells":cage_cells,"target":target}
		2: return {"source_cells":_line_cells(),"target":target}
		3:
			var options: Array = []
			var bits: int = demo.visible_notes(target,h.data.link_notes)
			for d in range(1,demo.n+1):
				if bits & (2<<d): options.append(d)
			var wrong := options.filter(func(d): return d!=demo.answer[target])
			return {"source_cells":_line_cells(),"target":target,"focus_digits":{target:options},"eliminate":wrong}
		4: return {"source_cells":cage_cells,"target":target,"focus_digits":{target:[demo.answer[target]]}}
		5: return {"source_cells":cage_cells,"target":target,"confirmed":[target],"ghost":{target:demo.answer[target]}}
	return {}

func _text() -> String:
	var at := Rules.coordinate(demo.n,target) if target>=0 else ""
	match step:
		0: return L.say("先认识聪明格。每行、每列都要各使用一次 1 到 4，粗框内还要满足左上角的运算目标。","First, learn the grid. Each row and column uses 1 to 4 once, and every cage must meet its operation clue.")
		1: return L.say("先观察 %s 所在的区域。区域左上角的数字和运算符，规定这里的数字组合。","Look at the cage containing %s. Its corner clue defines the number combination for these cells.") % at
		2: return L.say("再观察 %s 的行和列。已经出现的数字不能重复，因此候选数会继续减少。","Now check the row and column through %s. Existing digits cannot repeat, so the candidates shrink.") % at
		3: return L.say("把不符合行列或区域条件的候选数划掉，留下的数字才有机会成为答案。","Cross out candidates that break the row, column or cage rule. The remaining candidates can still be answers.")
		4: return L.say("对照区域组合和相邻格，继续排除不可能的组合。这个格子的答案会逐渐清晰。","Compare the cage combinations with nearby cells. Impossible combinations fall away and the answer becomes clear.")
		5: return L.say("当一个数字只剩一个位置时，就可以确定这一格。填入后，同行、同列和同区域会继续更新。","When a digit has one possible place, the cell is determined. Filling it updates its row, column and cage.")
		6: return L.say("自动笔记、区域组合、提示和撤销都是辅助功能。正式游戏中可以按自己的节奏使用。","Auto notes, combinations, hints and undo are optional helpers. Use them at your own pace in a real game.")
	return L.say("规则教学完成。现在可以开始第一局正式挑战。","The rules lesson is complete. You are ready for your first real puzzle.")

func render() -> void:
	h.screen("teaching")
	h.label(L.say("玩法教学","How to play"),55,72,34,110,500)
	h.label(L.say("只需观察步骤，点击下一步继续","Watch the steps and tap Next to continue"),122,39,21,110,500).add_theme_color_override("font_color",h.colors.soft)
	h.sheet(30,178,660,660,24,8,h.colors.card)
	board = h.Board.new()
	board.model = demo
	board.prefs = h.data
	board.skin = h.Kit.board_colors(h.colors)
	board.typeface = h.growth.p.font
	board.mode = 2
	board.coordinates = true
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.position = Vector2(36,184)
	board.size = Vector2.ONE*648
	board.focus_step = _focus()
	board.show_removals = step==3
	h.panel.add_child(board)
	var bottom: int = h.panel_height()-238
	h.sheet(30,bottom-20,660,226,25,8,h.colors.card)
	h.label("%d / %d" % [step+1,total],bottom-4,36,22,55,90).add_theme_color_override("font_color",h.colors.key)
	h.label(_text(),bottom+35,76,22,55,610).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var prev: Button = h.btn(L.say("上一步","Back"),42,bottom+128,190,previous,70,false,24)
	prev.disabled = step==0
	h.btn(L.say("跳过教学","Skip"),254,bottom+128,190,h.finish_intro,70,false,24)
	h.btn(L.say("下一步","Next"),466,bottom+128,212,next,70,true,24)

func next() -> void:
	if step+1>=total:
		h.finish_intro()
		return
	step += 1
	_apply_demo()
	render()

func previous() -> void:
	if step<=0: return
	step -= 1
	_apply_demo()
	render()

func close() -> void:
	h.finish_intro()
