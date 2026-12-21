extends SceneTree

const RoundModel = preload("res://round.gd")

func _init() -> void:
	var bank = JSON.parse_string(FileAccess.get_file_as_string("res://bank.json"))
	var count := 0
	for g in bank:
		for puzzle in bank[g]:
			var m = RoundModel.new(puzzle)
			assert(m.group.size() == m.n*m.n)
			for cage in m.cages: assert(m.valid(cage,m.answer))
			var i = m.selected
			assert(not m.fixed(i))
			m.pencil = true
			m.enter(1,true)
			assert(m.state.notes[i] == 2)
			m.history(true)
			assert(m.state.notes[i] == 0)
			m.history(false)
			assert(m.state.notes[i] == 2)
			m.pencil = false
			m.enter(m.answer[i]%m.n+1,true)
			assert(m.conflicts(0).has(i))
			assert(m.conflicts(2).is_empty())
			assert(m.explain()[0].technique == "correct")
			m.history(true)
			if count % 100 == 0:
				m.auto_notes()
				for j in m.n*m.n:
					if not m.fixed(j): assert(m.state.notes[j] & (1 << m.answer[j]))
				while m.state["values"].has(0):
					var proof = m.explain()
					assert(proof.back().technique != "lookup")
					m.selected = proof.back().target
					assert(not m.state["values"][m.selected])
					m.enter(m.answer[m.selected],true)
			m.state["values"] = m.answer.duplicate()
			assert(m.conflicts(1).is_empty())
			count += 1
	assert(count == 5300)
	print("PASS ",count)
	quit()

