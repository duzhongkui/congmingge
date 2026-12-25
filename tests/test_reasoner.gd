extends SceneTree

const Solver = preload("res://reasoner.gd")
const RoundModel = preload("res://round.gd")

func _init() -> void:
	var r := Solver.new(6,[])
	r.values.resize(36)
	r.values.fill(0)
	r.masks.resize(36)
	r.masks.fill(126)
	# Three cells limited to {1,2,3}, no single or pair.
	for i in 3: r.masks[i] = [6,10,12][i]
	assert(r.subset(3))
	assert(r.trace.back().technique == "naked_3" and r.masks[3] == 112)
	# Only the first three positions admit 1,2,3.
	for i in 6: r.masks[i] = 126 if i<3 else 112
	assert(r.subset(3))
	assert(r.trace.back().technique == "hidden_3" and r.masks[0] == 14)
	var bank = JSON.parse_string(FileAccess.get_file_as_string("res://bank.json"))
	var order = JSON.parse_string(FileAccess.get_file_as_string("res://order.json"))
	var seen := {}
	var trials := 0
	var lookups := 0
	seed(20261221)
	for g in bank:
		assert(order[g].size() == bank[g].size())
		for id in order[g]:
			assert(not seen.has(id))
			seen[id] = true
			var parts = id.split("/")
			assert(g[0] == parts[0][0])
			var m = RoundModel.new(bank[parts[0]][int(parts[1])])
			var cells := []
			for i in m.n*m.n:
				if not m.fixed(i): cells.append(i)
			cells.shuffle()
			for j in randi_range(0,cells.size()-1):
				m.state["values"][cells[j]] = m.answer[cells[j]]
			var before = m.snapshot()
			var trace = m.explain(true)
			assert(m.snapshot() == before)
			assert(m.state.hints == 0) # Generating a trace is read-only.
			for s in trace:
				assert(not m.answer[s.target] in s.eliminate)
			var last = trace.back()
			if last.technique == "lookup": lookups += 1
			assert(last.result == m.answer[last.target])
			assert(m.state["values"][last.target] == 0)
			m.selected = last.target
			m.enter(last.result,true)
			m.history(true)
			assert(m.state["values"] == before[0])
			trials += 1
	assert(trials == 5300)
	print("PASS reordered play ",trials," fallback ",lookups)
	quit()
