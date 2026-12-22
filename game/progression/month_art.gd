extends Control
## A monthly scene is a view of completed dates. Opening a picture never
## claims rewards, and the same dates can be viewed through any theme.

const L = preload("res://locale.gd")
const CAT = preload("res://themes/art/reader.svg")
const PILOT = preload("res://themes/art/stargazer.webp")
const SEASONS := [
	["雪夜暖炉","By the fire","5b87ae","ffd5ad","d2eaf6"],
	["元宵灯会","Lantern festival","696698","ffa079","ff6257"],
	["樱花窗台","Cherry blossoms","8dcdd6","ffecd9","f491a2"],
	["春日花田","Wildflowers","90caed","fff2c1","fed761"],
	["初夏新绿","New leaves","65c7c2","fff7cb","84bd6b"],
	["夏日雨声","Summer rain","6896b1","b3e1da","c4f6ff"],
	["潮汐小岛","Island tides","4494db","8ff6e2","fff3c7"],
	["仲夏烟火","Fireworks","283a76","be86ae","ffd461"],
	["秋日书房","Autumn study","be9f9b","ffde92","d46832"],
	["南瓜小镇","Harvest town","746b9a","ffac67","ff8034"],
	["枫林暮色","Dusk in the maples","986b75","ffce7d","ce4831"],
	["冬日礼物","Winter gifts","417895","bfdfef","f24d43"]
]
var edition: String
var style: String
var dates: Dictionary
var count: int
var full: bool
var index: int
var night: bool
var w: float
var ht: float
var tone: Color

static func title(month: String) -> String:
	return SEASONS[int(month.right(2))-1][int(L.english)]

func _init(month: String, skin: String, days: Dictionary, total: int, complete: bool, dark: bool) -> void:
	edition = month
	style = skin
	dates = days
	count = total
	full = complete
	night = dark
	index = int(month.right(2))
	tone = Color(SEASONS[index-1][4])
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

func _draw() -> void:
	if size.x<1 or size.y<1: return
	var scale_factor := minf(size.x/720.0,size.y/234.0)
	w = size.x/scale_factor
	ht = size.y/scale_factor
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*scale_factor)
	match style:
		"orbit": voyage()
		"handheld": cartridge()
		_: window()
	if full:
		var center := Vector2(w-84,ht-68)
		for i in 24:
			var rot := i*TAU/24.0
			draw_circle(center+Vector2.from_angle(rot)*43,10,Color("df952c"),true,-1,true)
		draw_circle(center,47,Color("ffe198"))
		draw_arc(center,43,0,TAU,64,Color("ac6624"),2,true)
		for i in 3: spark(center+Vector2((i-1)*18,-20+abs(i-1)*5),7,Color("ae5921"))
		draw_string(get_theme_default_font(),center+Vector2(-48,14),edition,HORIZONTAL_ALIGNMENT_CENTER,96,19,Color("70370e"))
		draw_line(center+Vector2(-19,24),center+Vector2(19,24),Color("ac6624"),2)

func spark(at: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 8: points.append(at+Vector2.from_angle(i*PI/4)*(radius if i%2==0 else radius*0.3))
	draw_colored_polygon(points,color)

func sky(top: Color,bottom: Color) -> void:
	for i in 80: draw_rect(Rect2(0,i*ht/80,w,ht/80+1),top.lerp(bottom,float(i)/79.0))

func voyage() -> void:
	sky(Color("121735"),Color("362462").lerp(tone,0.22))
	for i in 132:
		var point := Vector2(fmod(271.59*i,w),fmod(i*89.78,ht))
		if i%17: draw_circle(point,1+i%2,Color("eefbff",0.36+i%5*0.13))
		else: spark(point,5,Color("ffc484"))
	var planet := Vector2(w*0.77,ht*0.47)
	var r := minf(ht*0.31,100)
	for i in 10: draw_circle(planet,r+i*3,Color(tone,0.027))
	draw_circle(planet,r,tone.darkened(0.24))
	draw_circle(planet-Vector2.ONE*r*0.14,r*0.84,tone)
	for i in 7:
		var dot := planet+Vector2.from_angle(i*4)*r*(0.31+i*0.051)
		draw_circle(dot,r*(0.04+i*0.013),Color("402348",0.23))
	var ring := PackedVector2Array()
	for i in 70:
		var a := TAU*i/69
		var d := Vector2(cos(a)*r*1.55,sin(a)*r*0.32).rotated(-0.28)
		if i>34 and d.length()<r: continue
		if ring.size() and ring[-1].distance_to(planet+d)<r:
			draw_line(ring[-1],planet+d,Color("ffe7aa",0.85),6,true)
		ring.append(planet+d)
	var last: Vector2
	for i in 31:
		if not dates.has(edition+"-%02d" % (i+1)): continue
		var x := (i%8 if (i/8)%2==0 else 7-i%8)*w*0.069
		var point := Vector2(w*0.071+x,ht*(0.14+0.21*(i/8)+0.066*sin(index+i*1.7)))
		if last: draw_line(last,point,Color("99dbff",0.65),2,true)
		draw_circle(point,12,Color("ffe7ae",0.12))
		spark(point,11 if i%7==6 else 7,Color("ffe496"))
		last = point
	if count>=7: draw_texture_rect(PILOT,Rect2(planet.x-142-(0 if count>=21 else 50),planet.y-82,146,146),false)
	if count>=14:
		for i in 3: spark(planet+Vector2(r+24-(i%2)*17,-43-i*24),7+i*2,Color("fff6bf"))

func cartridge() -> void:
	var ink := Color("193636")
	var grass := Color("31614e")
	var hill := Color("7ba469")
	var paper := Color("d9edab").lerp(tone,0.16)
	draw_rect(Rect2(0,0,w,ht),ink)
	draw_rect(Rect2(9,9,w-18,ht-18),paper)
	var blocks := int(w/8)
	for i in blocks-4:
		var x := 16+i*8
		var h := (3+floorf(sin(i*0.13+index)*2.6))*8
		draw_rect(Rect2(x,ht-32-h,8,h+16),hill)
		if count>=7:
			var rise := (4+floorf(sin(i*0.25+index)*2.4))*8
			draw_rect(Rect2(x,ht-35-rise,8,rise+19),grass)
		if i%6==1: draw_rect(Rect2(x,ht-28,6,6),ink)
	if count:
		for i in 7:
			var side: int = [2,3,4,4,4,3,2][i]
			draw_rect(Rect2(w-138-side*8,40+i*8,16*side,8),hill)
	for i in count:
		var x := 32+16*i
		draw_rect(Rect2(x,28,10,10),grass)
	if count>=14:
		for i in 5:
			var x := 84+i*w/6.3
			draw_rect(Rect2(x,ht-115,10,68),ink)
			for j in 4: draw_rect(Rect2(x-j*8,ht-147+j*17,10+16*j,20),ink)
	if count>=21:
		draw_rect(Rect2(w*0.39,ht-125,102,87),paper)
		draw_rect(Rect2(w*0.39+70,ht-175,16,56),ink)
		for i in 7: draw_rect(Rect2(w*0.39+43-i*9,ht-180+i*9,18+i*18,9),ink)
		draw_rect(Rect2(w*0.39+14,ht-96,28,58),ink)
		draw_rect(Rect2(w*0.39+58,ht-106,29,29),hill)
		for i in 3: draw_rect(Rect2(w*0.39+76+i*10,ht-191-i*9,8,8),grass)
	for i in int(ht/6): draw_rect(Rect2(9,9+i*6,w-18,1),Color(ink,0.075))

func winter_gifts(desk: float) -> void:
	for i in 2:
		var origin := Vector2(44+i*56,desk-56+i*14)
		draw_rect(Rect2(origin,Vector2(55,56)),Color("b63832") if i==0 else Color("148579"))
		draw_rect(Rect2(origin+Vector2(21,0),Vector2(12,56)),Color("ffdd82"))
		draw_rect(Rect2(origin-Vector2(4,0),Vector2(63,12)),Color("ffcc72"))
		for j in [-1,1]: draw_circle(origin+Vector2(27+9*j,-6),8,Color("f4bc58"),false,5,true)

func decorations(desk: float) -> void:
	var sun := Vector2(w*0.70,desk*0.36)
	draw_circle(sun,36,Color("fff4ad",0.38))
	draw_circle(sun,29,Color("fff9d4"))
	for i in 43:
		var pt := Vector2(fmod(i*139.37,w),fmod(i*49.8,desk))
		match index:
			1,12: draw_circle(pt,1+i%4,Color("fffef6",0.82))
			3,4,5,9,11:
				if pt.y>desk*0.73: continue
				var sway := Vector2.from_angle(i)*7
				draw_line(pt-sway,pt+sway,tone.lightened(i%4*0.1),6,true)
				draw_circle(pt+sway,3,tone.lightened(i%4*0.1))
			6: draw_line(pt,pt+Vector2(-7,15),Color(tone,0.61),2,true)
			7:
				if i%7==0: draw_line(pt,pt+Vector2(23,0),Color("fffde3",0.77),3,true)
			8:
				if i>3: continue
				for j in 15:
					var u := Vector2.from_angle(j*TAU/15)
					draw_line(pt+u*14,pt+u*39,tone.lightened(0.10*i),3,true)
			2:
				if i>4: continue
				draw_line(pt,Vector2(pt.x,0),Color("8b4d45"),2,true)
				draw_circle(pt,17,tone)
				draw_circle(pt,11,Color("ffb964"))
				draw_line(pt+Vector2(0,17),pt+Vector2(0,26),Color("ffcb60"),3,true)

func window() -> void:
	var top := Color(SEASONS[index-1][2])
	var horizon := Color(SEASONS[index-1][3])
	if night:
		top = top.darkened(0.59)
		horizon = horizon.darkened(0.32)
	sky(top,horizon)
	var desk := ht-64
	var honey := Color("efa860") if not night else Color("754035")
	var timber := Color("8d4733") if not night else Color("47263a")
	for i in 15:
		var pt := Vector2(i*w/14,desk+55+sin(index+i)*19)
		draw_circle(pt,120,top.lerp(Color("445b57"),0.47))
		draw_circle(pt+Vector2(0,26),116,top.lerp(Color("285748"),0.73))
	decorations(desk)
	for x in [16,w*0.24,w*0.76,w-16]:
		draw_line(Vector2(x,0),Vector2(x,desk),timber,14)
		draw_line(Vector2(x+3,0),Vector2(x+3,desk),honey,5)
	draw_rect(Rect2(0,desk-14,w,14),timber)
	draw_rect(Rect2(0,desk-16,w,6),honey.lightened(0.2))
	draw_rect(Rect2(0,desk,w,64),honey)
	for i in 12:
		var pt := Vector2(fmod(i*231.7,w),desk+fmod(i*17.5,64))
		draw_line(pt,pt+Vector2(88,0),Color(timber,0.26),2)
	match index:
		12: winter_gifts(desk)
		1:
			draw_rect(Rect2(41,desk-88,111,105),timber)
			draw_rect(Rect2(52,desk-74,89,78),Color("58241d"))
			draw_rect(Rect2(32,desk-95,129,13),honey)
			for k in 3:
				draw_circle(Vector2(76+21*k,desk-23),18,Color("f65d27"))
				draw_circle(Vector2(76+21*k,desk-19),11,Color("ffd35e"))
		10:
			for i in 3: draw_circle(Vector2(75+i*19,desk-19),33,tone.lightened(i*0.1))
			draw_line(Vector2(93,desk-46),Vector2(99,desk-67),Color("366843"),7,true)
			for i in 2: draw_circle(Vector2(74+40*i,desk-21),5,timber)
		_:
			draw_texture_rect(preload("res://themes/art/sprig.svg"),Rect2(15,desk-108,139,124),false)
	# The blank journal, tea, reader and lights appear at distinct milestones.
	var book := Vector2(w*0.39,desk+6)
	draw_rect(Rect2(book-Vector2(100,21),Vector2(201,58)),Color("426c5a"))
	draw_rect(Rect2(book-Vector2(96,27),Vector2(192,58)),Color("fff3cb"))
	draw_line(book-Vector2(0,26),book+Vector2(0,30),Color("e3c181"),3)
	for i in 4: draw_line(book+Vector2(-81,-14+i*10),book+Vector2(-15,-14+i*10),Color("d6c592"),2)
	if count:
		draw_texture_rect(preload("res://themes/icons/paw.svg"),Rect2(book+Vector2(25,-20),Vector2(43,43)),false,Color("226f57"))
	if count>=7:
		var cup := book-Vector2(99,41)
		draw_circle(cup+Vector2(28,-2),13,Color("fff3d1"),false,6,true)
		draw_circle(cup,29,Color("fff3d1"))
		draw_rect(Rect2(cup-Vector2(29,17),Vector2(58,20)),Color("fff3d1"))
		draw_rect(Rect2(cup-Vector2(23,14),Vector2(46,7)),timber)
		for j in 2:
			var pt := cup+Vector2(-12+j*19,-31)
			draw_arc(pt,10,-1.5,1.55,15,Color("fffce3",0.83),3,true)
			draw_arc(pt-Vector2(0,20),10,1.6,4.73,15,Color("fffce3",0.66),3,true)
	if count>=14: draw_texture_rect(CAT,Rect2(w*0.51,desk-122,244,152),false)
	if count>=21:
		for i in 17:
			var pt := Vector2(i*w/16,15+18*absf(sin(i*0.39)))
			if i: draw_line(Vector2((i-1)*w/16,15+18*absf(sin((i-1)*0.39))),pt,timber,2,true)
			draw_circle(pt,17,Color("ffcc50",0.19))
			draw_circle(pt,7,Color("fff4a5"))
