extends Control

const Kit = preload("res://themes/collection.gd")
var page: String
var c: Dictionary
var home_fill := Color.TRANSPARENT
var scene_height := 0.0
var artwork: Texture2D
var material_tile: Texture2D

func _init(skin: Dictionary, where: String) -> void:
	page = where
	c = skin
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(720,1200)
	if c.id=="sky":
		if page!="home": artwork = load("res://themes/art/coast_play.webp")
	else: artwork = load("res://themes/art/"+c.id+".webp")
	if c.id in ["chalk","paper","ink","wood"]:
		material_tile = load("res://themes/art/"+c.id+"_grain.webp")

func _ready() -> void:
	get_viewport().size_changed.connect(queue_redraw)

static func board_top(height: float) -> int:
	return roundi(195+(height-1280)*0.46)

func home_scene(file: String, height: float, fill: Color) -> void:
	if file: artwork = load("res://themes/art/"+file+".webp")
	scene_height = height
	home_fill = fill
	queue_redraw()

func coast(inset: Vector2,width: float) -> void:
	if page=="home":
		draw_rect(Rect2(inset,get_viewport_rect().size),home_fill)
		if artwork:
			if inset.y<0:
				draw_texture_rect_region(artwork,Rect2(inset.x,inset.y,width,-inset.y),Rect2(0,0,artwork.get_width(),2))
			draw_texture_rect(artwork,Rect2(inset.x,0,width,scene_height),false)
		return
	var texture := artwork
	var dim := texture.get_size()
	var h: float = get_parent().size.y
	if inset.y<0:
		draw_texture_rect_region(texture,Rect2(inset.x,inset.y,width,-inset.y),Rect2(0,0,dim.x,2))
		draw_texture_rect_region(texture,Rect2(inset.x,h,width,-inset.y),Rect2(0,dim.y-2,dim.x,2))
	if page in ["play","hint","combinations","notes"]:
		var top := board_top(h)-17
		var cut := roundf(dim.y*0.196)
		draw_texture_rect_region(texture,Rect2(inset.x,0,width,top),Rect2(0,0,dim.x,cut))
		draw_texture_rect_region(texture,Rect2(inset.x,top,width,h-top),Rect2(0,cut,dim.x,dim.y-cut))
	else:
		draw_texture_rect(texture,Rect2(inset.x,inset.y,width,h-2*inset.y),false)
		if page in ["pause","learned","reset"]: return
		draw_rect(Rect2(inset.x,inset.y,width,310-inset.y),Color(c.bg,0.65))
		draw_style_box(Kit.box(Color(c.card,0.94),38),Rect2(14,91,692,h-101))

func _draw() -> void:
	var half := get_viewport_rect().size/2.0
	var inset: Vector2 = get_parent().size/2-half
	var width := half.x*2
	if c.id=="sky":
		coast(inset,width)
		return
	if material_tile:
		draw_texture_rect(material_tile,Rect2(inset,half*2),false,Color(1,1,1,0.35))
	if page=="home":
		var top := maxf(-40,inset.y)
		if inset.y<top:
			draw_texture_rect_region(artwork,Rect2(inset.x,inset.y,width,top-inset.y),Rect2(0,0,artwork.get_width(),2))
		draw_texture_rect(artwork,Rect2(inset.x,top,width,477-top),false)
		var sheet := Kit.box(Color(c.bg,0.98),48)
		draw_style_box(sheet,Rect2(inset.x,436,width,get_parent().size.y-436-inset.y+50))
	elif page=="win" or page=="learned":
		draw_texture_rect(artwork,Rect2(inset.x,inset.y,width,500-inset.y),false,Color(1,1,1,0.25))
		draw_style_box(Kit.box(c.card,32),Rect2(42,222,636,560))
	else:
		draw_texture_rect(artwork,Rect2(inset.x,inset.y,width,460-inset.y),false,Color(1,1,1,0.12))
		for i in 18:
			draw_rect(Rect2(inset.x,100+20*i,width,21),Color(c.bg,i/18.0))
		if page in ["lesson","try_skin"]:
			var top: int = {"play":153,"hint":100,"lesson":120,"try_skin":154}[page]
			var mat := Kit.box(c.card,14,c.edge,2)
			mat.shadow_color = Color.BLACK*Color(1,1,1,0.13)
			mat.shadow_size = 14
			mat.shadow_offset = Vector2(0,6)
			draw_style_box(mat,Rect2(23,top-13,674,674))

