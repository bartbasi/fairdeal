# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## The level tools (ARCH 6.6, 13.1): the cuts of levels.gd's level_of(), merge.gd's format 2
## deals.json and node file, levels.gd, and verify.gd's level and node count checks. The
## tools run here on fixture folders under user://tests/solver/level_tools/, removed after
## each test.

const Helper: GDScript = preload("res://tests/solver/helper.gd")
const Common: GDScript = preload("res://tools/deals/common.gd")
const Limits: GDScript = preload("res://tools/deals/limits.gd")
const Merge: GDScript = preload("res://tools/deals/merge.gd")
const Levels: GDScript = preload("res://tools/deals/levels.gd")
const Verify: GDScript = preload("res://tools/deals/verify.gd")
const ROOT: String = "user://tests/solver/level_tools"
const WORK: String = "user://tests/solver/level_tools/work"
const OUT: String = "user://tests/solver/level_tools/deals"
const NODES: String = "user://tests/solver/level_tools/nodes"
const MERGE_MODE: StringName = &"tripeaks"
const COUNT: int = 8  # candidates in the merge's test records
const FILE: String = "shard_0_of_1.tsv"
const LEVELS_MODE: StringName = &"klondike_1"
## The letters the level fixture's node counts give (_write_levels_fixture()): six Easier
## and four Harder.
const PATTERN: String = "eehheheeeh"
const VERIFY_MODE: StringName = &"freecell"

var _shipped: DealLibrary = null


func before_each() -> void:
	Helper.remove_tree(ROOT)


func after_each() -> void:
	Helper.remove_tree(ROOT)


## The shipped library, read once per test.
func _library() -> DealLibrary:
	if _shipped == null:
		_shipped = DealLibrary.load_from()
	return _shipped


func _deals_file(mode: StringName) -> String:
	return OUT.path_join(String(mode)).path_join("deals.json")


func _text(path: String) -> String:
	return FileAccess.get_file_as_string(path)


# The cuts (RULES 20.2.3).


func test_level_of_at_each_cut() -> void:
	for moves: int in [1, 76, 192, 1095]:
		for mode: StringName in [Modes.KLONDIKE_1, Modes.KLONDIKE_3]:
			assert_eq(Levels.level_of(mode, 3 * moves, moves), DealLibrary.EASIER, "%s, %d moves" % [mode, moves])
			assert_eq(Levels.level_of(mode, 3 * moves + 1, moves), DealLibrary.HARDER, "%s, %d moves" % [mode, moves])
		for mode: StringName in [Modes.FREECELL, Modes.SPIDER_4]:
			assert_eq(Levels.level_of(mode, 4 * moves, moves), DealLibrary.EASIER, "%s, %d moves" % [mode, moves])
			assert_eq(Levels.level_of(mode, 4 * moves + 1, moves), DealLibrary.HARDER, "%s, %d moves" % [mode, moves])
		assert_eq(Levels.level_of(Modes.SPIDER_2, 10000, moves), DealLibrary.EASIER, "spider_2, %d moves" % moves)
		assert_eq(Levels.level_of(Modes.SPIDER_2, 10001, moves), DealLibrary.HARDER, "spider_2, %d moves" % moves)
		assert_eq(Levels.level_of(Modes.SPIDER_1, 15000, moves), DealLibrary.EASIER, "spider_1, %d moves" % moves)
		assert_eq(Levels.level_of(Modes.SPIDER_1, 15001, moves), DealLibrary.HARDER, "spider_1, %d moves" % moves)
		for nodes: int in [1, 3 * moves, 4 * moves + 1, 15001, 30000]:
			assert_eq(Levels.level_of(Modes.TRIPEAKS, nodes, moves), &"", "tripeaks has no split")
	assert_eq(Levels.level_of(&"pyramid", 1, 100), &"", "not a mode")


# merge.gd (ARCH 6.6 step 1).


## The records of the first COUNT TriPeaks candidates, as the generator writes them: a deal
## in the shipped library is proven with its stored line, any other is not sure. Each has a
## node count of its own, so the node file can be checked against them.
func _records() -> Array[Dictionary]:
	var library: DealLibrary = _library()
	var candidates: PackedInt32Array = Limits.candidates(MERGE_MODE, COUNT)
	var used: Array[Dictionary] = []
	for k: int in COUNT:
		var deal: int = candidates[k]
		var proven: bool = library.has(MERGE_MODE, deal)
		used.append({"k": k, "deal": deal, "outcome": "W" if proven else "U", "stopped": "" if proven else "nodes",
			"nodes": 1000 + 37 * k, "ms": 5, "line": Move.line_text(library.line(MERGE_MODE, deal)) if proven else "",
			"file": FILE})
	return used


## The records as the work file of one shard.
func _write_work(used: Array[Dictionary]) -> void:
	var text: String = ""
	for r: Dictionary in used:
		text += "%d\t%d\t%s\t%s\t%d\t%d\t%s\n" % [r["k"], r["deal"], r["outcome"], r["stopped"], r["nodes"], r["ms"], r["line"]]
	Helper.write_file(Common.shard_path(WORK, MERGE_MODE, 0, 1), text)


## The records the library keeps.
func _kept(used: Array[Dictionary]) -> Array[Dictionary]:
	var kept: Array[Dictionary] = []
	for r: Dictionary in used:
		if Merge.keeps(r):
			kept.append(r)
	return kept


func _merge(target: int) -> int:
	return Merge.run({"mode": String(MERGE_MODE), "target": str(target), "work": WORK, "out": OUT, "nodes": NODES})


func test_merge_writes_format_2_with_no_levels_and_a_node_file() -> void:
	var used: Array[Dictionary] = _records()
	var kept: Array[Dictionary] = _kept(used)
	assert_true(kept.size() >= 2, "at least two proven deals among the first %d candidates" % COUNT)
	_write_work(used)
	assert_eq(_merge(kept.size()), 0)
	var deals: PackedInt32Array = PackedInt32Array()
	var nodes: PackedInt32Array = PackedInt32Array()
	for r: Dictionary in kept:
		deals.append(r["deal"])
		nodes.append(r["nodes"])
	# TriPeaks has a daily list, so daily_count is the deal count.
	assert_eq(_text(_deals_file(MERGE_MODE)), Common.deals_text(MERGE_MODE, deals.size(), deals, ""))
	var fields: Dictionary = JsonFile.read(_deals_file(MERGE_MODE), DealLibrary.DEALS_MAX_BYTES)["data"]
	assert_eq(fields["format"], 2)
	assert_eq(fields["levels"], "")
	assert_eq(_text(Common.nodes_path(NODES, MERGE_MODE)), Common.nodes_text(MERGE_MODE, deals, nodes))
	var node_fields: Dictionary = JsonFile.read(Common.nodes_path(NODES, MERGE_MODE), Common.NODES_MAX_BYTES)["data"]
	var keys: Array = node_fields.keys()
	keys.sort()
	assert_eq(keys, ["deals", "format", "mode", "nodes"], "exactly the four keys")
	var library: DealLibrary = DealLibrary.load_from(OUT)
	assert_eq(library.size(MERGE_MODE), deals.size())
	assert_false(library.has_levels(MERGE_MODE))
	var read: Dictionary = Common.read_nodes(NODES, MERGE_MODE, library)
	assert_eq(read["problem"], "")
	assert_eq(read["nodes"], nodes, "the node file holds the kept records' counts, in library order")
	var chunk: Dictionary = JsonFile.read(OUT.path_join("tripeaks/lines_000.json"), DealLibrary.LINES_MAX_BYTES)["data"]
	assert_eq(chunk["format"], 1, "a lines chunk is still format 1")
	assert_eq(library.line(MERGE_MODE, deals[1]), Move.parse_line(kept[1]["line"]))


func test_a_kept_record_without_a_sound_node_count_stops_the_merge() -> void:
	for bad: int in [0, -5, Common.MAX_NODE_COUNT + 1]:
		Helper.remove_tree(ROOT)
		var used: Array[Dictionary] = _records()
		var kept: Array[Dictionary] = _kept(used)
		var k: int = kept[1]["k"]
		used[k]["nodes"] = bad
		_write_work(used)
		assert_eq(_merge(kept.size()), 1, "node count %d" % bad)
		assert_false(DirAccess.dir_exists_absolute(OUT), "node count %d: no library file is written" % bad)
		assert_false(DirAccess.dir_exists_absolute(NODES), "node count %d: no node file is written" % bad)
		var expected: String = "%s, the record of candidate %d (deal %d): its node count is not a whole number from 1 to %d" % [
			FILE, k, used[k]["deal"], Common.MAX_NODE_COUNT]
		assert_eq(Merge.check(MERGE_MODE, used), expected)


## 1 and the ceiling itself are sound counts, and a record the library does not keep needs
## no node count of any kind.
func test_node_counts_at_the_ends_of_the_range_are_kept() -> void:
	var used: Array[Dictionary] = _records()
	var kept: Array[Dictionary] = _kept(used)
	kept[0]["nodes"] = 1
	kept[1]["nodes"] = Common.MAX_NODE_COUNT
	for r: Dictionary in used:
		if not Merge.keeps(r):
			r["nodes"] = 0
	_write_work(used)
	assert_eq(_merge(kept.size()), 0)
	var read: Dictionary = Common.read_nodes(NODES, MERGE_MODE, DealLibrary.load_from(OUT))
	assert_eq(read["problem"], "")
	var nodes: PackedInt32Array = read["nodes"]
	assert_eq(nodes[0], 1)
	assert_eq(nodes[1], Common.MAX_NODE_COUNT)


# levels.gd (ARCH 6.6 step 2).


## A library of one mode in OUT, with its node file in NODES. Deal 1000 + i has a line of
## 10 + i moves (of the right form only: the level tool never plays a line) and the node
## count at the Klondike cut, 3 x moves, for an "e" in letters, or one more for an "h". Its
## deals.json has no levels. Returns the deals.json text.
func _write_levels_fixture(mode: StringName, letters: String) -> String:
	var deals: PackedInt32Array = PackedInt32Array()
	var nodes: PackedInt32Array = PackedInt32Array()
	var lines: Array = []
	for i: int in letters.length():
		var moves: int = 10 + i
		deals.append(1000 + i)
		nodes.append(3 * moves + (0 if letters[i] == "e" else 1))
		lines.append("001".repeat(moves))
	var text: String = Common.deals_text(mode, 0, deals, "")
	Helper.write_file(_deals_file(mode), text)
	Helper.write_file(OUT.path_join(String(mode)).path_join("lines_000.json"),
		JsonFile.to_text({"first": 0, "format": 1, "lines": lines, "mode": String(mode)}))
	Helper.write_file(Common.nodes_path(NODES, mode), Common.nodes_text(mode, deals, nodes))
	return text


func _levels(mode: StringName, choice: String) -> int:
	return Levels.run({"mode": String(mode), "levels": choice, "root": OUT, "nodes": NODES})


func test_levels_on_writes_the_letters_and_changes_nothing_else() -> void:
	var before: String = _write_levels_fixture(LEVELS_MODE, PATTERN)
	assert_eq(_levels(LEVELS_MODE, "on"), 0)
	var after: String = _text(_deals_file(LEVELS_MODE))
	assert_ne(after, before)
	assert_eq(after, before.replace("\"levels\":\"\"", "\"levels\":\"%s\"" % PATTERN), "only levels changes")
	var library: DealLibrary = DealLibrary.load_from(OUT)
	assert_true(library.has_levels(LEVELS_MODE))
	for i: int in PATTERN.length():
		var expected: StringName = DealLibrary.EASIER if PATTERN[i] == "e" else DealLibrary.HARDER
		assert_eq(library.level_of(LEVELS_MODE, 1000 + i), expected, "deal %d" % (1000 + i))
	assert_eq(_levels(LEVELS_MODE, "on"), 0, "a second run")
	assert_eq(_text(_deals_file(LEVELS_MODE)), after, "a second run writes the same text")


func test_levels_off_writes_no_levels() -> void:
	var before: String = _write_levels_fixture(LEVELS_MODE, PATTERN)
	assert_eq(_levels(LEVELS_MODE, "on"), 0)
	assert_true(DealLibrary.load_from(OUT).has_levels(LEVELS_MODE))
	assert_eq(_levels(LEVELS_MODE, "off"), 0)
	assert_eq(_text(_deals_file(LEVELS_MODE)), before, "back to no levels, nothing else changed")
	assert_false(DealLibrary.load_from(OUT).has_levels(LEVELS_MODE))


## RULES 20.2.5 and 20.10.5: the tool never writes levels that break the floor; it writes
## "" instead.
func test_levels_on_writes_no_levels_with_a_level_under_the_floor() -> void:
	_write_levels_fixture(LEVELS_MODE, "eeeeeeeeeh")
	assert_eq(_levels(LEVELS_MODE, "on"), 0)
	assert_true(DealLibrary.load_from(OUT).has_levels(LEVELS_MODE), "one Harder of ten is exactly the floor")
	for letters: String in ["eeeeeeeeeeh", "hhhhhhhhhhe", "eeeeeeeeee", "hhhhhhhhhh"]:
		Helper.remove_tree(ROOT)
		var before: String = _write_levels_fixture(LEVELS_MODE, letters)
		assert_eq(_levels(LEVELS_MODE, "on"), 0, letters)
		assert_eq(_text(_deals_file(LEVELS_MODE)), before, letters + ": no levels")
		assert_false(DealLibrary.load_from(OUT).has_levels(LEVELS_MODE), letters)


func test_a_mode_with_no_split_gets_no_levels() -> void:
	var before: String = _write_levels_fixture(Modes.TRIPEAKS, PATTERN)
	assert_eq(_levels(Modes.TRIPEAKS, "on"), 0)
	assert_eq(_text(_deals_file(Modes.TRIPEAKS)), before)
	assert_false(DealLibrary.load_from(OUT).has_levels(Modes.TRIPEAKS))


## A node file that does not match the library stops the tool with a nonzero exit code and
## leaves deals.json as it was (ARCH 6.6, RULES 20.2.7).
func test_a_node_file_that_does_not_match_stops_the_level_tool() -> void:
	var deals: Array = []
	var nodes: Array = []
	for i: int in PATTERN.length():
		deals.append(1000 + i)
		nodes.append(3 * (10 + i))
	var swapped: Array = deals.duplicate()
	swapped[0] = deals[1]
	swapped[1] = deals[0]
	var changed: Array = deals.duplicate()
	changed[3] = 4417
	var zero: Array = nodes.duplicate()
	zero[2] = 0
	var past: Array = nodes.duplicate()
	past[2] = Common.MAX_NODE_COUNT + 1
	var text_count: Array = nodes.duplicate()
	text_count[2] = "36"
	var cases: Array = [
		["deals in another order", {"format": 1, "mode": "klondike_1", "deals": swapped, "nodes": nodes}],
		["another deal", {"format": 1, "mode": "klondike_1", "deals": changed, "nodes": nodes}],
		["a deal short", {"format": 1, "mode": "klondike_1", "deals": deals.slice(0, 9), "nodes": nodes.slice(0, 9)}],
		["a missing count", {"format": 1, "mode": "klondike_1", "deals": deals, "nodes": nodes.slice(0, 9)}],
		["a count of 0", {"format": 1, "mode": "klondike_1", "deals": deals, "nodes": zero}],
		["a count past 10^9", {"format": 1, "mode": "klondike_1", "deals": deals, "nodes": past}],
		["a count as text", {"format": 1, "mode": "klondike_1", "deals": deals, "nodes": text_count}],
		["an extra key", {"format": 1, "mode": "klondike_1", "deals": deals, "nodes": nodes, "levels": "eh"}],
		["a missing key", {"mode": "klondike_1", "deals": deals, "nodes": nodes}],
		["the wrong mode", {"format": 1, "mode": "klondike_3", "deals": deals, "nodes": nodes}],
		["format 2", {"format": 2, "mode": "klondike_1", "deals": deals, "nodes": nodes}],
	]
	for case: Array in cases:
		Helper.remove_tree(ROOT)
		var before: String = _write_levels_fixture(LEVELS_MODE, PATTERN)
		Helper.write_file(Common.nodes_path(NODES, LEVELS_MODE), JSON.stringify(case[1]))
		assert_eq(_levels(LEVELS_MODE, "on"), 1, case[0])
		assert_eq(_text(_deals_file(LEVELS_MODE)), before, "%s: deals.json is unchanged" % case[0])
	Helper.remove_tree(ROOT)
	var unchanged: String = _write_levels_fixture(LEVELS_MODE, PATTERN)
	DirAccess.remove_absolute(Common.nodes_path(NODES, LEVELS_MODE))
	assert_eq(_levels(LEVELS_MODE, "on"), 1, "no node file")
	assert_eq(_levels(LEVELS_MODE, "off"), 1, "no node file, even to turn levels off")
	assert_eq(_text(_deals_file(LEVELS_MODE)), unchanged, "no node file: deals.json is unchanged")


func test_a_damaged_deals_file_stops_the_level_tool() -> void:
	_write_levels_fixture(LEVELS_MODE, PATTERN)
	var deals: PackedInt32Array = PackedInt32Array()
	for i: int in PATTERN.length():
		deals.append(1000 + i)
	var damaged: String = Common.deals_text(LEVELS_MODE, 0, deals, "x".repeat(PATTERN.length()))
	Helper.write_file(_deals_file(LEVELS_MODE), damaged)
	assert_eq(_levels(LEVELS_MODE, "off"), 1)
	assert_eq(_text(_deals_file(LEVELS_MODE)), damaged, "unchanged")


func test_the_level_tool_needs_a_mode_and_on_or_off() -> void:
	var before: String = _write_levels_fixture(LEVELS_MODE, PATTERN)
	assert_eq(Levels.run({"mode": "klondike_1", "root": OUT, "nodes": NODES}), 2, "no --levels")
	for choice: String in ["", "yes", "ON", "true"]:
		assert_eq(Levels.run({"mode": "klondike_1", "levels": choice, "root": OUT, "nodes": NODES}), 2, "--levels=" + choice)
	assert_eq(Levels.run({"levels": "on", "root": OUT, "nodes": NODES}), 2, "no --mode")
	assert_eq(Levels.run({"mode": "pyramid", "levels": "on", "root": OUT, "nodes": NODES}), 2, "not a mode")
	assert_eq(_text(_deals_file(LEVELS_MODE)), before, "nothing was written")


# verify.gd (ARCH 6.6).


## A library of VERIFY_MODE in OUT, with its node file in NODES: the first five Easier and
## the first five Harder deals of the shipped library by the level tool's cut, with their
## stored lines and recorded node counts. The one with the fewest nodes comes first, so a
## fresh solve of entry 0 is quick. Returns {"deals", "nodes", "letters"}, or {} when the
## shipped library does not give them.
func _write_verify_fixture(with_levels: bool) -> Dictionary:
	var shipped: DealLibrary = _library()
	var recorded: PackedInt32Array = Common.read_nodes(Common.NODES_ROOT, VERIFY_MODE, shipped)["nodes"]
	var picked: Array[Dictionary] = []
	var counts: Dictionary = {"e": 0, "h": 0}
	var i: int = 0
	while picked.size() < 10 and i < recorded.size():
		var deal: int = shipped.deal_at(VERIFY_MODE, i)
		var line: PackedInt32Array = shipped.line(VERIFY_MODE, deal)
		var letter: String = "e" if Levels.level_of(VERIFY_MODE, recorded[i], line.size()) == DealLibrary.EASIER else "h"
		if int(counts[letter]) < 5:
			picked.append({"deal": deal, "nodes": recorded[i], "line": Move.line_text(line), "letter": letter})
			counts[letter] = int(counts[letter]) + 1
		i += 1
	if picked.size() < 10:
		fail("the shipped %s library and node file give five deals of each level" % VERIFY_MODE)
		return {}
	var first: int = 0
	for j: int in picked.size():
		if int(picked[j]["nodes"]) < int(picked[first]["nodes"]):
			first = j
	var swap: Dictionary = picked[0]
	picked[0] = picked[first]
	picked[first] = swap
	var deals: PackedInt32Array = PackedInt32Array()
	var nodes: PackedInt32Array = PackedInt32Array()
	var lines: Array = []
	var letters: String = ""
	for p: Dictionary in picked:
		deals.append(p["deal"])
		nodes.append(p["nodes"])
		lines.append(p["line"])
		letters += String(p["letter"])
	Helper.write_file(_deals_file(VERIFY_MODE), Common.deals_text(VERIFY_MODE, 0, deals, letters if with_levels else ""))
	Helper.write_file(OUT.path_join(String(VERIFY_MODE)).path_join("lines_000.json"),
		JsonFile.to_text({"first": 0, "format": 1, "lines": lines, "mode": String(VERIFY_MODE)}))
	Helper.write_file(Common.nodes_path(NODES, VERIFY_MODE), Common.nodes_text(VERIFY_MODE, deals, nodes))
	return {"deals": deals, "nodes": nodes, "letters": letters}


func _verify(resolve: int) -> int:
	return Verify.run({"root": OUT, "nodes": NODES, "mode": String(VERIFY_MODE), "resolve": str(resolve)})


func test_verify_passes_a_sound_library_with_levels() -> void:
	var fixture: Dictionary = _write_verify_fixture(true)
	if fixture.is_empty():
		return
	assert_true(DealLibrary.load_from(OUT).has_levels(VERIFY_MODE))
	assert_eq(_verify(0), 0)


func test_verify_fails_a_stored_level_that_disagrees_with_the_node_file() -> void:
	var fixture: Dictionary = _write_verify_fixture(true)
	if fixture.is_empty():
		return
	var letters: String = fixture["letters"]
	var k: int = letters.find("e")
	var flipped: String = letters.substr(0, k) + "h" + letters.substr(k + 1)  # 4 and 6: both pass the floor
	Helper.write_file(_deals_file(VERIFY_MODE), Common.deals_text(VERIFY_MODE, 0, fixture["deals"], flipped))
	assert_true(DealLibrary.load_from(OUT).has_levels(VERIFY_MODE), "the changed file still loads")
	assert_eq(_verify(0), 1)


## With no levels the letters are not checked, but the node file still is.
func test_verify_checks_the_node_file_in_a_mode_without_levels() -> void:
	var fixture: Dictionary = _write_verify_fixture(false)
	if fixture.is_empty():
		return
	assert_false(DealLibrary.load_from(OUT).has_levels(VERIFY_MODE))
	assert_eq(_verify(0), 0, "a sound node file")
	var deals: PackedInt32Array = fixture["deals"]
	var nodes: PackedInt32Array = fixture["nodes"]
	Helper.write_file(Common.nodes_path(NODES, VERIFY_MODE), Common.nodes_text(VERIFY_MODE, deals.slice(1), nodes.slice(1)))
	assert_eq(_verify(0), 1, "a node file of another deal list")
	DirAccess.remove_absolute(Common.nodes_path(NODES, VERIFY_MODE))
	assert_eq(_verify(0), 1, "no node file")


## With --resolve the fresh solve's node count must equal the recorded one exactly (ARCH
## 6.6). Entry 0 is the deal solved afresh. Its count moved by one, away from the cut so
## its level stays the same, passes without --resolve and fails with it.
func test_resolve_compares_the_fresh_node_count() -> void:
	var fixture: Dictionary = _write_verify_fixture(true)
	if fixture.is_empty():
		return
	assert_eq(_verify(1), 0, "the recorded count")
	var deals: PackedInt32Array = fixture["deals"]
	var nodes: PackedInt32Array = fixture["nodes"]
	var letters: String = fixture["letters"]
	nodes[0] += -1 if letters[0] == "e" else 1
	Helper.write_file(Common.nodes_path(NODES, VERIFY_MODE), Common.nodes_text(VERIFY_MODE, deals, nodes))
	assert_eq(_verify(0), 0, "the level still agrees, so the replay pass is clean")
	assert_eq(_verify(1), 1, "a count one off fails the fresh solve")
