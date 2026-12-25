extends RefCounted

const L = preload("res://locale.gd")

var h
var g
var p: Dictionary
var categories := []
var tab := 0
const Medal = preload("res://progression/medal.gd")
const Seal = preload("res://progression/calendar_badge.gd")
const Chop = preload("res://progression/jiangnan_seal.gd")
const Book = preload("res://progression/jiangnan_book.gd")
const Keepsake = preload("res://progression/keepsake.gd")
const South = preload("res://themes/jiangnan.gd")
var drawer := -1
var section := 0
var from_home := false
const MonthArt = preload("res://progression/month_art.gd")
const Calendar = preload("res://progression/calendar.gd")
const Weekly = preload("res://progression/weekly.gd")
const FONTS := ["经典","加粗","等宽","清圆"]
var rewards
var journal
var weekly
const TROPHIES := ["未获得","铜杯","银杯","金杯","钻石杯"]

func _init(host, growth) -> void:
	h = host
	g = growth
	p = g.p
	rewards = preload("res://progression/rewards.gd").new(h)
	journal = Calendar.new(h)
	weekly = Weekly.new(h)
	for a in g.catalog:
		if not a.category in categories: categories.append(a.category)

func rarity(index: int) -> String:
	return "Common" if L.english and index==0 else L.t(g.RARITY[index])

func page(title: String, back: Callable) -> void:
	h.screen("hub")
	if h.colors.id=="south": Book.bind_page(h)
	h.heading(title,back)
	h.hub_back = back

func begin_list(top:=114, bottom:=38) -> ScrollContainer:
	var area := ScrollContainer.new()
	area.position.y = top
	area.size = Vector2(720,h.panel_height()-top-bottom)
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	area.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	area.scroll_deadzone = 9
	h.panel.add_child(area)
	return area

# Rows use the same components and logical 720px canvas as full screens.
func end_list(area: ScrollContainer, height: int, offset:=0) -> void:
	var body := Control.new()
	body.custom_minimum_size = Vector2(720,height+26)
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	area.add_child(body)
	for child in h.panel.get_children().slice(area.get_index()+1):
		# ScrollContainer cancels a button tap once the drag crosses its deadzone.
		if child is BaseButton: child.mouse_filter = Control.MOUSE_FILTER_PASS
		child.reparent(body,false)
	if offset>0: area.set_deferred("scroll_vertical",offset)

func achievements_title() -> String:
	if drawer>=0:
		var members := drawer_items(drawer)
		return "%s  %d / %d" % [Keepsake.title(drawer),members.filter(func(a):return p.earned.has(a.id)).size(),members.size()]
	if h.colors.id=="south": return L.say("江南珍藏   %d / %d","Keepsakes   %d / %d") % [g.active_earned(),g.catalog.size()]
	return "%s  %d / %d" % [L.t("成就"),g.active_earned(),g.catalog.size()]

func drawer_items(index: int) -> Array:
	var members: Array = g.catalog.filter(func(a):return Keepsake.family(a)==index)
	for a in g.archived:
		if p.earned.has(a.id) and Keepsake.family(a)==index: members.append(a)
	return members

func open_drawer(index: int) -> void:
	drawer = index
	select_tab(0)

const Honors = preload("res://progression/honors.gd")
var album_offset := 0
var pending_title := ""

func profile() -> void:
	g.roll(h.today())
	from_home = false
	drawer = -1
	page("成就中心",h.home)
	section = clampi(h.data.get("honors_layout",0),0,2)
	Honors.new(self).draw(section)

func select_section(i: int) -> void:
	h.data.honors_layout = i%3
	h.persist()
	profile()

func reward_list() -> Array:
	var entries := []
	for k in h.Kit.IDS:
		var lv: int = h.Kit.META[k][5]
		if lv<1: continue
		entries.append({"lv":lv,"name":h.Kit.title(k),"got":h.skins.owned.has(k),"skin":k})
	for lv in g.EXTRAS:
		entries.append({"lv":lv,"name":g.extra(lv),"got":g.level>=lv,"skin":""})
	entries.sort_custom(func(a,b): return a.lv<b.lv)
	return entries

func next_reward() -> String:
	for item in reward_list():
		if not item.got:
			var title: String = item.name
			if item.skin=="handheld": return L.say("首次通关解锁口袋掌机","First win unlocks Pocket Arcade")
			return L.say("还差 %d EXP 解锁%s","%d XP to %s") % [maxi(0,g.required_xp(item.lv)-p.xp),title]
	return L.t("已满级")

func levels(offset:=0) -> void:
	rewards.list_view(offset)

func mount(cx: int,cy: int,side: int) -> void:
	var x := cx-side/2
	var y: int = cy-side/2
	match h.colors.id:
		"cafe":
			h.sheet(x,y,side,side,27,3,h.colors.peer)
			h.sheet(x+side/4,y-5,side/2,18,3,0,Color("ffc35b",0.70)).rotation = -0.06
		"orbit":
			h.sheet(x,y,side,side,side/2,0,h.colors.peer)
			for j in 3:
				var star = h.picture("icons/star.svg",x+side-23+j*9,y+2+j*28,20-j*4,20-j*4)
				star.modulate = h.colors.key
		"handheld":
			h.sheet(x-4,y-5,side+8,side+9,13,0,h.colors.key)
			h.sheet(x+6,y+5,side-12,side-23,8,0,h.colors.peer)
			for j in 7: h.sheet(cx-42+j*13,y+side-12,7,12,1,0,Color("f5bd53"))

func emblem(parent: Control, kind: int, tier: int, x: int, y: int, side: int, cup:=false) -> void:
	var icon = Medal.new(kind,tier,cup)
	icon.position = Vector2(x,y)
	icon.size = Vector2.ONE*side
	parent.add_child(icon)

func medal(a: Dictionary,x: int,y: int,side: int,lit:=true) -> Control:
	if h.colors.id=="south":
		return Keepsake.place(h,Keepsake.family(a),x,y,side,lit,a)
	var symbol := "mountain" if h.colors.id=="north" and a.id=="unique_1" else str(a.symbol)
	var icon = Medal.new(categories.find(a.category),int(a.rarity),false,symbol,lit)
	icon.position = Vector2(x,y)
	icon.size = Vector2.ONE*side
	h.panel.add_child(icon)
	return icon

func seal(year: int,month: int,x: int,y: int,side: int) -> void:
	var id := str(year) if not month else "%04d-%02d" % [year,month]
	if h.colors.id=="south":
		Chop.place(h.panel,Chop.EDITION,month,x,y,side,p.calendar_awards.has(id),year)
		return
	var badge := Seal.new(year,month,p.calendar_awards.has(id))
	badge.size = Vector2.ONE*side
	badge.position = Vector2(x,y)
	h.panel.add_child(badge)

func cups(year:=0,offset:=0) -> void:
	if not year: year = int(g.today.left(4))
	var south: bool = h.skins.current()=="south"
	page(L.say("江南印谱","Jiangnan seals") if south else "全勤徽章",h.home if from_home else profile)
	var now: String = g.today.left(7)
	var count: int = g.full_months(str(year))
	var c: Dictionary = h.colors
	var art := month_art(str(year),37,102,646,187)
	art.backdrop = true
	h.sheet(37,102,646,187,0,0,Color("153632",0.52) if south else Color("101b37",0.42))
	seal(year,0,62,111,164)
	var heading = h.label("%d  ·  %s" % [year,L.t("年度大师")],116,60,34,228,411)
	var caption = h.label(L.say("年度限定背景   %d / 12","Annual scene  %d / 12") % count,180,48,25,228,411)
	for node in [heading,caption]: node.add_theme_color_override("font_color",Color.WHITE)
	for i in 12:
		var lit: bool = p.calendar_awards.has("%04d-%02d" % [year,i+1])
		h.sheet(261+i*29,242,23,10,5,0,Color("ffda78") if lit else Color(Color.WHITE,0.36))
	h.flat("",37,102,646,187,annual.bind(year,0)).accessibility_name = heading.text
	if year>1970: journal.arrow(37,305,false,cups.bind(year-1),L.say("上年","Prev"))
	if year<int(g.today.left(4)): journal.arrow(571,305,true,cups.bind(year+1),L.say("下年","Next"))
	h.label(L.say("%d 年 · 月度收藏","%d collection") % year,305,72,30,152,416)
	var area := begin_list(390,105)
	var slot := maxi(184,int(area.size.y/4))
	for i in 12:
		var month := "%04d-%02d" % [year,i+1]
		var x := 37+i%3*220
		var y: int = 5+i/3*slot
		var days: int = p.months.get(month,0)
		var full: bool = p.calendar_awards.has(month)
		var current := now==month
		var future := month>now
		if south:
			month_art(month,x+3,y+3,200,slot-21).backdrop = true
			h.sheet(x+3,y+3,200,slot-21,0,0,Color(c.card,0.36 if full else 0.59))
			Book.mount(h,Book.LABEL,x+4,y+slot-64,198,46)
			if current: h.sheet(x+8,y+3,12,39,1,0,Chop.RED)
		else:
			h.sheet(x,y,206,slot-15,23,0,c.key if current else c.card)
			if current: h.sheet(x+3,y+3,200,slot-21,21,0,c.peer)
		var size := mini(141,slot-76)
		if south: size = mini(120,slot-84)
		var top := y+(slot-15-size-40)/2
		seal(year,i+1,x+103-size/2,top-3,size)
		var badge: Control = h.panel.get_child(-1)
		if current and p.effects and h.data.effects_strength>0 and not h.preview:
			badge.pivot_offset = badge.size/2
			var anim := badge.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			anim.tween_property(badge,"scale",Vector2.ONE*1.05,1.45)
			anim.tween_property(badge,"scale",Vector2.ONE,1.45)
		if future: badge.modulate.a = 0.47
		var title := L.say("%d 月","%02d") % (i+1)
		var status := L.say("已集齐","Earned") if full else ("%d / %d" % [days,g.month_size(month)])
		if future: status = L.say("未开放","Later")
		if not days and not future and not full: status = L.say("待挑战","Unplayed")
		h.label(title+"  ·  "+status,y+slot-64 if south else top+size+1,44,22,x,206).add_theme_color_override("font_color",c.key if full or current else c.soft if future else c.ink)
		if not future:
			var hit = h.flat("",x,y,206,slot-15,open_month.bind(month,area))
			hit.accessibility_name = month+" "+status
	end_list(area,slot*4-26,offset)
	h.flat(L.say("年度限定背景","Annual backdrop"),108,h.panel_height()-95,504,74,preview_backdrop.bind(str(year),cups.bind(year)),"trophy",25)

func open_month(month: String,area: ScrollContainer) -> void:
	journal.collection(month,cups.bind(int(month.left(4)),area.scroll_vertical))

func annual(year: int,offset: int) -> void:
	var period := str(year)
	var back := cups.bind(year,offset)
	page("年度大师",back)
	var top: int = h.panel_height()/3
	if h.colors.id=="south":
		top = 398
		month_art(period,41,119,638,top).bind_scroll(false)
		seal(year,0,485,top+3,161)
	else:
		month_art(period,0,119,720,top).backdrop = true
		seal(year,0,210,top-100,300)
	h.label("%s  ·  %s" % [year,MonthArt.title(period,h.colors.id)],top+223,72,36)
	var info := L.say("已收集  %d / 12  枚月章","%d / 12 monthly badges") % g.full_months(period)
	if p.editions.has(period): info = L.say("获得于  ","Earned  ")+p.editions[period]
	h.label(info,top+315,62,28)
	if h.colors.id=="south":
		var start: int = top+404+(h.panel_height()-1280)/3
		for i in 12:
			var month := "%04d-%02d" % [year,i+1]
			var x := 61+i%6*102
			var y := start+i/6*99
			seal(year,i+1,x,y,84)
			if month<=g.today.left(7):
				h.flat("",x-6,y-6,96,96,journal.collection.bind(month,annual.bind(year,offset))).accessibility_name = month
	h.menu(L.say("年度限定背景","Annual backdrop"),h.panel_height()-262,preview_backdrop.bind(period,annual.bind(year,offset)),true)
	h.menu("全勤徽章",h.panel_height()-143,back)

func rules(source: ScrollContainer=null) -> void:
	page(L.t("成长规则"),levels.bind(source.scroll_vertical if source else 0))
	h.reading(L.t("通关、零错误、独立解题各得一星，保留单局最高星级。\n\n笔记、区域组合和查看观察方向保留独立解题星。主动查看解法、检查答案或开启即时纠错会影响此星。任何检查模式都会记录错填，撤销不清除错误。\n\n无辅助任务、竞速和无辅助技巧勋章要求不使用自动笔记、区域组合或任何提示及答案检查。心算还要求不做手写笔记。\n\n入门到传奇分别对应 3×3 至 9×9，基础经验依次为 5、12、30、60、90、120、150。额外每星加 20%，首次完成当天或补做的每日挑战加 50%。重玩得 10%，每天最多 50 点。\n\n通关、任务及成就自动发奖。速度成就只算第一次挑战，重开失去资格。\n\n每日挑战可补做，连续游玩只认实际通关日。集齐当月全部日期获得月徽章和限定背景，同年集齐 12 枚可获年度大师和年度背景。日期回退时暂停日期奖励。"),124,h.panel_height()-170,18)

func achievements() -> void:
	page(achievements_title(),profile)
	Honors.new(self).album(tab,album_offset)

var jump_to := ""

func open_category(index: int) -> void:
	jump_to = categories[index]
	select_tab(0)

func select_tab(i: int) -> void:
	tab = i%3
	album_offset = 0
	achievements()

func open_badge(a: Dictionary,area: ScrollContainer) -> void:
	album_offset = area.scroll_vertical
	detail(a,false)

func detail(a, from_profile: bool) -> void:
	var got: bool = p.earned.has(a.id)
	var hidden: bool = not got and not a.secret.is_empty()
	if got and p.unread.has(a.id):
		p.unread.erase(a.id)
		h.persist()
	page(L.t("隐藏成就") if hidden else a.name,profile if from_profile else achievements)
	if h.colors.id=="south" and not hidden:
		keepsake_page(a,got)
		return
	h.sheet(34,271,652,305,29,0,h.colors.peer)
	if hidden: h.picture("icons/lock.svg",300,125,120,120).modulate = h.colors.soft
	if not hidden:
		medal(a,290,115,140,got)
		if not got: h.panel.get_child(-1).modulate.a = 0.8
	var grade := rarity(int(a.rarity))+L.t("勋章   ·   +%d EXP") % a.xp
	if a.id=="summit_100": grade = L.say("传说勋章  ·  永久收藏","Legendary · Permanent")
	h.label(grade,280)
	h.label(a.secret if hidden else a.description,360,116,32)
	if not hidden and (a.metric in ["mental","solo","practice"] or a.metric.begins_with("speed") or a.metric.begins_with("skill")):
		h.label("无辅助要求不使用自动笔记、区域组合、提示和答案检查。",581,76,23,61,598)
	if not got:
		if a.metric=="horizons":
			h.label(L.say("南方  %d/3     ·     北方  %d/3","South  %d/3     ·     North  %d/3") % [p.journeys.south.size(),p.journeys.north.size()],480)
		elif not hidden: h.label(L.t("进度 %d / %d") % [p.stats.get(a.metric,0),a.target],480)
		return
	h.label(L.t("获得于 ")+p.earned[a.id],480)
	medal_actions(a,660)

func keepsake_page(a: Dictionary,got: bool) -> void:
	var family := Keepsake.family(a)
	var extra: int = h.panel_height()-1280
	var height := 403+extra/4
	var period: String = p.earned.get(a.id,g.today).left(7)
	if period.length()!=7: period = g.today.left(7)
	month_art(period,41,118,638,height).backdrop = true
	Book.mount(h,Book.CASE,41,118,638,height)
	var side := int(height*0.78)
	medal(a,360-side/2,118+(height-side)/2,side,got)
	var y := 131+height+extra/8
	h.label(Keepsake.title(family,true),y,68,35)
	var grade := rarity(int(a.rarity))
	if a.xp: grade += "    ·    +%d EXP" % a.xp
	h.label(grade,y+65,49,25).add_theme_color_override("font_color",h.colors.key)
	h.sheet(104,y+128,512,1,0,0,Chop.GOLD)
	h.label(a.description,y+140,104,28,76,568)
	var status := L.t("进度 %d / %d") % [mini(p.stats.get(a.metric,0),a.target),a.target]
	if got: status = L.say("入藏于 ","Collected ")+p.earned[a.id]
	Book.mount(h,Book.LABEL,161,y+261,398,62)
	h.label(status,y+261,62,25,174,372).add_theme_color_override("font_color",h.colors.key)
	if a.metric in ["mental","solo","practice"] or a.metric.begins_with("speed") or a.metric.begins_with("skill"):
		h.label("无辅助要求不使用自动笔记、区域组合、提示和答案检查。",y+330,83,22,60,600)
	y += 426+extra/3
	if got:
		medal_actions(a,y)
	else:
		h.menu(L.say("查看同类藏品","View this collection"),y,open_drawer.bind(family),true)

func medal_actions(a: Dictionary,y: int) -> void:
	var action := L.say("已佩戴 · 点击卸下","Equipped · Remove title") if p.title==a.id else L.say("佩戴称号 · 展示在首页","Wear title on home screen")
	h.menu(action,y,wear.bind(a.id),true)
	var title := L.t("取消展示") if a.id in p.pins else (L.t("替换最早展示的勋章") if p.pins.size()==3 else L.t("展示到档案"))
	if h.colors.id=="south" and a.id not in p.pins and p.pins.size()==3:
		title = L.say("替换最早展示的藏品","Replace oldest keepsake")
	h.menu(title,y+120,pin.bind(a.id))

func wear(id: String) -> void:
	if not p.earned.has(id) or not g.by_id.has(id): return
	p.title = "" if p.title==id else id
	pending_title = p.title
	h.persist()
	profile()
	var message := L.say("已佩戴「%s」","Now wearing %s") if p.title else L.say("已恢复等级称号「%s」","Restored %s")
	var toast = h.sheet(76,h.panel_height()-165,568,76,32,8,h.colors.key)
	var feedback = h.label(message % g.title(),0,76,26,15,538)
	feedback.reparent(toast,false)
	feedback.add_theme_color_override("font_color",h.colors.onkey)
	h.victory.fit(feedback)
	var motion = toast.create_tween()
	motion.tween_interval(2.1)
	motion.tween_property(toast,"modulate:a",0.0,0.2)
	motion.tween_callback(toast.queue_free)

func pin(id: String) -> void:
	if id in p.pins: p.pins.erase(id)
	else:
		if p.pins.size()>=3: p.pins.pop_front()
		p.pins.append(id)
	h.persist()
	profile()

var wardrobe_back: Callable

func wardrobe(back:=Callable()) -> void:
	wardrobe_back = back
	page("显示与动效",back if back.is_valid() else profile)
	h.sheet(42,129,636,285,28,0,h.colors.peer)
	h.label("数字",146)
	for i in FONTS.size():
		var title := L.say("清圆","Rounded") if i==3 else L.t(FONTS[i])
		var b = h.btn(title,60+i*152,245,145,equip.bind("font",i),80,p.font==i,24)
		var lv: int = g.FONTS[i]
		b.disabled = g.level<lv
		h.label("Lv.%d" % lv,334,50,23,60+i*152,145)
	for i in 3:
		var key: String = ["effects","confetti","frame"][i]
		var lv: int = [1,15,50][i]
		var title: String = L.t("界面动效") if i==0 else g.extra(lv)
		var state: String = L.t("开" if p[key] else "关") if g.level>=lv else "Lv.%d" % lv
		h.menu(title+"    "+state,469+(114+(h.panel_height()-1280)/5)*i,equip.bind(key,not p[key])).disabled = g.level<lv
	h.menu("等级奖励",h.panel_height()-368,levels)
	h.menu("主题馆",h.panel_height()-249,h.gallery.open.bind(wardrobe.bind(back)),true)
	h.menu(L.say("我的背景","Backdrops"),h.panel_height()-139,backgrounds.bind(wardrobe.bind(back)))

func equip(k: String, v) -> void:
	if k=="font":
		if not g.set_reward(g.FONTS[v],true): return
	elif k in g.SWITCHES.values():
		if not g.set_reward(g.SWITCHES.find_key(k),v): return
	elif k=="effects": p.effects = v
	else: return
	if k=="effects" and v and h.data.effects_strength<=0: h.data.effects_strength = 1.0
	h.persist()
	wardrobe(wardrobe_back)

func active_days() -> int:
	var count := 0
	for date in p.active:
		if date.left(7)==g.today.left(7): count += 1
	return count

func independent_title() -> String:
	var highest: String = L.t(h.LEVELS[p.independent_size-3]) if p.independent_size else "—"
	return L.say("独立解题最高难度  ·  ","Highest solved independently  ·  ")+highest

func stats(regular_only:=false) -> void:
	g.roll(h.today())
	page("游戏统计",profile)
	h.sheet(38,105,644,238,30,0,h.colors.peer)
	h.label(L.say("本月解题 %d 天","Days played this month  ·  %d") % active_days(),114,67,34)
	h.label(independent_title(),181,54,27)
	var metrics := [L.say("累计通关","Total wins"),L.say("已解题目","Unique puzzles"),L.t("每日挑战")]
	var values := [h.data.completed,p.stars.size(),h.data.days.size()]
	for i in 3:
		h.label(metrics[i],242,42,22,52+i*205,200)
		h.label(str(values[i])+(L.say(" 天"," day" if values[i]==1 else " days") if i==2 else ""),285,48,28,52+i*205,200)
	var area := begin_list(366)
	var scope: Dictionary = p.regular_stars if regular_only else p.stars
	var counts := {}
	for id in scope:
		var n := int(id[0])
		if not counts.has(n): counts[n] = [0,0]
		counts[n][0] += 1
		counts[n][1] += int(scope[id]==3)
	var first := 3 if counts.has(3) else 4
	var depth := clampi((h.panel_height()-712)/(10-first),69,110)
	var columns := [L.say("棋盘","Board"),L.say("已解","Solved"),L.say("三星","3 stars"),L.say("首次通关","First win")]
	var left := [43,230,340,465]
	var widths := [184,103,115,210]
	for j in 4: h.label(columns[j],0,54,23,left[j],widths[j])
	var y: int = 60
	for n in range(first,10):
		var count: Array = counts.get(n,[0,0])
		var date: String = p.first_sizes.get(str(n),"")
		if count[0] and not date: date = L.t("已达成")
		if n%2==0: h.sheet(38,y,644,depth-2,17,0,h.colors.peer)
		var title := L.say("旧版","Legacy") if n==3 else L.t(h.LEVELS[n-3])
		var entries := [title+"  %d×%d" % [n,n],str(count[0]),str(count[1]),date if date else "—"]
		for j in 4: h.label(entries[j],y,depth,25,left[j],widths[j])
		y += depth
	var source := L.say("已解、三星仅统计普通题","Solved and 3 stars · Regular puzzles only") if regular_only else L.say("含普通题与每日挑战，同题只计一次","Regular and daily puzzles · Replays count once")
	h.flat(source,40,y+4,640,67,stats.bind(not regular_only),"swap",23,30)
	y += 84
	h.btn("近期战绩",43,y,308,history,83,false,27)
	h.btn("挑战日历",367,y,308,calendar,83,false,27)
	h.btn(L.say("每周解题报告","Weekly report"),43,y+98,632,weekly.open,85,true,28)
	end_list(area,y+183)

func empty_state(caption: String, action: Callable) -> void:
	var y: int = h.panel_height()/2-222
	if h.is_story(): h.mascot(228,y,264,176)
	else: emblem(h.panel,5,2,286,y+8,148)
	h.label(caption,y+190,124,29,57,606)
	h.menu(L.say("去玩一局","Play a puzzle"),y+342,action,true)

func history(offset:=0) -> void:
	page(L.t("近期战绩"),profile)
	if p.history.is_empty():
		empty_state(L.say("通关后，最近 50 局的成绩会保存在这里。","Your last 50 results will appear here."),h.home)
		return
	var independent := 0
	var earned := 0
	var all_known := true
	for row in p.history:
		if not row.has("independent"): all_known = false
		independent += int(row.get("independent",false))
		earned += row.xp
	h.sheet(35,100,650,88,23,0,h.colors.peer)
	var total := L.say("最近 %d 局","Recent games %d") % p.history.size()
	if all_known: total += L.say("  ·  独立解题 %d 局","  ·  Independent %d") % independent
	h.label(total+"  ·  +%d EXP" % earned,100,88,26)
	var area := begin_list(205)
	var date := ""
	var y: int = 0
	for row in p.history:
		if row.day!=date:
			date = row.day
			h.label(date,y,70,24,56,569).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			y += 70
		h.sheet(38,y,644,104,23,0,h.colors.card)
		h.sheet(47,y+22,6,60,3,0,h.colors.key if row.key.count("/")==2 else h.colors.edge)
		var id := str(row.key)
		var kind: String = h.description(g.base(id))
		if id.count("/")==2: kind += "\n"+L.t("每日 ")+id.get_slice("/",2)
		h.label(kind,y,104,25,72,265).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		for j in 3:
			h.picture("icons/star.svg",346+j*39,y+31,35,35).modulate = h.colors.pop if j<row.stars else h.colors.edge
		var last: String = h.time_text(row.time) if h.data.timer else "+%d EXP" % row.xp
		h.label(last,y,104,26,467,181)
		h.flat("",39,y,642,104,history_detail.bind(row,area)).accessibility_name = kind
		y += 116
	end_list(area,y,offset)

func history_detail(row: Dictionary, area: ScrollContainer) -> void:
	page("近期战绩",history.bind(area.scroll_vertical))
	h.sheet(42,131,636,673,36,0,h.colors.card)
	h.label(row.day,169,59,26)
	h.label(h.description(row.key),236,109,32)
	for j in 3:
		h.picture("icons/star.svg",227+j*95,370,77,77).modulate = h.colors.pop if j<row.stars else h.colors.edge
	var fields := []
	if row.has("errors"): fields.append(L.say("错填 %d 次","Mistakes %d") % row.errors)
	if row.has("hints"): fields.append(L.say("提示 %d 次","Hints %d") % row.hints)
	if h.data.timer: fields.append(h.time_text(row.time))
	h.label("   ·   ".join(fields),488,78,27)
	if row.has("independent"):
		h.label(L.say("独立解题","Independent") if row.independent else L.say("使用了辅助","With assistance"),570,60,27)
	h.label("+%d EXP" % row.xp,659,93,47)
	if row.key[0]!="3": h.menu(L.say("题目收藏","Saved puzzles"),869,bookmark.bind(row.key,history.bind(area.scroll_vertical)))

func tasks(back:=Callable()) -> void:
	g.roll(h.today())
	page(L.t("每日任务"),back if back.is_valid() else profile)
	h.label(L.t("日期回退，日期奖励已暂停") if g.rollback else g.today,112,74,30)
	var depth := clampi((h.panel_height()-621)/3,173,216)
	for i in p.tasks.size():
		var y: int = 206+i*depth
		var task: Dictionary = p.tasks[i]
		var complete: bool = task.count==task.goal
		h.sheet(40,y,640,depth-19,30,0,h.colors.peer if complete else h.colors.card)
		if h.colors.id=="south" and complete:
			Chop.place(h.panel,Chop.MILESTONE,i+1,84,y+depth/2,52)
		h.label(g.task_label(task)+"    +%d EXP" % task.xp,y+10,depth/2,28)
		h.label("%d / %d    %s" % [task.count,task.goal,L.t("已领取") if complete else L.t("进行中")],y+depth/2,52,25)
		h.sheet(105,y+depth-43,510,7,3,0,h.colors.edge)
		if task.count: h.sheet(105,y+depth-43,510.0*task.count/task.goal,7,3,0,h.colors.key)
	var y: int = 206+p.tasks.size()*depth
	h.label(L.t("全部完成奖励 +30 EXP")+(L.t("  已领取") if p.bonus else ""),y,83,29)
	y = h.panel_height()-352
	h.menu(L.t("挑战日历"),y+111,back if back.is_valid() else calendar,true)
	h.menu(L.t("新游戏"),y+217,h.home)

func category_names() -> Array:
	return [L.say("喜欢的题目","Favorites"),L.say("值得复习","Review"),L.say("还没想明白","Still puzzling")]

func bookmark(id: String, back: Callable, editing:=false) -> void:
	var key: String = g.base(id)
	if editing and h.panel.has_node("BehindSheet"):
		var current = h.panel
		h.panel = current.get_node("BehindSheet")
		h.panel.reparent(h,false)
		h.remove_child(current)
		current.queue_free()
	h.modal_page("hub")
	var top: int = h.panel_height()-856
	h.hub_back = back
	h.sheet(-900,-900,2520,3500,0,0,Color("0b142c",0.44))
	h.flat("",0,0,720,top,back).accessibility_name = L.say("收起","Dismiss")
	var first: int = h.panel.get_child_count()
	h.sheet(12,top,696,900,36,0,h.colors.card)
	h.sheet(312,top+16,96,7,3,0,h.colors.edge)
	h.label(L.say("题目收藏","Saved puzzles"),top+33,70,35)
	h.flat("",603,top+27,87,82,back,"cross").accessibility_name = L.say("关闭","Close")
	thumbnail(id,63,top+129,176)
	h.label(h.description(id),top+128,88,26,253,398)
	h.label(L.say("可多选，取消收藏会保留对局。","Choose any tags. Your game stays saved."),top+214,86,22,256,391).add_theme_color_override("font_color",h.colors.soft)
	var selected: Array = h.data.favorites.get(key,[])
	for i in 3:
		h.btn(category_names()[i],51,top+346+i*110,618,toggle_bookmark.bind(id,i,back),92,i in selected,28)
	h.btn(L.say("完成","Done"),51,top+716,618,back,100,true,32)
	if not editing:
		for child in h.panel.get_children().slice(first): h.enter_sheet(child,58)

func toggle_bookmark(id: String, index: int, back: Callable) -> void:
	var key: String = g.base(id)
	var selected: Array = h.data.favorites.get(key,[])
	if index in selected: selected.erase(index)
	else: selected.append(index)
	if not h.data.has("favorite_sources"): h.data.favorite_sources = {}
	if selected:
		h.data.favorites[key] = selected
		h.data.favorite_sources[key] = id
	else:
		h.data.favorites.erase(key)
		h.data.favorite_sources.erase(key)
	h.persist()
	bookmark(id,back,true)

func favorite_id(key: String) -> String:
	var original: String = h.data.get("favorite_sources",{}).get(key,key)
	if h.data.games.has(original): return original
	for id in h.data.games:
		if g.base(id)==key: return id
	return original

var library_size := 0
var oldest := false
var tag := -1

func open_library() -> void:
	library_size = 0
	oldest = false
	favorites()

func library_header(active: int) -> void:
	var tabs := [L.say("我的收藏","Saved"),L.say("进行中","Ongoing"),L.say("已完成","Solved")]
	for i in 3:
		var b = h.flat(tabs[i],41+i*213,94,212,76,[favorites.bind(tag),h.open_games,solved][i],"",28)
		if active==i:
			b.add_theme_color_override("font_color",h.colors.key)
			h.sheet(105+i*213,166,84,5,3,0,h.colors.key)

func filter_size(side: int, complete: bool) -> void:
	library_size = side
	library(complete)

func sort_time(complete: bool) -> void:
	oldest = not oldest
	library(complete)

func solved() -> void:
	library(true)

func favorites(category: int=-1,offset:=0) -> void:
	tag = category
	library(false,offset)

func library(complete: bool,offset:=0,index:=0) -> void:
	page(L.say("我的题库","My puzzles"),h.home)
	library_header(2 if complete else 0)
	var y := 191
	if not complete:
		var labels := category_names()
		labels.push_front(L.t("全部"))
		for i in 4: h.btn(labels[i],36+164*i,y,156,favorites.bind(i-1),67,tag==i-1,23)
		y += 82
	for i in 7:
		var side := 0 if not i else i+3
		h.flat(L.t("全部") if not i else h.LEVELS[i],34+i*93,y,92,61,filter_size.bind(side,complete),"",23).add_theme_color_override("font_color",h.colors.key if side==library_size else h.colors.soft)
		if side==library_size: h.sheet(58+i*93,y+56,45,4,2,0,h.colors.key)
	y += 66
	var source: Dictionary = p.stars if complete else h.data.favorites
	var keys: Array = source.keys().filter(func(id):
		if not g.slots.has(id) or (complete and id[0]=="3"): return false
		if library_size and int(id[0])!=library_size: return false
		return complete or tag<0 or tag in source[id])
	if not oldest: keys.reverse()
	h.label(L.say("%d 题","%d puzzles") % keys.size(),y,68,25,51,240).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var sort_name := L.say("首次通关","First win") if complete else L.say("收藏时间","Saved")
	h.flat(sort_name+(" ↑" if oldest else " ↓"),417,y,252,68,sort_time.bind(complete),"swap",23,26)
	if keys.is_empty():
		h.label(L.say("没有符合条件的题目","No matching puzzles") if source else (L.say("完成的题会出现在这里","Finish a puzzle to see it here") if complete else L.say("在对局或结算页点书签，随时回来再试。","Save a puzzle during play or after a win.")),626,143,27)
		h.menu(L.say("去玩一局","Play a puzzle"),836,h.home,true)
		return
	# Limit live thumbnails even with all 5,300 puzzles completed.
	var pages := (keys.size()+19)/20
	index = clampi(index,0,pages-1)
	var area := begin_list(y+78,119 if pages>1 else 20)
	y = 0
	for key in keys.slice(index*20,index*20+20):
		var id := favorite_id(key)
		var playing: bool = h.data.games.has(id)
		var saved: bool = h.data.favorites.has(key)
		var status := L.say("继续","Resume") if playing else L.say("再挑战","Replay") if p.stars.has(key) else L.t("开始游戏")
		h.sheet(34,y,652,183,23,3,h.colors.card)
		var m = thumbnail(id,52,y+22,138)
		h.flat("",39,y,408,180,h.start.bind(id)).accessibility_name = h.description(id)
		var lines := [h.description(key),L.t("已填 %s") % m.progress() if playing else L.say("尚未完成","Unfinished")]
		if p.stars.has(key): lines[1] = "★".repeat(p.stars[key])+"☆".repeat(3-p.stars[key])+("  "+lines[1] if playing else "  "+L.say("已完成","Solved"))
		var tags: Array = h.data.favorites.get(key,[]).map(func(i): return category_names()[i])
		lines.append(" · ".join(tags) if tags else id.get_slice("/",2))
		for j in 3:
			var line = h.label(lines[j],y+15+j*48,54 if j!=2 else 64,26 if j==0 else 21,211,290)
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			if j: line.add_theme_color_override("font_color",h.colors.soft)
		h.btn(status,513,y+87,149,h.start.bind(id),72,true,24)
		if m.n!=3:
			var edit = h.flat("",535,y+4,114,78,edit_favorite.bind(id,complete,area,index),"saved" if saved else "bookmark")
			edit.accessibility_name = L.say("编辑收藏","Edit tags")
			if saved: h.tint_icon(edit,h.colors.key)
		y += 199
	end_list(area,y,offset)
	if pages>1:
		var bottom: int = h.panel_height()-102
		h.btn("上一页",44,bottom,205,library.bind(complete,0,index-1),76).disabled = index==0
		h.label("%d / %d" % [index+1,pages],bottom,76,27,250,220)
		h.btn("下一页",471,bottom,205,library.bind(complete,0,index+1),76).disabled = index+1==pages

func edit_favorite(id: String, complete: bool, area: ScrollContainer,index: int) -> void:
	bookmark(id,library.bind(complete,area.scroll_vertical,index))

func thumbnail(id: String,x: int,y: int,side: int):
	var tile = h.Board.new()
	tile.model = h.preview_model(id)
	tile.skin = h.Kit.board_colors(h.colors)
	tile.prefs = h.data
	tile.preview_mode = true
	tile.typeface = p.font
	tile.position = Vector2(x,y)
	tile.size = Vector2.ONE*h.Board.SIDE
	tile.scale = Vector2.ONE*side/h.Board.SIDE
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.panel.add_child(tile)
	return tile.model

func month_art(month: String,x: int,y: int,w: int,height: int,skin: String="",background:=false) -> Control:
	var count: int = g.full_months(month) if month.length()==4 else p.months.get(month,0)
	var strength: float = h.data.effects_strength if p.effects and not h.preview and (w>=430 or background) else 0.0
	var style: String = skin if skin else h.colors.id
	var context := South.context(h,month) if style=="south" else {}
	if style=="north":
		var north = preload("res://themes/prairie.gd")
		context = north.context(h,month)
		if w<=360 and context.scene<=12: context["thumbnail"] = north.thumbnail(context.scene,context.night)
	if style=="south" and w<=360 and context.scene<=12:
		context["thumbnail"] = South.thumbnail(context.scene,context.night)
	var scene := MonthArt.new(month,style,count,p.calendar_awards.has(month),h.colors.dark,strength,context)
	scene.backdrop = background
	scene.position = Vector2(x,y)
	scene.size = Vector2(w,height)
	h.panel.add_child(scene)
	return scene

func backgrounds(back: Callable, year:=0, offset:=0, in_gallery:=false) -> void:
	var now := int(g.today.left(4))
	if year==0: year = int(h.data.wallpaper.left(4)) if h.data.wallpaper else now
	page(L.say("我的装扮","My collection") if in_gallery else L.say("我的背景","Backdrops"),back)
	var shift_y := 82 if in_gallery else 0
	if in_gallery: h.gallery.collection_tabs(true)
	if year>1970: journal.arrow(40,108+shift_y,false,backgrounds.bind(back,year-1,0,in_gallery),L.say("上年","Prev"))
	if year<now: journal.arrow(568,108+shift_y,true,backgrounds.bind(back,year+1,0,in_gallery),L.say("下年","Next"))
	h.label("%d    ·    %d / 12" % [year,g.full_months(str(year))],108+shift_y,72,31)
	var area := begin_list(193+shift_y,137)
	for i in 13:
		var annual := i==12
		var id := str(year) if annual else "%04d-%02d" % [year,i+1]
		var got: bool = p.calendar_awards.has(id)
		var active: bool = h.data.wallpaper==id
		var x := 42 if annual else 42+326*(i%2)
		var y := 6+(i/2)*250
		var w := 636 if annual else 310
		var title := MonthArt.title(id,h.colors.id)
		var card = h.sheet(x,y,w,232,22,0,h.colors.peer if active else h.colors.card)
		card.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		var thumb = month_art(id,0,0,w,140)
		thumb.backdrop = true
		thumb.set_process(false)
		thumb.reparent(card,false)
		var name := L.say("年度限定","Annual") if annual else "%02d" % (i+1)
		h.label(name+"  ·  "+title,y+141,47,23,x+3,w-6)
		var status := L.say("使用中","In use") if active else L.say("已获得","Owned")
		if p.new_backdrops.has(id): status = L.say("● 新获得","● New")
		if not got:
			status = L.say("集齐 12 枚月徽章","Earn all 12 monthly badges") if annual else L.say("未解锁","Locked")
		h.label(status,y+183,42,21,x,w).add_theme_color_override("font_color",h.colors.key if got else h.colors.soft)
		var hit = h.flat("",x,y,w,232,open_backdrop.bind(id,area,back,in_gallery))
		hit.accessibility_name = id+" "+title+" "+status
	end_list(area,1750,offset)
	var reset = h.btn(L.say("恢复默认背景","Restore default"),43,h.panel_height()-120,634,wallpaper.bind(""),82,false,27)
	reset.disabled = h.data.wallpaper.is_empty()

func open_backdrop(id: String,area: ScrollContainer,back: Callable,in_gallery:=false) -> void:
	preview_backdrop(id,backgrounds.bind(back,int(id.left(4)),area.scroll_vertical,in_gallery))

func preview_backdrop(id: String,back: Callable) -> void:
	if g.seen_collectible(id): h.persist()
	var got: bool = p.calendar_awards.has(id)
	var active: bool = h.data.wallpaper==id
	var title := MonthArt.title(id,h.colors.id)
	var height: int = h.panel_height()
	if got:
		# Draw the actual home composition without selecting a puzzle or changing the save.
		h.screen("home")
		h.page = "hub"
		h.hub_back = back
		var view = h.SkyHome.new(h)
		view.wallpaper = id
		var old_preview: bool = h.orbit_preview
		h.orbit_preview = false
		var key: String = h.preview_key if h.preview_key else h.preview_for(h.data.home_size)
		var sample = h.preview_model(key)
		view.draw_home(sample,key,h.data.games.has(key),false)
		h.orbit_preview = old_preview
		var shield := Control.new()
		shield.size = h.panel.size
		h.panel.add_child(shield)
		h.sheet(0,0,720,111,0,0,h.colors.bg)
		h.heading(title,back)
		h.flat(L.say("全屏赏景","Full screen"),542,6,156,75,h.view_scene.bind(id,preview_backdrop.bind(id,back)),"",22)
		h.sheet(0,height-137,720,137,0,0,h.colors.bg)
		h.btn(L.say("恢复默认背景","Restore default") if active else L.say("用作首页背景","Set as home scene"),43,height-115,634,wallpaper.bind("" if active else id),89,true,29)
	else:
		page(title,back)
		h.label(id,144,90,35)
		month_art(id,0,259,720,480)
		h.flat("",0,259,720,480,h.view_scene.bind(id,preview_backdrop.bind(id,back))).accessibility_name = L.say("全屏赏景","Full screen")
		var prompt := L.say("集齐当年 12 枚月徽章解锁","Earn all 12 monthly badges to unlock") if id.length()==4 else L.say("完成当月全部每日挑战解锁","Complete every day of this month to unlock")
		h.label(prompt,765,120,28)
		h.label(journal.backdrop_progress(id),870,83,24)
		h.btn(L.say("全屏赏景","Full screen"),37,height-145,306,h.view_scene.bind(id,preview_backdrop.bind(id,back)),92,false,26)
		h.btn(L.say("前往每日挑战","Go to challenge") if id<=h.today().left(7) else L.say("查看日历","Calendar"),358,height-145,325,journal.go_to_reward.bind(id),92,true,26)

func wallpaper(period: String,notify:=true) -> void:
	if period and not p.calendar_awards.has(period): return
	var old: String = h.data.wallpaper
	if period: g.seen_collectible(period)
	h.data.wallpaper = period
	h.orbit_preview = false
	h.persist()
	h.landing("",h.preview_key)
	if not notify or old==period: return
	var message := L.say("已应用背景","Backdrop applied") if period else L.say("已恢复默认背景","Default restored")
	var toast = h.btn(message+"     ·     "+L.t("撤销"),114,117,492,wallpaper.bind(old,false),77,true,26)
	if p.effects and h.data.effects_strength>0 and not h.preview:
		h.panel.create_tween().tween_property(h.panel,"modulate:a",1.0,0.24).from(0.25)
	var tween = toast.create_tween()
	tween.tween_interval(3.0)
	tween.tween_callback(toast.queue_free)

func goal(month: String) -> String:
	return journal.goal(month)

func day_detail(date: String) -> void:
	from_home = true
	journal.sheet(date)

func open_daily() -> void:
	from_home = true
	calendar()

func calendar(month: String="") -> void:
	journal.open(month)

func after_daily(id: String) -> void:
	from_home = true
	journal.after_daily(id)
