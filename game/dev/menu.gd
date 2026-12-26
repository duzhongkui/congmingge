extends RefCounted

const L = preload("res://locale.gd")
const PAGES := [
	["快捷","Quick"],["页面","Pages"],["棋盘","Board"],["结算","Results"],
	["日期","Dates"],["存档","Saves"],["设备","Device"],["记录","Notes"]]
var year := 0
var month := 1
const CASES := {
	"trial/b7":["B7 为什么不能填 3","Why not B7 = 3?"],"trial/a4":["A4 为什么不能填 5","Why not A4 = 5?"],
	"showcase":["快照 · 收尾 · 赏景","Snapshots · Finish · Scenes"],
	"slots/empty":["空快照位","Empty slots"],"slots/two":["两份快照","Two slots"],
	"slots/full":["快照已满","Full slots"],"slots/diff":["差异对比","Compare"],
	"slots/restore":["恢复与计分","Restore & score"],"slots/dense":["9×9 笔记","9×9 notes"],
	"finish/7":["专家 7×7","Expert 7×7"],"finish/8":["大师 8×8","Master 8×8"],"finish/9":["传奇 9×9","Legend 9×9"],
	"finish/wrong":["有错填","Error"],"finish/double":["同行两空","Two blanks"],"finish/last":["最后一格","Last cell"],
	"scenic/album":["江南十二景","Jiangnan"],"scenic/view":["全屏赏景","Full screen"],
	"scenic/locked":["未解锁背景","Locked scene"],"scenic/owned":["已收藏背景","Owned scene"],
	"scenic/month":["月度差一天","Month finale"],"scenic/year":["年度差一天","Year finale"],
	"effects":["本次更新 · 效果预览","What’s new · Preview"],
	"arrival/month":["月度背景","Monthly"],"arrival/year":["年度背景","Annual"],
	"arrival/batch":["同时解锁","Multiple"],"arrival/still":["关闭动效","No motion"],
	"arrival/near":["临近解锁","Almost there"],"arrival/first":["首胜结算","First win"],
	"notes/protect":["笔记保护测试","Note protection"],
	"move/last_gap":["优先 E4","E4 first"],"move/legend":["先补 D1","Fill D1 notes"],"move/marks":["数字标点","Punctuation"],"move/cage":["组合清理","Cage cleanup"],
	"move/pair":["数对批删","Pair"],"move/partial":["已删一部分","Partial pair"],
	"move/single":["只剩一数","Single"],"move/complete":["补全候选","Missing notes"],
	"move/bad":["候选纠错","Bad notes"],"move/values":["错填纠正","Wrong entries"],
	"notes/sum":["空盘求和","Empty grid"],"notes/hand":["手写笔记","Handwritten"],
	"notes/pair":["隐性数对","Hidden pair"],"notes/cross":["跨区域","Cross-cage"],
	"song/whisper":["试听《枕水轻吟》","Canal Lullaby"],
	"rewards":["等级奖励验证","Test rewards"],
	"journeys":["山河万里 · 最后一格","Two landscapes · last blank"],
	"month/full":["解锁所选月","Full month"],"month/last":["所选月差一天","Last day"],
	"month/year":["解锁全年","Full year"],"month/finale":["年度差一天","Year finale"],
	"month/all":["全部成就","All badges"],"month/reset":["清空测试","Reset test"],
	"first":["首次进入游戏","First launch"],"compare":["棋盘同题对照","Compare 6×6"],
	"last":["只剩最后一格","Last blank"],"multiple":["多局续玩","Multiple saves"],
	"dense":["9×9 密集笔记","9×9 notes"],"skipped":["已跳过引导","Skipped intro"],
	"interrupted":["引导中断","Paused intro"],"legacy":["旧版升级","Legacy save"],
	"new":["全新测试档","Fresh sandbox"],"copy":["复制正式进度","Copy player save"],
	"current":["复制正在玩的盘面","Copy current game"],"manual":["手动备份与恢复","Manual backups"],
	"lab":["推理题库","Hint lab"],"home":["首页","Home"],"settings":["设置","Settings"],
	"gallery":["主题馆","Themes"],"guide":["玩法教学","Guide"],"profile":["个人成长","Profile"],
	"play":["对局","Play"],"pause":["暂停","Pause"],"reset":["重开确认","Reset dialog"],
	"badges":["成就","Badges"],"daily":["每日挑战","Daily"],"surprise":["首页彩蛋","Easter egg"],
	"theme/default":["默认开放","Default"],"theme/new":["刚解锁","New unlock"],
	"theme/some":["部分解锁","Partial"],"theme/all":["全部解锁","All unlocked"],
	"board/empty":["空盘","Empty"],"board/half":["半盘","Half solved"],"board/notes":["自动笔记","Notes"],
	"board/line":["行列冲突","Duplicate"],"board/cage":["算式冲突","Cage error"],"board/wrong":["仅答案错","Answer only"],
	"combo/4":["4×4 可填数","4×4 forced"],"combo/6":["6×6 多组合","6×6 choices"],"combo/9":["9×9 滚动","9×9 scroll"],
	"combo/none":["无可行组合","No match"],"combo/full":["已填满","Complete"],"combo/marked":["已划线","Crossed out"],
	"replay":["重玩","Replay"],"level":["升级前 1 XP","1 XP to level"],
	"unlock":["主题前 1 XP","1 XP to theme"],"badge":["成就差 1 题","Next badge"],"daily_last":["每日最后一格","Daily last blank"],
	"result/record":["刷新纪录","Best time"],"result/legend":["传奇","Legend"],
	"result/month":["月度全勤","Month"],"result/year":["年度庆典","Year"],
	"result/1":["一星","1 star"],"result/2":["二星","2 stars"],"result/3":["三星","3 stars"],
	"result/first":["新难度","First clear"],"result/independent":["独立提升","New solo best"],
	"result/daily":["每日挑战","Daily clear"],"result/level":["升级","Level up"],"result/many":["多项解锁","Unlocks"],
	"calendar/start":["月初","Month start"],"calendar/first":["首次完成","First clear"],
	"calendar/almost":["奖杯差一天","Near trophy"],"calendar/full":["全勤","Full month"],
	"calendar/again":["重玩中","Replaying"],"calendar/four":["四行月历","4 rows"],
	"calendar/five":["五行月历","5 rows"],"calendar/six":["六行月历","6 rows"],
	"calendar/past":["跨月补做","Catch up"],"calendar/leap":["闰日","Leap day"],"calendar/year":["年度大师","Full year"]}
const COUNTS := [0,1,8,9,50]
var h
var body: Control
var show_paths := false
var paths: Dictionary

func path_cases() -> Dictionary:
	if paths.is_empty():
		paths = JSON.parse_string(FileAccess.get_file_as_string("res://data/hint_cases.json"))
	return paths

func toggle_paths() -> void:
	show_paths = not show_paths
	render()
var y := 0

func _init(host) -> void:
	h = host

func valid_id(id: String) -> bool:
	if CASES.has(id): return true
	if id.begins_with("chain/") or id.begins_with("branch/"):
		var key := id.substr(id.find("/")+1)
		return path_cases().has(key) and (id.begins_with("chain/") or paths[key][2]!=null)
	if id.begins_with("tutorial/"): return id in tutorial_ids()
	if id.get_slice("/",0)=="solid" and id.get_slice_count("/")==2: return id.get_slice("/",1) in h.Kit.IDS
	if id.get_slice("/",0)=="arrival" and id.get_slice_count("/")==2: return id.get_slice("/",1) in h.Kit.IDS.slice(1)
	for count in COUNTS:
		if id in ["stats/"+str(count),"history/"+str(count)]: return true
	return false

func tutorial_ids() -> Array:
	var ids := []
	for i in h.teaching.TOTAL: ids.append("tutorial/"+str(i+1))
	return ids

func title(id: String) -> String:
	if id.begins_with("tutorial/"): return L.say("教学 ","Step ")+id.get_slice("/",1)
	if id.get_slice("/",0) in ["solid","arrival"] and id.get_slice("/",1) in h.Kit.IDS: return h.Kit.title(id.get_slice("/",1))
	if CASES.has(id): return CASES[id][int(L.english)]
	if id.begins_with("chain/") or id.begins_with("branch/"):
		var key := id.substr(id.find("/")+1)
		if id.begins_with("branch/"): return key+L.say(" · 分支"," · Cases")
		return key+L.say(" · 连排 %d 步"," · %d cuts") % int(path_cases()[key][1])
	if id.begins_with("stats/"): return L.say("统计 ","Stats ")+id.get_slice("/",1)
	if id.begins_with("history/"): return L.say("战绩 ","History ")+id.get_slice("/",1)
	return L.say("测试档","Sandbox")

func render() -> void:
	var dev = h.dev
	h.screen("dev")
	h.heading(L.say("开发调试中心","Developer tools"),dev.exit)
	h.flat(L.say("退出","Exit"),594,6,100,74,dev.exit,"",24)
	for i in PAGES.size():
		h.btn(PAGES[i][int(L.english)],26+(i%4)*169,94+(i/4)*73,160,dev.select.bind(i),63,i==dev.tab,23)
	var text: String = dev.status
	if not text: text = L.say("独立测试档  ·  ","Sandbox  ·  ")+h.today()+"  ·  "+h.skins.title(h.skins.id)
	h.label(text,242,63,23,28,664).add_theme_color_override("font_color",h.colors.key)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(26,315)
	scroll.size = Vector2(670,h.panel_height()-336)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.panel.add_child(scroll)
	body = Control.new()
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(body)
	y = 7
	match dev.tab:
		0: quick()
		1: pages()
		2: board()
		3: scores()
		4: dates()
		5: saves()
		6: device()
		7: reports()
	body.custom_minimum_size = Vector2(641,y+18)
	scroll.get_v_scroll_bar().value_changed.connect(offset_changed.bind(dev.tab))
	scroll.set_deferred("scroll_vertical",dev.offsets.get(dev.tab,0))

func offset_changed(value: float, index: int) -> void:
	if h.dev.active and h.page=="dev": h.dev.offsets[index] = int(value)

func add(child: Control) -> void:
	child.reparent(body,false)
	if child is Button: child.mouse_filter = Control.MOUSE_FILTER_PASS

func label(text: String, height:=71, fs:=27) -> void:
	add(h.label(text,y,height,fs,6,628))
	y += height

func controls(texts: Array, actions: Array, selected: int=-1) -> void:
	var w := 644/texts.size()
	for i in texts.size():
		var b = h.btn(texts[i],i*w+6,y,w-10,actions[i] if actions[i] else func(): pass,74,i==selected,24)
		b.disabled = not actions[i]
		add(b)
	y += 87

func cases(ids: Array, selected: int=-1) -> void:
	controls(ids.map(title),ids.map(func(id): return h.dev.run.bind(id)),selected)

func list(ids: Array) -> void:
	for id in ids:
		if not id is String or not valid_id(id): continue
		var rating: int = clampi(int(h.dev.meta.reports.get(id,{}).get("rating",0)),0,3)
		var fav: bool = id in h.dev.meta.favorites
		add(h.btn(title(id),6,y,337,h.dev.run.bind(id),68,false,24))
		add(h.btn(h.dev.ratings()[rating],355,y,151,h.dev.run.bind(id),68,rating==1,21))
		add(h.btn(L.say("移除","Remove") if fav else L.say("收藏","Pin"),518,y,120,pin.bind(id),68,fav,21))
		y += 80

func pin(id: String) -> void:
	h.dev.favorite(id)
	render()

func effects() -> void:
	h.screen("dev")
	h.panel.set_meta("effects_menu",true)
	h.heading(title("effects"),h.dev.center)
	body = Control.new()
	body.size = Vector2(648,1160)
	body.position = Vector2(34,90)
	h.panel.add_child(body)
	y = 0
	label(L.say("同题对比 · 纯色选格","Solid fill · same board"))
	cases(["solid/cafe","solid/handheld","solid/north","solid/arcana"])
	cases(["solid/abyss","solid/orbit","solid/south"])
	label(L.say("回首页 · 解锁动画","Home · new collectibles"))
	cases(["arrival/handheld","arrival/north","arrival/arcana"])
	cases(["arrival/abyss","arrival/orbit","arrival/south"])
	cases(["arrival/month","arrival/year","arrival/batch","arrival/still"])
	cases(["arrival/first","arrival/near","theme/all"])
	label(L.say("提示候选数 · 直接看关键步骤","Hints · jump to the key step"))
	cases(["notes/sum","notes/hand","notes/pair","notes/cross"])
	cases(["notes/protect","song/whisper","rewards"])
	label(L.say("点 DEV 可重播或返回效果预览，退出调试恢复正式进度。","Tap DEV to replay or pick a preview. Exit restores your save."),104,23)

func showcase() -> void:
	h.screen("dev")
	h.panel.set_meta("effects_menu",true)
	h.heading(title("showcase"),h.dev.center)
	body = Control.new()
	body.size = Vector2(648,1160)
	body.position = Vector2(34,90)
	h.panel.add_child(body)
	y = 0
	label(L.say("棋盘快照","Snapshots"))
	cases(["slots/empty","slots/two","slots/full"])
	cases(["slots/diff","slots/restore","slots/dense"])
	label(L.say("一键收尾 · 第二排应保留检查按钮","Finish · second row keeps Check"))
	cases(["finish/7","finish/8","finish/9"])
	cases(["finish/wrong","finish/double","finish/last"])
	label(L.say("赏景与背景收藏","Scenes & rewards"))
	cases(["scenic/album","scenic/view"])
	cases(["scenic/locked","scenic/owned"])
	cases(["scenic/month","scenic/year"])
	cases(["calendar/four","calendar/five","calendar/six"])
	label(L.say("使用独立测试档。点 DEV 可重置或更换场景。","Sandbox only. Use DEV to replay or switch."),94,23)

func quick() -> void:
	cases(["showcase"],0)
	cases(["effects","notes/protect"])
	cases(["first","compare"],0)
	cases(["last","multiple"])
	cases(["rewards","theme/all"])
	cases(["lab","current"])
	controls([L.say("继续上次测试","Resume last test"),title("new")],[h.dev.resume if h.dev.available() else null,h.dev.run.bind("new")])
	if h.dev.meta.favorites:
		label(L.say("收藏场景","Pinned"))
		list(h.dev.meta.favorites)
	if h.dev.meta.recent:
		label(L.say("最近测试","Recent tests"))
		list(h.dev.meta.recent)
	else:
		label(L.say("场景使用独立存档，选择新场景可能替换上次测试。拖动 DEV 可移至屏幕边缘，轻点可展开操作。","Cases run in a separate save. A new case may replace the last test. Drag DEV to an edge or tap it for controls."),155,24)
	cases(["copy","legacy"])

func pages() -> void:
	label(L.say("首局与教学","Onboarding"))
	cases(["first","skipped","interrupted","legacy"])
	cases(tutorial_ids().slice(0,3))
	cases(tutorial_ids().slice(3))
	label(L.say("直达页面","Jump to page"))
	cases(["home","guide","settings","gallery"])
	cases(["play","pause","reset","badges"])
	cases(["profile","daily","result/3","rewards"])
	label(L.say("主题开放状态","Theme access"))
	cases(["theme/default","theme/new","theme/some","theme/all"])
	label(L.say("游戏统计 · 累计局数","Statistics · games played"))
	counts("stats")
	label(L.say("近期战绩 · 条数","Recent history · records"))
	counts("history")
	label(L.say("8 局及以上样本含 1 局重玩。","Samples of 8+ include one replay."),64,23)

func counts(prefix: String) -> void:
	controls(COUNTS.map(func(n): return str(n)),COUNTS.map(func(n): return h.dev.run.bind(prefix+"/"+str(n))))

func board() -> void:
	label(L.say("长按区域 · 组合气泡","Long press · cage combinations"),60,24)
	cases(["combo/4","combo/6","combo/9"])
	cases(["combo/marked","combo/none","combo/full"])
	label(L.say("假设反证 · 分情况查看","Trial reasoning · explore cases"),60,24)
	cases(["trial/b7","trial/a4"])
	var heading := L.say("长推理题目 · %d 题","Long paths · %d puzzles") % path_cases().size()
	controls([heading+("  −" if show_paths else "  +")],[toggle_paths])
	if show_paths:
		label(L.say("点题号直达连续排除的第一步，也可单独查看分支。","Jump to the first elimination or the first case split."),64,21)
		var ids := []
		for key in paths:
			ids.append("chain/"+key)
			if paths[key][2]!=null: ids.append("branch/"+key)
		for j in range(0,ids.size(),2): cases(ids.slice(j,j+2))
	label(L.say("单步提示 · 进入后点提示","Single moves · tap Hint in play"),60,24)
	cases(["move/pair","move/partial","move/single"])
	cases(["move/complete","move/bad","move/values"])
	cases(["move/legend","move/marks","move/cage","move/last_gap"])
	cases(["compare","dense","notes/protect"],0)
	for id in ["4-0/0","6-4/63","9-5/40"]:
		var side: String = id[0]+"×"+id[0]
		controls([side+" · "+L.say("空盘","Empty"),side+" · "+L.say("密集笔记","Notes")],[compare.bind(id,"empty"),compare.bind(id,"notes")])
	label(L.say("题目键 · 如 6-4/63","Puzzle key · e.g. 6-4/63"))
	var line := LineEdit.new()
	line.text = h.dev.puzzle
	line.position = Vector2(8,y)
	line.size = Vector2(625,72)
	line.max_length = 16
	line.add_theme_font_size_override("font_size",27)
	line.text_changed.connect(change_puzzle)
	body.add_child(line)
	y += 92
	cases(["board/empty","board/half","board/notes"])
	cases(["board/line","board/cage","board/wrong"])
	label(L.say("进入对局后点 DEV，可在同一盘面切换样式。","Tap DEV during play to switch styles on the same board."),90,23)
	cases(["rewards","theme/all"])
	cases(["lab","current"])
	var enabled: bool = h.data.get("grace_ms",0)>0
	controls([L.say("误触保护关","Grace off"),L.say("修正窗口 350ms","350 ms grace")],[grace.bind(false),grace.bind(true)],int(enabled))
	cases(["multiple","last"])

func compare(id: String, preset: String) -> void:
	h.dev.puzzle = id
	h.dev.run("board/"+preset)

func change_puzzle(value: String) -> void:
	h.dev.puzzle = value.strip_edges()

func grace(enabled: bool) -> void:
	h.data.grace_ms = 350 if enabled else 0
	h.dev.save()
	render()

func scores() -> void:
	label(L.say("完整流程 · 手动填最后一格","Live flow · fill the last blank"))
	cases(["last","replay","daily_last"],0)
	cases(["level","badge","unlock"])
	cases(["journeys","rewards"])
	label(L.say("零失误和独立解题各得一星，错填后撤销仍计错。\n自动笔记、区域组合和观察方向\n只影响无辅助资格。","No errors and independent play each add 1 star. Auto notes, combinations and initial clues only affect aid-free eligibility. Undo keeps the error."),142,23)
	label(L.say("仅预览 · 不验证实际发奖","Preview only · no awards"))
	cases(["result/1","result/2","result/3"])
	cases(["result/first","result/independent","result/daily"])
	cases(["result/level","result/many","result/record"])
	cases(["result/legend","result/month","result/year"])
	controls([L.say("重复结算校验","Check duplicate settlement")],[duplicate_award if has_paid_game() else null])

func has_paid_game() -> bool:
	return h.model and h.last_result.get("key")==h.key and h.growth.p.paid.has(h.model.state.get("session"))

func duplicate_award() -> void:
	if not has_paid_game(): return
	var before := var_to_bytes(h.data)
	var result: Dictionary = h.growth.settle(h.key,h.model.state,h.today())
	h.dev.status = L.say("重复结算被拒绝，进度无变化","Repeated settlement rejected, no change") if result.is_empty() and var_to_bytes(h.data)==before else L.say("重复结算异常","Repeated settlement error")
	render()

func change_year(delta: int) -> void:
	year = clampi(year+delta,1970,9998)
	render()

func change_month(value: int) -> void:
	month = value
	render()

func dates() -> void:
	if not year:
		year = int(h.today().left(4))
		month = int(h.today().right(2))
	label(L.say("徽章调试 · 下方预设会重建测试档","Badge previews · replaces sandbox only"))
	controls(["−10","−1",str(year),"+1","+10"],[change_year.bind(-10),change_year.bind(-1),change_year.bind(0),change_year.bind(1),change_year.bind(10)],2)
	for row in 2:
		var nums := range(row*6+1,row*6+7)
		controls(nums.map(func(n):return str(n)),nums.map(func(n):return change_month.bind(n)),month-row*6-1)
	cases(["month/full","month/last","month/year"])
	cases(["month/finale","month/all","month/reset"])
	label(L.say("只改变测试档日期","Sandbox dates only"))
	cases(["calendar/start","calendar/first","calendar/almost"])
	cases(["calendar/full","calendar/again","daily_last"])
	cases(["calendar/four","calendar/five","calendar/six"])
	cases(["calendar/past","calendar/leap","calendar/year"])
	label(L.say("打开当前测试档","Continue this sandbox"))
	cases(["home","daily","profile"])
	label(L.say("跨月补做预设为 3 月 2 日，2 月还差一天。","Catch-up uses March 2 with one unfinished February day."),96,24)

func saves() -> void:
	label(L.say("选择独立测试档","Choose sandbox data"))
	cases(["new","copy"])
	cases(["legacy","multiple","current"])
	controls([L.say("重启并继续上次测试","Reload previous sandbox")],[h.dev.resume if h.dev.available() else null])
	label(L.say("故障模拟 · 仅操作 DEV 存档","Fault tests · DEV save only"))
	controls([L.say("损坏主档并恢复","Corrupt and recover"),L.say("模拟写入失败","Failed write")],[h.dev.storage_test.bind(true),h.dev.storage_test.bind(false)])
	cases(["manual"])
	label(L.say("备份文件读写测试","Backup file tests"))
	controls([L.say("正常文件","Valid"),L.say("空文件","Empty"),L.say("已损坏","Damaged"),L.say("版本不符","Version")],
		["valid","empty","damaged","version"].map(func(k): return h.dev.backup.simulate.bind(k)))
	label(L.say("异常退出后仍默认进入正式环境。重新从设置进入此页，选择继续上次测试。","After restarting the app, your player save loads first. Reopen DEV and resume the test here."),154,24)

func device() -> void:
	label(h.dev.metrics(),102,22)
	controls(["中文","English"],[language.bind(false),language.bind(true)],int(L.english))
	controls([L.say("设备实测","Actual"),"720 × 1280","720 × 1440","720 × 1558"],[height.bind(0),height.bind(1280),height.bind(1440),height.bind(1558)],[0,1280,1440,1558].find(h.dev.sim_height))
	controls([L.say("实测开孔","Actual inset"),"+80","+140"],[inset.bind(0),inset.bind(80),inset.bind(140)],[0,80,140].find(h.dev.sim_top))
	controls([L.say("界面检查","Inspect UI"),L.say("振动","Vibrate")],[bounds,vibrate],0 if h.dev.show_bounds else -1)
	label(L.say("蓝色对齐线，青色安全区和触点，红色热区重叠，紫色文字溢出，橙色越界。展开 DEV 查看警告。","Blue guides, teal safe area and controls, red overlap, pink text and orange bounds. Open DEV for warnings."),103,21)
	cases(["first","home","play","pause"])
	label(L.say("试听与循环","Sound & loop"))
	controls([L.say("音乐","Music"),L.say("曲尾","Loop end"),L.say("恢复","Restore"),L.say("落笔","Note SFX")],[audition.bind(false),audition.bind(true),h.music.restore,h.sound_note.play])
	cases(["surprise","result/3","settings"])
	label(L.say("首页场景 · 选择主题与季节","Home · theme and season"))
	var skins: Array = h.Kit.JOURNEYS
	controls(skins.map(func(k): return h.Kit.title(k)),skins.map(func(k): return preview_skin.bind(k)),skins.find(h.skins.id))
	var seasons := [0,4,7,10,1]
	controls([L.say("系统","Auto"),L.say("春","Spring"),L.say("夏","Summer"),L.say("秋","Fall"),L.say("冬","Winter")],seasons.map(func(m): return preview_season.bind(m)),seasons.find(h.dev.season))
	label(L.say("猫咪、江南、塞北 · 预览时段","Catnap and landscapes · time"))
	var hours := [-1,6,9,14,18,22]
	controls([L.say("系统","Auto"),"06h","09h","14h","18h","22h"],hours.map(func(t): return preview_hour.bind(t)),hours.find(h.dev.hour))

func preview_skin(k: String) -> void:
	if not h.dev.active: return
	h.skins.owned[k] = true
	h.skins.apply(k)
	h.data.wallpaper = ""
	h.dev.run("home")

func preview_season(month_number: int) -> void:
	h.dev.season = month_number
	preview_skin(h.skins.id if h.skins.id in h.Kit.JOURNEYS else "south")

func preview_hour(hour: int) -> void:
	h.dev.hour = hour
	preview_skin(h.skins.id if h.skins.id in ["south","north"] else "cafe")

func reports() -> void:
	label(L.say("最近测试 · 状态与收藏","Recent tests · status and pins"))
	list(h.dev.meta.recent)
	if not h.dev.meta.recent: label(L.say("尚无测试记录","No tests yet"))
	label(L.say("在场景中展开 DEV，输入预期和实际结果后可复制复现信息。所有记录留在本机。","Expand DEV in a case to record expected and observed results, then copy a report. Records stay on this device."),145,23)

func language(english: bool) -> void:
	h.data.lang = "en" if english else "zh"
	L.english = english
	h.dev.save()
	render()

func height(value: int) -> void:
	h.dev.sim_height = value
	render()

func inset(value: int) -> void:
	h.dev.sim_top = value
	render()

func bounds() -> void:
	h.dev.show_bounds = not h.dev.show_bounds
	render()

func vibrate() -> void:
	if OS.has_feature("mobile"): Input.vibrate_handheld(80,h.data.get("buzz_strength",1.0))
	else: h.dev.status = L.say("请在手机上验证振动","Verify vibration on a phone")
	render()

func audition(tail: bool) -> void:
	if not h.data.music:
		h.data.music = true
		h.dev.status = L.say("已在测试档开启音乐","Music enabled for this test")
		render()
	h.music.audition(h.skins.id,tail)
