extends RefCounted

const L = preload("res://locale.gd")
const Art = preload("res://progression/month_art.gd")
const Book = preload("res://progression/jiangnan_book.gd")
const Chop = preload("res://progression/jiangnan_seal.gd")
const North = preload("res://themes/prairie.gd")
const Trail = preload("res://themes/prairie_home.gd").Trail
const South = preload("res://themes/jiangnan.gd")

var h
var g
var p: Dictionary
var selected := ""
var marker: Control
var positions := {}
var impressions := {}
var details: Array = []
var art: Control
var info: Button
var calendar_panel: Control
var sheet_motion: Tween
var touch_at := Vector2.INF

func gesture(event: InputEvent) -> void:
	if not is_instance_valid(calendar_panel) or h.panel!=calendar_panel or h.page!="hub": return
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT: return
	var pos: Vector2 = h.panel.get_global_transform().affine_inverse()*event.position
	if event.pressed:
		touch_at = pos if pos.y>90 and pos.y<h.panel_height()-309 else Vector2.INF
	elif touch_at.is_finite():
		var diff := pos-touch_at
		touch_at = Vector2.INF
		if absf(diff.x)<92 or absf(diff.x)<absf(diff.y)*1.5: return
		var first := selected.left(7)+"-01"
		var month: String = g.shift(first,-1 if diff.x>0 else g.month_size(selected.left(7))).left(7)
		h.get_viewport().set_input_as_handled()
		if month>="1970-01" and month<=g.today.left(7): open(month)

func arrow(x: int,y: int,next: bool,action: Callable,title: String) -> void:
	var text := L.t(title)
	h.sheet(x,y+8,112,56,28,0,h.colors.peer)
	var b = h.flat("",x,y,112,72,action)
	b.accessibility_name = text
	h.label(text,y,72,21,x+(4 if next else 22),86)
	var point := Vector2(x+(91 if next else 21),y+36)
	var color: Color = h.colors.ink
	b.draw.connect(func():
		var at := point-Vector2(x,y)
		var dir := 1 if next else -1
		b.draw_colored_polygon(PackedVector2Array([at+Vector2(7*dir,0),at+Vector2(-5*dir,-9),at+Vector2(-5*dir,9)]),color)
	)

func choose(year: int) -> void:
	h.hub.page(L.say("选择月份","Select month"),show_day.bind(selected))
	var now := int(g.today.left(4))
	h.label(str(year),161,82,43)
	if year>1970: arrow(50,165,false,choose.bind(year-1),L.say("上年","Prev"))
	if year<now: arrow(558,165,true,choose.bind(year+1),L.say("下年","Next"))
	for i in 12:
		var month := "%04d-%02d" % [year,i+1]
		var future: bool = month>g.today.left(7)
		if future and h.colors.id not in ["south","north"]: break
		var x := 45+i%3*214
		var y := 284+i/3*185
		var title := L.say("%d 月","%d") % (i+1)
		if h.colors.id=="north":
			h.hub.month_art(month,x,y,198,112).backdrop = true
			var status := L.say("未开放","Later") if future else "%d / %d" % [p.months.get(month,0),g.month_size(month)]
			h.sheet(x,y+112,198,48,3,0,h.colors.peer if month==selected.left(7) else h.colors.card)
			h.label(title+"  ·  "+status,y+112,48,22,x,198)
			if future: h.sheet(x,y,198,160,0,0,Color(h.colors.card,0.42))
			else: h.flat("",x,y,198,160,open.bind(month)).accessibility_name = month
			continue
		if h.colors.id=="south":
			h.hub.month_art(month,x,y,198,104).backdrop = true
			Book.mount(h,Book.LABEL,x,y+102,198,54)
			var status := L.say("未开放","Later") if future else "%d / %d" % [p.months.get(month,0),g.month_size(month)]
			h.label(title+"  ·  "+status,y+100,56,22,x,198)
			if future:
				h.sheet(x,y,198,156,0,0,Color(h.colors.card,0.56))
				continue
			h.flat("",x,y,198,159,open.bind(month)).accessibility_name = month
			if month==selected.left(7): Chop.place(h.panel,Chop.MILESTONE,1,x+140,y+8,48)
			continue
		var b = h.btn("",x,y,198,open.bind(month),159,month==selected.left(7))
		b.accessibility_name = month
		var color: Color = h.colors.onkey if month==selected.left(7) else h.colors.ink
		h.label(title,y+16,61,32,x,198).add_theme_color_override("font_color",color)
		h.label("%d / %d" % [p.months.get(month,0),g.month_size(month)],y+80,53,24,x,198).add_theme_color_override("font_color",color)
	h.menu(L.say("回到今天","Today"),h.panel_height()-160,open,true)

func _init(host) -> void:
	h = host
	g = h.growth
	p = g.p

func missed(month: String) -> int:
	var count := 0
	for d in range(1,g.month_size(month)+1):
		var date := month+"-%02d" % d
		if date>=g.today: break
		if not h.data.days.has(date): count += 1
	return count

func backdrop_progress(period: String) -> String:
	if p.calendar_awards.has(period): return period+L.say("  ·  限定背景已解锁","  ·  Scene unlocked")
	if period.length()==4:
		return L.say("%s 年已集齐 %d / 12 枚月徽章，集齐解锁年度背景","%s  ·  %d / 12 badges toward the annual scene") % [period,g.full_months(period)]
	if period>g.today.left(7): return period+L.say(" 开放挑战，全勤解锁背景"," opens then · Complete the month to unlock")
	var info := "%s   %d/%d" % [period,p.months.get(period,0),g.month_size(period)]
	var left := missed(period)
	return info+(L.say("  ·  可补做 %d 天","  ·  %d to catch up") % left if left else L.say("  ·  全勤解锁背景","  ·  Full month unlocks scene"))

func go_to_reward(period: String) -> void:
	h.hub.from_home = true
	if period.length()==4:
		for m in range(1,13):
			var month := period+"-%02d" % m
			if not p.calendar_awards.has(month):
				period = month
				break
	if period>g.today.left(7):
		selected = g.today
		choose(int(period.left(4)))
		return
	for d in range(1,g.month_size(period)+1):
		var date := period+"-%02d" % d
		if date<=g.today and not h.data.days.has(date):
			show_day(date)
			return
	open(period)

func goal(month: String) -> String:
	var count: int = p.months.get(month,0)
	var total: int = g.month_size(month)
	if count>=total and h.colors.id=="north": return L.say("行程圆满 · 月徽章","Trail complete")
	if count>=total: return L.say("钻石杯 · 月徽章","Diamond · Badge") if h.colors.id!="south" else L.say("全月集印 · 月徽章","Seals · Badge")
	var target := mini(count/7+1,4)
	var need: int = (total if target==4 else target*7)-count
	if h.colors.id=="south":
		return L.say("再 %d 天得「%s」印","%d more for %s seal") % [need,Chop.milestone_title(target)]
	if h.colors.id=="north": return L.say("再 %d 天得「%s」","%d days to %s") % [need,North.souvenir(target)]
	var trophy := L.t(h.hub.TROPHIES[target])
	return L.say("再完成 %d 天得%s","%d more to %s") % [need,trophy]

func open(month: String="") -> void:
	g.roll(h.today())
	if month.is_empty(): month = g.today.left(7)
	selected = g.today if month==g.today.left(7) else month+"-01"
	show_day(selected)

func show_day(date: String) -> void:
	selected = date
	var prior_home: Callable = h.landing.bind("",h.preview_key) if h.preview_key and h.preview_key[0]==str(h.data.home_size) else h.home
	h.screen("hub")
	var south: bool = h.colors.id=="south"
	if south: Book.bind_page(h)
	h.hub_back = prior_home if h.hub.from_home else h.hub.profile
	var compact: bool = (south or h.colors.id=="north") and date.left(7)<g.today.left(7)
	var back = h.flat("",22,4,73 if compact else 137,80,h.hub_back)
	back.accessibility_name = L.t("返回")
	if not compact: h.label("返回",4,80,25,72,84)
	var ink: Color = h.colors.ink
	back.draw.connect(func():
		back.draw_line(Vector2(12,40),Vector2(45,40),ink,3,true)
		back.draw_polyline(PackedVector2Array([Vector2(26,26),Vector2(12,40),Vector2(26,54)]),ink,3,true)
	)
	h.label(L.say("江南游记","Jiangnan Journal") if south else (L.say("塞北行记","Prairie trail") if h.colors.id=="north" else "挑战日历"),0,88,34 if south else 37,180,360)
	var month := date.left(7)
	var first := month+"-01"
	var total: int = g.month_size(month)
	var monday: int = (Time.get_datetime_dict_from_datetime_string(first,true).weekday+6)%7
	var rows: int = (total+monday+6)/7
	var nav_y := 108
	var art_y := nav_y+80
	var depth := clampi((h.panel_height()-(886 if south else 779))/rows,69,107)
	var grid_top: int = h.panel_height()-309-rows*depth
	var art_height := grid_top-124-art_y
	var prior: String = g.shift(first,-1).left(7)
	var later: String = g.shift(first,total).left(7)
	calendar_panel = h.panel
	touch_at = Vector2.INF
	var history: bool = month<g.today.left(7)
	h.flat("每日任务",524,6,165,75,open_tasks,"",24)
	if history: h.flat(L.say("今天","Today"),96 if compact else 162,6,96,75,open,"",23).add_theme_color_override("font_color",h.colors.key)
	if month>"1970-01": arrow(36,nav_y,false,open.bind(prior),"上月")
	var title := month if L.english else "%s年%d月" % [month.left(4),int(month.right(2))]
	h.flat(title,156,nav_y,408,72,choose.bind(int(month.left(4))),"down",30,25)
	if history: arrow(572,nav_y,true,open.bind(later),"下月")
	art = h.hub.month_art(month,36,art_y,648,art_height)
	if south: art.bind_scroll(false)
	var got: bool = p.calendar_awards.has(month)
	var scene_name := Art.title(month,h.colors.id)
	var launch = h.flat("",36,art_y,648,art_height,preview_selected)
	launch.accessibility_name = L.say("全屏预览 · ","Full screen · ")+scene_name
	var by := art_y+art_height-65
	h.sheet(45,by,630,56,17,0,Color("071a2ac9"))
	var tag := L.say("已解锁","Unlocked") if got else L.say("全勤解锁","Full month")
	var line := (L.say("画卷背景 · ","Scene · ") if south else L.say("限定背景 · ","Scene · "))+scene_name+"   "+tag+"  ›"
	var scene_title = h.label(line,by,56,22,48,416)
	scene_title.add_theme_color_override("font_color",Color.WHITE)
	var fs := 22
	while fs>16 and h.theme.default_font.get_string_size(line,0,-1,fs).x>405: fs -= 1
	scene_title.add_theme_font_size_override("font_size",fs)
	if got:
		var active: bool = h.data.wallpaper==month
		var apply = h.btn(L.say("使用中","In use") if active else L.say("设为首页背景","Set as home"),472,by,201,h.hub.wallpaper.bind(month),56,true,20)
		apply.disabled = active
	else:
		var days := missed(month)
		var status := L.say("可补做 %d 天","%d to catch up") % days if days else L.say("漏签可补做","Catch-up available")
		h.label(status,by,56,20,464,204).add_theme_color_override("font_color",Color("ffdf93"))
	var count: int = p.months.get(month,0)
	h.sheet(530,grid_top-114,150,52,26,0,h.colors.peer)
	h.flat(L.say("我的背景","Backdrops"),524,grid_top-120,162,64,open_scenes,"",23).add_theme_color_override("font_color",h.colors.key)
	info = h.flat(summary(month),29,grid_top-124,493,72,open_selected,"" if south or h.colors.id=="north" else "trophy",23 if south else 22)
	h.sheet(33,grid_top-51,654,rows*depth+54,21,0,h.colors.card)
	if south:
		h.sheet(44,grid_top-50,632,49,3,0,h.colors.peer)
		for row in rows:
			h.sheet(46,grid_top+depth*(row+1)-1,628,1,0,0,h.colors.edge)
	for i in 7:
		h.label(L.t("一二三四五六日")[i],grid_top-50,50,23,38+i*92,92).add_theme_color_override("font_color",h.colors.soft)
	marker = h.sheet(0,0,82,depth-8,21,0,h.colors.peer)
	if south: marker.add_theme_stylebox_override("panel",h.Kit.box(h.colors.peer,9,Chop.GOLD,2))
	details.clear()
	positions.clear()
	impressions.clear()
	for i in total:
		var d := month+"-%02d" % (i+1)
		var j := i+monday
		var x := 38+j%7*92
		var y := grid_top+j/7*depth
		positions[d] = Vector2(x+5,y+4)
		var b = h.flat(str(i+1),x,y,92,depth,pick.bind(d),"",28)
		b.accessibility_name = d
		if d>g.today:
			b.disabled = true
			b.add_theme_stylebox_override("disabled",StyleBoxEmpty.new())
			b.add_theme_color_override("font_disabled_color",h.colors.soft.lerp(h.colors.card,0.51))
		if d==g.today:
			h.sheet(x+11,y+3,10,depth*0.38,3,0,h.colors.pop)
		if h.data.days.has(d):
			if south:
				var side := mini(depth-17,59)
				impressions[d] = Chop.place(h.panel,Chop.DAY,i+1,x+(92-side)/2,y+(depth-side)/2,side)
			else: date_stamp(Vector2(x+61,y+depth-33),25)
		if h.data.games.has(h.daily_id(d)):
			h.sheet(x+29,y+depth-(9 if south else 14),30,5,2,0,h.colors.key)
	if count==total and not south:
		h.hub.seal(int(month.left(4)),int(month.right(2)),42,art_y+5,86)
	pick(date)

func summary(month: String) -> String:
	var count: int = p.months.get(month,0)
	return "%d / %d  ·  " % [count,g.month_size(month)]+goal(month)

func date_stamp(pos: Vector2,side: int) -> void:
	if h.colors.id=="north":
		var mark := Trail.new()
		mark.position = pos
		mark.size = Vector2.ONE*side
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.panel.add_child(mark)
		return
	if h.colors.id=="handheld":
		for i in 9:
			if i in [2,3,5,7]: continue
			h.sheet(pos.x+i%3*side/3,pos.y+i/3*side/3,side/3+1,side/3+1,0,0,h.colors.key)
	else:
		var file := "paw" if h.colors.id=="cafe" else ("star" if h.colors.id=="orbit" else "check")
		h.picture("icons/"+file+".svg",pos.x,pos.y,side,side).modulate = h.colors.key

func pick(date: String) -> void:
	selected = date
	marker.position = positions[date]
	for item in details: item.queue_free()
	var first: int = h.panel.get_child_count()
	detail(date,h.panel_height()-292)
	details = h.panel.get_children().slice(first)

func preview_selected() -> void:
	h.view_scene(selected.left(7),show_day.bind(selected))

func open_selected() -> void:
	collection(selected.left(7),show_day.bind(selected))

func open_tasks() -> void:
	h.hub.tasks(show_day.bind(selected))

func open_scenes() -> void:
	h.hub.backgrounds(show_day.bind(selected),int(selected.left(4)))

func action(date: String) -> String:
	var id: String = h.daily_id(date)
	if date>g.today: return L.say("尚未开放","Coming soon")
	if h.data.days.has(date):
		return L.say("继续重玩","Resume replay") if h.data.games.has(id) else L.say("再玩一次","Play again")
	if h.data.games.has(id): return L.say("继续挑战","Resume")
	return L.say("开始挑战","Start") if date==g.today else L.say("补做挑战","Catch up")

func detail(date: String,top: int) -> void:
	var id: String = h.daily_id(date)
	var done: bool = h.data.days.has(date)
	var playing: bool = h.data.games.has(id)
	h.sheet(34,top,652,164,23,0,h.colors.card)
	var sample = h.hub.thumbnail(id,56,top+14,136)
	h.label(date+"   ·   "+h.description(g.base(id)),top+5,59,25,201,466)
	var status := ""
	if playing:
		status = L.t("已填 %s") % sample.progress()
		if h.data.timer: status += "    "+h.time_text(sample.state.time)
	if done:
		var stars: int = p.day_stars.get(date,0)
		var line := L.say("已完成","Completed")
		if h.colors.id=="south": line = L.say("已盖印","Stamped")
		if stars: line += L.say("  ·  %d 星","  ·  %d stars") % stars
		status = line+("\n"+status if status else "")
	elif not playing:
		status = L.say("首次完成额外 +50% 基础经验","First win adds 50% of base XP")
	if g.rollback and not done: status = L.t("日期回退，日期奖励已暂停")
	h.label(status,top+59,91,25,207,451).add_theme_color_override("font_color",h.colors.key)
	var call := action(date)+"   ·   "+date
	h.btn(call,38,top+170,644,h.start.bind(id),84,true,29).disabled = date>g.today

func sheet(date: String) -> void:
	g.roll(h.today())
	if date>g.today or h.panel.has_node("DailySheet"): return
	h.page = "hub"
	var cover := Control.new()
	cover.name = "DailySheet"
	cover.size = h.panel.size
	h.panel.add_child(cover)
	var surface := Control.new()
	surface.size = cover.size
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade: Panel = h.sheet(-900,-900,2520,3500,0,0,Color("091a28",0.47))
	shade.reparent(cover,false)
	var close := close_sheet.bind(cover,shade,surface)
	h.hub_back = close
	var top: int = h.panel_height()-508
	var dismiss: Button = h.flat("",0,0,720,top,close)
	dismiss.accessibility_name = L.say("收起","Dismiss")
	dismiss.reparent(cover,false)
	cover.add_child(surface)
	var start: int = h.panel.get_child_count()
	h.sheet(12,top,696,552,42,0,h.colors.bg)
	h.sheet(315,top+17,90,7,3,0,h.colors.edge)
	var south: bool = h.colors.id=="south"
	h.label(L.say("江南游记","Jiangnan Journal") if south else "每日挑战",top+33,74,35)
	h.flat("",603,top+27,87,70,close,"cross").accessibility_name = L.say("收起","Dismiss")
	h.flat(summary(date.left(7)),34,top+96,652,60,show_day.bind(date),"book-open" if south else "trophy",25)
	var reward := L.say("已解锁背景 · ","Unlocked · ") if p.calendar_awards.has(date.left(7)) else L.say("全勤解锁背景 · ","Full month unlocks · ")
	h.label(reward+Art.title(date.left(7),h.colors.id),top+155,42,22).add_theme_color_override("font_color",h.colors.key)
	detail(date,top+200)
	for child in h.panel.get_children().slice(start): child.reparent(surface,false)
	# Keep the input shield and the scrim fixed over the whole home screen.
	if p.effects and h.data.effects_strength>0 and not h.preview:
		sheet_motion = cover.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		sheet_motion.tween_property(shade,"modulate:a",1.0,0.16).from(0.0)
		sheet_motion.tween_property(surface,"position:y",0.0,0.19).from(72.0)
		sheet_motion.tween_property(surface,"modulate:a",1.0,0.13).from(0.0)

func close_sheet(cover: Control,shade: Panel,surface: Control) -> void:
	if not is_instance_valid(cover) or cover.is_queued_for_deletion(): return
	if surface.mouse_behavior_recursive==Control.MOUSE_BEHAVIOR_DISABLED: return
	if p.effects and h.data.effects_strength>0 and not h.preview:
		surface.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		if sheet_motion and sheet_motion.is_valid(): sheet_motion.kill()
		sheet_motion = cover.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		sheet_motion.tween_property(shade,"modulate:a",0.0,0.14)
		sheet_motion.tween_property(surface,"position:y",72.0,0.14)
		sheet_motion.tween_property(surface,"modulate:a",0.0,0.14)
		await sheet_motion.finished
	cover.queue_free()
	h.page = "home"

func after_daily(id: String) -> void:
	g.roll(h.today())
	var date := id.get_slice("/",2)
	if date.is_empty():
		open()
		return
	show_day(date)
	if p.history.is_empty() or not p.effects or h.data.effects_strength<=0 or h.preview: return
	var last: Dictionary = p.history[0]
	if last.key!=id or not last.get("first_daily",false): return
	var month := date.left(7)
	var count: int = p.months.get(month,0)
	var milestone: int = 4 if p.calendar_awards.has(month) else (count/7 if count%7==0 else 0)
	var done_text := summary(month)
	if milestone:
		done_text = L.say("第 %d 天  ·  获得%s！","Day %d  ·  %s earned!") % [count,L.t(h.hub.TROPHIES[milestone])]
		if h.colors.id=="north": done_text = L.say("第 %d 天 · 获得「%s」","Day %d · %s earned") % [count,North.souvenir(milestone)]
		if h.colors.id=="south": done_text = L.say("第 %d 天  ·  盖上「%s」印","Day %d  ·  %s seal earned") % [count,Chop.milestone_title(milestone)]
	var south: bool = h.colors.id=="south"
	var before := Art.new(month,h.colors.id,count-1,false,h.colors.dark,0.0,South.context(h,month) if south else (North.context(h,month) if h.colors.id=="north" else {}))
	before.position = art.position
	before.size = art.size
	h.panel.add_child(before)
	if south:
		before.bind_scroll(false)
		if impressions.has(date): impressions[date].hide()
	info.text = L.say("已完成 %d 天","%d completed") % (count-1)
	var moving := Control.new()
	moving.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.panel.add_child(moving)
	var start: int = h.panel.get_child_count()
	if south:
		Chop.place(h.panel,Chop.DAY,int(date.right(2)),-48,-48,96)
	else:
		h.sheet(-49,-50,98,100,18,9,h.colors.peer)
		h.label(str(int(date.right(2))),-34,68,33,-34,68)
		date_stamp(Vector2(12,9),34)
	for child in h.panel.get_children().slice(start): child.reparent(moving,false)
	moving.position = Vector2(360,h.panel_height()-194)
	moving.rotation = -0.18
	var overlay := Button.new()
	overlay.flat = true
	overlay.focus_mode = Control.FOCUS_NONE
	for state in ["normal","hover","pressed","hover_pressed"]:
		overlay.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	overlay.size = h.panel.size
	h.panel.add_child(overlay)
	var finish := finish_stamp.bind(done_text,before,moving,overlay)
	overlay.pressed.connect(finish)
	overlay.accessibility_name = L.say("跳过动画","Skip animation")
	var tween: Tween = overlay.create_tween().set_parallel()
	var dest: Vector2 = positions[date]+marker.size/2
	tween.tween_property(moving,"position",dest,0.52).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(moving,"rotation",0,0.43)
	tween.tween_property(moving,"scale",Vector2.ONE*0.77,0.52)
	tween.tween_property(moving,"modulate:a",0.0,0.21).set_delay(0.54)
	tween.tween_property(before,"modulate:a",0.0,0.32).set_delay(0.46)
	tween.tween_callback(finish).set_delay(0.8)

func finish_stamp(caption: String,before: Control,moving: Control,overlay: Button) -> void:
	if impressions.has(selected): impressions[selected].show()
	info.text = caption
	before.queue_free()
	moving.queue_free()
	overlay.queue_free()

func collection(month: String, back: Callable) -> void:
	h.hub.page(L.say("月度画卷","Monthly painting") if h.skins.current()=="south" else Art.title(month,h.colors.id),back)
	if h.colors.id=="south":
		southern_collection(month,back)
		return
	var total: int = g.month_size(month)
	var count: int = p.months.get(month,0)
	var index := int(month.right(2))
	var year := int(month.left(4))
	var height := clampi(h.panel_height()/4,249,364)
	h.hub.month_art(month,34,105,652,height).backdrop = true
	h.hub.seal(year,index,246,105+(height-228)/2,228)
	h.flat("",34,105,652,height,h.view_scene.bind(month,collection.bind(month,back))).accessibility_name = L.say("全屏赏景","Full screen")
	var y := 117+height
	var info := "%s  ·  %d / %d" % [month,count,total]
	if p.editions.has(month): info += L.say("    获得于  ","    Earned  ")+p.editions[month]
	h.label(info,y,67,27)
	y += 81
	for i in 4:
		var target: int = [7,14,21,total][i]
		var earned := count>=target
		h.sheet(45,y,630,84,23,0,h.colors.peer if earned else h.colors.card)
		if h.colors.id=="north":
			var token := Trail.new()
			token.item = i+1
			token.earned = earned
			token.size = Vector2(67,67)
			token.position = Vector2(84,y+8)
			token.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.panel.add_child(token)
		elif i==3: h.hub.seal(year,index,84,y+8,67)
		else: h.hub.emblem(h.panel,0,i+1 if earned else 0,86,y+11,62,true)
		h.label(North.souvenir(i+1) if h.colors.id=="north" else h.hub.TROPHIES[i+1] if i<3 else L.say("钻石杯\n月徽章与背景","Diamond\nBadge + scene"),y,84,26 if i<3 else 21,164,190)
		h.sheet(365,y+37,140,10,5,0,h.colors.edge)
		if count: h.sheet(365,y+37,140.0*mini(count,target)/target,10,5,0,h.colors.key)
		h.label("%d / %d" % [mini(target,count),target],y,84,24,522,133)
		y += 94
	y += 14
	if p.calendar_awards.has(month):
		var applied: bool = h.data.wallpaper==month
		var text := L.say("恢复首页默认场景","Restore home scene") if applied else L.say("用作首页背景","Set as home scene")
		h.menu(text,y,h.hub.wallpaper.bind("" if applied else month),true)
	else:
		var end := int(g.today.right(2))-1 if month==g.today.left(7) else total
		var remaining := 0
		for i in end:
			if not h.data.days.has(month+"-%02d" % (i+1)): remaining += 1
		var title := L.say("还有 %d 天可以补做","%d past challenges available") % remaining if remaining else goal(month)
		h.label(title+L.say("  ·  全勤解锁首页背景","  ·  Full month unlocks scene"),y,84,23)
	y += 103
	h.btn("挑战日历",45,y,303,open.bind(month),80,false,26)
	h.btn("全勤徽章",366,y,305,h.hub.cups.bind(year),80,false,26)

func southern_collection(month: String, back: Callable) -> void:
	var total: int = g.month_size(month)
	var count: int = p.months.get(month,0)
	var extra: int = h.panel_height()-1280
	var year := int(month.left(4))
	var image = h.hub.month_art(month,41,119,638,398)
	image.bind_scroll(false)
	h.flat("",41,119,638,398,h.hub.preview_backdrop.bind(month,collection.bind(month,back))).accessibility_name = L.say("预览画卷","View painting")
	var line := L.say("%s    ·    印章 %d / %d","%s    ·    Stamps %d / %d") % [month,count,total]
	h.label(line,524,73,31)
	var y := 610+extra/5
	var targets := [7,14,21,total]
	for i in 4:
		var target: int = targets[i]
		var earned := count>=target
		var x := 51+i*158
		Chop.place(h.panel,Chop.MILESTONE,i+1,x+17,y,108,earned)
		h.label(Chop.milestone_title(i+1),y+118,48,25,x,142)
		h.label(h.hub.TROPHIES[i+1],y+165,44,21,x,142).add_theme_color_override("font_color",h.colors.soft)
		h.sheet(x+8,y+222,126,7,3,0,h.colors.edge)
		if count: h.sheet(x+8,y+222,126.0*mini(count,target)/target,7,3,0,Chop.GOLD if earned else h.colors.key)
		h.label("%d / %d" % [mini(count,target),target],y+236,45,22,x,142)
	y += 293+extra/4
	if p.calendar_awards.has(month):
		var applied: bool = h.data.wallpaper==month
		if p.editions.has(month): h.label(L.say("画卷入藏于 ","Collected ")+p.editions[month],y,61,25)
		var text := L.say("恢复首页默认场景","Restore home scene") if applied else L.say("用作首页背景","Set as home scene")
		h.menu(text,y+77,h.hub.wallpaper.bind("" if applied else month),true)
	else:
		var end := int(g.today.right(2))-1 if month==g.today.left(7) else total
		var remaining := 0
		for i in end:
			if not h.data.days.has(month+"-%02d" % (i+1)): remaining += 1
		var caption := L.say("还有 %d 天可以补做","%d past challenges available") % remaining if remaining else goal(month)
		h.label(caption,y,62,27)
		h.label(L.say("集齐全月印章，获得月徽章并解锁这幅首页背景。","Stamp every day for the monthly badge and home scene."),y+70,83,24,50,620)
	y += 189+extra/3
	h.btn("挑战日历",45,y,303,open.bind(month),83,false,26)
	h.btn(L.say("江南印谱","Jiangnan seals"),366,y,305,h.hub.cups.bind(year),83,true,26)
