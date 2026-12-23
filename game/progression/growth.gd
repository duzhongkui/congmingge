extends RefCounted

const L = preload("res://locale.gd")

const TITLES := ["数字新手","逻辑学徒","解题能手","推理达人","逻辑专家","数字大师","推理大师","逻辑宗师","格界贤者","智慧之星","格界传奇","聪明格之王"]
const RARITY := ["普通","优秀","稀有","史诗","传说"]
const STEPS := [1,6,11,21,31,41,51,61,71,81,91,100]
const BASE_XP := [5,12,30,60,90,120,150]
const FONTS := [1,3,8,5]
const EXTRAS := {3:["加粗数字","Bold digits"],5:["清圆数字","Rounded digits"],8:["等宽数字","Monospaced digits"],
	15:["庆典礼花","Confetti"],25:["落笔星芒","Star trails"],40:["选格增强","Stronger selection"],
	50:["黄金展示座","Golden stand"],60:["胜利和弦","Victory chime"],70:["流星点亮","Shooting stars"],
	80:["传奇庆典","Legend finale"],90:["流光称号","Shimmering title"],100:["聪明格之王","Grid Champion"]}
const SWITCHES := {15:"confetti",25:"trail",40:"glow",50:"frame",60:"chime",70:"comet",80:"finale",90:"shimmer",100:"coronation"}
const TASK_NAMES := {"win":"完成游戏","clean":"零错误通关","solo":"无辅助通关","perfect":"三星通关","daily":"完成今日挑战","practice":"完成推理精选","grid":"完成指定棋盘","level":"完成指定难度"}
var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/achievements.json"))
var by_id := {}
var archived := []
var p: Dictionary
var data: Dictionary
var slots: Dictionary
var practice: Array
const SKILLS := {"line_single":0,"cage_single":0,"single":0,"hidden_single":1,"naked_2":2,"hidden_2":3,"naked_3":4,"hidden_3":4,"lock":5,"sum":6,"parity":7,"joint":8,"contradiction":9}
var techniques: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/skills.json"))

func observe(rule: String,state: Dictionary={}) -> void:
	if SKILLS.has(rule): event("skill"+str(SKILLS[rule]),state)

func award_techniques(id: String) -> void:
	for rule in techniques.get(id,[]):
		if SKILLS.has(rule): high("skill"+str(SKILLS[rule]))

var notices := []
var today := ""
var rollback := false
var level := 1
var progress := 0


static func shift(date: String, days: int) -> String:
	return Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(date+"T00:00:00")+86400*days)

static func monday(date: String) -> String:
	return shift(date,-((Time.get_datetime_dict_from_datetime_string(date,true).weekday+6)%7))

static func required_xp(lv: int) -> int:
	return (lv-1)*(50+10*lv)

static func extra(lv: int) -> String:
	return EXTRAS[lv][int(L.english)]

static func month_size(month: String) -> int:
	for d in range(28,32):
		if shift(month+"-01",d).left(7) != month: return d
	return 31

static func base(id: String) -> String:
	var parts := id.split("/")
	return parts[0]+"/"+parts[1]

func _init(save: Dictionary, positions: Dictionary, featured: Array, date: String) -> void:
	data = save
	slots = positions
	practice = featured
	for a in catalog:
		by_id[a.id] = a
		if a.get("archived",false): archived.append(a)
	catalog = catalog.filter(func(a): return not a.get("archived",false))
	var migrate := not data.has("growth")
	if migrate:
		data.growth = {"xp":0,"stats":{},"earned":{},"stars":{},"attempted":{},"solo_sets":{},
			"active":{},"gold_days":{},"months":{},"chain":[],"serial":0,"paid":{},
			"title":"","pins":[],"theme":0,"font":0,
			"effects":true,"last":"","seconds":0.0,"history":[],"tasks":[],"bonus":false,"repeat":0}
	p = data.growth
	p.merge({"unread":{},"calendar_awards":{},"day_stars":{},"first_sizes":{},"independent_size":0,
		"first_independent":{},"regular_stars":{},"weeks":{},"frame":true,"confetti":true})
	data.merge({"favorites":{},"wallpaper":""})
	p.merge({"pending_collect":[],"new_backdrops":{},"editions":{},"journeys":{"south":{},"north":{}}})
	for key in SWITCHES.values():
		if not p.has(key): p[key] = true
	p.erase("layout")
	update_level()
	if migrate:
		for id in data.wins:
			var puzzle := base(id)
			p.attempted[puzzle] = true
			if slots.has(puzzle): mark(puzzle,1,false)
		for id in data.games:
			p.attempted[base(id)] = true
			data.games[id].legacy = true
		for day in data.days: count_month(day)
		p.stats.daily = data.days.size()
	if not p.has("fixed_levels"):
		# Recount progress only. Already earned medals, experience and wins stay intact.
		for diff in 7: p.stats["diff"+str(diff)] = 0
		p.stats.expert_sizes = 0
		p.stats.expert_perfect = 0
		for id in p.stars:
			count_difficulty(int(id[0]),true,p.stars[id]==3)
		p.fixed_levels = true
	if not p.has("journal_v1"):
		# Actual dates and the independent star were not always recorded. Never
		# infer weekly totals from a partial log, or daily stars from a base ID.
		p.months.clear()
		for day in data.days:
			var month: String = day.left(7)
			p.months[month] = p.months.get(month,0)+1
		var daily_ids := {}
		for key in data.wins:
			if key.count("/")==2: daily_ids[base(key)] = true
		for id in p.stars:
			if not p.first_sizes.has(id[0]): p.first_sizes[id[0]] = ""
			if data.wins.has(id) and not p.regular_stars.has(id):
				# Mixed-source legacy records cannot prove a regular best.
				p.regular_stars[id] = 0 if daily_ids.has(id) else p.stars[id]
			if p.stars[id]==3 or p.solo_sets.has(id):
				if not p.first_independent.has(id[0]): p.first_independent[id[0]] = ""
				p.independent_size = maxi(p.independent_size,int(id[0]))
		for row in p.history:
			if row.get("independent",false):
				if not p.first_independent.has(row.key[0]): p.first_independent[row.key[0]] = ""
				p.independent_size = maxi(p.independent_size,int(row.key[0]))
			if row.key.count("/") == 2:
				var day: String = row.key.get_slice("/",2)
				if data.days.has(day): p.day_stars[day] = maxi(p.day_stars.get(day,0),row.stars)
			else: p.regular_stars[row.key] = maxi(p.regular_stars.get(row.key,0),row.stars)
		if p.stars: high("lesson")
		p.journal_v1 = true
	# Reconstruct dated awards for saves from before the calendar collection.
	for month in p.months:
		if p.months[month] == month_size(month): unlock_calendar(month,false)
	if not p.has("techniques_v1"):
		for id in p.solo_sets: award_techniques(id)
		for id in p.stars:
			if p.stars[id]==3: award_techniques(id)
		p.techniques_v1 = true
	roll(date)
	for task in p.tasks:
		if task.count >= task.goal: continue
		if task.kind=="grid" and task.arg==3:
			task.arg = 4
			task.desc = "完成 4×4 题目"
		elif task.kind=="level" and task.arg==0:
			task.arg = 1
			task.desc = "完成简单题"
	evaluate()

func count_month(date: String) -> void:
	var month := date.left(7)
	p.months[month] = p.months.get(month,0)+1
	if p.months[month] == month_size(month):
		add("cups")
		unlock_calendar(month,not today.is_empty())

func full_months(year: String) -> int:
	var total := 0
	for i in range(1,13):
		var month := year+"-%02d" % i
		if p.calendar_awards.has(month): total += 1
	return total

func seen_collectible(id: String) -> bool:
	p.pending_collect.erase(id)
	return p.new_backdrops.erase(id) if p.calendar_awards.has(id) else p.new_themes.erase(id)

func queue_backdrop(id: String) -> void:
	p.new_backdrops[id] = true
	p.pending_collect.append(id)

func unlock_calendar(month: String, notify: bool) -> void:
	if not p.calendar_awards.has(month):
		p.calendar_awards[month] = true
		if notify and today: p.editions[month] = today
		if notify: queue_backdrop(month)
		if notify: notices.append(month+" · "+L.t("月度全勤"))
	var year := month.left(4)
	if full_months(year)==12 and not p.calendar_awards.has(year):
		p.calendar_awards[year] = true
		if notify and today: p.editions[year] = today
		if notify: queue_backdrop(year)
		if notify: notices.append(year+" · "+L.t("年度大师"))

func update_level() -> void:
	level = 1
	progress = p.xp
	while level < 100 and progress >= 50+level*20:
		progress -= 50+level*20
		level += 1

func enabled(lv: int) -> bool:
	if level<lv: return false
	if lv in FONTS: return FONTS[p.font]==lv
	return SWITCHES.has(lv) and p[SWITCHES[lv]]

func set_reward(lv: int,on: bool) -> bool:
	if level<lv: return false
	if lv in FONTS: p.font = FONTS.find(lv) if on else 0
	elif SWITCHES.has(lv): p[SWITCHES[lv]] = on
	else: return false
	return true

func title() -> String:
	if p.earned.has(p.title): return L.t(by_id[p.title].name)
	return L.t(TITLES[STEPS.bsearch(level,false)-1])

func add(metric: String, amount:=1) -> void:
	p.stats[metric] = p.stats.get(metric,0)+amount

func high(metric: String, count:=1) -> void:
	p.stats[metric] = maxi(p.stats.get(metric,0),count)

func event(metric: String,state: Dictionary={}) -> void:
	if p.stats.has(metric): return
	var prior: Array = p.earned.keys()
	var seen := notices.size()
	high(metric)
	evaluate()
	if state.has("session"):
		# These awards have already been paid. Keep their IDs with this game
		# so a save, another round or a language switch won't lose the breakdown.
		for id in p.earned:
			if id in prior: continue
			if not state.has("badges_in_play"): state.badges_in_play = []
			state.badges_in_play.append(id)
		notices.resize(seen)

func active_earned() -> int:
	return p.earned.size()-archived.filter(func(a): return p.earned.has(a.id)).size()

func evaluate() -> void:
	var before := level
	for a in catalog:
		if p.earned.has(a.id): continue
		if a.metric=="badges":
			p.stats.badges = active_earned()-int(p.earned.has("summit_100"))-int(p.earned.has("horizons_3"))
		if a.metric=="summit": high("summit",100 if p.xp>=required_xp(100) else level)
		if p.stats.get(a.metric,0) < a.target: continue
		p.earned[a.id] = today
		p.unread[a.id] = true
		p.xp += int(a.xp)
		notices.append(L.t(a.name)+(" +"+str(int(a.xp)) if a.xp else ""))
		if p.pins.size() < 3: p.pins.append(a.id)
	update_level()
	if level > before:
		notices.append(L.t("升至 Lv.")+str(level))
		for lv in EXTRAS:
			if before<lv and lv<=level: notices.append(L.say("解锁 · ","Unlocked · ")+extra(lv))

func roll(date: String) -> void:
	today = date
	rollback = date < p.last
	if rollback or date == p.last: return
	p.last = date
	p.repeat = 0
	p.bonus = false
	var day := int(Time.get_unix_time_from_datetime_string(date+"T00:00:00")/86400)
	var pool := ["clean","solo","grid","level"]
	if p.stars.size() >= 10: pool.append_array(["perfect","practice"])
	var daily_ok: bool = p.stars.size() >= 10 or day%5 < 2
	var chosen: Array = ["win",pool[day%pool.size()],"daily" if day%2 and daily_ok else pool[(day+1)%pool.size()]]
	p.tasks = []
	for i in 3:
		var kind: String = chosen[i]
		var desc: String = TASK_NAMES[kind]
		var arg := -1
		if kind == "level":
			arg = 1+day%(3 if p.stars.size()>=10 else 2)
			desc = "完成"+["入门","简单","普通","困难"][arg]+"题"
		if kind == "grid":
			arg = 4+day%(3 if p.stars.size()>=10 else 2)
			desc = "完成 %d×%d 题目" % [arg,arg]
		p.tasks.append({"kind":kind,"arg":arg,"desc":desc,"goal":2 if i==0 and level>2 else 1,"count":0,"xp":10+i*10})

func task_label(task: Dictionary) -> String:
	if not L.english: return task.desc
	if task.kind=="grid": return "Solve a %d×%d grid" % [task.arg,task.arg]
	if task.kind=="level": return "Solve a %s puzzle" % ["starter","easy","medium","hard"][task.arg]
	return L.t(TASK_NAMES[task.kind])

func task_rewards(flags: Dictionary) -> void:
	for t in p.tasks:
		if t.count >= t.goal or not flags[t.kind]: continue
		t.count += 1
		if t.count == t.goal:
			p.xp += t.xp
			notices.append(task_label(t)+" +"+str(t.xp))
	if not p.bonus and p.tasks.all(func(t): return t.count == t.goal):
		p.bonus = true
		p.xp += 30
		notices.append(L.t("全部任务 +30"))

func run_length(days: Dictionary) -> int:
	var date := today if days.has(today) else shift(today,-1)
	var length := 0
	while days.has(date):
		length += 1
		date = shift(date,-1)
	return length

func begin(id: String, state: Dictionary, resets:=0) -> void:
	if not state.has("session"):
		p.serial += 1
		state.session = p.serial
		state.first = not p.attempted.has(base(id))
		state.resets = resets
		state.aids = []
		state.pencil_used = false
		p.attempted[base(id)] = true
	if data.mode == 0: assist(state,"即时纠错")
	if state.get("legacy",false): assist(state,"旧局记录不全")

func assist(state: Dictionary, reason: String) -> void:
	if reason not in state.aids: state.aids.append(reason)

# Tools are recorded for strict achievements independently of the third star.
static func star_reasons(s: Dictionary) -> Array:
	return s.get("aids",[]).filter(func(reason): return reason not in ["自动笔记","区域组合","观察提示"])

func count_difficulty(n: int, first: bool, perfect: bool) -> void:
	if first:
		var metric := "diff"+str(n-3)
		add(metric)
		if n>=6 and p.stats[metric]==10: add("expert_sizes")
	if perfect and n==7: add("expert_perfect")

func mark(id: String, stars: int, solo: bool) -> void:
	var n := int(id[0])
	var old: int = p.stars.get(id,0)
	if not old:
		add("unique")
		add("size"+str(n))
	count_difficulty(n,old==0,stars==3 and old<3)
	if stars == 3 and old < 3: add("perfect")
	if solo: award_techniques(id)
	if solo and not p.solo_sets.has(id):
		p.solo_sets[id] = true
		if id in practice: add("practice")
	p.stars[id] = maxi(old,stars)

func settle(key: String, s: Dictionary, date: String) -> Dictionary:
	if p.paid.has(s.session) or not data.games.has(key) or data.games[key].session != s.session: return {}
	p.paid[s.session] = true
	roll(date)
	var paid_early := 0
	for badge in s.get("badges_in_play",[]):
		if by_id.has(badge) and p.earned.has(badge):
			paid_early += int(by_id[badge].xp)
			notices.append(L.t(by_id[badge].name)+" +"+str(int(by_id[badge].xp)))
	var previous: int = maxi(0,p.xp-paid_early)
	var before_level := level
	while before_level>1 and required_xp(before_level)>previous: before_level -= 1
	if level>before_level:
		notices.append(L.t("升至 Lv.")+str(level))
		for lv in EXTRAS:
			if before_level<lv and lv<=level: notices.append(L.say("解锁 · ","Unlocked · ")+extra(lv))
	var id := base(key)
	var n := int(id[0])
	var diff := n-3
	var daily := key.count("/") == 2
	var day := key.split("/")[2] if daily else ""
	var fresh: bool = not p.stars.has(id)
	var today_win := day == today
	var first_daily: bool = daily and not data.days.has(day) and day <= today and not rollback
	var clean: bool = s.errors == 0 and not s.get("legacy",false)
	var solo: bool = s.aids.is_empty()
	var independent := star_reasons(s).is_empty()
	var stars := 1+int(clean)+int(independent)
	var first_size: bool = not p.first_sizes.has(id[0])
	var first_independent: bool = independent and not p.first_independent.has(id[0])
	var new_independent: bool = independent and n>p.independent_size
	var first_perfect: bool = stars==3 and p.stars.get(id,0)<3
	if new_independent: p.independent_size = n
	if first_independent: p.first_independent[id[0]] = today
	if first_size: p.first_sizes[id[0]] = today
	if not daily: p.regular_stars[id] = maxi(p.regular_stars.get(id,0),stars)
	high("lesson")
	var skin: String = p.get("skin","")
	if skin in ["south","north"] and p.journeys[skin].size()<3:
		p.journeys[skin][id] = true
		high("horizons",mini(p.journeys.south.size(),p.journeys.north.size()))
	var best: float = data.wins.get(key,INF)
	data.completed += 1
	data.games.erase(key)
	data.last = ""
	for other in data.games:
		if not data.last or data.games[other].get("recent",0)>=data.games[data.last].get("recent",0):
			data.last = other
	data.wins[key] = minf(best,s.time)
	mark(id,stars,solo)
	if clean: high("clean")
	if solo: high("solo")
	if stars == 3:
		if id in p.chain: p.chain.clear()
		p.chain.append(id)
		high("chain",p.chain.size())
	else: p.chain.clear()
	if solo and not s.pencil_used and n == 7: high("mental")
	if solo and s.first and fresh:
		for a in catalog:
			if a.metric.begins_with("speed"+str(n)+"x") and s.time <= int(a.metric.split("x")[1]):
				high(a.metric)
	high("retry",s.resets)
	high("errors",s.errors)
	var base_xp: int = BASE_XP[diff]
	var xp := roundi(base_xp*(1.0+0.2*(stars-1)+0.5*int(first_daily)))
	if not fresh and not first_daily:
		xp = 0 if rollback else mini(50-p.repeat,roundi(xp*0.1))
		p.repeat += xp
	p.xp += xp
	var after_play: int = p.xp
	var week := monday(today)
	if not p.weeks.has(week): p.weeks[week] = {"count":0,"independent":0,"clean":0,"first":[]}
	var report: Dictionary = p.weeks[week]
	report.count += 1
	report.independent += int(independent)
	report.clean += int(clean)
	if first_size: report.first.append(n)
	if not rollback:
		if today.ends_with("-05-20"): high("may")
		p.active[today] = true
		high("active",p.active.size())
		high("streak",run_length(p.active))
		if first_daily:
			data.days[day] = true
			count_month(day)
			high("daily",data.days.size())
		if daily and data.days.has(day):
			p.day_stars[day] = maxi(p.day_stars.get(day,0),stars)
		if today_win and stars == 3:
			p.gold_days[today] = true
			high("daily_chain",run_length(p.gold_days))
		var flags := {"win":true,"clean":clean,"solo":solo,"perfect":stars==3,"daily":today_win,"practice":id in practice,"level":false,"grid":false}
		for t in p.tasks:
			if t.kind == "grid": flags.grid = n == t.arg
			if t.kind == "level": flags.level = diff == t.arg
		task_rewards(flags)
	var after_tasks: int = p.xp
	var before_badges: int = p.earned.size()
	evaluate()
	var medals: Array = s.get("badges_in_play",[]).duplicate()
	medals.append_array(p.earned.keys().slice(before_badges))
	var result := {"key":key,"day":today,"stars":stars,"time":s.time,"xp":p.xp-previous,"record":s.time<best,
		"previous_best":best if is_finite(best) else -1.0,
		"before_level":before_level,"before_xp":previous,"play_xp":xp,"task_xp":after_tasks-after_play,
		"badge_xp":p.xp-after_tasks+paid_early,"first_size":first_size,"new_independent":new_independent,
		"first_independent":first_independent,"first_perfect":first_perfect,"first_daily":first_daily,
		"daily_count":p.months.get(day.left(7),0),"medals":medals,
		"weekly_count":report.count,"replay":not fresh and not first_daily,
		"clean":clean,"independent":independent,"reasons":star_reasons(s),"errors":s.errors,"hints":s.get("hints",0),"depth":s.get("depth",0),"inputs":s.get("inputs",0)}
	if first_daily and p.calendar_awards.has(day.left(7)):
		result.month = day.left(7)
		if p.calendar_awards.has(day.left(4)): result.year = day.left(4)
	p.history.push_front(result)
	if p.history.size()>50: p.history.pop_back()
	return result
