extends RefCounted
## Run boundary checks on isolated saves. Only explicit level changes replace the sandbox.
const L = preload("res://locale.gd")
const Growth = preload("res://progression/growth.gd")
const Kit = preload("res://themes/collection.gd")
const LEVELS = [1,3,5,8,10,15,20,25,30,40,50,60,70,80,90,100]
var h
var report := {}
var chosen := 20

func _init(host) -> void:
	h = host

func pick(lv: int) -> void:
	chosen = clampi(lv,1,100)
	show()

func show(offset:=0) -> void:
	if not h.dev.active: return
	var hub = h.hub
	hub.page(L.say("等级奖励验证","Test rewards"),h.dev.center)
	h.label(L.say("独立测试档  ·  当前 Lv.%d","Sandbox  ·  current Lv.%d") % hub.g.level,90,61,26)
	h.btn("−",48,163,136,pick.bind(chosen-1),73)
	h.label("Lv.%d" % chosen,158,82,40,190,340)
	h.btn("+",536,163,136,pick.bind(chosen+1),73)
	for i in LEVELS.size():
		var lv: int = LEVELS[i]
		h.btn(str(lv),40+i%8*81,255+i/8*75,73,pick.bind(lv),64,lv==chosen,22)
	h.label(L.say("以下操作将重建独立测试档","The actions below replace the sandbox"),405,63,22)
	h.btn(L.say("切到所选等级","Set level"),40,471,309,apply_level.bind(chosen),78,true,25)
	h.btn(L.say("差 1 EXP · 最后一格","1 XP short · play"),363,471,317,apply_level.bind(chosen,true),78,false,24).disabled = chosen==1
	h.btn(L.say("重置 Lv.1","Reset"),40,560,187,apply_level.bind(1),75,false,23)
	h.btn(L.say("跨级 9 → 30","Jump 9 → 30"),239,560,232,jump,75,false,23)
	h.btn(L.say("全部解锁","Unlock all"),483,560,197,apply_level.bind(100),75,false,23)
	h.btn(L.say("查看奖励页","Reward list"),40,665,309,hub.levels,78,false,25)
	h.btn(L.say("自动验证全部","Run all checks"),363,665,317,run_checks,78,true,25)
	var count := report.values().count(true)
	var caption := L.say("点一项预览，锁定状态也可查看","Tap any reward for a preview")
	if report: caption = L.say("解锁、重载、重复发放   %d / %d 通过","Unlock, reload & repeat   %d / %d passed") % [count,report.size()]
	h.label(caption,752,61,24)
	var area: ScrollContainer = hub.begin_list(827)
	var y := 0
	for item in hub.reward_list():
		var key := code(item)
		var state := L.say("已开放","Open") if item.got else L.say("锁定","Locked")
		if report.has(key): state = "PASS" if report[key] else "FAIL"
		h.sheet(40,y,640,83,20,0,h.colors.card)
		h.label(L.say("首胜","First win") if item.skin=="handheld" else "Lv.%d" % item.lv,y,83,24,45,131)
		h.label(item.name,y,83,25,180,322)
		h.label(state,y,83,23,506,164).add_theme_color_override("font_color",h.colors.key if report.get(key,true) else h.colors.error)
		h.flat("",40,y,640,83,preview.bind(item,area)).accessibility_name = item.name
		y += 94
	for key in ["9 → 30","Lv.100"]:
		if report.has(key):
			h.label(key+"      "+("PASS" if report[key] else "FAIL"),y,68,26)
			y += 68
	hub.end_list(area,y,offset)

func preview(item: Dictionary,area: ScrollContainer) -> void:
	h.hub.rewards.detail(item,show.bind(area.scroll_vertical))

func reset_at(xp: int) -> void:
	h.dev.fixtures.fresh()
	h.data.completed = int(xp>0)
	h.growth.p.xp = xp
	h.growth.evaluate()
	h.skins.unlock(false)
	h.growth.notices.clear()

func apply_level(lv: int,last:=false) -> void:
	if not h.dev.active or lv<1 or lv>100 or (last and lv==1): return
	chosen = lv
	reset_at(Growth.required_xp(lv)-int(last))
	h.persist()
	if last: h.dev.fixtures.launch_board("6-4/63","last")
	else: show()

func jump() -> void:
	if not h.dev.active: return
	reset_at(Growth.required_xp(9))
	advance(h.growth,h.skins,30)
	h.persist()
	chosen = 30
	show()

func advance(g,kit,lv: int) -> void:
	g.p.xp = Growth.required_xp(lv)
	g.evaluate()
	kit.unlock()

func code(item: Dictionary) -> String:
	return item.skin if item.skin else str(item.lv)

func fresh() -> Dictionary:
	return {"wins":{},"games":{},"days":{},"completed":0,"appearance":0}

func model(data: Dictionary):
	return Growth.new(data,h.order.layouts,h.order.practice,h.today())

func check(item: Dictionary) -> bool:
	var data := fresh()
	var g = model(data)
	var lv: int = item.lv
	g.p.xp = maxi(0,Growth.required_xp(lv)-1)
	g.update_level()
	var k := Kit.new(g)
	if g.level!=maxi(1,lv-1): return false
	if item.skin:
		if k.apply(item.skin): return false
	elif g.enabled(lv) or g.set_reward(lv,true): return false
	g.notices.clear()
	if item.skin=="handheld": data.completed = 1
	advance(g,k,lv)
	if g.level!=lv or not g.notices: return false
	if item.skin:
		if not k.apply(item.skin): return false
	elif not g.set_reward(lv,true) or not g.enabled(lv): return false
	var xp: int = g.p.xp
	g.notices.clear()
	g.evaluate()
	k.unlock()
	if g.notices or g.p.xp!=xp: return false
	var loaded = model(bytes_to_var(var_to_bytes(data)))
	var kit := Kit.new(loaded)
	if loaded.level!=lv or loaded.p.xp!=xp or loaded.notices: return false
	if item.skin: return kit.current()==item.skin and kit.apply("cafe")
	if not loaded.enabled(lv) or not loaded.set_reward(lv,false) or loaded.enabled(lv): return false
	return not model(bytes_to_var(var_to_bytes(loaded.data))).enabled(lv)

func audit() -> Dictionary:
	var results := {}
	for item in h.hub.reward_list(): results[code(item)] = check(item)
	var g = model(fresh())
	var k := Kit.new(g)
	g.data.completed = 1
	advance(g,k,9)
	g.p.new_themes.clear()
	g.p.pending_collect.clear()
	g.notices.clear()
	advance(g,k,30)
	results["9 → 30"] = k.owned.size()==7 and k.growth.p.new_themes.size()==3 and g.enabled(15) and g.enabled(25) and not g.enabled(40)
	advance(g,k,100)
	var xp: int = g.p.xp
	g.notices.clear()
	g.evaluate()
	results["Lv.100"] = g.p.earned.has("summit_100") and g.p.xp==xp and g.notices.is_empty() and g.title()==L.t(Growth.TITLES[-1])
	return results

func run_checks() -> void:
	if not h.dev.active: return
	report = audit()
	show()
