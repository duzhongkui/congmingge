extends RefCounted
## Single source for the home, gallery, journal, score sheet and soundtrack.
const L = preload("res://locale.gd")
const TITLES := [
	["雪落江南","Winter plum"], ["画桥灯市","Bridge lanterns"],
	["春水初生","Spring tides"], ["樱落长堤","Cherry walk"],
	["江南水巷","Wisteria canal"], ["梅雨时节","Plum rain"],
	["荷风入梦","Lotus dreams"], ["湖上晚霞","Lake sunset"],
	["月满江南","Harvest moon"], ["枫染秋山","Maple hills"],
	["银杏流金","Golden ginkgo"], ["围炉听雪","Tea by the fire"],
	["四时画卷","Four seasons"]
]
# Gregorian MMDD pairs for lunar New Year and the Mid-Autumn Festival.
# Generated offline with System.Globalization.ChineseLunisolarCalendar, skipping leap months.
const DATES := [
	"02060915012710030215092202030911012309300211092001310908021809270207091701281005", # 1970
	"02160923020509120125100102130921020209100220092902090918012910070217092502060914", # 1980
	"01271003021509220204091101230930021009200131090902190927020709160128100502160924", # 1990
	"02050912012410010212092102010911012209280209091801291006021809250207091401261003", # 2000
	"02140922020309120123093002100919013109080219092702080915012810040216092402050913", # 2010
	"01251001021209210201091001220929021009170129100602170925020609150126100302130922", # 2020
	"02030912012310010211091901310908021909270208091601281004021509240204091301241002", # 2030
	"02120920020109100122092802100917013010050217092502060915012610040214092202020911", # 2040
	"01230930021109190201090702190926020809160128100502150924020409130124100202120921", # 2050
	"02020909012109280209091701291006021709250205091501261003021409230203091101230929", # 2060
	"02110919013109080219092602070916012710050215092402050912012410010212092002020910", # 2070
	"01220928020909170129100602170926020609140126100302140922020309110124092902100919", # 2080
	"01300908021809270207091601271005021509240205091301250930021209200201090901210929", # 2090
	"02090918", # 2100
]

static func month_title(month: int) -> String:
	return TITLES[clampi(month,1,13)-1][int(L.english)]

static func path(month: int,night: bool) -> String:
	var base := "res://themes/art/journeys/south%d" % clampi(month,1,13)
	return base+("_night.webp" if night else ".webp")

# All twelve prints share a single 1080 × 900 texture on the album page.
static func thumbnail(month: int,night: bool) -> AtlasTexture:
	var preview := AtlasTexture.new()
	var i := clampi(month-1,0,11)
	preview.atlas = load("res://themes/art/journeys/south_mini"+("_night" if night else "")+".webp")
	preview.region = Rect2(i%3*360,i/3*225,360,225)
	preview.filter_clip = true
	return preview

static func holiday(date: String) -> String:
	var year := int(date.left(4))
	var i := year-1970
	if i<0 or year>2100: return ""
	var dates: String = DATES[i/10].substr((i%10)*8,8)
	var day := date.right(5).replace("-","")
	if day==dates.right(4): return "moon"
	var new_year := "%d-%s-%s" % [year,dates.left(2),dates.substr(2,2)]
	var offset := (Time.get_unix_time_from_datetime_string(date)-Time.get_unix_time_from_datetime_string(new_year))/86400
	if offset==14: return "lantern"
	if offset>=-1 and offset<=6: return "spring"
	return ""

static func sample(month: int,night: bool) -> Dictionary:
	return {"month":month,"scene":month,"title":month_title(month),"hour":21 if night else 14,
		"festival":"","rain":month in [3,6],"night":night,"texture":path(month,night)}

# The active theme previews the actual home painting. Its catalog sample
# stays available when browsing from any other theme.
static func gallery(h) -> Dictionary:
	return context(h) if h.skins.id=="south" else sample(2,true)

static func context(h,period: String="") -> Dictionary:
	var date: String = h.today()
	var month := int(date.substr(5,2))
	var hour: int = Time.get_time_dict_from_system().hour
	var simulated: bool = h.dev.active and h.dev.season>0
	if h.dev.active and h.dev.hour>=0: hour = h.dev.hour
	var festival := holiday(date)
	if not period:
		var pinned: String = h.data.get("wallpaper","")
		if h.growth and h.growth.p.calendar_awards.has(pinned): period = pinned
		if simulated:
			month = h.dev.season
			festival = ""
			period = ""
	if period:
		month = 13 if period.length()==4 else int(period.right(2))
		# A collected print remains the exact scene that was selected,
		# including on a festival in the same calendar month.
		festival = ""
	var appearance: int = h.data.get("appearance",0)
	var night := hour<5 or hour>=19 or appearance==1 or (appearance==2 and DisplayServer.is_dark_mode_supported() and DisplayServer.is_dark_mode())
	var scene := month
	if festival in ["spring","lantern"]: scene = 2
	if festival=="moon": scene = 9
	var title := month_title(scene)
	if festival=="spring": title = L.say("新春灯市","New Year lights")
	if festival=="lantern": title = L.say("元宵鱼灯","Fish lanterns")
	if festival=="moon": title = L.say("中秋月明","Mid-Autumn")
	return {"month":month,"hour":hour,"night":night,"festival":festival,"rain":scene in [3,6],
		"scene":scene,"title":title,"texture":path(scene,night)}
