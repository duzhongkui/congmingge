extends RefCounted

# Keep typed keys and undo stacks. The save file format matches main.persist().
# All callers choose the path internally, including the sandbox corruption test.
static func read_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var f := FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<8: return {}
	var count := f.get_32()
	if count!=f.get_length()-4: return {}
	var wrapper = bytes_to_var(f.get_buffer(count))
	if not wrapper is Dictionary or not wrapper.get("payload") is PackedByteArray: return {}
	if hash(wrapper.payload)!=wrapper.get("check"): return {}
	var result = bytes_to_var(wrapper.payload)
	return result if result is Dictionary else {}

static func save(path: String, data: Dictionary, recovered:=false) -> bool:
	var payload := var_to_bytes(data)
	var body := var_to_bytes({"payload":payload,"check":hash(payload)})
	var bytes := PackedByteArray()
	bytes.resize(4)
	bytes.encode_u32(0,body.size())
	bytes.append_array(body)
	return replace(path,bytes,not recovered)

static func replace(path: String, bytes: PackedByteArray, keep_previous:=false) -> bool:
	var tmp := path+".tmp"
	var file := FileAccess.open(tmp,FileAccess.WRITE)
	if not file: return false
	file.store_buffer(bytes)
	file.flush()
	var ok := file.get_error()==OK and file.get_position()==bytes.size()
	file.close()
	if not ok or FileAccess.get_file_as_bytes(tmp)!=bytes: return false
	var dir := DirAccess.open(path.get_base_dir())
	if not dir: return false
	var name := path.get_file()
	var moved := keep_previous and dir.file_exists(name)
	if moved and dir.rename(name,name+".bak")!=OK: return false
	if dir.rename(name+".tmp",name)==OK: return true
	if moved: dir.rename(name+".bak",name)
	return false
