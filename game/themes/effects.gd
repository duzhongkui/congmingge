extends Control

var c: Dictionary
var finish: bool
var time := 0.0
var stamp: Font

func _init(colors: Dictionary, won: bool) -> void:
	c = colors
	finish = won
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(720,1200)
	if c.id in ["paper","ink"]: stamp = load("res://themes/fonts/brush.ttf")

func _process(delta: float) -> void:
	time += delta
	if finish and time>2.8:
		queue_free()
	else: queue_redraw()

func _draw() -> void:
	if finish and stamp:
		var s := 1.0+maxf(0,1-time*4)*1.6
		draw_set_transform(Vector2(590,142),-0.17,Vector2.ONE*s)
		var red := Color("#b63426")
		draw_rect(Rect2(-40,-40,80,80),red,false,5)
		draw_rect(Rect2(-33,-33,66,66),red,false,1.5)
		draw_string(stamp,Vector2(-28,20),"解" if c.id=="ink" else "成",0,-1,55,red)
		return
	var last := Vector2.ZERO
	for i in (38 if finish else 12):
		var phase := i*2.399
		var t := fmod(i*0.228+time*(0.35 if finish else 0.075),1.0)
		var p := Vector2(fposmod(i*183.5+sin(t*5+phase)*41,720),t*(970 if finish else 448))
		if p.x>110 and p.x<610 and not finish: continue
		var a := sin(t*PI)*(maxf(0.0,minf(1,2.8-time)) if finish else 0.74)
		var color: Color = c.pop
		if c.id=="forest": color=Color("#87ba53")
		if c.id=="sakura": color=Color("#fc84b1")
		color.a = a
		if c.id=="galaxy" and finish:
			p = Vector2(359+310*cos(phase),440+333*sin(phase+0.4))
			if i>0 and i<9: draw_line(last,p,Color(color,0.31*a),2,true)
			last = p
		var r := 4.0+i%6
		draw_set_transform(p,phase+time*1.6)
		if c.id in ["forest","sakura"]:
			draw_colored_polygon(PackedVector2Array([Vector2(-r,0),Vector2(-2,-r*.6),Vector2(r,0),Vector2(0,r*.55)]),color)
		elif c.id in ["night","galaxy","gold","chalk"]:
			draw_line(Vector2(-r,0),Vector2(r,0),color,2,true)
			draw_line(Vector2(0,-r),Vector2(0,r),color,2,true)
		else:
			draw_circle(Vector2.ZERO,r*.65,color)
		draw_set_transform(Vector2.ZERO)

