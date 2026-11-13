# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name JsonFile extends RefCounted
## The only JSON file reader and writer (ARCH 7.2, 7.3). Everything read goes through
## the JSON parser. Writes are atomic: a temp file, a read back, then a rename.

const ROOT: String = "user://"


## Returns {"status": StringName, "data": Variant, "text": String}. Status: &"ok",
## &"missing", &"locked" (exists but cannot be opened) or &"bad" (over max_bytes, a NUL
## byte, a byte of 0x80 or above or a backslash, or not valid JSON). A backslash is refused
## because JSON escapes (\u0000 and the like) pass an ASCII check and then make the parser
## print an engine error for each one, which stalls a launch (security review M1).
static func read(path: String, max_bytes: int) -> Dictionary:
	var result: Dictionary = {"status": &"missing", "data": null, "text": ""}
	var state: StringName = probe(path)
	if state != &"ok":
		result["status"] = state
		return result
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		result["status"] = &"locked"
		return result
	var length: int = file.get_length()
	if length > max_bytes:
		file.close()
		result["status"] = &"bad"
		return result
	var bytes: PackedByteArray = file.get_buffer(length)
	file.close()
	for value: int in bytes:
		if value == 0 or value >= 128 or value == 92:  # NUL, 0x80 and above, and the backslash
			result["status"] = &"bad"
			return result
	var text: String = bytes.get_string_from_ascii()
	var json: JSON = JSON.new()
	if json.parse(text) != OK:
		result["status"] = &"bad"
		return result
	result["status"] = &"ok"
	result["data"] = json.data
	result["text"] = text
	return result


## &"missing", &"locked" or &"ok". Reads nothing.
static func probe(path: String) -> StringName:
	if not FileAccess.file_exists(path):
		return &"missing"
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return &"locked"
	file.close()
	return &"ok"


## Sorted keys. Empty when the text is not plain ASCII or holds a backslash, so the game never
## writes a file its own reader refuses. A quote in a string is escaped with a backslash, and a
## control character is written raw, so those give "" too.
static func to_text(data: Dictionary) -> String:
	var text: String = JSON.stringify(data, "", true)
	for i: int in text.length():
		var code: int = text.unicode_at(i)
		if code > 127 or code == 92 or code < 32:
			return ""
	return text


## ARCH 7.3. Only inside user://. backup_of is the text the store last wrote to or loaded
## from this path: when the file holds exactly that, it is renamed to <path>.bak first.
## A failed rename into place returns false and leaves the .tmp, which holds the newest
## complete save.
static func write_atomic(path: String, data: Dictionary, backup_of: String = "") -> bool:
	if not path.begins_with(ROOT) or path.contains("..") or path.length() <= ROOT.length():
		return false
	var text: String = to_text(data)
	if text.is_empty():
		return false
	var tmp: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.flush()
	file.close()
	if FileAccess.get_file_as_string(tmp) != text:
		DirAccess.remove_absolute(tmp)
		return false
	if not backup_of.is_empty() and FileAccess.file_exists(path) and FileAccess.get_file_as_string(path) == backup_of:
		var bak: String = path + ".bak"
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(bak)
		DirAccess.rename_absolute(path, bak)  # a failure here only means no fresh backup
	return DirAccess.rename_absolute(tmp, path) == OK


## True when no file is there afterwards.
static func remove(path: String) -> bool:
	if not path.begins_with(ROOT) or path.contains(".."):
		return false
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return not FileAccess.file_exists(path)
