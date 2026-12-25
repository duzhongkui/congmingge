extends Control

const Kit = preload("res://themes/collection.gd")
var page: String
var c: Dictionary
var focus := false
var home_fill := Color.TRANSPARENT
var scene_height := 0.0
var artwork: Texture2D

func _init(skin: Dictionary, where: String) -> void:
	page = where
	c = skin
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(720,1200)
	if page!="home" and c.id not in ["south","north"] and (c.id in ["orbit","handheld"] or c.id in Kit.JOURNEYS):
		artwork = load("res://themes/art/"+Kit.BANNERS[c.id]+".webp")

func _ready() -> void:
	get_viewport().size_changed.connect(queue_redraw)

static func board_top(height: float) -> int:
	return roundi(195+(height-1280)*0.46)

static func deck_top(height: float) -> int:
	var gap := clampi(20+roundi((height-1280)/65),20,24)
	return board_top(height)+660+gap

func home_scene(file: String, height: float, fill: Color) -> void:
	if file: artwork = load("res://themes/art/"+file+".webp")
	scene_height = height
	home_fill = fill
	queue_redraw()

func coast(bounds: Rect2) -> void:
	var inset := bounds.position
	var width := bounds.size.x
	if page=="home":
		draw_rect(bounds,c.bg if c.night else home_fill)
		var tint := Color("454053") if c.night and c.id=="handheld" else Color.WHITE
		if artwork and c.id=="south":
			var sky := Rect2(inset,Vector2(width,scene_height-inset.y))
			# Borrow just the upper-left wash. Keep the sun and moon in the main picture.
			var cut := Rect2(Vector2.ZERO,sky.size*minf(artwork.get_width()*0.27/width,artwork.get_height()*0.2/sky.size.y))
			draw_texture_rect_region(artwork,sky,cut,Color(1,1,1,0.14))
			for i in 48:
				var y := sky.position.y+sky.size.y*i/48
				draw_rect(Rect2(inset.x,y,width,sky.size.y/48+0.5),Color(c.bg,i/47.0))
		elif artwork:
			if inset.y<0:
				draw_texture_rect_region(artwork,Rect2(inset.x,inset.y,width,-inset.y),Rect2(0,0,artwork.get_width(),2),tint)
			draw_texture_rect(artwork,Rect2(inset.x,0,width,scene_height),false,tint)
		return
func _draw() -> void:
	# The safe area can be off-center. Fill the viewport past both safe edges,
	# but never draw past a clipped home or victory miniature in the gallery.
	var bounds := get_global_transform().affine_inverse()*get_viewport_rect()
	if get_parent().clip_contents: bounds = Rect2(Vector2.ZERO,get_parent().size)
	var inset := bounds.position
	var width := bounds.size.x
	if focus or page in ["gallery","try_skin"]:
		var fill: Color = c.card.lerp(c.bg,0.5) if focus else c.bg
		draw_rect(bounds,fill)
		return
	if page=="home": coast(bounds)
	else: story(bounds)

func story(bounds: Rect2) -> void:
	draw_rect(bounds,c.bg)
	if artwork and c.id not in Kit.JOURNEYS:
		if c.id=="handheld" and page in ["play","win","preview_end","teaching"]:
			# Keep the decorative shell seam out of the clock, operation rows and result title.
			var dim := artwork.get_size()
			draw_texture_rect_region(artwork,bounds,Rect2(0,dim.y*0.1,dim.x,dim.y*0.76),Color("454053") if c.night else Color.WHITE)
		else:
			draw_texture_rect(artwork,bounds,false,Color("454053") if c.id=="handheld" and c.night else Color.WHITE)
		if c.id=="orbit": draw_rect(bounds,Color("0e1433",0.63))
	var height: float = get_parent().size.y
	if c.id in Kit.JOURNEYS and artwork:
		var dim := 0.11 if c.night or page!="play" else 0.19
		# Safe insets shift only interactive content. Paint from the actual
		# screen edge, including the space around a centered camera cutout.
		var sky := Rect2(bounds.position,Vector2(bounds.size.x,bounds.size.x*artwork.get_height()/artwork.get_width()))
		draw_texture_rect(artwork,sky,false,Color(1,1,1,dim))
		var bottom := minf(sky.end.y,450)
		var fade := minf(sky.size.y*0.57,256)
		for i in 64:
			draw_rect(Rect2(bounds.position.x,bottom-fade+fade*i/64,bounds.size.x,fade/64+0.5),Color(c.bg,i/63.0))
	if c.id=="cafe":
		var paw = preload("res://themes/icons/paw.svg")
		for i in 12:
			var x := 6 if i%2==0 else 666
			draw_texture_rect(paw,Rect2(x,60+i*128,45,45),false,Color("ce8938",0.1))
	if page=="teaching": return
	if page in ["play","combinations","hint","notes"]:
		var y := board_top(height)
		if c.id=="cafe" and page=="notes":
			var sprig = preload("res://themes/art/sprig.svg")
			draw_texture_rect(sprig,Rect2(-6,y-132,154,119),false)
			draw_set_transform(Vector2(720,0),0,Vector2(-1,1))
			draw_texture_rect(sprig,Rect2(-15,y-108,115,95),false)
			draw_set_transform(Vector2.ZERO)
		if c.id=="handheld" and page=="notes":
			for i in 3: draw_rect(Rect2(123+i*19,y-71,13,32),[Color("ee5739"),Color("fffee4"),Color("247865")][i])
			for i in 5: draw_rect(Rect2(516+i*15,y-65,6,25),Color("98622e"))
		if page!="play": return
		var top := deck_top(height)
		var deck := Rect2(17,top,686,height-top-13)
		var fill: Color = c.card if c.id!="handheld" or c.night else Color("ffd97e")
		draw_style_box(Kit.box(fill,c.radius,Color(c.edge,0.46),1),deck)
		return
	if page in ["pause","reset","delete","clear_notes"]: return
	var inset := 96+int((height-1280)*0.24) if page in ["win","preview_end"] else 96
	var page_rect := Rect2(18,inset,684,height-inset-19)
	if c.id in Kit.JOURNEYS:
		draw_style_box(Kit.box(c.card,30,c.edge,2),page_rect)
	elif c.id=="cafe":
		draw_style_box(Kit.box(c.edge if c.night else Color("e5c38d"),32),Rect2(page_rect.position+Vector2(0,7),page_rect.size))
		draw_style_box(Kit.box(c.card,32),page_rect)
		for i in 8:
			draw_circle(Vector2(34,135+i*(height-200)/8),6,c.edge if c.night else Color("e3c698"))
	elif c.id=="handheld":
		draw_style_box(Kit.box(c.card,21,c.edge if c.night else Color("34404a"),6),page_rect)
	else:
		draw_style_box(Kit.box(Color("161e40",0.86),34,c.edge,2),page_rect)
