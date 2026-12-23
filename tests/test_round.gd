extends SceneTree

const RoundModel = preload("res://round.gd")

func linked_notes() -> void:
	var puzzle := [[1,4,2,3,4,2,3,1,2,3,1,4,3,1,4,2],
		[["5+",[0,1]],["5+",[2,3]],["6+",[4,5]],["4+",[6,7]],
		 ["5+",[8,9]],["5+",[10,11]],["4+",[12,13]],["6+",[14,15]]]]
	var m = RoundModel.new(puzzle)
	m.auto_notes()
	# Keep only 1, 2, 3 at the left. Re-enter 1 by hand.
	m.pencil = true
	m.enter(4,true)
	m.enter(1,true)
	m.enter(1,true)
	m.pencil = false
	assert(m.state.notes[0]==14 and m.state.automatic[0]==12)
	m.strike(0,"1, 4")
	assert(m.visible_notes(0)==12 and m.visible_notes(1)==12)
	assert(m.visible_notes(0,false)==14 and m.visible_notes(1,false)==30)
	m = RoundModel.new(puzzle,m.state.duplicate(true))
	assert(m.visible_notes(0)==12)
	m.history(true)
	assert(m.visible_notes(0)==14 and m.visible_notes(1)==30)
	m.history(false)
	m.strike(0,"2, 3")
	assert(m.visible_notes(0)==0 and m.visible_notes(1)==0)
	m.strike(0,"")
	assert(m.visible_notes(0)==14 and m.visible_notes(1)==30 and m.state.automatic[0]==12)
	m.strike(0,"1, 4")
	m.selected = 15
	m.enter(2,true)
	assert(m.visible_notes(0)==12)
	m.selected = 4
	m.enter(4,true)
	assert(m.state.strikes.is_empty())
	m.history(true)
	assert(m.visible_notes(0)==12)
	m.strike(0,"1, 4")
	assert(m.visible_notes(0)==14 and m.visible_notes(1)==30)
	# A placed 4 below cell 0 restricts 1 to the left in the remaining pair.
	m.enter(4,true)
	m.strike(0,"2, 3")
	assert(m.visible_notes(0)==2 and m.visible_notes(1)==16)

func _init() -> void:
	linked_notes()
	var shape = RoundModel.new([[1,2,3,2,3,1,3,1,2],[["9+",[4,3,0,6]],["5+",[1,2]],["1",[5]],["3+",[8,7]]]])
	shape.selected = 0
	shape.enter(1,true)
	assert(shape.next_blank()==3) # Same cage below wins over an empty cell on the right.
	shape.selected = 3
	shape.enter(2,true)
	assert(shape.next_blank()==4)
	shape.selected = 4
	shape.enter(3,true)
	assert(shape.next_blank()==6)
	shape.selected = 6
	shape.enter(3,true)
	assert(shape.next_blank()==7)
	shape.selected = 8
	shape.enter(2,true)
	assert(shape.next_blank()==7)
	shape.selected = 7
	shape.enter(1,true)
	assert(shape.next_blank()==1)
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
			var next: int = m.next_blank()
			assert(next in m.group[i][1] and not m.state["values"][next])
			assert(m.conflicts(0).has(i))
			assert(m.conflicts(2).is_empty())
			assert(m.explain()[0].technique == "correct")
			m.history(true)
			if count % 100 == 0:
				m.auto_notes()
				assert(m.state.notes[i]==2)
				m.auto_notes(true)
				for j in m.n*m.n:
					if not m.fixed(j): assert(m.state.notes[j] & (1 << m.answer[j]))
				while m.state["values"].has(0):
					var proof = m.explain()
					assert(proof.back().technique != "lookup")
					m.selected = proof.back().target
					assert(not m.state["values"][m.selected])
					m.enter(m.answer[m.selected],true)
			m.state["values"] = m.answer.duplicate()
			assert(m.next_blank()==m.selected)
			assert(m.conflicts(1).is_empty())
			count += 1
	assert(count == 5300)
	print("PASS ",count)
	quit()

