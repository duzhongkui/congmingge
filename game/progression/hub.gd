extends RefCounted

const L = preload("res://locale.gd")

var h
var g
var p: Dictionary
var categories := []
var tab := 0
const Medal = preload("res://progression/medal.gd")
const COLORS := ["#607389","#21805b","#3467a4","#7750a4","#a06613"]
const AVATARS := ["格","数","智","慧","星","冠"]
const FRAMES := ["素色","青铜","白银","黄金","钻石","王冠"]
const FONTS := ["经典","加粗","等宽"]
const TROPHIES := ["未获得","铜杯","银杯","金杯","钻石杯"]

func _init(host, growth) -> void:
	h = host
	g = growth
	p = g.p
	for a in g.catalog:
		if not a.category in categories: categories.append(a.category)

func rarity(index: int) -> String:
	return "Common" if L.english and index==0 else L.t(g.RARITY[index])

func page(title: String, back: Callable) -> void:
	h.screen("hub")
	h.heading(title,back)
	h.hub_back = back

func profile() -> void:
	g.roll(Time.get_date_string_from_system())
	page("成就中心",h.home)
	h.sheet(35,101,650,237,32,0,h.colors.peer)
	var icon = h.btn(AVATARS[p.avatar],51,112,128,wardrobe,128,true,56)
	var style = icon.get_theme_stylebox("normal").duplicate()
	style.set_corner_radius_all(64)
	style.set_border_width_all(8)
	style.border_color = Color(["#95afbe","#bf8240","#dae1ea","#ffcf52","#64d7f0","#ff9966"][p.frame])
	icon.add_theme_stylebox_override("normal",style)
	icon.add_theme_stylebox_override("hover",style)
	h.label(L.t("晴格玩家") if p.name=="聪明格玩家" else p.name,98,68,34,185,480)
	h.label("Lv.%d    %s" % [g.level,g.title()],164,64,29,185,480)
	var xp := L.t("已满级") if g.level==100 else "%d / %d EXP" % [g.progress,50+20*g.level]
	h.label(xp+L.t("    ·    累计 %d EXP") % p.xp,240,54,25)
	var bar := ProgressBar.new()
	bar.size = Vector2(600,18)
	bar.position = Vector2(60,301)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background",h.Kit.box(h.colors.card,9))
	bar.add_theme_stylebox_override("fill",h.Kit.box(h.colors.key,9))
	bar.max_value = 50+20*g.level
	bar.value = bar.max_value if g.level==100 else g.progress
	h.panel.add_child(bar)
	for i in 3:
		if i < p.pins.size():
			var a = g.by_id[p.pins[i]]
			badge_button(a,i*219+35,350,210,detail.bind(a,true))
		else: h.btn(L.t("展示勋章"),i*219+35,350,210,achievements,80,false,24)
	h.sheet(44,456,632,207,32,0,h.colors.peer.lerp(h.colors.card,0.34))
	h.label(L.t("题目 %d / 5000     星星 %d / 15000\n三星 %d 题    成就 %d / 100\n累计 %d 天   连续 %d 天   最长 %d 天\n游玩 %.1f 小时    钻石杯 %d") % [p.stars.size(),p.stats.get("stars",0),p.stats.get("perfect",0),p.earned.size(),p.active.size(),g.run_length(p.active),p.stats.get("streak",0),p.seconds/3600,p.stats.get("cups",0)],448,222,27)
	var links := [[L.t("成就勋章"),achievements],[L.t("个人装扮"),wardrobe],[L.t("每日任务"),tasks],[L.t("挑战日历"),calendar],[L.t("进行中"),h.ongoing.bind(0)],[L.t("近期战绩"),history],[L.t("游戏统计"),h.stats],[L.t("成长规则"),rules]]
	for i in links.size():
		h.btn(links[i][0],45+i%2*322,680+i/2*82,306,links[i][1],73,i==0)
	h.btn(L.t("奖杯收藏"),45,1008,306,cups,73)
	h.btn(L.t("等级奖励"),367,1008,306,levels,73)
	h.flat("推理精选",164,1093,392,80,h.practice,"bulb")

func levels() -> void:
	page(L.t("等级奖励"),profile)
	for i in g.STEPS.size():
		if i%2==0: h.sheet(38,108+i*75,644,71,19,0,h.colors.peer)
		var lv: int = g.STEPS[i]
		var need := (lv-1)*(50+10*lv)
		h.label("Lv.%d   %s    ·    %d EXP   %s" % [lv,L.t(g.TITLES[i]),need,L.t("已达成") if lv<=g.level else ""],112+i*75,64,28)
	h.menu(L.t("查看装扮奖励"),1050,wardrobe)

func emblem(parent: Control, kind: int, tier: int, x: int, y: int, side: int, cup:=false) -> void:
	var icon = Medal.new(kind,tier,cup)
	icon.position = Vector2(x,y)
	icon.size = Vector2.ONE*side
	parent.add_child(icon)

func cups(start:=0) -> void:
	page(L.t("奖杯收藏"),profile)
	var months: Array = p.months.keys()
	months.sort()
	months.reverse()
	if not months: emblem(h.panel,0,1,280,216,160,true)
	if not months: h.label(L.t("每日挑战累计 7 天可获得首座铜杯"),408,100,30)
	for i in mini(9,months.size()-start):
		var month: String = months[start+i]
		var count: int = p.months[month]
		var tier := 4 if count==g.month_size(month) else mini(count/7,3)
		var x := 34+i%3*220
		var y := 130+i/3*295
		h.sheet(x-2,y-12,208,263,26,0,h.colors.peer)
		if tier: emblem(h.panel,0,tier,x+40,y,126,true)
		else: h.label(L.t("%d / 7 天") % count,y,125,28,x,204)
		h.btn(month+"\n"+L.t(TROPHIES[tier]),x,y+135,204,calendar.bind(month),99,tier==4,25)
	h.btn(L.t("上页"),36,1060,193,cups.bind(start-9)).disabled = start==0
	h.btn(L.t("日历"),255,1060,193,calendar)
	h.btn(L.t("下页"),474,1060,193,cups.bind(start+9)).disabled = start+9>=months.size()

func rules() -> void:
	page(L.t("成长规则"),profile)
	h.reading(L.t("通关获得一星。零错误、无辅助各加一星，按同一局的最好星级收集。\n\n推理提示、自动笔记、区域组合、检查答案和即时纠错计为辅助。手动笔记、自动清理、暂停和撤销不影响无辅助。撤销不会消除错误。\n\n3 至 6 阶基础经验分别为 5、10、20、30，难度倍率为 1、1.2、1.5、2、2.5。额外每星加 20%，首次完成当天或补做的每日挑战加 50%。重复解题只得 10%，每日上限 50 EXP。\n\n通关、任务及成就自动发奖。速度成就只算第一次挑战，重开失去资格。\n\n每日挑战可补做，连续游玩只认实际通关日。检测到日期回退时暂停日期奖励。"),136,1000)

func badge_button(a, x: int, y: int, w: int, action: Callable) -> void:
	var b = h.btn(L.t(a.name),x,y,w,action,80,true,17 if L.english and w<250 else 23)
	var style = b.get_theme_stylebox("normal").duplicate()
	style.content_margin_left = 48
	b.add_theme_color_override("font_color",Color.WHITE)
	b.add_theme_color_override("font_hover_color",Color.WHITE)
	style.bg_color = Color(COLORS[int(a.rarity)])
	b.add_theme_stylebox_override("normal",style)
	b.add_theme_stylebox_override("hover",style)
	emblem(b,categories.find(a.category),int(a.rarity),3,14,51)

func achievements() -> void:
	page(L.t("成就 %d / 100") % p.earned.size(),profile)
	for i in categories.size():
		h.btn(categories[i],30+i%5*133,105+i/5*80,126,select_tab.bind(i),69,tab==i,22)
	var entries: Array = g.catalog.filter(func(a): return a.category==categories[tab])
	for i in entries.size():
		var a = entries[i]
		var got: bool = p.earned.has(a.id)
		var x := 32+i%2*331
		var y := 281+i/2*142
		h.sheet(x,y-2,322,134,22,0,h.colors.peer)
		if got: badge_button(a,x,y,322,detail.bind(a,false))
		else: h.btn(L.t("？  隐藏成就") if a.secret else a.name,x,y,322,detail.bind(a,false),80,false,25)
		var status: String = L.t(a.secret) if a.secret and not got else "%d / %d" % [mini(p.stats.get(a.metric,0),int(a.target)),a.target]
		h.label(rarity(int(a.rarity))+"  "+(L.t("已获得") if got else status),y+80,49,22,x,322)
	h.label(L.t("点勋章查看条件、佩戴称号或展示"),1132,56,25)

func select_tab(i: int) -> void:
	tab = i
	achievements()

func detail(a, from_profile: bool) -> void:
	var got: bool = p.earned.has(a.id)
	var hidden: bool = not got and not a.secret.is_empty()
	page(L.t("隐藏成就") if hidden else a.name,profile if from_profile else achievements)
	h.sheet(34,271,652,305,29,0,h.colors.peer)
	if hidden: h.picture("icons/lock.svg",300,125,120,120).modulate = h.colors.soft
	if not hidden: emblem(h.panel,categories.find(a.category),int(a.rarity),274,96,172)
	h.label(rarity(int(a.rarity))+L.t("勋章   ·   +%d EXP") % a.xp,280)
	h.label(a.secret if hidden else a.description,360,116,32)
	if not got:
		if not hidden: h.label(L.t("进度 %d / %d") % [p.stats.get(a.metric,0),a.target],480)
		return
	h.label(L.t("获得于 ")+p.earned[a.id],480)
	h.menu(L.t("卸下称号") if p.title==a.id else L.t("佩戴称号"),660,wear.bind(a.id),true)
	var title := L.t("取消展示") if a.id in p.pins else (L.t("替换最早展示的勋章") if p.pins.size()==3 else L.t("展示到档案"))
	h.menu(title,780,pin.bind(a.id))

func wear(id: String) -> void:
	p.title = "" if p.title==id else id
	h.persist()
	profile()

func pin(id: String) -> void:
	if id in p.pins: p.pins.erase(id)
	else:
		if p.pins.size()>=3: p.pins.pop_front()
		p.pins.append(id)
	h.persist()
	profile()

func wardrobe() -> void:
	page(L.t("个人装扮"),profile)
	var edit := LineEdit.new()
	edit.position = Vector2(42,116)
	edit.size = Vector2(424,78)
	edit.add_theme_stylebox_override("normal",h.Kit.box(h.colors.card,14,h.colors.edge,2))
	edit.add_theme_color_override("font_color",h.colors.ink)
	edit.add_theme_font_size_override("font_size",32)
	edit.max_length = 12
	edit.text = L.t("晴格玩家") if p.name=="聪明格玩家" else p.name
	h.panel.add_child(edit)
	h.btn(L.t("保存昵称"),480,116,202,func():
		if not edit.text.strip_edges().is_empty(): p.name = edit.text.strip_edges()
		h.persist()
		profile())
	var rows := [
		["avatar",L.t("头像"),AVATARS,[true,true,g.level>=5,g.level>=10,g.level>=30,g.level>=100],L.t("初始两款，等级 5 / 10 / 30 / 100")],
		["frame",L.t("头像框"),FRAMES,[true,g.level>=5,g.level>=15,g.level>=30,p.stats.get("perfect",0)>=100,g.level>=100],L.t("等级 5 / 15 / 30，三星 100 题，满级")],
		["font",L.t("数字"),FONTS,[true,g.level>=3,g.level>=8],L.t("等级 3 / 8")]]
	for i in rows.size():
		h.sheet(29,238+i*185,662,170,24,0,h.colors.peer)
		var row: Array = rows[i]
		var y := 232+i*185
		h.label(row[1]+"    "+row[4],y,70,24)
		var w: int = 650/row[2].size()
		for j in row[2].size():
			var b = h.btn(row[2][j],36+w*j,y+80,w-5,equip.bind(row[0],j),76,p[row[0]]==j,25)
			b.disabled = not row[3][j]
	h.menu("主题馆",817,h.gallery.open.bind(wardrobe),true)
	h.menu(L.t("通关和棋盘动画    ")+(L.t("开") if p.effects else L.t("关")),1010,equip.bind("effects",not p.effects))

func equip(k: String, v) -> void:
	p[k] = v
	h.persist()
	wardrobe()

func history(start:=0) -> void:
	page(L.t("近期战绩"),profile)
	if p.history.is_empty() and h.colors.id=="sky": h.picture("art/bird.svg",300,260,120,99)
	if p.history.is_empty(): h.label(L.t("新版通关后记录最近 50 局"),370)
	for i in mini(8,p.history.size()-start):
		h.sheet(33,102+i*115,654,106,24,0,h.colors.peer if i%2==0 else h.colors.card)
		var row = p.history[start+i]
		h.label(row.day+"    "+h.description(row.key)+L.t("\n%d 星    %s    错误 %d    +%d EXP") % [row.stars,h.time_text(row.time),row.errors,row.xp],100+i*115,104,26)
	h.btn(L.t("上一页"),45,1050,300,history.bind(start-8)).disabled = start==0
	h.btn(L.t("下一页"),370,1050,300,history.bind(start+8)).disabled = start+8>=p.history.size()

func tasks() -> void:
	g.roll(Time.get_date_string_from_system())
	page(L.t("每日任务"),profile)
	h.label(L.t("日期回退，日期奖励已暂停") if g.rollback else g.today,135)
	for i in 3:
		h.sheet(40,246+i*182,640,158,30,0,h.colors.peer)
		var task = p.tasks[i]
		h.label(g.task_label(task)+"    +%d EXP" % task.xp,260+i*182)
		h.label("%d / %d    %s" % [task.count,task.goal,L.t("已领取") if task.count==task.goal else L.t("进行中")],330+i*182,55,25)
	h.label(L.t("全部完成奖励 +30 EXP")+(L.t("  已领取") if p.bonus else ""),841)
	h.menu(L.t("今日挑战"),942,h.start.bind(h.daily_id()),true)
	h.menu(L.t("新游戏"),1050,h.choose)

func calendar(month: String="") -> void:
	g.roll(Time.get_date_string_from_system())
	if month.is_empty(): month = g.today.left(7)
	page(L.t("挑战日历"),profile)
	var first := month+"-01"
	var total: int = g.month_size(month)
	h.btn(L.t("上月"),42,109,170,calendar.bind(g.shift(first,-1).left(7))).disabled = month=="1970-01"
	h.label(month,110)
	h.btn(L.t("下月"),506,109,170,calendar.bind(g.shift(first,total).left(7))).disabled = month>=g.today.left(7)
	h.sheet(29,205,662,668,27,0,h.colors.peer)
	var monday: int = (Time.get_datetime_dict_from_datetime_string(first,true).weekday+6)%7
	for i in 7: h.label(L.t("一二三四五六日")[i],215,70,26,34+94*i,88)
	for i in total:
		var d := month+"-%02d" % (i+1)
		var j: int = i+monday
		var b = h.btn(str(i+1)+("★" if g.data.days.has(d) else ""),34+j%7*94,296+j/7*95,87,h.start.bind(h.daily_id(d)),84,g.data.days.has(d),24)
		b.disabled = d>g.today
	var count: int = p.months.get(month,0)
	var tier := 4 if count==total else mini(count/7,3)
	h.label(L.t("%d / %d 天    ·    %s") % [count,total,L.t(TROPHIES[tier])],876)
	h.label(L.t("7 天铜杯 / 14 天银杯 / 21 天金杯 / 满月钻石杯\n连续游玩 %d 天    历史最长 %d 天") % [g.run_length(p.active),p.stats.get("streak",0)],943,94,24)
	h.menu(L.t("今日挑战"),1050,h.start.bind(h.daily_id()),true)

