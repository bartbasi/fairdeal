# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name DealLibrary extends RefCounted
## The proven deals of every mode, their winning lines and their levels (ARCH 6). Every
## file goes through JsonFile.read(): a size cap first, plain ASCII only, then the JSON
## parser. Every field is checked. A mode whose deals.json has any problem has no library.

const CHUNK: int = 250
const MAX_DEALS: int = 100000
const MAX_LINE_MOVES: int = 2000
const DEALS_FORMAT: int = 2  ## deals.json, with the levels key since round D
const LINES_FORMAT: int = 1  ## a lines chunk
const EASIER: StringName = &"easier"  ## RULES 20.1.1
const HARDER: StringName = &"harder"
const LEVELS: Array[StringName] = [&"easier", &"harder"]
const LETTERS: String = "eh"  ## the letter of LEVELS[k] in deals.json is LETTERS[k]
const LEVEL_FLOOR: int = 10  ## RULES 20.2.5: each level holds at least 1 / LEVEL_FLOOR of the deals
const DEALS_MAX_BYTES: int = 1048576
const LINES_MAX_BYTES: int = 2097152
const DEALS_KEYS: PackedStringArray = ["daily_count", "deals", "format", "levels", "mode"]
const LINES_KEYS: PackedStringArray = ["first", "format", "lines", "mode"]
## A line: whole moves of three base 36 characters, the count never 0. \z, not $, which
## would also match before a newline at the end, and the JSON parser lets a raw newline
## into a string.
const LINE_FORM: String = "^(?:[0-9a-z]{2}[1-9a-z])+\\z"
## The levels string: the letters e and h only (ARCH 6.4). \z as above.
const LEVELS_FORM: String = "^[eh]*\\z"

## One line per problem, "spider_4/deals.json: deals[12]: repeated". Empty when valid.
var problems: PackedStringArray = PackedStringArray()

var _root: String = ""
var _deals: Dictionary = {}  ## mode to PackedInt32Array, in play order
var _index: Dictionary = {}  ## mode to {deal: index}
var _daily: Dictionary = {}  ## mode to daily_count
var _levels: Dictionary = {}  ## mode to PackedByteArray: each entry's index in LEVELS. Only modes with levels.
var _level_lists: Dictionary = {}  ## mode to an Array of PackedInt32Array: each level's deals, in library order
var _chunk_mode: StringName = &""
var _chunk_number: int = -1
var _chunk_lines: Array = []


## Reads every mode's deals.json. Never reads a lines file.
static func load_from(root: String = "res://data/deals") -> DealLibrary:
	var library: DealLibrary = DealLibrary.new()
	library._root = root
	for mode: StringName in Modes.ALL:
		library._load_mode(mode)
	return library


## 0 when the mode has no library.
func size(mode: StringName) -> int:
	if not _deals.has(mode):
		return 0
	var deals: PackedInt32Array = _deals[mode]
	return deals.size()


## The deal at index, taken mod size(). -1 when the mode has no library.
func deal_at(mode: StringName, index: int) -> int:
	if not _deals.has(mode):
		return -1
	var deals: PackedInt32Array = _deals[mode]
	return deals[posmod(index, deals.size())]


## RULES 3.1.5: the deal is a winnable deal.
func has(mode: StringName, deal: int) -> bool:
	if not _index.has(mode):
		return false
	var index: Dictionary = _index[mode]
	return index.has(deal)


func daily_count(mode: StringName) -> int:
	if not _daily.has(mode):
		return 0
	return _daily[mode]


## RULES 16.3: the daily deal of the mode for a date key ("2026-11-08"). -1 when the mode
## has no daily deal, the key is not a date key or the daily list is empty.
func daily_deal(mode: StringName, key: String) -> int:
	if not Daily.MODES.has(mode) or not Fields.date_key(key):
		return -1
	var count: int = daily_count(mode)
	if count == 0:
		return -1
	return deal_at(mode, Daily.entry(Daily.day_number(key), count))


## The stored winning line of a library deal. Empty when the deal is not in the library
## or its lines chunk cannot be read or fails a check. Keeps the last chunk read.
func line(mode: StringName, deal: int) -> PackedInt32Array:
	if not has(mode, deal):
		return PackedInt32Array()
	var index: Dictionary = _index[mode]
	var i: int = index[deal]
	@warning_ignore("integer_division")
	var chunk: int = i / CHUNK
	if _chunk_mode != mode or _chunk_number != chunk:
		var lines: Array = _read_chunk(mode, chunk)
		if lines.is_empty():
			return PackedInt32Array()
		_chunk_mode = mode
		_chunk_number = chunk
		_chunk_lines = lines
	var text: String = _chunk_lines[i - chunk * CHUNK]
	return Move.parse_line(text)


## RULES 20.3: the mode's levels string is not empty. False when the mode has no library.
func has_levels(mode: StringName) -> bool:
	return _levels.has(mode)


## EASIER or HARDER. &"" when the mode has no levels or the deal is not in its library (a
## random deal has no level, RULES 20.1.1).
func level_of(mode: StringName, deal: int) -> StringName:
	if not _levels.has(mode) or not has(mode, deal):
		return &""
	var index: Dictionary = _index[mode]
	var i: int = index[deal]
	var by_entry: PackedByteArray = _levels[mode]
	return LEVELS[by_entry[i]]


## How many deals hold the level. 0 when the mode has no levels or level is not in LEVELS.
func level_size(mode: StringName, level: StringName) -> int:
	var k: int = LEVELS.find(level)
	if k < 0 or not _level_lists.has(mode):
		return 0
	var lists: Array = _level_lists[mode]
	var list: PackedInt32Array = lists[k]
	return list.size()


## The level's own list (RULES 20.5.1): the library's deals of that level, in library
## order. index is taken mod level_size(). -1 when level_size() is 0.
func level_deal_at(mode: StringName, level: StringName, index: int) -> int:
	var count: int = level_size(mode, level)
	if count == 0:
		return -1
	var lists: Array = _level_lists[mode]
	var list: PackedInt32Array = lists[LEVELS.find(level)]
	return list[posmod(index, count)]


func _load_mode(mode: StringName) -> void:
	var name: String = String(mode) + "/deals.json"
	var read: Dictionary = JsonFile.read(_root.path_join(String(mode)).path_join("deals.json"), DEALS_MAX_BYTES)
	var status: StringName = read["status"]
	if status != &"ok":
		problems.append("%s: %s" % [name, _status_text(status)])
		return
	var data: Variant = read["data"]
	if typeof(data) != TYPE_DICTIONARY:
		problems.append("%s: not an object" % name)
		return
	var fields: Dictionary = data
	# The format first, so a file of another format, format 1 included (it has no levels
	# key), says so whatever its keys (ARCH 6.4).
	if fields.has("format") and not Fields.whole(fields["format"], DEALS_FORMAT, DEALS_FORMAT):
		problems.append("%s: format: not %d" % [name, DEALS_FORMAT])
		return
	if not _has_exact_keys(fields, DEALS_KEYS):
		problems.append("%s: wrong keys" % name)
		return
	if typeof(fields["mode"]) != TYPE_STRING or fields["mode"] != String(mode):
		problems.append("%s: mode: not %s" % [name, mode])
		return
	if typeof(fields["deals"]) != TYPE_ARRAY:
		problems.append("%s: deals: not an array" % name)
		return
	var raw: Array = fields["deals"]
	if raw.is_empty() or raw.size() > MAX_DEALS:
		problems.append("%s: deals: %d entries, not 1 to %d" % [name, raw.size(), MAX_DEALS])
		return
	var deals: PackedInt32Array = PackedInt32Array()
	var index: Dictionary = {}
	for i: int in raw.size():
		if not Fields.whole(raw[i], Deal.MIN, Deal.MAX):
			problems.append("%s: deals[%d]: not a deal number" % [name, i])
			return
		var deal: int = Fields.to_int(raw[i])
		if index.has(deal):
			problems.append("%s: deals[%d]: repeated" % [name, i])
			return
		index[deal] = i
		deals.append(deal)
	var levels_problem: String = _levels_problem(fields["levels"], deals.size())
	if not levels_problem.is_empty():
		problems.append("%s: %s" % [name, levels_problem])
		return
	if not Fields.whole(fields["daily_count"], 0, deals.size()):
		problems.append("%s: daily_count: not 0 to %d" % [name, deals.size()])
		return
	_deals[mode] = deals
	_index[mode] = index
	_daily[mode] = Fields.to_int(fields["daily_count"])
	var letters: String = fields["levels"]
	if not letters.is_empty():
		_keep_levels(mode, deals, letters)


## The problem with a levels value for count deals, or "" when it is sound (ARCH 6.4, RULES
## 20.10.3): a String, either "" (no levels) or one letter of LETTERS per deal, with each
## level holding at least a tenth of the deals.
static func _levels_problem(value: Variant, count: int) -> String:
	if typeof(value) != TYPE_STRING:
		return "levels: not a string"
	var letters: String = value
	if letters.is_empty():
		return ""
	if letters.length() != count:
		return "levels: %d letters for %d deals" % [letters.length(), count]
	if RegEx.create_from_string(LEVELS_FORM).search(letters) == null:
		return "levels: a letter that is not e or h"
	for k: int in LEVELS.size():
		var held: int = letters.count(LETTERS[k])
		if held * LEVEL_FLOOR < count:
			return "levels: %s holds %d of %d, under a tenth" % [LEVELS[k], held, count]
	return ""


## Keeps each entry's level and each level's list of deals, so the level methods are
## lookups. letters has passed _levels_problem().
func _keep_levels(mode: StringName, deals: PackedInt32Array, letters: String) -> void:
	var by_entry: PackedByteArray = PackedByteArray()
	by_entry.resize(deals.size())
	for i: int in deals.size():
		by_entry[i] = LETTERS.find(letters[i])
	var lists: Array = []
	for k: int in LEVELS.size():
		var list: PackedInt32Array = PackedInt32Array()
		for i: int in deals.size():
			if by_entry[i] == k:
				list.append(deals[i])
		lists.append(list)
	_levels[mode] = by_entry
	_level_lists[mode] = lists


## The lines of one chunk, or [] when the file is missing or fails any check.
func _read_chunk(mode: StringName, chunk: int) -> Array:
	var path: String = _root.path_join(String(mode)).path_join("lines_%03d.json" % chunk)
	var read: Dictionary = JsonFile.read(path, LINES_MAX_BYTES)
	if read["status"] != &"ok" or typeof(read["data"]) != TYPE_DICTIONARY:
		return []
	var fields: Dictionary = read["data"]
	if not _has_exact_keys(fields, LINES_KEYS) or not Fields.whole(fields["format"], LINES_FORMAT, LINES_FORMAT):
		return []
	if typeof(fields["mode"]) != TYPE_STRING or fields["mode"] != String(mode):
		return []
	if not Fields.whole(fields["first"], chunk * CHUNK, chunk * CHUNK):
		return []
	if typeof(fields["lines"]) != TYPE_ARRAY:
		return []
	var lines: Array = fields["lines"]
	if lines.size() != mini(CHUNK, size(mode) - chunk * CHUNK):
		return []
	var form: RegEx = RegEx.create_from_string(LINE_FORM)
	for value: Variant in lines:
		if typeof(value) != TYPE_STRING:
			return []
		var text: String = value
		if text.length() > MAX_LINE_MOVES * 3 or form.search(text) == null:
			return []
	return lines


static func _has_exact_keys(fields: Dictionary, keys: PackedStringArray) -> bool:
	if fields.size() != keys.size():
		return false
	for k: String in keys:
		if not fields.has(k):
			return false
	return true


static func _status_text(status: StringName) -> String:
	match status:
		&"missing":
			return "missing"
		&"locked":
			return "cannot be opened"
	return "not a valid JSON file of at most its size"
