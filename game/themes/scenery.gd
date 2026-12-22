extends Control

const Kit = preload("res://themes/collection.gd")
var page: String
var c: Dictionary
var focus := false
var home_fill := Color.TRANSPARENT
var scene_height := 0.0
var artwork: Texture2D
var material_tile: Texture2D

func _init(skin: Dictionary, where: String) -> void:
	page = where
	c = skin
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(720,1200)
	if c.id in Kit.HOMES:
		if page!="home" and c.id!="cafe":
			artwork = load("res://themes/art/"+Kit.BANNERS[c.id]+".webp")
	elif c.id=="sky":
		if page!="home": artwork = load("res://themes/art/coast_play.webp")
	else: artwork = load("res://themes/art/"+c.id+".webp")
	if c.id in ["chalk","paper","ink","wood"]:
		material_tile = load("res://themes/art/"+c.id+"_grain.webp")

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
		if c.night and c.id=="sky": tint = Color("697aa0")
		if artwork:
			if inset.y<0:
				draw_texture_rect_region(artwork,Rect2(inset.x,inset.y,width,-inset.y),Rect2(0,0,artwork.get_width(),2),tint)
			draw_texture_rect(artwork,Rect2(inset.x,0,width,scene_height),false,tint)
		return
	var texture := artwork
	var dim := texture.get_size()
	var tint := Color("455476") if c.night else Color.WHITE
	var h: float = get_parent().size.y
	if inset.y<0:
		draw_texture_rect_region(texture,Rect2(inset.x,inset.y,width,-inset.y),Rect2(0,0,dim.x,2),tint)
	var bottom := maxf(0,bounds.end.y-h)
	if bottom>0:
		draw_texture_rect_region(texture,Rect2(inset.x,h,width,bottom),Rect2(0,dim.y-2,dim.x,2),tint)
	if page in ["play","hint","combinations","notes"]:
		var top := board_top(h)-17
		var cut := roundf(dim.y*0.196)
		draw_texture_rect_region(texture,Rect2(inset.x,0,width,top),Rect2(0,0,dim.x,cut),tint)
		draw_texture_rect_region(texture,Rect2(inset.x,top,width,h-top),Rect2(0,cut,dim.x,dim.y-cut),tint)
	else:
		draw_texture_rect(texture,bounds,false,tint)
		if page in ["pause","learned","reset","clear_notes","delete"]: return
		draw_rect(Rect2(inset.x,inset.y,width,310-inset.y),Color(c.bg,0.65))
		var offset := 91+int((h-1280)*0.24) if page in ["win","preview_end"] else 91
		draw_style_box(Kit.box(Color(c.card,0.94),38),Rect2(14,offset,692,h-offset-10))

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
	if c.id in Kit.HOMES and page!="home":
		story(bounds)
		return
	if c.id=="sky" or c.id in Kit.HOMES:
		coast(bounds)
		return
	if material_tile:
		draw_texture_rect(material_tile,bounds,false,Color(1,1,1,0.35))
	if page=="home":
		var top := maxf(-40,inset.y)
		if inset.y<top:
			draw_texture_rect_region(artwork,Rect2(inset.x,inset.y,width,top-inset.y),Rect2(0,0,artwork.get_width(),2))
		draw_texture_rect(artwork,Rect2(inset.x,top,width,477-top),false)
		var sheet := Kit.box(Color(c.bg,0.98),48)
		draw_style_box(sheet,Rect2(inset.x,436,width,bounds.end.y-436+50))
		if c.night: draw_rect(Rect2(inset.x,top,width,477-top),Color(c.bg,0.65))
	elif page in ["win","preview_end","learned"]:
		draw_texture_rect(artwork,Rect2(inset.x,inset.y,width,500-inset.y),false,Color(1,1,1,0.25))
		if page=="learned": draw_style_box(Kit.box(c.card,32),Rect2(42,222,636,560))
	else:
		draw_texture_rect(artwork,Rect2(inset.x,inset.y,width,460-inset.y),false,Color(1,1,1,0.12))
		for i in 18:
			draw_rect(Rect2(inset.x,100+20*i,width,21),Color(c.bg,i/18.0))
		if page=="lesson":
			var top := 120
			var mat := Kit.box(c.card,14,c.edge,2)
			mat.shadow_color = Color.BLACK*Color(1,1,1,0.13)
			mat.shadow_size = 14
			mat.shadow_offset = Vector2(0,6)
			draw_style_box(mat,Rect2(23,top-13,674,674))

func story(bounds: Rect2) -> void:
	draw_rect(bounds,c.bg)
	if artwork:
		if c.id=="handheld" and page in ["play","win","preview_end"]:
			# Keep the decorative shell seam out of the clock, operation rows and result title.
			var dim := artwork.get_size()
			draw_texture_rect_region(artwork,bounds,Rect2(0,dim.y*0.1,dim.x,dim.y*0.76),Color("454053") if c.night else Color.WHITE)
		else:
			draw_texture_rect(artwork,bounds,false,Color("454053") if c.id=="handheld" and c.night else Color.WHITE)
		if c.id=="orbit": draw_rect(bounds,Color("0e1433",0.63))
	var height: float = get_parent().size.y
	if c.id=="cafe":
		var paw = preload("res://themes/icons/paw.svg")
		for i in 12:
			var x := 6 if i%2==0 else 666
			draw_texture_rect(paw,Rect2(x,60+i*128,45,45),false,Color("ce8938",0.1))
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
	if c.id=="cafe":
		draw_style_box(Kit.box(c.edge if c.night else Color("e5c38d"),32),Rect2(page_rect.position+Vector2(0,7),page_rect.size))
		draw_style_box(Kit.box(c.card,32),page_rect)
		for i in 8:
			draw_circle(Vector2(34,135+i*(height-200)/8),6,c.edge if c.night else Color("e3c698"))
	elif c.id=="handheld":
		draw_style_box(Kit.box(c.card,21,c.edge if c.night else Color("34404a"),6),page_rect)
	else:
		draw_style_box(Kit.box(Color("161e40",0.86),34,c.edge,2),page_rect)
