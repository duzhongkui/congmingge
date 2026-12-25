extends RefCounted
## North-only presentation. Collection keys and completion dates stay unchanged.
const L = preload("res://locale.gd")
const TITLES := [
	["雪岭松径","Pine pass"],["冰湖银纹","Frozen peaks"],["赤峡河湾","Ochre bend"],
	["杏溪初暖","Apricot brook"],["青嶂长垣","Mountain wall"],["群峰碧潭","Crater lake"],
	["万顷风痕","Windswept steppe"],["雁落红滩","Crimson marsh"],["沙海弯泉","Dune oasis"],
	["金林深处","Golden birches"],["奔流鸣壑","Roaring gorge"],["毡窗暖雪","Winter hearth"],
	["云巅远望","Above the clouds"]]
const TRAIL := [["踏雪蹄印","Hoofprint"],["长风飞羽","Feather"],["越岭马鞍","Saddle"],["星夜营帐","Camp"]]
const ROOT := "res://themes/art/journeys/north"

static func title(m: int) -> String:
	return TITLES[clampi(m,1,13)-1][int(L.english)]

static func souvenir(i: int) -> String:
	return TRAIL[i-1][int(L.english)]

static func sample(m: int,night: bool) -> Dictionary:
	return {"scene":m,"night":night,"title":title(m),"texture":ROOT+str(m)+("_night.webp" if night else ".webp")}

static func thumbnail(m: int,night: bool) -> AtlasTexture:
	var tile := AtlasTexture.new()
	tile.atlas = load(ROOT+"_mini"+("_night" if night else "")+".webp")
	tile.region = Rect2((m-1)%3*360,(m-1)/3*225,360,225)
	tile.filter_clip = true
	return tile

static func context(h,period: String="") -> Dictionary:
	var hour: int = h.dev.hour if h.dev.active and h.dev.hour>=0 else Time.get_time_dict_from_system().hour
	var month := int(h.today().substr(5,2))
	if not period:
		var pinned: String = h.data.get("wallpaper","")
		if h.growth.p.calendar_awards.has(pinned): period = pinned
		if h.dev.active and h.dev.season:
			period = ""
			month = h.dev.season
	if period: month = 13 if period.length()==4 else int(period.right(2))
	var appearance: int = h.data.appearance
	var night := hour<5 or hour>=19 or appearance==1 or (appearance==2 and DisplayServer.is_dark_mode_supported() and DisplayServer.is_dark_mode())
	return sample(month,night)

static func gallery(h) -> Dictionary:
	return context(h) if h.skins.id=="north" else sample(7,false)
