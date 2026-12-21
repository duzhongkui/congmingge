extends RefCounted

# Results are newest first. Old saves without input counts still inform the
# starting grade, but do not count as independently solved games.
static func adapt(history: Array, slots: Dictionary, fixed_size: int) -> Array:
	var grade := 1
	var n := fixed_size if fixed_size else 4
	var count := 0
	var total := 0.0
	var weight := 0.0
	for row in history.slice(0,10):
		var parts: PackedStringArray = row.key.split("/")
		if parts.size()!=2: continue
		var side := int(parts[0].split("-")[0])
		if fixed_size and side!=fixed_size: continue
		var rank: int = slots[row.key][0]
		if not count:
			n = side
			grade = rank
		if not row.get("inputs",0) or rank!=grade or n!=side: continue
		var rate: float = float(row.errors)/row.inputs
		var help := minf(1.0,0.25*row.hints+0.22*row.depth)
		var efficiency := 1.0-clampf(rate/0.25,0.0,1.0)
		var bonus := 0.05 if grade<4 and row.time<side*side*10 else 0.0
		var w := 1.0/(1+count*0.25)
		total += (0.50*(1.0-help)+0.45*efficiency+bonus)*w
		weight += w
		count += 1
	if count>=3:
		if total/weight>=0.87:
			if grade<4: grade+=1
			elif not fixed_size and n<6:
				n+=1
				grade=3
		elif total/weight<0.46:
			if grade>0: grade-=1
			elif not fixed_size and n>3: n-=1
	return [n,grade]
