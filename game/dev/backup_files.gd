extends RefCounted

# Android document providers grant access to one specific URI. Do not
# normalize it, guess its extension, or create a sibling temporary document.
const Store = preload("res://dev/storage.gd")
const MAX_BYTES := 24*1024*1024
const CHUNK := 64*1024

static func document(file: String) -> bool:
	return file.begins_with("content://")

static func destination(file: String) -> String:
	if document(file) or file.is_empty(): return file
	return file if file.get_extension().to_lower()=="cgbak" else file+".cgbak"

static func display_name(file: String) -> String:
	if not document(file): return file.get_file()
	var name := file.get_slice("?",0).get_slice("#",0).uri_decode().get_file()
	# Providers can return an opaque document ID instead of a name.
	return name.get_slice(":",name.get_slice_count(":")-1) if name.get_extension().to_lower()=="cgbak" else ""

static func read(file: String) -> Dictionary:
	if not file: return {"error":"open"}
	var stream := FileAccess.open(file,FileAccess.READ)
	if not stream: return {"error":"open"}
	var expected := stream.get_length()
	if expected>MAX_BYTES:
		stream.close()
		return {"error":"large"}
	# A provider may return an unknown length. Even then never read more
	# than the allowed size plus one byte or silently accept a short read.
	var bytes := PackedByteArray()
	while bytes.size()<=MAX_BYTES:
		var part := stream.get_buffer(mini(CHUNK,MAX_BYTES+1-bytes.size()))
		var status := stream.get_error()
		if status not in [OK,ERR_FILE_EOF]:
			stream.close()
			return {"error":"read"}
		if part.is_empty(): break
		bytes.append_array(part)
		if status==ERR_FILE_EOF: break
	stream.close()
	if bytes.size()>MAX_BYTES: return {"error":"large"}
	if expected>0 and bytes.size()!=expected: return {"error":"read"}
	if bytes.is_empty(): return {"error":"empty"}
	return {"bytes":bytes}

static func write_document(file: String,bytes: PackedByteArray) -> String:
	var stream := FileAccess.open(file,FileAccess.WRITE)
	if not stream: return "write"
	stream.store_buffer(bytes)
	stream.flush()
	var ok := stream.get_error()==OK
	stream.close()
	if not ok: return "write"
	return verify(file,bytes)

static func write(file: String,bytes: PackedByteArray) -> String:
	if not file or bytes.is_empty(): return "write"
	if bytes.size()>MAX_BYTES: return "large"
	if document(file): return write_document(file,bytes)
	if not Store.replace(file,bytes): return "write"
	return verify(file,bytes)

static func verify(file: String,bytes: PackedByteArray) -> String:
	# Check the final document, not the contents of a private staging file.
	var result := read(file)
	if result.has("error") or result.bytes!=bytes: return "verify"
	return ""

# Commit the new progress only after verifying a local undo copy.
# A failed commit must not silently replace an earlier undo point.
static func install(recovery: String,before: PackedByteArray,commit: Callable) -> String:
	var old := PackedByteArray()
	if FileAccess.file_exists(recovery):
		var prior := read(recovery)
		if prior.has("bytes"): old = prior.bytes
	var failed := write(recovery,before)
	if not failed and commit.call(): return ""
	if old: write(recovery,old)
	elif not failed: DirAccess.remove_absolute(ProjectSettings.globalize_path(recovery))
	return "recovery" if failed else "save"
