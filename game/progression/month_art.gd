extends Control
## A period is YYYY-MM for a monthly scene, or YYYY for the full-year prize.
const L = preload("res://locale.gd")
const North = preload("res://themes/prairie.gd")
const South = preload("res://themes/jiangnan.gd")
const Chop = preload("res://progression/jiangnan_seal.gd")
const LAND := [
	["雪夜木屋","Snow cabin"],["元宵灯会","Lantern festival"],["樱花春晓","Cherry blossoms"],
	["风车花田","Windmills"],["初夏新绿","New leaves"],["夏日雨声","Summer rain"],
	["潮汐小岛","Island tides"],["仲夏烟火","Fireworks"],["秋日书房","Autumn study"],
	["南瓜小镇","Harvest town"],["枫林暮色","Maple dusk"],["冬日礼物","Winter gifts"],
	["极光城堡","Aurora castle"]
]
const ORBIT := [
	["冰封星域","Frozen world"],["星河灯会","Sky lanterns"],["翡翠星云","Jade nebula"],
	["樱花星环","Petal rings"],["星际花园","Star garden"],["深海星球","Ocean world"],
	["太阳风暴","Solar storm"],["流星之夜","Meteor night"],["月面基地","Lunar base"],
	["暗影星系","Eclipse"],["黄金星带","Gold belt"],["星海圣诞","Starry gifts"],
	["十二星冠","Stellar crown"]
]
const JOURNEYS := {
	"abyss":["冰海 蓝鲸 珊瑚 蓝洞 海萤 水母 浅滩 碧波 银鳞 鲸落 深蓝 眠海 海之心","Ice sea/Whale/Coral/Grotto/Lights/Jellies/Shoal/Reef/Silver/Whalefall/Blue/Slumber/Ocean heart"],
	"arcana":["月石 魔药 古书 星窗 烛火 星盘 流光 秘卷 满月 坩埚 晶球 冬夜 星之书","Moonstone/Potions/Tomes/Window/Candle/Astrolabe/Gleam/Secrets/Full moon/Cauldron/Crystal/Winter/Star book"]
}
var edition: String
var style: String
var full: bool
var index: int
var night: bool
var light: float
var art: Texture2D
var clock := 0.0
var elapsed := 0.0
var speed := 0.0
var variant: int
var vintage: float
var backdrop := false
var river_album := false
var feather := false
var title_text := ""
var stamps := 0
var scroll := false
var scroll_marks := true

static func title(month: String, skin: String="") -> String:
	if skin=="north": return North.title(13 if month.length()==4 else int(month.right(2)))
	if skin=="south": return South.month_title(13 if month.length()==4 else int(month.right(2)))
	if JOURNEYS.has(skin):
		return JOURNEYS[skin][int(L.english)].get_slice("/" if L.english else " ",12 if month.length()==4 else int(month.right(2))-1)
	var names := ORBIT if skin=="orbit" else LAND
	return names[12 if month.length()==4 else int(month.right(2))-1][int(L.english)]

func _init(month: String, skin: String, total: int, complete: bool, dark: bool, strength:=0.0,scene: Dictionary={}) -> void:
	edition = month
	style = skin
	full = complete
	night = dark
	index = 13 if month.length()==4 else int(month.right(2))
	variant = posmod(int(month.left(4))-2026,6)
	vintage = fposmod((int(month.left(4))-2026)*0.618034,1.0)
	var group := "lcd" if skin=="handheld" else ("orbit" if skin=="orbit" else "land")
	if style=="south":
		night = scene.get("night",dark)
		art = scene.thumbnail if scene.has("thumbnail") else load(scene.get("texture",South.path(index,night)))
		title_text = scene.get("title",South.month_title(index))
		stamps = 4 if full else mini(total/7,3)
	elif style=="north":
		night = scene.get("night",dark)
		art = scene.thumbnail if scene.has("thumbnail") else load(North.sample(index,night).texture)
	elif JOURNEYS.has(style):
		art = load("res://themes/art/journeys/%s%d.webp" % [style,index])
	else: art = load("res://themes/art/seasons/%s%02d.webp" % [group,index])
	if group=="lcd": texture_filter = TEXTURE_FILTER_NEAREST
	var target := 12 if index==13 else preload("res://progression/growth.gd").month_size(month)
	light = 1.0 if full else 0.18+0.82*clampf(float(total)/target,0.0,1.0)
	speed = strength if full else 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

func _ready() -> void:
	set_process(speed>0)

func _process(dt: float) -> void:
	elapsed += dt
	if elapsed<0.05: return
	clock += elapsed*speed
	elapsed = 0
	queue_redraw()

func _draw() -> void:
	if size.x<1 or size.y<1: return
	if style=="south":
		ink_painting()
		return
	var dims := art.get_size()
	var visible := size*minf(dims.x/size.x,dims.y/size.y)
	var src := Rect2((dims-visible)*0.5,visible)
	if style=="north":
		draw_texture_rect_region(art,Rect2(Vector2.ZERO,size),src)
		if full and size.x>=430 and not backdrop:
			for i in 14:
				var pt := size*Vector2(fposmod(i*.57+.018*sin(i+clock),1),.16+.6*fposmod(i*.41,1))
				draw_circle(pt,1.65,Color("ffe1a7",.41+.37*cos(i+clock*2)))
		if not full and not river_album:
			draw_rect(Rect2(Vector2.ZERO,size),Color("102236",.48*(1-light)))
		return
	var tint: Color = [Color.WHITE,Color("ffdeb9"),Color("bbeaff")][variant/2]
	if index==13:
		var hue := Color.from_hsv(vintage,0.20,1.0)
		tint = tint.lerp(hue,0.55)
	if night and style not in ["orbit","handheld"]: tint *= Color("c3c8e0")
	if variant%2: draw_set_transform(Vector2(size.x,0),0,Vector2(-1,1))
	if feather:
		# Use vertex alpha on the illustration itself so the original sky shows through.
		var rows := [0.0,0.22,0.65,1.0]
		var opacity := [0.0,0.92,1.0,0.0]
		for i in 3:
			var a := Color(tint,opacity[i])
			var b := Color(tint,opacity[i+1])
			var uv := PackedVector2Array([Vector2(0,rows[i]),Vector2(1,rows[i]),Vector2(1,rows[i+1]),Vector2(0,rows[i+1])])
			var points := PackedVector2Array()
			for point in uv: points.append(point*size)
			draw_primitive(points,PackedColorArray([a,a,b,b]),uv,art)
	else:
		draw_texture_rect_region(art,Rect2(Vector2.ZERO,size),src,tint)
	draw_set_transform(Vector2.ZERO)
	if not full:
		var veil := 0.72-0.52*clampf(light,0.0,1.0)
		draw_rect(Rect2(Vector2.ZERO,size),Color("080d28",veil))
		draw_rect(Rect2(Vector2.ONE*5,size-Vector2.ONE*10),Color("9bb4c5",0.46),false,2.0,true)
	if full and (size.x>=330 or backdrop): particles()
	if full and not backdrop and size.x>=430:
		var badge := Rect2(size.x-137,size.y-50,124,38)
		draw_style_box(preload("res://themes/collection.gd").box(Color("162345",0.84),19),badge)
		draw_string(get_theme_default_font(),badge.position+Vector2(0,27),edition,HORIZONTAL_ALIGNMENT_CENTER,124,21,Color("ffedba"))

# Keep the title slip and seals on the bound journal page, off home wallpapers.
func bind_scroll(show_marks:=true) -> void:
	if style!="south" or scroll: return
	scroll = true
	scroll_marks = show_marks
	if not scroll_marks: return
	for i in 4:
		var x := size.x-206+i*44
		Chop.place(self,Chop.MILESTONE,i+1,x,size.y-60,39,i<stamps)

func ink_painting() -> void:
	var dims := art.get_size()
	var visible := size*minf(dims.x/size.x,dims.y/size.y)
	var region := Rect2((dims-visible)*Vector2(0.5,0.58),visible)
	var rect := Rect2(Vector2.ZERO,size)
	draw_texture_rect_region(art,rect,region)
	if not full and not river_album:
		var veil := 0.72-0.52*clampf(light,0.0,1.0)
		draw_rect(rect,Color(Color("0b222b") if night else Color("fff7dc"),veil))
		draw_rect(rect.grow(-5),Color(Color("bb9056"),0.72),false,2.0,true)
	if scroll:
		var silk := Color("fff4d8",0.96)
		var gold := Color("bb9056")
		draw_rect(rect.grow(-4),Color("7f502e",0.67),false,6,true)
		draw_rect(rect.grow(-9),Color("ffedbd",0.94),false,2,true)
		var font := get_theme_default_font()
		var fs := 23 if L.english else 26
		var w := font.get_string_size(title_text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
		var slip := Rect2(23,21,w+40,51)
		draw_rect(slip,silk)
		draw_rect(slip.grow(-4),gold,false,1.4,true)
		draw_string(font,Vector2(43,56),title_text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,Color("244e45"))
		if scroll_marks: draw_rect(Rect2(size.x-214,size.y-67,188,53),silk)
	if full and size.x>=410:
		# A few glints across the lake. No mirrored letters or global hue
		# changes between editions of a painting.
		for i in 11:
			var at := size*Vector2(0.10+0.065*i,0.75+0.09*sin(1.9*i))
			var phase := clock*1.5+vintage*7.0+i
			draw_line(at,at+Vector2(14+6*sin(phase),0),Color("ffefbe",0.28+0.26*cos(phase)),1.6,true)

func particles() -> void:
	var space := style=="orbit"
	var t := clock+float(variant)*7.4+vintage*21.2
	var unit := size.x/720.0
	var gold := Color("fff0a6")
	for i in 29:
		var phase := i*2.83+variant
		var rise := index==2 or (space and index==6)
		var at := Vector2(fposmod(i*0.618+sin(t*0.5+phase)*0.016,1.0),fposmod(i*0.419+t*(0.023+0.006*(i%4))*(-1 if rise else 1),1.0))*size
		var r := (1.5+i%4)*unit
		var alpha := 0.56+0.38*sin(phase+t*1.6)
		if feather and (at.y<size.y*0.08 or at.y>size.y*0.92): continue
		match index:
			1,12:
				draw_circle(at,r,Color(Color.WHITE,alpha))
				if i%4==0:
					for k in 3:
						var v := Vector2.from_angle(phase+t*0.42+k*PI/3)*r*3
						draw_line(at-v,at+v,Color("cffbff",alpha),unit*2,true)
			2:
				if i%3: continue
				draw_circle(at,3*r,Color("ff9b43",0.25))
				draw_circle(at,1.7*r,Color("ff6140"))
				draw_circle(at,r,gold)
			3,4,11:
				if space and index==3:
					var a := TAU*i/29+t*0.4
					at = size*Vector2(0.34 if variant%2 else 0.66,0.45)+Vector2.from_angle(a)*(30+i*6)*unit
				var v := Vector2.from_angle(t+phase)*r
				var ink := Color("a0ffea") if space and index==3 else Color("ffc4db") if index!=11 else Color("ffb543")
				draw_line(at-v,at+v,Color(ink,alpha),r,true)
			6:
				if space: draw_arc(at,r*2.6,0,TAU,16,Color("d0ffff",alpha),1.6*unit,true)
				else: draw_line(at,at+Vector2(-5,14)*unit,Color("d6faff",alpha),1.6*unit,true)
			8:
				if space:
					if i>4: continue
					var f := fposmod(t*0.28+i*0.28,1.4)
					at = Vector2(1.17-f,f*0.69+i*0.14-0.25)*size
					for k in 9:
						var d := Vector2(9,-5)*unit
						draw_line(at+k*d,at+(k+1)*d,Color("cbfaff",0.92-k*0.1),2.5*unit,true)
				else:
					var f := fposmod(t*0.6,1.0)
					at = size*Vector2(0.5,0.44)+Vector2.from_angle(TAU*i/29)*f*110*unit
					draw_circle(at,r,Color(gold,1-f))
			7,10:
				if not space: draw_circle(at,r,Color(gold,alpha))
				else:
					var center := Vector2(0.85 if index==7 else 0.7,0.48)
					if variant%2: center.x=1-center.x
					var v := Vector2.from_angle(t*0.36+phase)*unit
					if index==10: v = Vector2(v.x,v.y*0.25).rotated(-0.24)
					draw_circle(center*size+v*(202 if index==7 else 141),r,Color(gold,alpha))
			9:
				if space:
					if i: continue
					at = Vector2(fposmod(t*0.07,1.2)-0.1,0.27+sin(t*0.66)*0.06)*size
					draw_line(at,at-Vector2(36,0)*unit,gold,4*unit,true)
					draw_colored_polygon(PackedVector2Array([at+Vector2(20,0)*unit,at-Vector2(12,9)*unit,at+Vector2(-12,9)*unit]),Color.WHITE)
				else: draw_circle(at,r,Color(gold,alpha))
			_:
				draw_circle(at,3*r,Color(gold,alpha*0.18))
				draw_circle(at,r,Color(gold,alpha))
