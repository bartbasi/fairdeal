# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name SaveStore extends RefCounted
## Every save file (ARCH 7): settings.json, progress.json and game.json. Reading probes
## all three copies of a file (<name>.tmp, <name>, <name>.bak), refuses hostile files, and
## falls back to defaults. A file that cannot be opened, or that a newer build wrote, is
## locked for this launch: nothing writes, renames or deletes it. Writes are atomic.

const SETTINGS: String = "settings.json"
const PROGRESS: String = "progress.json"
const GAME: String = "game.json"
const MAX_BYTES: Dictionary = {"settings.json": 4096, "progress.json": 65536, "game.json": 262144}
const BAD: int = 0
const OK: int = 1
const NEWER: int = 2

var _dir: String = ""
var _usable: bool = false
var _locked: Dictionary = {}  ## file name to bool, set at the first load or write
var _last: Dictionary = {}  ## file name to the text last written or loaded as valid


## Tests pass a folder under user://tests/. Anything outside user:// is refused: every call
## then fails or gives defaults.
func _init(dir: String = "user://") -> void:
	if not dir.begins_with(JsonFile.ROOT) or dir.contains(".."):
		return
	_dir = dir if dir.ends_with("/") else dir + "/"
	_usable = true
	if not DirAccess.dir_exists_absolute(_dir):
		DirAccess.make_dir_recursive_absolute(_dir)


func load_settings() -> Settings:
	var data: Variant = _load(SETTINGS)
	return Settings.from_data(data) if data != null else Settings.new()


func save_settings(settings: Settings) -> bool:
	return _write(SETTINGS, settings.to_data())


func load_progress() -> Progress:
	var data: Variant = _load(PROGRESS)
	return Progress.from_data(data) if data != null else Progress.new()


func save_progress(progress: Progress) -> bool:
	return _write(PROGRESS, progress.to_data())


## Null for none. An invalid one is deleted, with its .tmp and .bak (ARCH 7.4).
func load_game() -> Game:
	if not _usable:
		return null
	_locked[GAME] = _probe_locked(GAME)
	if _locked[GAME]:
		return null
	var path: String = _path(GAME)
	# One replay per launch (ARCH 7.4): the cheap checks fall through from copy to copy, and
	# the first copy that passes them is the only one given to Game.from_data().
	for suffix: String in [".tmp", "", ".bak"]:
		var copy: Dictionary = JsonFile.read(path + suffix, MAX_BYTES[GAME])
		if copy["status"] == &"bad" and suffix == ".tmp":
			JsonFile.remove(path + ".tmp")
		if copy["status"] != &"ok" or not _has_format(copy["data"]):
			if copy["status"] == &"ok" and suffix == ".tmp":
				JsonFile.remove(path + ".tmp")
			continue
		var game: Game = null
		if Fields.whole((copy["data"] as Dictionary)["format"], 1, Game.FORMAT):
			game = Game.from_data(copy["data"])
		if game == null:  # damaged, edited or newer: all three copies go
			for gone: String in [".tmp", ".bak", ""]:
				JsonFile.remove(path + gone)
			_last.erase(GAME)
			return null
		if suffix == ".tmp":
			DirAccess.rename_absolute(path + ".tmp", path)  # on failure the .tmp stays and is read again next time
		_last[GAME] = copy["text"] if suffix != ".bak" else ""
		return game
	for gone: String in [".tmp", ".bak", ""]:
		JsonFile.remove(path + gone)
	_last.erase(GAME)
	return null


## A parsed object with a "format" that is a whole number of 1 or more.
func _has_format(data: Variant) -> bool:
	return typeof(data) == TYPE_DICTIONARY and (data as Dictionary).has("format") 		and Fields.whole((data as Dictionary)["format"], 1, 1000000000)


## False when the game is won or the write failed. A won board is never written.
func save_game(game: Game) -> bool:
	if game.is_won():
		return false
	return _write(GAME, game.to_data())


func delete_game() -> void:
	if not _usable or is_locked(GAME):
		return
	for suffix: String in [".tmp", ".bak", ""]:
		JsonFile.remove(_path(GAME) + suffix)
	_last.erase(GAME)


## "settings.json", "progress.json" or "game.json": true when any of its copies cannot be
## opened, or a newer build wrote it. Worked out at the first load or write.
func is_locked(file_name: String) -> bool:
	if not _usable:
		return true
	if not _locked.has(file_name):
		_locked[file_name] = _probe_locked(file_name)
	return _locked[file_name]


func _path(file_name: String) -> String:
	return _dir + file_name


func _probe_locked(file_name: String) -> bool:
	for suffix: String in ["", ".tmp", ".bak"]:
		if JsonFile.probe(_path(file_name) + suffix) == &"locked":
			return true
	return false


## Whether a parsed file is usable: OK, BAD, or NEWER when it names a format this build does
## not know.
func _state(file_name: String, data: Variant) -> int:
	if typeof(data) != TYPE_DICTIONARY or not (data as Dictionary).has("format"):
		return BAD
	var format: Variant = (data as Dictionary)["format"]
	var known: int = _format_of(file_name)
	if Fields.whole(format, 1, known):
		return OK
	if Fields.whole(format, known + 1, 1000000000):
		return BAD if file_name == GAME else NEWER  # an old build deletes a newer game save
	return BAD


## The format this build knows for each file (ARCH 7.2 rule 7).
func _format_of(file_name: String) -> int:
	match file_name:
		SETTINGS:
			return Settings.FORMAT
		PROGRESS:
			return Progress.FORMAT
	return Game.FORMAT


## The data of the newest valid copy, or null. Sets the locked flag. When no copy of game.json
## is valid, all three are deleted.
func _load(file_name: String) -> Variant:
	if not _usable:
		return null
	_locked[file_name] = _probe_locked(file_name)
	if _locked[file_name]:
		return null
	var path: String = _path(file_name)
	var cap: int = MAX_BYTES[file_name]
	# The .tmp is the newest attempt. When valid it is moved into place.
	var tmp: Dictionary = JsonFile.read(path + ".tmp", cap)
	if tmp["status"] == &"ok":
		var state: int = _state(file_name, tmp["data"])
		if state == OK:
			DirAccess.rename_absolute(path + ".tmp", path)  # on failure the .tmp stays and is read again next time
			_last[file_name] = tmp["text"]
			return tmp["data"]
		if state == NEWER:
			_locked[file_name] = true
			return null
		JsonFile.remove(path + ".tmp")
	elif tmp["status"] == &"bad":
		JsonFile.remove(path + ".tmp")
	for suffix: String in ["", ".bak"]:
		var copy: Dictionary = JsonFile.read(path + suffix, cap)
		if copy["status"] != &"ok":
			continue
		var state: int = _state(file_name, copy["data"])
		if state == OK:
			_last[file_name] = copy["text"] if suffix == "" else ""
			return copy["data"]
		if state == NEWER:
			_locked[file_name] = true
			return null
	if file_name == GAME:
		for suffix: String in [".tmp", ".bak", ""]:
			JsonFile.remove(path + suffix)
	_last.erase(file_name)
	return null


func _write(file_name: String, data: Dictionary) -> bool:
	if not _usable or is_locked(file_name):
		return false
	var text: String = JsonFile.to_text(data)
	if text.is_empty():
		return false
	var path: String = _path(file_name)
	var last_text: String = _last.get(file_name, "")
	if text == last_text and FileAccess.file_exists(path):
		return true  # the same text as the last write: nothing to do
	if JsonFile.write_atomic(path, data, last_text):
		_last[file_name] = text
		return true
	return false
