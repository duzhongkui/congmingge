extends RefCounted

const L = preload("res://locale.gd")
const Art = preload("res://progression/month_art.gd")

var h
var g
var p: Dictionary
var selected := ""
var marker: Control
var positions := {}
var details: Array = []
var art: Control
var info: Button

func _init(host) -> void:
	h = host
	g = h.growth
	p = g.p

func goal(month: String) -> String:
	var count: int = p.months.get(month,0)
	var total: int = g.month_size(month)
	if count>=total: return L.say("本月画页完成","Month complete")
	var target := mini(count/7+1,4)
	var need: int = (total if target==4 else target*7)-count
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
	h.hub.page("挑战日历",prior_home if h.hub.from_home else h.hub.profile)
	var month := date.left(7)
	var first := month+"-01"
	var total: int = g.month_size(month)
	var monday: int = (Time.get_datetime_dict_from_datetime_string(first,true).weekday+6)%7
	var rows: int = (total+monday+6)/7
	var depth := clampi((h.panel_height()-755)/rows,69,107)
	var grid_top: int = h.panel_height()-309-rows*depth
	var art_height := grid_top-288
	var prior: String = g.shift(first,-1).left(7)
	var later: String = g.shift(first,total).left(7)
	h.flat("上月",32,90,132,72,open.bind(prior),"",24).disabled = month=="1970-01"
	h.label(month+"   ·   "+Art.title(month),90,72,27,164,392)
	h.flat("下月",556,90,132,72,open.bind(later),"",24).disabled = month>=g.today.left(7)
	art = h.hub.month_art(month,36,164,648,art_height)
	h.flat("",36,164,648,art_height,open_selected).accessibility_name = Art.title(month)
	var count: int = p.months.get(month,0)
	info = h.flat(summary(month),30,grid_top-124,660,72,open_selected,"trophy",24)
	h.sheet(33,grid_top-51,654,rows*depth+54,21,0,h.colors.card)
	for i in 7:
		h.label(L.t("一二三四五六日")[i],grid_top-50,50,23,38+i*92,92).add_theme_color_override("font_color",h.colors.soft)
	marker = h.sheet(0,0,82,depth-8,21,0,h.colors.peer)
	details.clear()
	positions.clear()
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
			date_stamp(Vector2(x+61,y+depth-33),25)
		if h.data.games.has(h.daily_id(d)):
			h.sheet(x+29,y+depth-14,30,5,2,0,h.colors.key)
	if count==total:
		h.hub.seal(int(month.left(4)),int(month.right(2)),42,169,86)
	pick(date)

func summary(month: String) -> String:
	var count: int = p.months.get(month,0)
	return L.say("已完成 %d 天  ·  ","%d completed  ·  ") % count+goal(month)

func date_stamp(pos: Vector2,side: int) -> void:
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

func open_selected() -> void:
	collection(selected.left(7),show_day.bind(selected))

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
		if stars: line += L.say("  ·  %d 星","  ·  %d stars") % stars
		status = line+("\n"+status if status else "")
	elif not playing:
		status = L.say("首次完成额外 +50% 基础经验","First win adds 50% of base XP")
	if g.rollback and not done: status = L.t("日期回退，日期奖励已暂停")
	h.label(status,top+59,91,25,207,451).add_theme_color_override("font_color",h.colors.key)
	var call := action(date)+"   ·   "+date
	h.btn(call,38,top+178,644,h.start.bind(id),86,true,29).disabled = date>g.today

func sheet(date: String) -> void:
	g.roll(h.today())
	if date>g.today: return
	h.page = "hub"
	var start: int = h.panel.get_child_count()
	var cover := Control.new()
	cover.size = h.panel.size
	h.panel.add_child(cover)
	var close := close_sheet.bind(cover)
	h.hub_back = close
	h.sheet(0,0,720,h.panel_height(),0,0,Color("091a28",0.47))
	var top: int = h.panel_height()-508
	h.flat("",0,0,720,top,close).accessibility_name = L.say("收起","Dismiss")
	h.sheet(12,top,696,552,42,0,h.colors.bg)
	h.sheet(315,top+17,90,7,3,0,h.colors.edge)
	h.label("每日挑战",top+33,74,35)
	h.flat("",603,top+27,87,82,close,"cross").accessibility_name = L.say("收起","Dismiss")
	h.flat(summary(date.left(7)),34,top+100,652,81,show_day.bind(date),"trophy",25)
	detail(date,top+200)
	for child in h.panel.get_children().slice(start+1): child.reparent(cover,false)
	if p.effects and h.data.effects_strength>0 and not h.preview:
		cover.position.y = 70
		cover.create_tween().tween_property(cover,"position:y",0,0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func close_sheet(cover: Control) -> void:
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
	var previous: Dictionary = h.data.days.duplicate()
	previous.erase(date)
	var before := Art.new(month,h.colors.id,previous,count-1,false,h.colors.dark)
	before.position = art.position
	before.size = art.size
	h.panel.add_child(before)
	info.text = L.say("已完成 %d 天","%d completed") % (count-1)
	var moving := Control.new()
	moving.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.panel.add_child(moving)
	var start: int = h.panel.get_child_count()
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
	info.text = caption
	before.queue_free()
	moving.queue_free()
	overlay.queue_free()

func collection(month: String, back: Callable) -> void:
	h.hub.page(Art.title(month),back)
	var total: int = g.month_size(month)
	var count: int = p.months.get(month,0)
	var index := int(month.right(2))
	var year := int(month.left(4))
	h.hub.month_art(month,34,105,652,clampi(h.panel_height()/4,249,364))
	var y := 124+clampi(h.panel_height()/4,249,364)
	h.label("%s  ·  %d / %d" % [month,count,total],y,67,31)
	y += 81
	for i in 4:
		var target: int = [7,14,21,total][i]
		var earned := count>=target
		h.sheet(45,y,630,84,23,0,h.colors.peer if earned else h.colors.card)
		if i==3: h.hub.seal(year,index,84,y+8,67)
		else: h.hub.emblem(h.panel,0,i+1 if earned else 0,86,y+11,62,true)
		h.label(h.hub.TROPHIES[i+1],y,84,26,164,190)
		h.sheet(365,y+37,140,10,5,0,h.colors.edge)
		if count: h.sheet(365,y+37,140.0*mini(count,target)/target,10,5,0,h.colors.key)
		h.label("%d / %d" % [mini(target,count),target],y,84,24,522,133)
		y += 94
	y += 14
	if p.calendar_awards.has(month):
		var applied: bool = h.data.wallpaper==month
		var text := L.say("恢复首页默认场景","Restore home scene") if applied else L.say("用作首页背景","Set as home scene")
		h.menu(text,y,h.hub.wallpaper.bind("" if applied else month,collection.bind(month,back)),true)
	else:
		var end := int(g.today.right(2))-1 if month==g.today.left(7) else total
		var remaining := 0
		for i in end:
			if not h.data.days.has(month+"-%02d" % (i+1)): remaining += 1
		var title := L.say("还有 %d 天可以补做","%d past challenges available") % remaining if remaining else goal(month)
		h.label(title,y,84,26)
	y += 103
	h.btn("挑战日历",45,y,303,open.bind(month),80,false,26)
	h.btn("全勤徽章",366,y,305,h.hub.cups.bind(year),80,false,26)
