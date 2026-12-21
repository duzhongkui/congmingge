extends SceneTree

const Model = preload("res://round.gd")
const EngineRules = preload("res://reasoner.gd")

func _init() -> void:
	var bank = JSON.parse_string(FileAccess.get_file_as_string("res://bank.json"))
	var report := {}
	var whole := {}
	var log_file := FileAccess.open("res://../build/traces.jsonl",FileAccess.WRITE)
	for g in bank:
		for k in bank[g].size():
			var id: String = g+"/"+str(k)
			var m = Model.new(bank[g][k])
			var r = EngineRules.new(m.n,m.cages)
			var v: Array = m.state["values"]
			var counts := {}
			var peak := 0
			var effort := 0
			var stuck := false
			while v.has(0):
				var trace: Array = r.next(v)
				for s in trace:
					if m.answer[s.target] in s.eliminate or (s.result and m.answer[s.target] != s.result):
						push_error("Invalid step "+id+" "+str(s))
						quit(1)
						return
					counts[s.technique] = counts.get(s.technique,0)+1
					whole[s.technique] = whole.get(s.technique,0)+1
					peak = maxi(peak,s.rank)
					effort += [1,3,6,10,25][s.rank]
				log_file.store_line(JSON.stringify([id,trace]))
				if trace.is_empty() or not trace.back().result:
					stuck = true
					break
				v[trace.back().target] = trace.back().result
			report[id] = [peak,effort,counts,stuck]
		print(g," ",whole)
	log_file.close()
	var f := FileAccess.open("res://../build/ratings.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(report))
	f.close()
	quit()

