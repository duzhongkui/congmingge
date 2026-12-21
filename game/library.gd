extends RefCounted

# Desktop development reads the editable bank. Mobile builds load a single group.
var current := ""
var rows := []
var source := {}

func get_puzzle(group: String, index: int) -> Array:
	if current != group:
		var path := "res://data/grids/"+group+".bin"
		if FileAccess.file_exists(path):
			var packed := FileAccess.get_file_as_bytes(path)
			var decoded := packed.decompress_dynamic(2000000,FileAccess.COMPRESSION_GZIP)
			rows = JSON.parse_string(decoded.get_string_from_utf8())
		else:
			if source.is_empty():
				source = JSON.parse_string(FileAccess.get_file_as_string("res://bank.json"))
			rows = source[group]
		current = group
	return rows[index]

