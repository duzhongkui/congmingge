extends Control

# Vector emblems remain sharp on high-density screens.
var emblem := 0
var metal := Color.GOLD
var trophy := false
const DEEP := Color("#183554")
const PAPER := Color("#fffbef")

func _init(kind: int, tier: int, cup:=false) -> void:
	emblem = kind
	trophy = cup
	metal = Color(["#b7c9dc","#74e2ad","#80caff","#daa5fc","#ffd457"][tier])
	if trophy: metal = Color(["#bca280","#e49764","#d6e2ef","#ffd061","#89edff"][tier])
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func stroke(points: Array) -> void:
	draw_polyline(PackedVector2Array(points),PAPER,4.5,true)

func _draw() -> void:
	var scale_factor := size.x/100
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*scale_factor)
	if trophy:
		for x in [24,76]: draw_arc(Vector2(x,34),15,0,TAU,40,metal,5,true)
		draw_rect(Rect2(44,53,12,28),metal)
		draw_rect(Rect2(27,79,46,10),metal)
		draw_circle(Vector2(50,36),27,metal)
		draw_rect(Rect2(23,14,54,22),metal)
		draw_rect(Rect2(19,10,62,7),PAPER)
		draw_circle(Vector2(50,35),10,DEEP)
		return
	for x in [32,68]:
		draw_colored_polygon(PackedVector2Array([Vector2(x-11,6),Vector2(x+11,6),Vector2(53,54),Vector2(43,54)]),metal)
	draw_circle(Vector2(50,57),40,metal)
	draw_circle(Vector2(50,57),33,DEEP)
	draw_arc(Vector2(50,57),36,0,TAU,48,PAPER,1.5,true)
	draw_set_transform(Vector2(50,57)*scale_factor,0,Vector2.ONE*scale_factor)
	match emblem:
		0:
			stroke([Vector2(0,20),Vector2(0,0),Vector2(-15,-12),Vector2(-17,-3),Vector2(0,4),Vector2(14,-17),Vector2(19,-6),Vector2(0,6)])
		1,5:
			stroke([Vector2(-18,-4),Vector2(-4,13),Vector2(19,-14)])
			if emblem==5: draw_arc(Vector2.ZERO,24,0,TAU,32,PAPER,2,true)
		2:
			for x in [-15,0,15]:
				for y in [-15,0,15]:
					var box := Rect2(x-6,y-6,12,12)
					if abs(x)!=abs(y): draw_rect(box,PAPER)
					else: draw_rect(box,PAPER,false,2)
		3:
			stroke([Vector2(-20,13),Vector2(1,-17),Vector2(20,13),Vector2(-20,13)])
		4:
			draw_arc(Vector2(0,-6),14,0,TAU,32,PAPER,4,true)
			draw_rect(Rect2(-7,10,14,7),PAPER)
		6:
			stroke([Vector2(7,-21),Vector2(-13,2),Vector2(10,2),Vector2(-6,20)])
		7:
			draw_arc(Vector2.ZERO,21,0,TAU,36,PAPER,4,true)
			stroke([Vector2(0,-14),Vector2(0,0),Vector2(11,6)])
		8:
			draw_rect(Rect2(-16,-14,32,30),PAPER,false,4)
			draw_line(Vector2(-16,-4),Vector2(16,-4),PAPER,4)
		_:
			stroke([Vector2(-21,-13),Vector2(-11,1),Vector2(0,-15),Vector2(11,1),Vector2(21,-13),Vector2(15,13),Vector2(-15,13),Vector2(-21,-13)])

