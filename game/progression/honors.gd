extends RefCounted

const L = preload("res://locale.gd")
const Book = preload("res://progression/jiangnan_book.gd")
const Keepsake = preload("res://progression/keepsake.gd")
var hub
var h
var g
var p: Dictionary
var c: Dictionary
var targets := []
var latest := []

func _init(source) -> void:
	hub = source
	h = hub.h
	g = hub.g
	p = g.p
	c = h.colors

func text(title: String,x: int,y: int,w: int,ht: int,fs: int,ink: Color,align:=HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l: Label = h.label(title,y,ht,fs,x,w)
	l.horizontal_alignment = align
	l.add_theme_color_override("font_color",ink)
	l.add_theme_color_override("font_outline_color",ink)
	return l

func line(title: String,y: int) -> void:
	text(title,49,y,434,69,30,c.ink,HORIZONTAL_ALIGNMENT_LEFT)

func meter(x: int,y: int,w: int,frac: float) -> void:
	h.sheet(x,y,w,11,6,0,c.edge)
	if frac>0: h.sheet(x,y,maxf(9,w*minf(frac,1)),11,6,0,c.key)

func progress(a: Dictionary) -> float:
	return minf(1,float(p.stats.get(a.metric,0))/a.target)

func count(a: Dictionary) -> String:
	return "%d / %d" % [mini(p.stats.get(a.metric,0),a.target),a.target]

func draw(layout: int) -> void:
	var titles := [L.say("展厅","Gallery"),L.say("手账","Diary"),L.say("图鉴","Atlas")]
	h.flat(titles[layout]+" "+str(layout+1)+"/3",494,6,210,76,hub.select_section.bind(layout+1),"swap",23,25)
	var ids: Array = p.earned.keys()
	ids.reverse()
	for id in ids:
		if g.by_id.has(id): latest.append(g.by_id[id])
	targets = g.catalog.filter(func(a): return not a.secret and not p.earned.has(a.id))
	targets.sort_custom(func(a,b):
		if progress(a)!=progress(b): return progress(a)>progress(b)
		return a.target<b.target if a.target!=b.target else a.xp<b.xp)
	if not p.earned:
		var intro := targets.filter(func(a):return a.category==hub.categories[0])
		targets = intro+targets.filter(func(a):return a.category!=hub.categories[0])
	var area: ScrollContainer = hub.begin_list()
	var y := 0
	match layout:
		0:
			hero()
			y = cabinet(284)
			metrics(y)
			y = shelf(y+149)
			targets = targets.slice(maxi(0,3-p.pins.size()))
			y = goals(y)
			y = annual(y)
			if latest: y = recent(y)
		1:
			var month: String = g.today.left(7)
			var art = hub.month_art(month,40,10,640,205)
			if c.id=="south": art.bind_scroll(not g.enabled(50))
			else: h.sheet(253,4,214,27,4,0,Color("f7c75b",0.78)).rotation = -0.04
			text(month,53,221,185,65,27,c.key,HORIZONTAL_ALIGNMENT_LEFT)
			var title := text("Lv.%d  ·  %s" % [g.level,g.title()],235,221,424,65,29,c.ink,HORIZONTAL_ALIGNMENT_RIGHT)
			h.victory.fit(title)
			if g.enabled(90): hub.rewards.shimmer(title)
			if g.enabled(50):
				hub.seal(int(g.today.left(4)),0,501,59,120)
				hub.rewards.stand(561,173,0.93)
			var xp := L.t("已满级") if g.level==100 else "%d / %d EXP" % [g.progress,50+20*g.level]
			text(xp,53,279,185,39,20,c.soft,HORIZONTAL_ALIGNMENT_LEFT)
			meter(243,293,416,ratio())
			h.flat("",38,215,644,103,hub.levels).accessibility_name = L.t("等级奖励")
			y = cabinet(323)
			metrics(y)
			y = recent(y+150) if latest else goals(y+150)
			y = annual(y)
			if latest: y = goals(y)
			y = shelf(y)
		2:
			hero(true)
			y = goals(cabinet(292))
			y = atlas(y)
			metrics(y)
			y = shelf(y+152)
			y = annual(y)
	h.flat("等级奖励",40,y,307,94,hub.levels,"trophy",26,30)
	h.flat("游戏统计",363,y,317,94,hub.stats,"stats",26,30)
	hub.end_list(area,y+120)

func ratio() -> float:
	return 1.0 if g.level==100 else float(g.progress)/(50+20*g.level)

func hero(map:=false) -> void:
	if c.id=="south":
		painted_cover(map)
		return
	var dark: Color = c.card.lerp(c.key,0.15) if c.dark else c.key
	var front: Color = c.ink if c.dark else c.onkey
	h.sheet(34,8,652,266,32,9,dark)
	for i in 13:
		var star = h.picture("icons/star.svg",56+(i*163)%595,31+(i*69)%192,12+(i%3)*6,12+(i%3)*6)
		star.modulate = Color(front,0.15)
	var cx := 550 if map else 167
	var x := 70 if map else 293
	for r in [101,88]:
		h.sheet(cx-r,140-r,2*r,2*r,r,0,Color(front,0.095))
	if g.enabled(50):
		hub.rewards.stand(cx,216)
		for i in 23:
			var pt := Vector2(cx,140)+Vector2.from_angle(-PI*0.29+i*PI*1.58/22)*102
			h.sheet(pt.x-4,pt.y-4,9,9,5,0,Color("ffda87"))
	if map:
		hub.seal(int(g.today.left(4)),0,cx-78,62,156)
	elif latest:
		var a: Dictionary = latest[0]
		hub.medal(a,cx-81,57,162)
	elif h.is_story(): h.mascot(cx-80,67,160,146)
	else: hub.emblem(h.panel,9,4,cx-76,64,152)
	var heading: String = g.title() if not map or p.title or g.enabled(90) else L.say("勋章图鉴","Badge atlas")
	var xp := L.t("已满级") if g.level==100 else "%d / %d EXP" % [g.progress,50+20*g.level]
	var title := text(heading,x,42,363,69,37,front,HORIZONTAL_ALIGNMENT_LEFT)
	h.victory.fit(title)
	if g.enabled(90): hub.rewards.shimmer(title)
	text("%d / %d" % [g.active_earned(),g.catalog.size()] if map else "Lv.%d     %s" % [g.level,xp],x,113,362,48,26,front,HORIZONTAL_ALIGNMENT_LEFT)
	var value: float = float(g.active_earned())/g.catalog.size() if map else ratio()
	h.sheet(x,177,330,12,6,0,Color(front,0.24))
	if value>0: h.sheet(x,177,maxf(10,330*value),12,6,0,front)
	text(L.say("浏览全部勋章  ›","View all badges  ›") if map else L.say("查看等级奖励  ›","Level rewards  ›"),x,202,354,42,23,front,HORIZONTAL_ALIGNMENT_LEFT)
	h.flat("",34,8,652,266,hub.select_tab.bind(0) if map else hub.levels).accessibility_name = heading

func painted_cover(map: bool) -> void:
	var month: String = g.today.left(7)
	hub.month_art(month,40,11,640,259).backdrop = true
	Book.mount(h,Book.COVER,40,11,640,259)
	if map:
		hub.seal(int(g.today.left(4)),0,502,82,118)
	elif latest:
		hub.medal(latest[0],488,67,147)
	else:
		Keepsake.place(h,0,488,67,147)
	if g.enabled(50): hub.rewards.stand(561,221,0.81)
	var front := Color("fff6dd")
	var heading: String = L.say("江南珍藏","Jiangnan collection") if map and not p.title else g.title()
	var title := text(heading,72,36,392,65,36,front,HORIZONTAL_ALIGNMENT_LEFT)
	h.victory.fit(title)
	if g.enabled(90): hub.rewards.shimmer(title)
	var xp := L.t("已满级") if g.level==100 else "%d / %d EXP" % [g.progress,50+20*g.level]
	var amount := "%d / %d" % [g.active_earned(),g.catalog.size()] if map else "Lv.%d   ·   %s" % [g.level,xp]
	text(amount,72,106,395,53,26,front,HORIZONTAL_ALIGNMENT_LEFT)
	var value: float = float(g.active_earned())/g.catalog.size() if map else ratio()
	h.sheet(73,171,321,9,3,0,Color(front,0.3))
	if value>0: h.sheet(73,171,maxf(8,321*value),9,3,0,Color("f4d791"))
	var action := L.say("查看全部藏品  ›","View all keepsakes  ›") if map else L.say("查看等级奖励  ›","Level rewards  ›")
	text(action,72,191,352,49,24,front,HORIZONTAL_ALIGNMENT_LEFT)
	h.flat("",40,11,640,259,hub.select_tab.bind(0) if map else hub.levels).accessibility_name = action

func cabinet(y: int) -> int:
	if c.id!="south": return y
	line(L.say("江南珍藏","Keepsakes"),y)
	h.flat(L.say("全部藏品  ›","View all  ›"),453,y,214,68,hub.select_tab.bind(0),"",24)
	for i in 4:
		var items: Array = hub.drawer_items(i)
		var got: int = items.filter(func(a):return p.earned.has(a.id)).size()
		var x := 41+i*162
		Book.mount(h,Book.TRAY,x,y+76,151,220)
		Keepsake.place(h,i,x+12,y+82,127)
		var name := Keepsake.title(i)
		text(name,x,y+216,151,40,24,c.ink)
		text("%d / %d" % [got,items.size()],x,y+254,151,36,22,c.key)
		h.flat("",x,y+76,151,220,hub.open_drawer.bind(i)).accessibility_name = name+"  %d / %d" % [got,items.size()]
	return y+303

func metrics(y: int) -> void:
	var values := [g.active_earned(),p.stars.size(),g.run_length(p.active)]
	var labels := [L.say("获得勋章","Badges"),L.say("已解题目","Solved"),L.say("连续天数","Day streak")]
	if c.id=="south": labels[0] = L.say("已获藏品","Collected")
	for i in 3:
		var x := 39+i*214
		if i: h.sheet(x,y+41,2,61,0,0,c.edge)
		text(str(values[i]),x,y+11,214,72,42,c.key)
		text(labels[i],x,y+78,214,49,24,c.soft)
		h.flat("",x,y+8,214,126,hub.stats if i else hub.select_tab.bind(1)).accessibility_name = labels[i]

func shelf(y: int) -> int:
	var title := L.say("展示藏品","Showcase") if c.id=="south" else L.say("展示勋章","Showcase")
	line(title if p.pins or latest else L.say("入门目标","First goals"),y)
	h.flat(L.say("全部藏品  ›","All keepsakes  ›") if c.id=="south" else L.say("全部勋章  ›","All badges  ›"),464,y,217,70,hub.select_tab.bind(0),"",25)
	var items: Array = p.pins.filter(func(id): return g.by_id.has(id) and p.earned.has(id)).map(func(id):return g.by_id[id])
	if not items and not targets: items = latest.slice(0,3)
	for a in targets:
		if items.size()>=3: break
		items.append(a)
	for i in items.size():
		cell(items[i],43+214*i,y+83,206,119,true)
	return y+343

func cell(a: Dictionary,x: int,y: int,width: int,side: int,featured: bool,area: ScrollContainer=null) -> void:
	var got: bool = p.earned.has(a.id)
	var hidden: bool = not got and not a.secret.is_empty()
	var cx := x+width/2
	if featured: hub.mount(cx,y+side/2,side+20)
	if hidden: h.picture("icons/lock.svg",cx-31,y+10,62,62).modulate = c.soft
	else:
		hub.medal(a,cx-side/2,y,side,got)
		var medal = h.panel.get_child(-1)
		if not got: medal.modulate.a = 0.76
		elif a.rarity>=3 and p.effects and h.data.effects_strength>0 and not h.preview:
			var shine = h.picture("icons/star.svg",cx+side/5,y+side/4,24,24)
			shine.modulate = Color("ffe990")
			var t = shine.create_tween().set_loops()
			t.tween_property(shine,"modulate:a",0.08,1.4)
			t.tween_property(shine,"modulate:a",1.0,1.3)
	if p.unread.has(a.id):
		h.sheet(cx+21,y-7,57,29,14,0,c.key)
		text("NEW",cx+21,y-7,57,29,18,c.onkey)
	var name := L.t("隐藏成就") if hidden else L.t(a.name)
	var caption := text(name,x,y+side+15,width,63,23 if featured else 21,c.ink)
	while caption.get_line_count()>2 and caption.get_theme_font_size("font_size")>16:
		caption.add_theme_font_size_override("font_size",caption.get_theme_font_size("font_size")-1)
	var status: String = "?" if hidden else count(a)
	if got: status = L.say("已归档","Archived") if a.get("archived",false) else p.earned[a.id]
	if got and p.title==a.id: status = L.say("佩戴中","Equipped")
	text(status,x,y+side+78,width,38,21,c.soft)
	h.flat("",x,y,width,side+115,hub.detail.bind(a,true) if featured else hub.open_badge.bind(a,area)).accessibility_name = name

func goals(y: int) -> int:
	line(L.say("即将获得","Within reach") if targets else L.say("探索进度","Exploration"),y)
	h.flat(L.say("查看进度  ›","Progress  ›"),461,y,219,68,hub.select_tab.bind(2),"",24)
	y += 73
	if targets.is_empty():
		text(hub.achievements_title(),50,y,620,70,29,c.key)
		return y+90
	for a in targets.slice(0,2):
		h.sheet(39,y,642,120,22,0,c.peer)
		hub.medal(a,58,y+16,83,false)
		text(a.name,163,y+5,332,68,26,c.ink,HORIZONTAL_ALIGNMENT_LEFT)
		text(count(a),499,y+5,158,68,23,c.key,HORIZONTAL_ALIGNMENT_RIGHT)
		meter(163,y+83,484,progress(a))
		h.flat("",39,y,642,119,hub.detail.bind(a,true)).accessibility_name = L.t(a.name)
		y += 132
	return y+9

func annual(y: int) -> int:
	var year := int(g.today.left(4))
	line(L.say("江南印谱","Jiangnan seals") if c.id=="south" else L.say("年度收藏","Annual collection"),y)
	text("%d   ·   %d / 12   ›" % [year,g.full_months(str(year))],390,y,275,70,25,c.key,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 12:
		hub.seal(year,i+1,54+i%6*105,y+86+i/6*103,87)
		if not p.calendar_awards.has("%04d-%02d" % [year,i+1]): h.panel.get_child(-1).modulate.a = 0.51
	h.flat("",35,y,650,288,hub.cups).accessibility_name = L.t("全勤徽章")
	return y+312

func recent(y: int) -> int:
	line(L.say("最近获得","Latest badges"),y)
	h.flat(L.say("全部藏品  ›","All keepsakes  ›") if c.id=="south" else L.say("全部勋章  ›","All badges  ›"),465,y,212,69,hub.select_tab.bind(0),"",24)
	y += 74
	for a in latest.slice(0,3):
		h.sheet(93,y,3,122,1,0,c.edge)
		hub.medal(a,50,y+8,89)
		text(a.name,160,y+4,313,92,28,c.ink,HORIZONTAL_ALIGNMENT_LEFT)
		text(p.earned[a.id],470,y,196,103,24,c.key,HORIZONTAL_ALIGNMENT_RIGHT)
		h.flat("",40,y,640,104,hub.detail.bind(a,true)).accessibility_name = L.t(a.name)
		y += 115
	return y+13

func atlas(y: int) -> int:
	line(L.say("探索图鉴","Explore"),y)
	for i in hub.categories.size():
		var name: String = hub.categories[i]
		var all_items: Array = g.catalog.filter(func(a):return a.category==name)
		var earned: int = all_items.filter(func(a):return p.earned.has(a.id)).size()
		var x: int = 37+i%2*328
		var top: int = y+78+i/2*142
		h.sheet(x,top,316,130,25,0,c.peer)
		if c.id=="south": Keepsake.place(h,Keepsake.family(all_items[0]),x+8,top+19,88,earned>0)
		else: hub.emblem(h.panel,i,3 if earned else 0,x+8,top+19,88)
		text(name,x+98,top+8,208,62,23,c.ink)
		text("%d / %d" % [earned,all_items.size()],x+98,top+68,208,44,24,c.key)
		h.flat("",x,top,316,130,hub.open_category.bind(i)).accessibility_name = L.t(name)
	return y+80+((hub.categories.size()+1)/2)*142

func album(filter: int,offset: int) -> void:
	var entries: Array = g.catalog.duplicate()
	for a in g.archived:
		if p.earned.has(a.id): entries.append(a)
	if hub.drawer>=0: entries = hub.drawer_items(hub.drawer)
	for i in 3:
		var title: String = [L.t("全部"),L.t("已获得"),L.say("未获得","Locked")][i]
		h.flat(title,39+i*214,110,214,74,hub.select_tab.bind(i),"",27).add_theme_color_override("font_color",c.key if filter==i else c.soft)
		if i==filter: h.sheet(109+i*214,180,74,5,2,0,c.key)
	var area: ScrollContainer = hub.begin_list(201)
	var y := 0
	for name in hub.categories:
		var all_items := entries.filter(func(a): return a.category==name)
		var got := all_items.filter(func(a): return p.earned.has(a.id))
		var items := all_items if not filter else got if filter==1 else all_items.filter(func(a): return not p.earned.has(a.id))
		if not items: continue
		if name==hub.jump_to: offset = y
		line(name,y)
		text("%d / %d" % [got.size(),all_items.size()],469,y,185,69,24,c.key,HORIZONTAL_ALIGNMENT_RIGHT)
		y += 82
		for i in items.size(): cell(items[i],36+i%4*162,y+i/4*215,160,84,false,area)
		y += (items.size()+3)/4*215+18
		h.sheet(44,y-11,632,2,1,0,c.edge)
	hub.jump_to = ""
	if y==0: text(L.say("暂时没有符合条件的勋章","No matching badges"),45,209,630,130,27,c.soft)
	hub.end_list(area,y,offset)
