extends RefCounted

const L = preload("res://locale.gd")

var h
var g
var p: Dictionary
var categories := []
var tab := 0
const Medal = preload("res://progression/medal.gd")
const COLORS := ["#607389","#21805b","#3467a4","#7750a4","#a06613"]
const Seal = preload("res://progression/calendar_badge.gd")
var section := 0
var from_home := false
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
	from_home = false
	page("成就中心",h.home)
	h.sheet(39,113,642,210,36,0,h.colors.peer)
	emblem(h.panel,9,4,62,136,112)
	h.label("Lv.%d   %s" % [g.level,g.title()],132,67,34,180,467)
	var xp := L.t("已满级") if g.level==100 else "%d / %d EXP" % [g.progress,50+20*g.level]
	h.label(xp,201,51,25,180,467)
	h.sheet(76,270,568,14,7,0,h.colors.card)
	var progress: float = 1.0 if g.level==100 else float(g.progress)/(50+20*g.level)
	if progress: h.sheet(76,270,568*progress,14,7,0,h.colors.key)
	h.flat("",39,113,642,210,levels).accessibility_name = L.t("等级奖励")
	for i in 3:
		var b = h.flat(["成就","收藏","统计"][i],48+i*208,345,208,80,select_section.bind(i),"",30)
		if section==i:
			b.add_theme_color_override("font_color",h.colors.key)
			h.sheet(117+i*208,418,70,6,3,0,h.colors.key)
	var links: Array
	if section==0:
		h.label(L.t("成就 %d / 100") % p.earned.size(),455,70,31)
		for i in 3:
			var x := 53+i*208
			if i<p.pins.size():
				var a = g.by_id[p.pins[i]]
				emblem(h.panel,categories.find(a.category),int(a.rarity),x+38,542,116)
				h.label(a.name,665,76,23,x,192)
				h.flat("",x,526,192,211,detail.bind(a,true)).accessibility_name = L.t(a.name)
			else:
				emblem(h.panel,i,0,x+42,542,108)
				h.label("未获得",659,61,23,x,192)
		links = [["成就勋章","badge",achievements],["每日任务","check",tasks],["成长规则","list",rules]]
	elif section==1:
		var year: int = int(g.today.left(4))
		seal(year,0,272,462,176)
		h.label(L.t("年度进度 %d / 12") % g.full_months(str(year)),655,68,28)
		links = [["全勤徽章","trophy",cups],["挑战日历","date",calendar],["显示与动效","brush",wardrobe]]
	else:
		h.sheet(44,484,632,228,32,0,h.colors.peer)
		h.label(L.t("通关 %d / %d    星星 %d\n连续 %d 天    最长 %d 天\n游玩 %.1f 小时") % [p.stars.size(),g.slots.size(),p.stats.get("stars",0),g.run_length(p.active),p.stats.get("streak",0),p.seconds/3600],488,212,27)
		links = [["游戏统计","stats",h.stats],["近期战绩","clock",history],["进行中的对局","play",h.ongoing.bind(0)]]
	var bottom := int(h.panel.size.y)-124
	for i in 3:
		var y := 756+i*int((bottom-756)/3.0)
		h.sheet(68,y,584,2,1,0,h.colors.edge)
		h.flat(links[i][0],48,y,624,102,links[i][2],links[i][1],28,34)
	h.flat("推理精选",164,bottom,392,88,h.practice,"bulb")

func select_section(i: int) -> void:
	section = i
	profile()

func levels() -> void:
	page(L.t("等级奖励"),profile)
	for i in g.STEPS.size():
		if i%2==0: h.sheet(38,108+i*75,644,71,19,0,h.colors.peer)
		var lv: int = g.STEPS[i]
		var need := (lv-1)*(50+10*lv)
		h.label("Lv.%d   %s    ·    %d EXP   %s" % [lv,L.t(g.TITLES[i]),need,L.t("已达成") if lv<=g.level else ""],112+i*75,64,28)
	h.menu(L.t("显示与动效"),h.panel_height()-150,wardrobe)

func emblem(parent: Control, kind: int, tier: int, x: int, y: int, side: int, cup:=false) -> void:
	var icon = Medal.new(kind,tier,cup)
	icon.position = Vector2(x,y)
	icon.size = Vector2.ONE*side
	parent.add_child(icon)

func seal(year: int,month: int,x: int,y: int,side: int) -> void:
	var id := str(year) if not month else "%04d-%02d" % [year,month]
	var badge := Seal.new(year,month,p.calendar_awards.has(id))
	badge.size = Vector2.ONE*side
	badge.position = Vector2(x,y)
	h.panel.add_child(badge)

func cups(year:=0) -> void:
	if not year: year = int(g.today.left(4))
	page("全勤徽章",h.home if from_home else profile)
	h.flat("",52,126,92,98,cups.bind(year-1),"left").disabled = year<=1970
	var forward = h.flat("",576,126,92,98,cups.bind(year+1),"left")
	forward.disabled = year>=int(g.today.left(4))
	forward.pivot_offset = forward.size/2
	forward.rotation = PI
	seal(year,0,159,99,146)
	h.label(str(year)+"  ·  "+L.t("年度大师"),105,67,28,308,280)
	h.label("%d / 12" % g.full_months(str(year)),172,52,26,308,280)
	var slot := (int(h.panel.size.y)-383)/4
	for i in 12:
		var month := "%04d-%02d" % [year,i+1]
		var x := 49+i%3*210
		var y := 264+i/3*slot
		var count: int = p.months.get(month,0)
		var tier := 4 if p.calendar_awards.has(month) else mini(count/7,3)
		seal(year,i+1,x+28,y,144)
		var caption := L.t("月度全勤") if tier==4 else ("%d / %d" % [count,g.month_size(month)])
		if tier and tier<4: emblem(h.panel,0,tier,x+9,y+145,36,true)
		h.label(caption,y+143,47,23,x,200)
		var hit = h.flat("",x,y,200,slot,calendar.bind(month))
		hit.accessibility_name = month
		hit.disabled = month>g.today.left(7)
		hit.add_theme_stylebox_override("disabled",StyleBoxEmpty.new())
	h.label("集齐当年 12 枚月徽章，获得年度大师。",int(h.panel.size.y)-109,74,24)

func rules() -> void:
	page(L.t("成长规则"),profile)
	h.reading(L.t("通关获得一星。零错误、无辅助各加一星，按同一局的最好星级收集。\n\n推理提示、自动笔记、区域组合、检查答案和即时纠错计为辅助。手动笔记、自动清理、暂停和撤销不影响无辅助。撤销不会消除错误。\n\n入门到传奇分别对应 3×3 至 9×9，基础经验依次为 5、12、30、60、90、120、150。额外每星加 20%，首次完成当天或补做的每日挑战加 50%。重复解题只得 10%，每日上限 50 EXP。\n\n通关、任务及成就自动发奖。速度成就只算第一次挑战，重开失去资格。\n\n每日挑战可补做，连续游玩只认实际通关日。集齐当月全部日期获得月徽章，集齐同一年 12 枚获得年度大师。检测到日期回退时暂停日期奖励。"),136,1000)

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
	h.label(L.t("点勋章查看条件、佩戴称号或展示"),h.panel_height()-82,56,25)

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
	page("显示与动效",profile)
	h.sheet(42,161,636,278,28,0,h.colors.peer)
	h.label("数字",180)
	h.label("等级 3 / 8",247,56,24)
	for i in FONTS.size():
		var b = h.btn(FONTS[i],60+i*202,324,194,equip.bind("font",i),80,p.font==i,26)
		b.disabled = g.level<[1,3,8][i]
	h.menu(L.t("界面动效") + "    " + L.t("开" if p.effects else "关"),535,equip.bind("effects",not p.effects))
	h.menu("主题馆",int(h.panel.size.y)-155,h.gallery.open.bind(wardrobe),true)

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
	h.btn(L.t("上一页"),45,h.panel_height()-150,300,history.bind(start-8)).disabled = start==0
	h.btn(L.t("下一页"),370,h.panel_height()-150,300,history.bind(start+8)).disabled = start+8>=p.history.size()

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
	h.menu("开始今日挑战",h.panel_height()-258,h.start.bind(h.daily_id()),true)
	h.menu(L.t("新游戏"),h.panel_height()-150,h.swap)

func open_daily() -> void:
	from_home = true
	calendar()

func calendar(month: String="") -> void:
	g.roll(Time.get_date_string_from_system())
	if month.is_empty(): month = g.today.left(7)
	page("挑战日历",h.home if from_home else profile)
	var first := month+"-01"
	var total: int = g.month_size(month)
	var year := month.left(4)
	h.flat("上月",42,112,170,76,calendar.bind(g.shift(first,-1).left(7))).disabled = month=="1970-01"
	h.label(month,110,77,36)
	h.flat("下月",506,112,170,76,calendar.bind(g.shift(first,total).left(7))).disabled = month>=g.today.left(7)
	h.sheet(29,207,662,626,30,0,h.colors.peer)
	var monday: int = (Time.get_datetime_dict_from_datetime_string(first,true).weekday+6)%7
	for i in 7: h.label(L.t("一二三四五六日")[i],211,65,26,39+92*i,88)
	for i in total:
		var d := month+"-%02d" % (i+1)
		var j: int = i+monday
		var done: bool = g.data.days.has(d)
		var x := 44+j%7*92
		var y := 285+j/7*89
		var b = h.btn(str(i+1),x,y,80,h.start.bind(h.daily_id(d)),78,done,27)
		b.disabled = d>g.today
		if d==g.today:
			var style = b.get_theme_stylebox("normal")
			style.border_color = h.colors.pop
			style.set_border_width_all(5)
		if done: h.sheet(x+34,y+59,12,7,3,0,h.colors.pop)
		elif g.data.games.has(h.daily_id(d)): h.sheet(x+34,y+59,12,7,3,0,h.colors.key)
	var count: int = p.months.get(month,0)
	var tier := 4 if count==total else mini(count/7,3)
	var bottom := int(h.panel.size.y)-133
	var center := (bottom+830)/2
	seal(int(year),int(month.right(2)),53,center-81,162)
	h.label(L.t("%d / %d 天    ·    %s") % [count,total,L.t(TROPHIES[tier])],center-95,65,27,218,459)
	h.label(L.t("年度进度 %d / 12") % g.full_months(year),center-30,54,25,218,459)
	h.flat("全勤徽章",219,center+27,452,70,cups.bind(int(year)),"badge",26)
	var id: String = h.daily_id()
	var caption := "重玩今日挑战" if g.data.days.has(g.today) else ("继续今日挑战" if g.data.games.has(id) else "开始今日挑战")
	h.menu(caption,bottom,h.start.bind(id),true)
