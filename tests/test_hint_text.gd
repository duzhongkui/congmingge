extends SceneTree

const RoundModel = preload("res://round.gd")
const Lesson = preload("res://hints/lesson.gd")
const L = preload("res://locale.gd")

func _init() -> void:
	var library = preload("res://library.gd").new()
	var lessons = JSON.parse_string(FileAccess.get_file_as_string("res://data/lessons.json"))
	var reference := RegEx.create_from_string("(?<![a-zA-Z0-9])([A-I])([1-9])(?![a-zA-Z0-9])")
	var training := {}
	for sample in lessons:
		var id = sample[1].split("/")
		var m := RoundModel.new(library.get_puzzle(id[0],int(id[1])))
		for i in sample[2].length(): m.state["values"][i] = int(sample[2][i])
		training[sample[0]] = training.get(sample[0],0)+1
		for english in [false,true]:
			L.english = english
			var proof := m.explain(false,sample[0]=="lookup",true)
			var s: Dictionary = proof[int(sample[3])]
			var before = m.snapshot()
			assert(s.technique==sample[0])
			var pages := Lesson.frames(m,s)
			assert(not pages.is_empty())
			var explanation := ""
			for page in pages:
				assert(page.text and not page.text.contains("合法排列"))
				assert(page.focus.eliminate.is_empty())
				for i in page.focus.get("focus_digits",{}):
					assert(i>=0 and i<m.n*m.n)
					for d in page.focus.focus_digits[i]:
						assert(d>=1 and d<=m.n)
						if s.get("context",{}).has(i): assert(s.context[i] & (1<<d),"%s at %s highlights %d outside %d" % [sample[1],Lesson.cell(m,i),d,s.context[i]])
				explanation += page.text
			var conclusion := Lesson.outcome(m,s)
			assert(Lesson.cell(m,s.target) in conclusion)
			var body := Lesson.direction(m,s)+explanation+conclusion
			for hit in reference.search_all(body):
				assert(hit.get_string(1).unicode_at(0)-65<m.n and int(hit.get_string(2))<=m.n)
			if english:
				for c in body: assert(c.unicode_at(0)<19968 or c.unicode_at(0)>40959,body)
			if sample[1]=="4-0/1":
				for ref in ["C1","D1","D4"]: assert(ref in explanation)
			if sample[1]=="6-4/103":
				for ref in ["D2","D4","D5","D6"]: assert(ref in explanation)
			if sample[1]=="4-4/152":
				for ref in ["B2","C1","C2","C3","C4","B3","24 ÷ 2 = 12","8 − 1 − 2 = 5"]: assert(ref in explanation)
			assert(m.snapshot()==before)
	assert(training.size()==16)
	for n in training.values(): assert(n==2)
	print("PASS Hint text, 32 bilingual cases, coordinate bounds and proof evidence")
	quit()
