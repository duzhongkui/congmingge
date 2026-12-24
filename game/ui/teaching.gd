extends RefCounted

const RoundModel = preload("res://round.gd")
const L = preload("res://locale.gd")
# Keep the example independent of puzzle order, saves and the player's pencil marks.
const EXAMPLE := [
	[1,4,2,3, 2,3,1,4, 3,2,4,1, 4,1,3,2],
	[["5+",[0,1]],["2",[2]],["3",[3]],["2",[4]],["4+",[5,6]],["4÷",[7,11]],
	["6×",[8,9]],["7+",[10,14]],["4",[12]],["1",[13]],["2",[15]]]
]
const TOTAL := 6
var h
var demo
var board
var step := 0
var from_home := false
var bars := []
var count: Label
var heading: Label
var body: Label
var example: Label
var skip: Button
var prev: Button
var advance: Button
var mascot: TextureRect
var motion: Tween

func _init(host) -> void:
	h = host

func open(home:=false,index:=0) -> void:
	from_home = home
	h.screen("teaching")
	demo = RoundModel.new(EXAMPLE)
	var extra: int = h.panel_height()-1280
	var top := 18+roundi(extra*0.36)
	mascot = h.mascot(38,top,112,82)
	mascot.pivot_offset = mascot.size/2
	h.label(L.say("玩法教学","How to play"),top,82,40,173,374)
	skip = h.flat(L.say("跳过教学","Skip"),538,top,166,82,close,"",25)
	bars.clear()
	for i in TOTAL:
		bars.append(h.sheet(40+i*108,top+99,100,9,5,0,Color.WHITE))

	var y := top+136
	var skin: Dictionary = h.Kit.board_colors(h.colors)
	h.sheet(24,y,672,672,26,9,skin.card)
	board = h.Board.new()
	board.model = demo
	board.prefs = h.data
	board.skin = skin
	board.typeface = h.growth.p.font
	board.coordinates = true
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.position = Vector2(80,y+56)
	board.size = Vector2.ONE*648
	board.scale = Vector2.ONE*596/648
	h.panel.add_child(board)

	y += 694
	var height := 257+roundi(extra*0.16)
	h.sheet(24,y,672,height,26,9)
	h.sheet(52,y+24,106,48,24,0,h.colors.key)
	count = h.label("",y+24,48,24,52,106)
	count.add_theme_color_override("font_color",h.colors.onkey)
	heading = h.label("",y+15,66,31,178,490)
	heading.add_theme_font_override("font",h.font_bold)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	body = h.label("",y+80,height-162,27,56,608)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	h.sheet(52,y+height-75,616,56,17,0,h.colors.card.lerp(h.colors.key,0.09))
	example = h.label("",y+height-75,56,26,60,600)
	example.add_theme_color_override("font_color",h.colors.key)
	y += height+26+roundi(extra*0.10)
	prev = h.btn(L.say("上一步","Back"),24,y,232,previous,94,false,29)
	advance = h.btn("",272,y,424,next,94,true,31)
	show_step(index)

func show_step(index: int) -> void:
	if h.page!="teaching": return
	step = clampi(index,0,TOTAL-1)
	if not from_home and not h.data.intro: h.model.state.teaching = step
	var last := step==TOTAL-1
	skip.visible = not last
	prev.disabled = step==0
	prev.modulate.a = 0.5 if prev.disabled else 1.0
	advance.text = L.say("下一步","Next")
	if last:
		advance.text = L.say("返回首页","Back to home") if from_home else L.say("开始游戏","Start game")
	count.text = "%d / %d" % [step+1,TOTAL]
	for i in TOTAL:
		bars[i].modulate = h.colors.key if i<=step else h.colors.edge
	if motion: motion.kill()
	mascot.rotation = 0
	board.finish_marks()
	board.landing = 0
	demo.state["values"][0] = 1 if step>=4 else 0
	demo.state["values"][1] = 4 if step>=4 else 0
	var moving: bool = h.growth.p.effects and h.data.effects_strength>0
	match step:
		0:
			explain(L.say("认识棋盘","Meet the grid"),
				L.say("这是一个 4 × 4 棋盘。大数字已经固定，接下来看看怎样推算空格里的数。","On this 4 × 4 board, the large digits are fixed. Let’s see how to work out the missing ones."),
				L.say("每格填一个数，选 1、2、3 或 4","Use 1, 2, 3 or 4 in each cell"))
			board.focus_step = {}
		1:
			explain(L.say("每行、每列不重复","No repeats"),
				L.say("看左上角的 A1。第一行和 A 列都已经有 2，如果再填 2，就会重复。","Row 1 and column A both have a 2. Putting 2 in A1 would break both rules."),
				L.say("同一行或同一列，每个数字只能用一次","Each digit appears once per row and column"))
			board.focus_step = {"source_cells":[1,2,3,4,8,12],"target":0,"ghost":{0:2},"conflict":[0,2,4]}
			if moving:
				board.focus_step.source_cells = [1,2,3]
				board.focus_step.conflict = [0,2]
				motion = board.create_tween()
				motion.tween_interval(0.54)
				motion.tween_callback(func():
					board.focus_step.source_cells.append_array([4,8,12])
					board.focus_step.conflict.append(4)
					board.queue_redraw())
		2:
			explain(L.say("粗线围出运算区","Follow the bold lines"),
				L.say("看左上角的两格。5+ 表示这两个数相加等于 5。只看加法，有两种搭配。","The two highlighted cells form a cage. The 5+ clue means their digits add up to 5. Two pairs work."),
				L.say("1 + 4 = 5     或     2 + 3 = 5","1 + 4 = 5     or     2 + 3 = 5"))
			board.focus_step = {"source_cells":[0,1],"target":-1}
		3:
			explain(L.say("排除重复的数","Rule out repeats"),
				L.say("小数字表示可能的填法。第一行已有 2 和 3，所以左边两格都能排除这两个数。","Small digits show possible choices. Row 1 already has 2 and 3, so both are crossed out in A1 and B1."),
				L.say("只剩 1 和 4，它们刚好相加等于 5","Only 1 and 4 remain, and they add up to 5"))
			board.focus_step = {"source_cells":[2,3],"target":-1,"cut":{0:[2,3],1:[2,3]},
				"conflict":[],"additions":{},"focus_digits":{0:[1,4],1:[1,4]}}
		4:
			explain(L.say("确定位置","Place the pair"),
				L.say("A 列最下面已经有 4，所以 A1 只能填 1。要让两格相加等于 5，B1 就要填 4。","Column A already has a 4 at the bottom, so A1 must be 1. That leaves 4 for B1 to make 5."),
				"A1 = 1          B1 = 4          1 + 4 = 5")
			board.focus_step = {"source_cells":[12],"target":-1,"confirmed":[0,1]}
			if moving:
				board.focus_step.confirmed = []
				motion = board.create_tween()
				for i in 2:
					demo.state["values"][i] = 0
					motion.tween_callback(place.bind(i))
					motion.tween_method(land,0.22,0.0,0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		5:
			explain(L.say("准备好啦！","Ready to play!"),
				L.say("每行每列不重复，每个粗框都要算对。遇到难题时，可以用笔记记下可能的数，或点提示找思路。","Use each digit once per row and column. Match each cage clue. Try notes or a hint if you get stuck."),
				L.say("填错了？点「撤销」就能退回上一步","Tap Undo to take back your last move"))
			board.focus_step = {"source_cells":[],"target":-1,"confirmed":[0,1]}
			if moving:
				motion = mascot.create_tween().set_trans(Tween.TRANS_SINE)
				for angle in [-0.13,0.11,-0.07,0.0]:
					motion.tween_property(mascot,"rotation",angle,0.14)
	board.show_hint_marks(moving and step in [1,3])
	board.queue_redraw()

func explain(title: String,text: String,detail: String) -> void:
	heading.text = title
	body.text = text
	example.text = detail

func place(i: int) -> void:
	demo.state["values"][i] = demo.answer[i]
	board.focus_step.confirmed.append(i)
	board.waves_from = i

func land(amount: float) -> void:
	board.landing = amount
	board.queue_redraw()

func next() -> void:
	if step==TOTAL-1: close()
	else: show_step(step+1)

func previous() -> void:
	if step>0: show_step(step-1)

func close() -> void:
	h.finish_intro()
