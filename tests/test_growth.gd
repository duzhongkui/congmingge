extends SceneTree

const Growth = preload("res://progression/growth.gd")
var g
var data := {"games":{},"days":{},"wins":{"3-0/0":5.0},"completed":1,"mode":1}
var slots := {}
var day := "2026-02-01"

func play(key: String, errors:=0, aid:=false, resets:=0) -> Dictionary:
	var s := {"time":20.0,"errors":errors}
	g.begin(key,s,resets)
	data.games[key] = s
	if aid: g.assist(s,"检查答案")
	var result: Dictionary = g.settle(key,s,day)
	assert(g.settle(key,s,day).is_empty())
	return result

func _init() -> void:
	var order = JSON.parse_string(FileAccess.get_file_as_string("res://order.json"))
	for group in order:
		if not group.contains("-"): continue
		for id in order[group]: slots[id] = [int(group[2]),0]
	g = Growth.new(data,slots,order.practice,day)
	var p: Dictionary = g.p
	assert(p.stars["3-0/0"]==1 and not p.stats.has("perfect"))
	assert(g.catalog.size()==100 and g.by_id.size()==100)
	var xp: int = p.xp
	g = Growth.new(data,slots,order.practice,day)
	assert(g.p.xp == xp)
	assert(play("3-0/0",1,true).stars==1)
	assert(play("3-0/0",1).stars==2)
	assert(play("3-0/0",0,true).stars==2)
	assert(play("3-0/0").stars==3)
	assert(play("3-0/0",5,true).stars==1)
	assert(p.stars["3-0/0"]==3 and p.stats.perfect==1)
	for i in 60: play("3-0/0")
	assert(p.repeat == 50 and p.stats.chain==1)
	for i in 28:
		day = Growth.shift("2026-02-01",i)
		play("4-0/%d/" % i+day)
	assert(p.stats.cups==1 and p.stats.streak==28 and p.stats.daily_chain==28)
	day = "2026-03-03"
	play("3-0/3/2026-03-01")
	assert(p.months["2026-03"]==1 and g.run_length(p.active)==1 and not p.active.has("2026-03-01"))
	day = "2026-03-02"
	play("3-0/2/2026-03-02")
	assert(g.rollback and not data.days.has(day))
	assert(Growth.month_size("2028-02")==29)
	day = "2026-05-20"
	play("4-2/1",10,true,3)
	for metric in ["lesson","digit","note","undo","hint","reveal","combo"]: g.event(metric)
	g.observe("lock")
	assert(p.stats.skill5==1)
	for i in 365:
		day = Growth.shift("2026-06-01",i)
		play("6-4/%d/" % (i%300)+day)
	for id in slots: play(id)
	for a in g.catalog:
		if not p.earned.has(a.id): print("MISSING ",a.id)
	assert(p.earned.size()==100)
	assert(p.stats.stars==15000 and g.level==100 and g.title()=="聪明格之王")
	assert(g.p.history.size()==50)
	print("PASS 100 achievements, XP, calendar, migration, replay")
	quit()
