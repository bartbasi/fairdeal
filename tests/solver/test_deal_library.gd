# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## DealLibrary reads the library safely (ARCH 6.4): every damaged deals.json or lines
## chunk is refused, and a sound one is read exactly. Test libraries are written under
## user://tests/solver/ and removed after each test.

const ROOT: String = "user://tests/solver/library"
const VALID_LINE: String = "001"  # any line of the right form: the reader checks form only


func before_each() -> void:
	_remove_tree(ROOT)
	for mode: StringName in Modes.ALL:
		_write_deals(mode, [11, 22, 33], 2 if Daily.MODES.has(mode) else 0)


func after_each() -> void:
	_remove_tree(ROOT)


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _write_bytes(path: String, bytes: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _deals_path(mode: StringName) -> String:
	return ROOT.path_join(String(mode)).path_join("deals.json")


func _write_deals(mode: StringName, deals: Array, daily: int) -> void:
	_write(_deals_path(mode), JSON.stringify({"format": 2, "mode": String(mode), "daily_count": daily, "deals": deals, "levels": ""}))


func _write_lines(mode: StringName, chunk: int, first: int, lines: Array) -> void:
	var path: String = ROOT.path_join(String(mode)).path_join("lines_%03d.json" % chunk)
	_write(path, JSON.stringify({"format": 1, "mode": String(mode), "first": first, "lines": lines}))


func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for sub: String in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(sub))
	for name: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(name))
	DirAccess.remove_absolute(path)


## Loads the test root and checks that exactly the given mode has one problem and no
## library, and every other mode is intact.
func _refused(mode: StringName, why: String) -> void:
	var library: DealLibrary = DealLibrary.load_from(ROOT)
	assert_eq(library.problems.size(), 1, why + ": one problem: " + str(library.problems))
	if library.problems.size() > 0:
		assert_true(library.problems[0].begins_with(String(mode) + "/deals.json: "), why + ": " + library.problems[0])
	assert_eq(library.size(mode), 0, why + ": the mode has no library")
	assert_false(library.has(mode, 11), why)
	assert_eq(library.deal_at(mode, 0), -1, why)
	for other: StringName in Modes.ALL:
		if other != mode:
			assert_eq(library.size(other), 3, why + ": %s is intact" % other)


# The shipped library.


func test_the_shipped_library_loads_with_no_problems() -> void:
	var library: DealLibrary = DealLibrary.load_from()
	assert_eq(library.problems, PackedStringArray())
	for mode: StringName in Modes.ALL:
		assert_true(library.size(mode) >= 100, "%s has at least 100 deals" % mode)
		var daily: int = library.daily_count(mode)
		if Daily.MODES.has(mode):
			assert_true(daily > 0 and daily <= library.size(mode), "%s has a daily list" % mode)
		else:
			assert_eq(daily, 0, "%s has no daily list" % mode)


## data/deals/ holds the seven mode folders and nothing else, and each holds exactly its
## deals.json and the lines chunks its deal count needs (ARCH 6.5, security review N3). The
## export ships everything under data/, so a leftover .tmp, any other file or a subfolder
## would ship. Godot makes no .uid or .import file for these .json files (checked with a
## full import on 2026-11-17), so those are refused too. Hidden files count.
func test_the_library_folder_holds_only_library_files() -> void:
	var root: String = "res://data/deals"
	var modes: PackedStringArray = PackedStringArray()
	for mode: StringName in Modes.ALL:
		modes.append(String(mode))
	modes.sort()
	assert_eq(_names(root, true), modes, "the folders in data/deals/")
	assert_eq(_names(root, false), PackedStringArray(), "the files directly in data/deals/")
	var library: DealLibrary = DealLibrary.load_from()
	for mode: StringName in Modes.ALL:
		var folder: String = root.path_join(String(mode))
		var expected: PackedStringArray = PackedStringArray(["deals.json"])
		var chunk: int = 0
		while chunk * DealLibrary.CHUNK < library.size(mode):
			expected.append("lines_%03d.json" % chunk)
			chunk += 1
		expected.sort()
		assert_true(chunk > 0, "%s has a library" % mode)
		assert_eq(_names(folder, false), expected, "the files in data/deals/%s/" % mode)
		assert_eq(_names(folder, true), PackedStringArray(), "the folders in data/deals/%s/" % mode)


## The sorted names in a folder, hidden ones included: its folders when folders is true,
## else its files.
func _names(path: String, folders: bool) -> PackedStringArray:
	var dir: DirAccess = DirAccess.open(path)
	if dir == null:
		fail("cannot open " + path)
		return PackedStringArray()
	dir.include_hidden = true
	var names: PackedStringArray = dir.get_directories() if folders else dir.get_files()
	names.sort()
	return names


## A fixed sample of 20 stored lines per mode plays from the deal to a win through Rules
## (tools/deals/verify.gd checks every line).
func test_a_sample_of_shipped_lines_replays_to_a_win() -> void:
	var library: DealLibrary = DealLibrary.load_from()
	for mode: StringName in Modes.ALL:
		var size: int = library.size(mode)
		for j: int in 20:
			@warning_ignore("integer_division")
			var deal: int = library.deal_at(mode, j * size / 20)
			if deal < 0:
				fail("%s has no library" % mode)
				break
			var line: PackedInt32Array = library.line(mode, deal)
			assert_false(line.is_empty(), "%s deal %d has a line" % [mode, deal])
			assert_true(Solver.wins(Deal.layout(mode, deal), line), "%s deal %d wins" % [mode, deal])


# A sound test library.


func test_a_sound_library_is_read_exactly() -> void:
	var library: DealLibrary = DealLibrary.load_from(ROOT)
	assert_eq(library.problems, PackedStringArray())
	assert_eq(library.size(Modes.SPIDER_4), 3)
	assert_eq(library.deal_at(Modes.SPIDER_4, 0), 11)
	assert_eq(library.deal_at(Modes.SPIDER_4, 2), 33)
	assert_eq(library.deal_at(Modes.SPIDER_4, 3), 11, "the index is taken mod the size")
	assert_eq(library.deal_at(Modes.SPIDER_4, -1), 33)
	assert_true(library.has(Modes.SPIDER_4, 22))
	assert_false(library.has(Modes.SPIDER_4, 44))
	assert_eq(library.daily_count(Modes.TRIPEAKS), 2)
	assert_eq(library.daily_count(Modes.SPIDER_4), 0)


func test_the_daily_deal_follows_the_date() -> void:
	var library: DealLibrary = DealLibrary.load_from(ROOT)
	# 2026-11-08 is day 311; 311 mod 2 is 1, the second entry.
	assert_eq(library.daily_deal(Modes.TRIPEAKS, "2026-11-08"), 22)
	assert_eq(library.daily_deal(Modes.TRIPEAKS, "2026-01-01"), 11)
	assert_eq(library.daily_deal(Modes.TRIPEAKS, "2025-12-31"), 22, "day -1 wraps to the end")
	assert_eq(library.daily_deal(Modes.SPIDER_4, "2026-11-08"), -1, "not a daily mode")
	assert_eq(library.daily_deal(Modes.TRIPEAKS, "2026-02-30"), -1, "not a date")
	assert_eq(library.daily_deal(Modes.TRIPEAKS, "yesterday"), -1, "not a date key")


func test_a_mode_without_a_library_answers_safely() -> void:
	DirAccess.remove_absolute(_deals_path(Modes.FREECELL))
	var library: DealLibrary = DealLibrary.load_from(ROOT)
	assert_eq(library.size(Modes.FREECELL), 0)
	assert_eq(library.deal_at(Modes.FREECELL, 5), -1)
	assert_false(library.has(Modes.FREECELL, 11))
	assert_eq(library.daily_count(Modes.FREECELL), 0)
	assert_eq(library.daily_deal(Modes.FREECELL, "2026-11-08"), -1)
	assert_eq(library.line(Modes.FREECELL, 11), PackedInt32Array())


# Damaged deals.json files.


func test_a_missing_deals_file_is_a_problem() -> void:
	DirAccess.remove_absolute(_deals_path(Modes.SPIDER_2))
	_refused(Modes.SPIDER_2, "missing")


func test_wrong_keys_are_refused() -> void:
	_write(_deals_path(Modes.SPIDER_2), JSON.stringify({"format": 2, "mode": "spider_2", "daily_count": 0, "deals": [1], "levels": "", "extra": 1}))
	_refused(Modes.SPIDER_2, "an extra key")
	_write(_deals_path(Modes.SPIDER_2), JSON.stringify({"format": 2, "mode": "spider_2", "deals": [1], "levels": ""}))
	_refused(Modes.SPIDER_2, "a missing key")
	_write(_deals_path(Modes.SPIDER_2), JSON.stringify({"mode": "spider_2", "daily_count": 0, "deals": [1], "levels": ""}))
	_refused(Modes.SPIDER_2, "no format key")


## A format 1 file (round C and before: no levels key) is the format problem, not the
## wrong keys problem (ARCH 6.4).
func test_a_wrong_format_or_mode_is_refused() -> void:
	_write(_deals_path(Modes.FREECELL), JSON.stringify({"format": 1, "mode": "freecell", "daily_count": 0, "deals": [1]}))
	_refused(Modes.FREECELL, "format 1")
	assert_eq(DealLibrary.load_from(ROOT).problems, PackedStringArray(["freecell/deals.json: format: not 2"]))
	_write(_deals_path(Modes.FREECELL), JSON.stringify({"format": 3, "mode": "freecell", "daily_count": 0, "deals": [1], "levels": ""}))
	_refused(Modes.FREECELL, "format 3")
	_write(_deals_path(Modes.FREECELL), JSON.stringify({"format": 2, "mode": "spider_4", "daily_count": 0, "deals": [1], "levels": ""}))
	_refused(Modes.FREECELL, "the mode of another folder")
	_write(_deals_path(Modes.FREECELL), JSON.stringify({"format": "2", "mode": "freecell", "daily_count": 0, "deals": [1], "levels": ""}))
	_refused(Modes.FREECELL, "format as text")


func test_bad_deal_lists_are_refused() -> void:
	var bad: Array = [[], [0], [1000000], [-5], [1.5], ["12"], [12, 12], [true], [null], [[1]], [1e300]]
	for deals: Array in bad:
		_write_deals(Modes.KLONDIKE_3, deals, 0)
		_refused(Modes.KLONDIKE_3, "deals " + JSON.stringify(deals))
	_write(_deals_path(Modes.KLONDIKE_3), JSON.stringify({"format": 2, "mode": "klondike_3", "daily_count": 0, "deals": {"a": 1}, "levels": ""}))
	_refused(Modes.KLONDIKE_3, "deals as an object")


func test_a_deal_list_over_the_ceiling_is_refused() -> void:
	var deals: Array = []
	for i: int in DealLibrary.MAX_DEALS + 1:
		deals.append(i + 1)
	_write_deals(Modes.TRIPEAKS, deals, 0)
	_refused(Modes.TRIPEAKS, "100,001 deals")


func test_a_bad_daily_count_is_refused() -> void:
	for daily: Variant in [4, -1, 1.5, "1"]:
		_write(_deals_path(Modes.TRIPEAKS), JSON.stringify({"format": 2, "mode": "tripeaks", "daily_count": daily, "deals": [1, 2, 3], "levels": ""}))
		_refused(Modes.TRIPEAKS, "daily_count " + str(daily))


func test_files_that_are_not_plain_json_are_refused() -> void:
	_write(_deals_path(Modes.SPIDER_1), "{\"format\": 1,")
	_refused(Modes.SPIDER_1, "cut short")
	_write(_deals_path(Modes.SPIDER_1), "[1, 2, 3]")
	_refused(Modes.SPIDER_1, "an array, not an object")
	_write(_deals_path(Modes.SPIDER_1), "")
	_refused(Modes.SPIDER_1, "empty")
	var text: PackedByteArray = JSON.stringify({"format": 2, "mode": "spider_1", "daily_count": 0, "deals": [1], "levels": ""}).to_ascii_buffer()
	var with_nul: PackedByteArray = text.duplicate()
	with_nul.append(0)
	_write_bytes(_deals_path(Modes.SPIDER_1), with_nul)
	_refused(Modes.SPIDER_1, "a NUL byte")
	var high: PackedByteArray = text.duplicate()
	high[high.size() - 2] = 0xE9
	_write_bytes(_deals_path(Modes.SPIDER_1), high)
	_refused(Modes.SPIDER_1, "a byte of 0x80 or above")


func test_a_deals_file_over_its_size_cap_is_refused() -> void:
	var padding: String = " ".repeat(DealLibrary.DEALS_MAX_BYTES)
	_write(_deals_path(Modes.SPIDER_1), JSON.stringify({"format": 2, "mode": "spider_1", "daily_count": 0, "deals": [1], "levels": ""}) + padding)
	_refused(Modes.SPIDER_1, "over 1 MB")


func test_deeply_nested_json_is_refused() -> void:
	_write(_deals_path(Modes.SPIDER_1), "[".repeat(100000) + "]".repeat(100000))
	_refused(Modes.SPIDER_1, "nested past the parser's limit")


# Lines chunks.


func test_a_sound_chunk_gives_the_line() -> void:
	_write_lines(Modes.FREECELL, 0, 0, ["8f1", "9e2", "a42"])
	var library: DealLibrary = DealLibrary.load_from(ROOT)
	assert_eq(library.line(Modes.FREECELL, 22), Move.parse_line("9e2"))
	assert_eq(library.line(Modes.FREECELL, 33), Move.parse_line("a42"))
	assert_eq(library.line(Modes.FREECELL, 44), PackedInt32Array(), "not in the library")


func test_damaged_chunks_give_no_line() -> void:
	var bad_chunks: Array = [
		{"format": 1, "mode": "freecell", "first": 250, "lines": ["001", "001", "001"]},
		{"format": 1, "mode": "freecell", "first": 0, "lines": ["001", "001"]},
		{"format": 1, "mode": "freecell", "first": 0, "lines": ["001", "001", "001", "001"]},
		{"format": 1, "mode": "spider_4", "first": 0, "lines": ["001", "001", "001"]},
		{"format": 2, "mode": "freecell", "first": 0, "lines": ["001", "001", "001"]},
		{"format": 1, "mode": "freecell", "first": 0, "lines": ["001", "000", "001"]},
		{"format": 1, "mode": "freecell", "first": 0, "lines": ["001", "0011", "001"]},
		{"format": 1, "mode": "freecell", "first": 0, "lines": ["001", "0A1", "001"]},
		{"format": 1, "mode": "freecell", "first": 0, "lines": ["001", "", "001"]},
		{"format": 1, "mode": "freecell", "first": 0, "lines": ["001", 1, "001"]},
		{"format": 1, "mode": "freecell", "first": 0, "lines": ["001", "001".repeat(DealLibrary.MAX_LINE_MOVES + 1), "001"]},
		{"format": 1, "mode": "freecell", "first": 0, "lines": ["001", "001", "001"], "extra": 0},
		{"format": 1, "mode": "freecell", "first": 0, "lines": "001001001"},
	]
	for chunk: Dictionary in bad_chunks:
		var path: String = ROOT.path_join("freecell").path_join("lines_000.json")
		_write(path, JSON.stringify(chunk))
		var library: DealLibrary = DealLibrary.load_from(ROOT)
		assert_eq(library.line(Modes.FREECELL, 22), PackedInt32Array(), "refused: " + JSON.stringify(chunk).left(120))
	DirAccess.remove_absolute(ROOT.path_join("freecell").path_join("lines_000.json"))
	var library: DealLibrary = DealLibrary.load_from(ROOT)
	assert_eq(library.line(Modes.FREECELL, 22), PackedInt32Array(), "a missing chunk")
	assert_eq(library.problems, PackedStringArray(), "a bad chunk is not a launch problem")


## Godot's JSON parser lets a raw newline into a string, and a newline is not a move, so a
## line ending in one makes the whole chunk unreadable, like any other bad line (ARCH 6.2).
## A plain $ in the line's form would let it pass, since $ also matches before a final
## newline.
func test_a_line_ending_in_a_newline_makes_the_chunk_unreadable() -> void:
	var path: String = ROOT.path_join("freecell").path_join("lines_000.json")
	_write(path, "{\"first\":0,\"format\":1,\"lines\":[\"8f1\",\"9e2\n\",\"a42\"],\"mode\":\"freecell\"}")
	assert_eq(JsonFile.read(path, DealLibrary.LINES_MAX_BYTES)["status"], &"ok", "the file itself passes the reader")
	var library: DealLibrary = DealLibrary.load_from(ROOT)
	assert_eq(library.line(Modes.FREECELL, 11), PackedInt32Array(), "a sound line of that chunk")
	assert_eq(library.line(Modes.FREECELL, 22), PackedInt32Array(), "the line with the newline")
