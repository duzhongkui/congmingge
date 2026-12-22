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
	slots = order.layouts
	g = Growth.new(data,slots,order.practice,day)
	var p: Dictionary = g.p
	var designs := {}
	var seal = preload("res://progression/calendar_badge.gd")
	for year in range(1970,10000):
		var design: Array = seal.design(year)
		assert(not designs.has(design) and design==seal.design(year))
		designs[design] = true
	var marks := {}
	for a in g.catalog:
		assert(not marks.has(a.symbol) and (a.symbol in ["mountains","jewel"] or ResourceLoader.exists("res://themes/insignia/"+a.symbol+".svg")))
		marks[a.symbol] = true
	assert(p.stars["3-0/0"]==1 and not p.stats.has("perfect"))
	assert(g.catalog.size()==96 and g.archived.size()==6 and g.by_id.size()==102)
	p.tasks[1].merge({"kind":"level","arg":0,"desc":"完成入门题","count":1},true)
	p.tasks[2].merge({"kind":"grid","arg":3,"desc":"完成 3×3 题目"},true)
	var xp: int = p.xp
	g = Growth.new(data,slots,order.practice,day)
	assert(g.p.xp == xp)
	assert(p.tasks[1].arg==0 and p.tasks[2].arg==4)
	assert(play("3-0/0",1,true).stars==1)
	assert(play("3-0/0",1).stars==2)
	assert(play("3-0/0",0,true).stars==2)
	assert(play("3-0/0").stars==3)
	assert(play("3-0/0",5,true).stars==1)
	assert(p.stars["3-0/0"]==3 and p.stats.perfect==1)
	for i in 60: play("3-0/0")
	assert(p.repeat == 50 and p.stats.chain==1)
	assert(p.weeks["2026-01-26"].count==65 and p.weeks["2026-01-26"].independent==62)
	for i in 28:
		day = Growth.shift("2026-02-01",i)
		var r := play("4-0/%d/" % i+day)
		assert(r.play_xp == 23 and r.xp==r.play_xp+r.task_xp+r.badge_xp)
		assert(r.first_daily and r.daily_count==i+1 and r.first_size==(i==0))
		assert(r.first_independent==(i==0) and r.new_independent==(i==0) and p.day_stars[day]==3)
		for task in p.tasks:
			if i==0 and task.count==task.goal: continue
			assert(not (task.kind=="level" and task.arg==0 or task.kind=="grid" and task.arg==3))
	assert(p.editions["2026-02"]=="2026-02-28")
	assert(p.stats.cups==1 and p.stats.streak==28 and p.stats.daily_chain==28)
	day = "2026-03-03"
	assert(play("4-0/0/2026-02-01",1,true).play_xp==1)
	assert(p.day_stars["2026-02-01"]==3 and p.months["2026-02"]==28 and p.stats.cups==1)
	assert(p.first_sizes["4"]=="2026-02-01" and p.weeks["2026-03-02"].count==1)
	assert(not p.regular_stars.has("4-0/0"))
	assert(play("4-0/0",1,true).replay and p.regular_stars["4-0/0"]==1 and p.stars["4-0/0"]==3)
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
	for id in slots:
		if id[0]!="3": play(id)
	for skin in ["south","north"]:
		p.skin = skin
		for i in [0,0,1,2]:
			play("4-0/"+str(i))
			assert(p.journeys[skin].size()==i+1)
			assert(p.earned.has("horizons_3")==(skin=="north" and i==2))
	for a in g.catalog:
		if not p.earned.has(a.id): print("MISSING ",a.id)
	assert(p.earned.size()==96)
	assert(not p.stats.has("stars") and g.level==100 and g.title()=="聪明格之王")
	assert(g.p.history.size()==50)
	var snapshot: Dictionary = data.duplicate(true)
	snapshot.growth.earned["size3_1"] = day
	snapshot.growth.title = "size3_1"
	snapshot.growth.erase("journal_v1")
	var restored = Growth.new(snapshot,slots,order.practice,day)
	assert(restored.active_earned()==96 and restored.title()=="3阶启程")
	assert(restored.p.xp==p.xp and restored.p.months==p.months)
	print("PASS 100 achievements + 2 special medals, XP, calendar, migration, replay")
	quit()
