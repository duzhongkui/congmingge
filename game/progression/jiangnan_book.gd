extends Control
## Paper binding, brocade tray and painted cover use the same gold keyline.

enum { PAPER, TRAY, COVER, LABEL, CASE }
var kind: int
var night: bool
var gold: Color
var ink: Color
var rice: Color

static func mount(h, mode: int,x: int,y: int,w: int,depth: int) -> Control:
	var page := new()
	page.kind = mode
	page.night = h.colors.dark
	page.rice = h.colors.card
	page.ink = h.colors.ink
	page.gold = Color("d5b87f") if h.colors.dark else Color("b68953")
	page.position = Vector2(x,y)
	page.size = Vector2(w,depth)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.panel.add_child(page)
	return page

static func bind_page(h) -> void:
	mount(h,PAPER,18,92,684,h.panel_height()-111)

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO,size)
	match kind:
		PAPER:
			draw_rect(rect,Color("214d48") if not night else Color("122c2e"))
			draw_rect(rect.grow(-4),rice)
			draw_rect(rect.grow(-8),Color(gold,0.66),false,1.5,true)
			for j in 5:
				var y := 44+(size.y-88)*j/4
				draw_circle(Vector2(11,y),6,Color("503e29"),true,-1,true)
				draw_line(Vector2(-8,y+1),Vector2(12,y+1),Color("93653c"),6,true)
				draw_line(Vector2(-8,y-1),Vector2(12,y-1),Color("f2d59a"),3,true)
			for i in 145:
				var pt := Vector2(21+fposmod(i*381.42,size.x-40),16+fposmod(i*145.23,size.y-32))
				draw_line(pt,pt+Vector2(4+i%4,1),Color(gold,0.11),1.2,true)
		TRAY:
			draw_rect(rect,gold)
			draw_rect(rect.grow(-2),Color("e2f0dd") if not night else Color("234e4e"))
			draw_rect(rect.grow(-6),Color(gold,0.68),false,1.2,true)
			for j in 6:
				for i in 4:
					var center := Vector2((i+0.5)*size.x/4,23+j*18)
					draw_arc(center,15,PI,TAU,12,Color(ink,0.065),1.1,true)
					draw_arc(center,11,PI,TAU,12,Color(ink,0.065),1.1,true)
			draw_rect(Rect2(3,size.y-81,size.x-6,78),Color(rice,0.93))
			draw_line(Vector2(4,size.y-81),size-Vector2(4,81),Color(gold,0.6),1.3,true)
		COVER:
			var deep := Color("123a38",0.96)
			var mist := Color("123a38",0.12)
			var mid := size.x*0.37
			draw_rect(Rect2(0,0,mid,size.y),deep)
			draw_primitive([Vector2(mid,0),Vector2(size.x,0),size,Vector2(mid,size.y)],[deep,mist,mist,deep],[])
			draw_rect(rect.grow(-4),Color("eed098",0.94),false,2,true)
			draw_rect(rect.grow(-9),Color("eed098",0.70),false,1,true)
			var center := Vector2(size.x-119,size.y*0.5)
			draw_circle(center,86,Color("faf1d7",0.94),true,-1,true)
			draw_arc(center,82,0,TAU,96,Color("c0914d"),2.4,true)
			draw_arc(center,90,0,TAU,96,Color("ffe8aa"),1.7,true)
		LABEL:
			draw_rect(rect,gold)
			draw_rect(rect.grow(-2),rice)
			for side in [-1,1]:
				var mid: Vector2 = size/2+Vector2.RIGHT*side*(size.x/2-11)
				draw_colored_polygon([mid+Vector2.LEFT*4,mid+Vector2.DOWN*6,mid+Vector2.RIGHT*4,mid+Vector2.UP*6],gold)
		CASE:
			var center := size/2
			var radius := size.y*0.44
			draw_rect(rect,Color("143a36",0.16))
			draw_rect(rect.grow(-5),Color("ffedbb"),false,2,true)
			draw_rect(rect.grow(-11),Color("a87c41"),false,1.5,true)
			draw_circle(center,radius,Color("fff5dd",0.94),true,-1,true)
			draw_arc(center,radius-6,0,TAU,128,Color("b5854c"),2,true)
			draw_arc(center,radius+5,0,TAU,128,Color("fff0c8"),3,true)
			for i in 4:
				var pt := center+Vector2.from_angle(i*PI/2)*radius
				draw_circle(pt,5,Color("f2cd78"),true,-1,true)
