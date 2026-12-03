# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## The deal tools' own checks (ARCH 6.5). merge.gd refuses a record that is not about its
## candidate's deal, repeats a deal, or keeps a line that does not win (security review L6).
## Common.write_text() leaves no .tmp behind when it fails (N3). Files are written under
## user://tests/solver/tools/ and removed after each test.

const Common: GDScript = preload("res://tools/deals/common.gd")
const Limits: GDScript = preload("res://tools/deals/limits.gd")
const Merge: GDScript = preload("res://tools/deals/merge.gd")
const ROOT: String = "user://tests/solver/tools"
const MODE: StringName = &"tripeaks"
const COUNT: int = 8  # candidates in the test records
const FILE: String = "shard_0_of_1.tsv"

var _library: DealLibrary = null


func before_each() -> void:
	_remove_tree(ROOT)


func after_each() -> void:
	_remove_tree(ROOT)


func _remove_tree(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for sub: String in DirAccess.get_directories_at(path):
		_remove_tree(path.path_join(sub))
	for name: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(name))
	DirAccess.remove_absolute(path)


## The shipped library, read once per test.
func _shipped() -> DealLibrary:
	if _library == null:
		_library = DealLibrary.load_from()
	return _library


## The records of the first COUNT TriPeaks candidates, as the generator writes them: a
## deal in the shipped library is proven with its stored line, any other is not sure.
func _records() -> Array[Dictionary]:
	var library: DealLibrary = _shipped()
	var candidates: PackedInt32Array = Limits.candidates(MODE, COUNT)
	var used: Array[Dictionary] = []
	for k: int in COUNT:
		var deal: int = candidates[k]
		var proven: bool = library.has(MODE, deal)
		used.append({"k": k, "deal": deal, "outcome": "W" if proven else "U", "stopped": "" if proven else "nodes",
			"nodes": 1, "ms": 1, "line": Move.line_text(library.line(MODE, deal)) if proven else "", "file": FILE})
	return used


## The indexes of the records the library keeps.
func _kept(used: Array[Dictionary]) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	for k: int in used.size():
		if Merge.keeps(used[k]):
			result.append(k)
	return result


## A deal number that none of the test records hold: the next candidate's.
func _other_deal() -> int:
	return Limits.candidates(MODE, COUNT + 1)[COUNT]


func _assert_refused(used: Array[Dictionary], k: int, why: String) -> void:
	var problem: String = Merge.check(MODE, used)
	var expected: String = "%s, the record of candidate %d (deal %d): %s" % [FILE, k, used[k]["deal"], why]
	assert_eq(problem, expected)


# merge.gd's check (security review L6).


func test_records_as_the_generator_writes_them_pass() -> void:
	var used: Array[Dictionary] = _records()
	assert_true(_kept(used).size() >= 2, "at least two proven deals among the first %d candidates" % COUNT)
	assert_eq(Merge.check(MODE, used), "")


func test_a_kept_record_of_another_deal_is_refused() -> void:
	var used: Array[Dictionary] = _records()
	var k: int = _kept(used)[1]
	var right: int = used[k]["deal"]
	used[k]["deal"] = _other_deal()
	_assert_refused(used, k, "candidate %d is deal %d" % [k, right])


func test_an_unproven_record_of_another_deal_is_refused_too() -> void:
	var used: Array[Dictionary] = _records()
	var k: int = COUNT - 1
	var right: int = used[k]["deal"]
	used[k]["outcome"] = "U"
	used[k]["stopped"] = "nodes"
	used[k]["line"] = ""
	used[k]["deal"] = _other_deal()
	_assert_refused(used, k, "candidate %d is deal %d" % [k, right])


func test_a_repeated_deal_is_refused() -> void:
	var used: Array[Dictionary] = _records()
	var kept: PackedInt32Array = _kept(used)
	used[kept[1]]["deal"] = used[kept[0]]["deal"]
	_assert_refused(used, kept[1], "the same deal as candidate %d" % kept[0])


func test_a_deal_number_out_of_range_is_refused() -> void:
	for deal: int in [0, -3, Deal.MAX + 1]:
		var used: Array[Dictionary] = _records()
		used[2]["deal"] = deal
		_assert_refused(used, 2, "the deal is not a deal number")


func test_a_kept_line_that_does_not_win_is_refused() -> void:
	var base: Array[Dictionary] = _records()
	var k: int = _kept(base)[0]
	var line: PackedInt32Array = _shipped().line(MODE, base[k]["deal"])
	var short: PackedInt32Array = line.slice(0, line.size() - 1)
	var longer: PackedInt32Array = line.duplicate()
	longer.append(line[line.size() - 1])
	var other: String = base[_kept(base)[1]]["line"]
	for text: String in [Move.line_text(short), Move.line_text(longer), other, "zz", ""]:
		var used: Array[Dictionary] = _records()
		used[k]["line"] = text
		_assert_refused(used, k, "its line does not play from the deal to a win")


# Common.write_text() (security review N3).


func test_write_text_writes_and_replaces_a_file() -> void:
	var path: String = ROOT.path_join("deals.json")
	assert_true(Common.write_text(path, "first"))
	assert_true(Common.write_text(path, "second"))
	assert_eq(FileAccess.get_file_as_string(path), "second")
	assert_false(FileAccess.file_exists(path + ".tmp"), "no .tmp is left")


## A folder with a file in it where the file should go makes the rename fail.
func test_write_text_removes_its_tmp_when_the_rename_fails() -> void:
	var path: String = ROOT.path_join("lines_000.json")
	DirAccess.make_dir_recursive_absolute(path)
	var file: FileAccess = FileAccess.open(path.path_join("in_the_way.txt"), FileAccess.WRITE)
	file.store_string("x")
	file.close()
	assert_false(Common.write_text(path, "lines"), "the write fails")
	assert_false(FileAccess.file_exists(path + ".tmp"), "no .tmp is left")
	assert_eq(DirAccess.get_files_at(ROOT), PackedStringArray(), "nothing new beside the folder")
