# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## Levels in the deal library (ARCH 6.2, 6.4, 6.6, 13.1; RULES 20). DealLibrary reads the
## levels string of a format 2 deals.json, refuses every damaged one, and the shipped
## library's levels are exactly what the level tool gives from the node files and the
## stored lines. No test here names a mode of the shipped data: which modes have levels is
## the data's choice (ARCH 6.2), so taking a mode's levels away changes nothing here. Test
## libraries are written under user://tests/solver/levels/ and removed after each test.

const Helper: GDScript = preload("res://tests/solver/helper.gd")
const Common: GDScript = preload("res://tools/deals/common.gd")
const Levels: GDScript = preload("res://tools/deals/levels.gd")
const ROOT: String = "user://tests/solver/levels"
const MODE: StringName = &"klondike_3"
const DEALS: Array = [11, 22, 33, 44, 55, 66, 77, 88, 99, 110]
## Seven Easier and three Harder, so both levels pass the floor of a tenth.
const LETTERS: String = "eheeheeehe"
const EASIER_DEALS: PackedInt32Array = [11, 33, 44, 66, 77, 88, 110]
const HARDER_DEALS: PackedInt32Array = [22, 55, 99]


func before_each() -> void:
	Helper.remove_tree(ROOT)
	for mode: StringName in Modes.ALL:
		_write_deals(mode, [11, 22, 33], "")


func after_each() -> void:
	Helper.remove_tree(ROOT)


func _deals_path(mode: StringName) -> String:
	return ROOT.path_join(String(mode)).path_join("deals.json")


## A format 2 deals.json whose levels value may be anything, a wrong type included.
func _write_deals(mode: StringName, deals: Array, levels: Variant) -> void:
	var data: Dictionary = {"format": 2, "mode": String(mode), "daily_count": 0, "deals": deals, "levels": levels}
	Helper.write_file(_deals_path(mode), JSON.stringify(data))


## count deals numbered 1 to count, the first easier of them Easier and the rest Harder.
func _write_counts(count: int, easier: int) -> void:
	var deals: Array = []
	for i: int in count:
		deals.append(i + 1)
	_write_deals(MODE, deals, "e".repeat(easier) + "h".repeat(count - easier))


## Loads the test root and checks that MODE has exactly one problem, the given one when it
## is not empty, and no library and no levels, and that every other mode is intact.
func _refused(why: String, problem: String = "") -> void:
	var library: DealLibrary = DealLibrary.load_from(ROOT)
	assert_eq(library.problems.size(), 1, why + ": one problem: " + str(library.problems))
	if library.problems.size() == 1:
		assert_true(library.problems[0].begins_with(String(MODE) + "/deals.json: "), why + ": " + library.problems[0])
		if not problem.is_empty():
			assert_eq(library.problems[0], String(MODE) + "/deals.json: " + problem, why)
	assert_eq(library.size(MODE), 0, why + ": no library")
	assert_false(library.has_levels(MODE), why + ": no levels")
	assert_eq(library.level_of(MODE, 11), &"", why)
	assert_eq(library.level_size(MODE, DealLibrary.EASIER), 0, why)
	assert_eq(library.level_deal_at(MODE, DealLibrary.EASIER, 0), -1, why)
	for other: StringName in Modes.ALL:
		if other != MODE:
			assert_eq(library.size(other), 3, why + ": %s is intact" % other)


# The ids.


func test_the_level_ids_and_their_letters() -> void:
	assert_eq(DealLibrary.EASIER, &"easier")
	assert_eq(DealLibrary.HARDER, &"harder")
	assert_eq(DealLibrary.LEVELS, [&"easier", &"harder"])
	assert_eq(DealLibrary.LETTERS, "eh")
	assert_eq(DealLibrary.LEVEL_FLOOR, 10)
	assert_eq(DealLibrary.DEALS_FORMAT, 2)
	assert_eq(DealLibrary.LINES_FORMAT, 1)


# Reading levels.


func test_an_empty_levels_string_means_no_levels() -> void:
	var library: DealLibrary = DealLibrary.load_from(ROOT)
	assert_eq(library.problems, PackedStringArray())
	assert_eq(library.size(MODE), 3, "the deals are there")
	assert_false(library.has_levels(MODE))
	assert_eq(library.level_of(MODE, 11), &"", "a library deal of a mode with no levels")
	for level: StringName in DealLibrary.LEVELS:
		assert_eq(library.level_size(MODE, level), 0)
		assert_eq(library.level_deal_at(MODE, level, 0), -1)
		assert_eq(library.level_deal_at(MODE, level, -1), -1)


func test_each_deal_has_its_level_and_each_level_its_own_list() -> void:
	_write_deals(MODE, DEALS, LETTERS)
	var library: DealLibrary = DealLibrary.load_from(ROOT)
	assert_eq(library.problems, PackedStringArray())
	assert_true(library.has_levels(MODE))
	for i: int in DEALS.size():
		var expected: StringName = DealLibrary.EASIER if LETTERS[i] == "e" else DealLibrary.HARDER
		assert_eq(library.level_of(MODE, DEALS[i]), expected, "deal %d" % DEALS[i])
	assert_eq(library.level_of(MODE, 12), &"", "a deal not in the library has no level")
	assert_eq(library.level_size(MODE, DealLibrary.EASIER), 7)
	assert_eq(library.level_size(MODE, DealLibrary.HARDER), 3)
	for i: int in EASIER_DEALS.size():
		assert_eq(library.level_deal_at(MODE, DealLibrary.EASIER, i), EASIER_DEALS[i], "easier %d" % i)
	for i: int in HARDER_DEALS.size():
		assert_eq(library.level_deal_at(MODE, DealLibrary.HARDER, i), HARDER_DEALS[i], "harder %d" % i)
	# The index is taken mod the level's size, negative indexes included.
	assert_eq(library.level_deal_at(MODE, DealLibrary.HARDER, 3), 22)
	assert_eq(library.level_deal_at(MODE, DealLibrary.HARDER, 7), 55)
	assert_eq(library.level_deal_at(MODE, DealLibrary.HARDER, -1), 99)
	assert_eq(library.level_deal_at(MODE, DealLibrary.HARDER, -3), 22)
	assert_eq(library.level_deal_at(MODE, DealLibrary.HARDER, -4), 99)
	assert_eq(library.level_deal_at(MODE, DealLibrary.EASIER, 7), 11)
	assert_eq(library.level_deal_at(MODE, DealLibrary.EASIER, -8), 110)
	# Only the ids of LEVELS are levels.
	for other: StringName in [&"any", &"Easier", &"", &"medium"]:
		assert_eq(library.level_size(MODE, other), 0, "level %s" % other)
		assert_eq(library.level_deal_at(MODE, other, 0), -1, "level %s" % other)
	# The rest of the library reads as before, and the other modes have no levels.
	assert_eq(library.size(MODE), 10)
	assert_eq(library.deal_at(MODE, 4), 55)
	assert_false(library.has_levels(Modes.FREECELL))


func test_a_mode_without_a_library_has_no_levels() -> void:
	DirAccess.remove_absolute(_deals_path(MODE))
	var library: DealLibrary = DealLibrary.load_from(ROOT)
	assert_false(library.has_levels(MODE))
	assert_eq(library.level_of(MODE, 11), &"")
	assert_eq(library.level_size(MODE, DealLibrary.HARDER), 0)
	assert_eq(library.level_deal_at(MODE, DealLibrary.HARDER, 2), -1)


# Damaged levels: each is a problem, and the mode then has no library (ARCH 6.4).


func test_a_missing_levels_key_is_the_wrong_keys_problem() -> void:
	Helper.write_file(_deals_path(MODE), JSON.stringify({"format": 2, "mode": String(MODE), "daily_count": 0, "deals": DEALS}))
	_refused("no levels key", "wrong keys")


func test_levels_that_are_not_a_string_are_refused() -> void:
	for value: Variant in [1, 0, 1.5, null, true, ["e", "h"], [], {"e": 1}]:
		_write_deals(MODE, DEALS, value)
		_refused("levels " + JSON.stringify(value), "levels: not a string")


func test_levels_of_the_wrong_length_are_refused() -> void:
	_write_deals(MODE, DEALS, LETTERS.left(9))
	_refused("one letter short", "levels: 9 letters for 10 deals")
	_write_deals(MODE, DEALS, LETTERS + "e")
	_refused("one letter long", "levels: 11 letters for 10 deals")


func test_a_letter_that_is_not_e_or_h_is_refused() -> void:
	for wrong: String in ["E", "H", "0", " ", "x"]:
		_write_deals(MODE, DEALS, wrong + LETTERS.substr(1))
		_refused("a %s for the first letter" % JSON.stringify(wrong), "levels: a letter that is not e or h")
	# A raw tab passes the byte checks and the parser, so the letters' form refuses it.
	_write_raw_levels(LETTERS.left(4) + "\t" + LETTERS.substr(5))
	assert_eq(JsonFile.read(_deals_path(MODE), DealLibrary.DEALS_MAX_BYTES)["status"], &"ok", "a raw tab passes the reader")
	_refused("a raw tab", "levels: a letter that is not e or h")
	# Written by JSON.stringify, a tab is an escape with a backslash and an é is bytes of
	# 0x80 or above, so the byte check refuses both before the parser.
	for wrong: String in ["\t", "é"]:
		_write_deals(MODE, DEALS, wrong + LETTERS.substr(1))
		_refused("a %s for the first letter" % JSON.stringify(wrong), "not a valid JSON file of at most its size")


## A deals.json of MODE whose levels text goes into the file as it is, past the escapes of
## JSON.stringify, so raw control characters and backslashes reach the file.
func _write_raw_levels(raw: String) -> void:
	var text: String = JSON.stringify({"format": 2, "mode": String(MODE), "daily_count": 0, "deals": DEALS, "levels": "LEVELS"})
	Helper.write_file(_deals_path(MODE), text.replace("LEVELS", raw))


## The JSON parser lets a raw newline into a string. A $ at the end of the letters' form
## would also match before a final newline, so the form ends with \z.
func test_a_raw_newline_in_the_letters_is_refused() -> void:
	_write_raw_levels(LETTERS.left(9) + "\n")
	assert_eq(JsonFile.read(_deals_path(MODE), DealLibrary.DEALS_MAX_BYTES)["status"], &"ok", "the file itself passes the reader")
	_refused("a newline for the last letter", "levels: a letter that is not e or h")


## A backslash is refused by the byte check before the parser, even in an escape that the
## parser would turn into a letter (h is h).
func test_a_backslash_in_the_letters_is_refused() -> void:
	_write_raw_levels("\\u0068" + LETTERS.substr(1))
	assert_eq(JsonFile.read(_deals_path(MODE), DealLibrary.DEALS_MAX_BYTES)["status"], &"bad")
	_refused("a backslash", "not a valid JSON file of at most its size")


## Each level holds at least ceil(size / 10) deals (RULES 20.2.5): exactly that loads, one
## fewer is a problem, for either level, at a size that is a multiple of 10 and at sizes
## that are not.
func test_the_floor_of_a_tenth_for_each_level() -> void:
	for count: int in [5000, 10, 23, 1001]:
		@warning_ignore("integer_division")
		var least: int = (count + DealLibrary.LEVEL_FLOOR - 1) / DealLibrary.LEVEL_FLOOR
		_write_counts(count, least)
		var library: DealLibrary = DealLibrary.load_from(ROOT)
		assert_eq(library.problems, PackedStringArray(), "%d of %d Easier loads" % [least, count])
		assert_eq(library.level_size(MODE, DealLibrary.EASIER), least)
		assert_eq(library.level_size(MODE, DealLibrary.HARDER), count - least)
		_write_counts(count, count - least)
		library = DealLibrary.load_from(ROOT)
		assert_eq(library.problems, PackedStringArray(), "%d of %d Harder loads" % [least, count])
		assert_eq(library.level_size(MODE, DealLibrary.HARDER), least)
		_write_counts(count, least - 1)
		_refused("%d of %d Easier" % [least - 1, count], "levels: easier holds %d of %d, under a tenth" % [least - 1, count])
		_write_counts(count, count - least + 1)
		_refused("%d of %d Harder" % [least - 1, count], "levels: harder holds %d of %d, under a tenth" % [least - 1, count])
	assert_eq(_least(5000), 500, "500 of 5,000")


func _least(count: int) -> int:
	@warning_ignore("integer_division")
	return (count + DealLibrary.LEVEL_FLOOR - 1) / DealLibrary.LEVEL_FLOOR


func test_a_library_of_one_level_only_is_refused() -> void:
	_write_deals(MODE, DEALS, "e".repeat(DEALS.size()))
	_refused("every deal Easier", "levels: harder holds 0 of 10, under a tenth")
	_write_deals(MODE, DEALS, "h".repeat(DEALS.size()))
	_refused("every deal Harder", "levels: easier holds 0 of 10, under a tenth")


# The shipped library.


func test_every_shipped_deals_file_is_format_2_and_every_chunk_format_1() -> void:
	for mode: StringName in Modes.ALL:
		var folder: String = "res://data/deals/" + String(mode)
		var deals: Dictionary = JsonFile.read(folder.path_join("deals.json"), DealLibrary.DEALS_MAX_BYTES)
		assert_eq(deals["status"], &"ok", "%s/deals.json reads" % mode)
		if deals["status"] == &"ok":
			var fields: Dictionary = deals["data"]
			assert_eq(fields.get("format"), 2, "%s/deals.json format" % mode)
			assert_eq(typeof(fields.get("levels")), TYPE_STRING, "%s/deals.json has levels" % mode)
		var chunk: int = 0
		while FileAccess.file_exists(folder.path_join("lines_%03d.json" % chunk)):
			var lines: Dictionary = JsonFile.read(folder.path_join("lines_%03d.json" % chunk), DealLibrary.LINES_MAX_BYTES)
			assert_eq(lines["status"], &"ok", "%s chunk %d reads" % [mode, chunk])
			if lines["status"] == &"ok":
				assert_eq((lines["data"] as Dictionary).get("format"), 1, "%s chunk %d format" % [mode, chunk])
			chunk += 1
		assert_true(chunk > 0, "%s has chunks" % mode)


## tools/deals/nodes/ holds one node file per mode and nothing else, and each passes the
## checks of ARCH 6.2 against the shipped library.
func test_the_node_files_match_the_shipped_library() -> void:
	var expected: PackedStringArray = PackedStringArray()
	for mode: StringName in Modes.ALL:
		expected.append(String(mode) + ".json")
	expected.sort()
	var dir: DirAccess = DirAccess.open(Common.NODES_ROOT)
	if dir == null:
		fail("cannot open " + Common.NODES_ROOT)
		return
	dir.include_hidden = true
	var files: PackedStringArray = dir.get_files()
	files.sort()
	assert_eq(files, expected, "the files in tools/deals/nodes/")
	assert_eq(dir.get_directories(), PackedStringArray(), "the folders in tools/deals/nodes/")
	var library: DealLibrary = DealLibrary.load_from()
	for mode: StringName in Modes.ALL:
		var read: Dictionary = Common.read_nodes(Common.NODES_ROOT, mode, library)
		assert_eq(read["problem"], "", "%s node file" % mode)
		var nodes: PackedInt32Array = read["nodes"]
		assert_eq(nodes.size(), library.size(mode), "%s: a count per deal" % mode)


## For every mode, the stored levels are "" or exactly the letters the level tool gives
## from the node file and the stored lines (ARCH 13.1). When those letters break the floor
## or the mode has no split, the stored levels must be "". A mode whose letters pass may
## still hold "": its levels were taken away (levels.gd --levels=off, RULES 0.5.5).
func test_the_shipped_levels_are_what_the_level_tool_gives() -> void:
	var library: DealLibrary = DealLibrary.load_from()
	assert_eq(library.problems, PackedStringArray())
	for mode: StringName in Modes.ALL:
		var size: int = library.size(mode)
		var nodes: PackedInt32Array = Common.read_nodes(Common.NODES_ROOT, mode, library)["nodes"]
		var moves: PackedInt32Array = _moves(mode, size)
		if size == 0 or nodes.size() != size or moves.size() != size:
			fail("%s: %d deals, %d node counts, %d line lengths" % [mode, size, nodes.size(), moves.size()])
			continue
		# A sample: DealLibrary.line() gives the same length as the chunk's text.
		for j: int in 5:
			@warning_ignore("integer_division")
			var i: int = j * size / 5
			assert_eq(library.line(mode, library.deal_at(mode, i)).size(), moves[i], "%s entry %d: moves" % [mode, i])
		var levels: Array[StringName] = []
		var counts: Dictionary = {}
		for i: int in size:
			var level: StringName = Levels.level_of(mode, nodes[i], moves[i])
			if level == &"":
				break
			levels.append(level)
			counts[level] = int(counts.get(level, 0)) + 1
		var split: bool = levels.size() == size
		var floor_holds: bool = split
		for level: StringName in DealLibrary.LEVELS:
			if int(counts.get(level, 0)) * DealLibrary.LEVEL_FLOOR < size:
				floor_holds = false
		if not floor_holds:
			assert_false(library.has_levels(mode), "%s: no split, or a level under the floor, so no levels" % mode)
			continue
		if not library.has_levels(mode):
			continue
		var differ: int = 0
		for i: int in size:
			if library.level_of(mode, library.deal_at(mode, i)) != levels[i]:
				differ += 1
		assert_eq(differ, 0, "%s: stored levels that are not the level tool's" % mode)
		for level: StringName in DealLibrary.LEVELS:
			assert_eq(library.level_size(mode, level), counts[level], "%s: %s" % [mode, level])


## Each stored line's length in moves, in library order: its characters divided by 3 (RULES
## 20.2.1). Read from the chunks' text, which is much quicker than parsing every line with
## DealLibrary.line(); the test checks the two agree on a sample.
func _moves(mode: StringName, size: int) -> PackedInt32Array:
	var moves: PackedInt32Array = PackedInt32Array()
	var chunk: int = 0
	while chunk * DealLibrary.CHUNK < size:
		var path: String = "res://data/deals/%s/lines_%03d.json" % [mode, chunk]
		var read: Dictionary = JsonFile.read(path, DealLibrary.LINES_MAX_BYTES)
		if read["status"] != &"ok" or typeof(read["data"]) != TYPE_DICTIONARY:
			return PackedInt32Array()
		var lines: Variant = (read["data"] as Dictionary).get("lines")
		if typeof(lines) != TYPE_ARRAY:
			return PackedInt32Array()
		for text: Variant in lines:
			@warning_ignore("integer_division")
			moves.append(String(text).length() / 3)
		chunk += 1
	return moves
