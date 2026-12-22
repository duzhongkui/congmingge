extends RefCounted

static var english := false
static var entries: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/en.json"))

static func t(key: String) -> String:
	return entries.get(key,key) if english else key


static func say(zh: String,en: String) -> String:
	return en if english else zh
