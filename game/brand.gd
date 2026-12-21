extends Control

var dark := false

func _draw() -> void:
	var ink := Color("#edf4e8") if dark else Color("#173b43")
	var jade := Color("#138878")
	var gold := Color("#eda84e")
	for i in 4:
		var p := Vector2(i%2,i/2)*79
		var tile := StyleBoxFlat.new()
		tile.bg_color = [ink,jade,gold,ink][i]
		tile.set_corner_radius_all(15)
		draw_style_box(tile,Rect2(p,Vector2(72,72)))
		var c := p + Vector2(36,36)
		var tone := Color("#163b45") if (dark and i in [0,3]) or i==2 else Color.WHITE
		var vec := Vector2(16,0).rotated(PI/4 if i==3 else 0.0)
		draw_line(c-vec,c+vec,tone,6,true)
		if i in [0,3]:
			var v := vec.orthogonal()
			draw_line(c-v,c+v,tone,6,true)
		if i==2:
			for y in [-13,13]: draw_circle(c+Vector2(0,y),4,tone)

