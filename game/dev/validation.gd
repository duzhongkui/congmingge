extends RefCounted

# Check only the records carried by this backup. No puzzle solving or bank scan.
const Lesson = preload("res://hints/lesson.gd")
var h

func _init(host) -> void:
	h = host

static func integer(value, minimum:=0, maximum:=2147483647) -> bool:
	return value is int and value>=minimum and value<=maximum

static func number(value, maximum:=INF) -> bool:
	return (value is float or value is int) and is_finite(value) and value>=0 and value<=maximum

static func strings(values) -> bool:
	return values is Array and values.all(func(x): return x is String)

static func valid_date(value) -> bool:
	if not value is String or value.length()!=10 or value[4]!="-" or value[7]!="-": return false
	if not value.replace("-","").is_valid_int(): return false
	var year := int(value.left(4))
	var month := int(value.substr(5,2))
	var day := int(value.right(2))
	if year<1970 or month<1 or month>12 or day<1 or day>31: return false
	return value==Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(value+"T00:00:00"))

static func calendar_period(value,year_ok:=false) -> bool:
	if not value is String: return false
	if year_ok and value.length()==4: return valid_date(value+"-01-01")
	return valid_date(value+"-01")

func valid_key(key) -> bool:
	if not key is String: return false
	var parts: PackedStringArray = key.split("/")
	if parts.size()!=2 and (parts.size()!=3 or not valid_date(parts[2])): return false
	return h.order.layouts.has(parts[0]+"/"+parts[1])

func valid(profile: Dictionary) -> bool:
	for name in ["games","wins","days","growth","by_size","favorites"]:
		if not profile.get(name) is Dictionary: return false
	if not profile.get("favorite_sources",{}) is Dictionary: return false
	for name in ["last","lang","wallpaper"]:
		if not profile.get(name) is String: return false
	if profile.lang not in ["zh","en"] or not integer(profile.get("mode"),0,2): return false
	if not profile.get("link_notes",true) is bool or not profile.get("clean_cage",true) is bool: return false
	if not profile.get("combo_bubble",true) is bool: return false
	if not profile.get("show_target",true) is bool or not integer(profile.get("honors_layout",0),0,2): return false
	if not integer(profile.get("appearance"),0,2) or not integer(profile.get("visit",0)): return false
	for name in ["intro","timer","clean","sound","music","buzz","advance","dark","focus","peers","region"]:
		if not profile.get(name) is bool: return false
	if not integer(profile.get("completed")) or not integer(profile.get("home_size"),4,9): return false
	if not integer(profile.get("home_layout"),0,7) or not integer(profile.get("coast_layout",0),0,4): return false
	for name in ["note_scale","line_scale","effects_strength","buzz_strength","music_volume","sound_volume"]:
		if not number(profile.get(name),3.0): return false
	if not profile.get("ambience",true) is bool or not number(profile.get("ambient_volume",0.4),1.0): return false
	if profile.get("south_score","auto") not in h.music.SCORES: return false
	if profile.get("north_score","auto") not in h.music.PRAIRIE_SCORES: return false
	if not profile.get("north_ambience",true) is bool or not number(profile.get("north_volume",0.4),1.0): return false
	if profile.last and not valid_key(profile.last): return false
	for side in profile.by_size:
		var key = profile.by_size[side]
		if not integer(side,3,9) or not valid_key(key) or int(key[0])!=side: return false
	for day in profile.days:
		if not valid_date(day): return false
	for key in profile.games:
		if not valid_key(key) or not profile.games[key] is Dictionary: return false
		if not valid_board(profile.games[key],int(key[0])): return false
	for key in profile.wins:
		if not valid_key(key) or not number(profile.wins[key]): return false
	for key in profile.favorites:
		if not h.order.layouts.has(key) or not profile.favorites[key] is Array: return false
		for tag in profile.favorites[key]:
			if not integer(tag,0,2): return false
	for key in profile.get("favorite_sources",{}):
		var source = profile.favorite_sources[key]
		if not valid_key(source) or h.growth.base(source)!=key: return false
	if not valid_growth(profile.growth): return false
	if profile.wallpaper and (not calendar_period(profile.wallpaper,true) or not profile.growth.calendar_awards.has(profile.wallpaper)): return false
	return true

func valid_growth(p: Dictionary) -> bool:
	for name in ["stats","stars","earned","paid","attempted","solo_sets","active","gold_days","months","owned","new_themes","calendar_awards","weeks","day_stars","first_sizes"]:
		if not p.get(name) is Dictionary: return false
	for name in ["xp","serial","repeat"]:
		if not integer(p.get(name)): return false
	if not number(p.get("seconds")) or not integer(p.get("font"),0,3): return false
	for name in ["bonus","effects","confetti","frame"]:
		if not p.get(name) is bool: return false
	for key in h.growth.SWITCHES.values():
		if not p.get(key,true) is bool: return false
	if not p.get("editions",{}) is Dictionary: return false
	for period in p.get("editions",{}):
		if not p.calendar_awards.has(period) or not valid_date(p.editions[period]): return false
	if p.has("journeys"):
		if not p.journeys is Dictionary: return false
		for k in ["south","north"]:
			if not p.journeys.get(k) is Dictionary or p.journeys[k].size()>3: return false
			for id in p.journeys[k]:
				if not h.order.layouts.has(id) or not p.journeys[k][id] is bool: return false
	for name in ["pins","chain","history","tasks"]:
		if not p.get(name) is Array: return false
	if not valid_date(p.get("last")) or p.get("skin") not in h.Kit.IDS+h.Kit.RETIRED: return false
	if not p.get("title") is String or (p.title and not h.growth.by_id.has(p.title)): return false
	for name in ["owned","new_themes"]:
		for key in p[name]:
			if key not in h.Kit.IDS+h.Kit.RETIRED or not p[name][key] is bool: return false
	if not p.get("last_collect","") is String: return false
	if not p.get("new_backdrops",{}) is Dictionary or not strings(p.get("pending_collect",[])): return false
	for id in p.get("new_backdrops",{}):
		if not calendar_period(id,true) or not p.calendar_awards.has(id): return false
	for id in p.get("pending_collect",[]):
		if not (p.owned.has(id) and p.new_themes.has(id) or p.get("new_backdrops",{}).has(id)): return false
	if not p.get("unread",{}) is Dictionary: return false
	for id in p.get("unread",{}):
		if not p.earned.has(id): return false
	for id in p.earned:
		if not h.growth.by_id.has(id) or not valid_date(p.earned[id]): return false
	for id in p.pins:
		if not h.growth.by_id.has(id): return false
	for n in p.stats.values():
		if not integer(n): return false
	for key in p.stars:
		if not h.order.layouts.has(key) or not integer(p.stars[key],1,3): return false
	for name in ["attempted","solo_sets"]:
		for key in p[name]:
			if not h.order.layouts.has(key): return false
	for key in p.chain:
		if not h.order.layouts.has(key): return false
	for name in ["active","gold_days","day_stars"]:
		for day in p[name]:
			if not valid_date(day): return false
			if name=="day_stars" and not integer(p.day_stars[day],1,3): return false
	for month in p.months:
		if not calendar_period(month) or not integer(p.months[month],0,h.growth.month_size(month)): return false
	for period in p.calendar_awards:
		if not calendar_period(period,true): return false
	if p.get("independent_size")!=0 and not integer(p.get("independent_size"),3,9): return false
	for name in ["first_sizes","first_independent"]:
		if not p.get(name,{}) is Dictionary: return false
		for key in p.get(name,{}):
			if key not in ["3","4","5","6","7","8","9"]: return false
			if p[name][key]!="" and not valid_date(p[name][key]): return false
	if not p.get("regular_stars",{}) is Dictionary: return false
	for key in p.get("regular_stars",{}):
		if not h.order.layouts.has(key) or not integer(p.regular_stars[key],0,3): return false
	for item in p.history:
		if not item is Dictionary or not valid_key(item.get("key")) or not integer(item.get("stars"),1,3): return false
		if not valid_date(item.get("day")) or not number(item.get("time")) or not integer(item.get("xp")): return false
		if not strings(item.get("reasons",[])): return false
		for name in ["inputs","errors","hints","depth"]:
			if not integer(item.get(name,0)): return false
	for task in p.tasks:
		if not task is Dictionary or not h.growth.TASK_NAMES.has(task.get("kind")): return false
		if not task.get("desc") is String or not integer(task.get("xp")): return false
		if not integer(task.get("goal"),1) or not integer(task.get("count"),0,task.goal): return false
		if not integer(task.get("arg"),-1,9) or (task.kind=="level" and not integer(task.arg,0,6)): return false
	for week in p.weeks:
		var report = p.weeks[week]
		if not valid_date(week) or not report is Dictionary or not integer(report.get("count")): return false
		if not integer(report.get("independent"),0,report.count) or not integer(report.get("clean"),0,report.count): return false
		if not report.get("first") is Array: return false
		for n in report.first:
			if not integer(n,3,9): return false
	return true

static func digits(arr, n: int, maximum: int) -> bool:
	if not arr is Array or arr.size()!=n*n: return false
	for d in arr:
		if not integer(d,0,maximum): return false
	return true

static func annotations(n: int, excluded, strikes, premises) -> bool:
	if not excluded is Dictionary or not strikes is Dictionary or not premises is Dictionary: return false
	for cell in excluded:
		if not integer(cell,0,n*n-1) or not integer(excluded[cell],0,(1<<(n+1))-1): return false
	for cell in strikes:
		if not integer(cell,0,n*n-1) or not strings(strikes[cell]): return false
	for code in premises:
		if not integer(code,1,n*n*10-1) or code%10==0 or code%10>n: return false
		if not excluded.has(code/10) or not digits(premises[code],n,n): return false
	return true

static func indices(items,limit: int,first:=0) -> bool:
	if not items is Array or items.is_empty(): return false
	for item in items:
		if not integer(item,first,limit): return false
	return true

static func edits(changes,n: int) -> bool:
	if not changes is Dictionary: return false
	for i in changes:
		if not integer(i,0,n*n-1) or not indices(changes[i],n,1): return false
	return true

static func evidence(s: Dictionary,n: int) -> bool:
	if s.has("bounds"):
		var b = s.bounds
		if not b is Dictionary or not b.get("upper") is bool or not b.get("parts") is Dictionary: return false
		for i in b.parts:
			if not integer(i,0,n*n-1) or not integer(b.parts[i],1,n): return false
	if s.has("bridge"):
		var b = s.bridge
		if not b is Dictionary or not b.get("delta") is int or not integer(b.get("left")): return false
		for name in ["rest","shared"]:
			if not indices(b.get(name),n*n-1): return false
		for name in ["extra","other"]:
			if not integer(b.get(name),0,n*n-1): return false
		if not b.rest.any(func(i): return i not in b.shared): return false
		if not indices(b.get("terms"),n*(n+1)/2,1) or not integer(s.get("unit"),0,2*n-1): return false
	if s.has("spots"):
		if not indices(s.spots,n*n-1) or not indices(s.get("reserved"),n,1): return false
		if not s.get("rows") is Array or not integer(s.get("unit"),0,2*n-1): return false
		for row in s.rows:
			if not indices(row,n,1): return false
	if s.has("follow"):
		if not edits(s.get("primary"),n) or not s.primary.has(s.target) or not s.follow is Array: return false
		for part in s.follow:
			if not part is Dictionary or not indices(part.get("cells"),n*n-1): return false
			if not edits(part.get("changes"),n) or not edits(part.get("cause"),n): return false
			if not part.get("lost",[]) is Array: return false
			for row in part.get("lost",[]):
				if not indices(row,n,1) or row.size()!=part.cells.size(): return false
	return true

static func review(record,n: int) -> bool:
	if not record is Dictionary or not digits(record.get("values"),n,n): return false
	if not integer(record.get("query"),0,n) or not integer(record.get("index")) or not record.get("lang") is bool: return false
	if record.has("notes") and not digits(record.notes,n,(2<<n)-2): return false
	var step = record.get("step")
	if not step is Dictionary or not Lesson.NAMES.has(step.get("technique")): return false
	if not integer(step.get("target"),0,n*n-1) or not integer(step.get("result"),0,n): return false
	if step.has("trial_start"):
		if not digits(step.trial_start,n,(2<<n)-2): return false
		for mask in step.trial_start:
			if not mask or mask&1: return false
	if step.has("split"):
		if not integer(step.split,0,n*n-1) or not indices(step.get("choices"),n,1): return false
	if step.get("live",false):
		if not evidence(step,n): return false
		if step.technique=="stalled": return false
		if not edits(step.get("changes"),n) or not step.changes.has(step.target): return false
		if step.has("cleanup"):
			if not step.cleanup is Dictionary or not step.result: return false
			for group in ["lines","regions"]:
				if not omissions(step.cleanup.get(group),n): return false
		if step.technique=="hidden_single":
			if not step.get("evidence") is Dictionary: return false
			for i in step.evidence:
				if not integer(i,0,n*n-1) or not integer(step.evidence[i],-2,n*n-1): return false
		if step.technique in ["clean_notes","correct","review_notes"]:
			if not step.get("reasons") is Dictionary: return false
			for i in step.changes:
				if not step.reasons.has(i): return false
	if not step.get("why") is String or not step.get("context",{}) is Dictionary: return false
	for name in ["source_cells","eliminate"]:
		if not step.get(name) is Array: return false
		for i in step[name]:
			if not integer(i,0,n*n-1 if name=="source_cells" else n): return false
	if step.technique=="contradiction" and (not step.eliminate or not step.eliminate[0]): return false
	return true

static func omissions(cells,n: int) -> bool:
	if not cells is Dictionary: return false
	for i in cells:
		if not integer(i,0,n*n-1) or not integer(cells[i],2,(2<<n)-2) or (cells[i]&1): return false
	return true

static func edited_notes(cells, n: int) -> bool:
	if not cells is Dictionary: return false
	for i in cells:
		if not integer(i,0,n*n-1) or not cells[i] is bool or not cells[i]: return false
	return true

static func valid_board(s: Dictionary,n: int) -> bool:
	var mask := (1<<(n+1))-1
	if not digits(s.get("values"),n,n) or not digits(s.get("notes"),n,mask): return false
	if s.has("automatic") and not digits(s.automatic,n,mask): return false
	if not edited_notes(s.get("edited_notes",{}),n) or not omissions(s.get("omitted",{}),n): return false
	if not integer(s.get("errors")) or not integer(s.get("hints")) or not number(s.get("time")): return false
	if not integer(s.get("cursor",0),0,n*n-1) or not s.get("pencil",false) is bool: return false
	for name in ["teaching","depth","inputs","recent"]:
		if not integer(s.get(name,0)): return false
	if s.has("session"):
		if not integer(s.session,1) or not integer(s.get("resets")) or not strings(s.get("aids")): return false
		if not s.get("first") is bool or not s.get("pencil_used") is bool: return false
	for name in ["badges_in_play","themes_in_play"]:
		if not strings(s.get(name,[])): return false
	if s.has("review") and not review(s.review,n): return false
	if not annotations(n,s.get("excluded",{}),s.get("strikes",{}),s.get("premises",{})): return false
	for history in ["past","future"]:
		if not s.get(history) is Array: return false
		for snapshot in s[history]:
			if not valid_position(snapshot,n): return false
	var slots = s.get("slots",{})
	if not slots is Dictionary: return false
	for slot in slots:
		var entry = slots[slot]
		if not integer(slot,0,3) or not entry is Dictionary or not number(entry.get("time")): return false
		var position = entry.get("position")
		if not valid_position(position,n) or position.size()!=10: return false
	return true

static func valid_position(snapshot,n: int) -> bool:
	var mask := (1<<(n+1))-1
	if not snapshot is Array or snapshot.size()<3 or snapshot.size()>10: return false
	if not digits(snapshot[0],n,n) or not digits(snapshot[1],n,mask): return false
	if not integer(snapshot[2],0,n*n-1): return false
	if snapshot.size()>3 and not digits(snapshot[3],n,mask): return false
	if snapshot.size()>8 and not omissions(snapshot[8],n): return false
	if snapshot.size()>7 and not edited_notes(snapshot[7],n): return false
	if not annotations(n,snapshot[4] if snapshot.size()>4 else {},snapshot[5] if snapshot.size()>5 else {},snapshot[6] if snapshot.size()>6 else {}): return false
	if snapshot.size()>9 and not snapshot[9] is bool: return false
	return true
