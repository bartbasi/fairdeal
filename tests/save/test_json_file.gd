# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## JsonFile (ARCH 7.2, 7.3, 7.8): reading, hostile files, atomic writes and their recovery
## files. Everything happens in a folder under user://tests/save/ removed after each test.

const DIR: String = "user://tests/save/json"


func before_each() -> void:
	_clean()
	DirAccess.make_dir_recursive_absolute(DIR)


func after_each() -> void:
	_clean()


func _clean() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for sub: String in DirAccess.get_directories_at(DIR):
		for inner: String in DirAccess.get_files_at(DIR.path_join(sub)):
			DirAccess.remove_absolute(DIR.path_join(sub).path_join(inner))
		DirAccess.remove_absolute(DIR.path_join(sub))
	for file_name: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(file_name))
	DirAccess.remove_absolute(DIR)


func _write_raw(file_name: String, bytes: PackedByteArray) -> String:
	var path: String = DIR.path_join(file_name)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	return path


func _write_text(file_name: String, text: String) -> String:
	return _write_raw(file_name, text.to_ascii_buffer())


# Reading


func test_a_missing_file() -> void:
	var r: Dictionary = JsonFile.read(DIR.path_join("none.json"), 1000)
	assert_eq(r["status"], &"missing")
	assert_eq(JsonFile.probe(DIR.path_join("none.json")), &"missing")


func test_a_good_file_comes_back_through_the_parser() -> void:
	var path: String = _write_text("a.json", "{\"format\": 1, \"list\": [1, 2, 3], \"name\": \"x\"}")
	var r: Dictionary = JsonFile.read(path, 1000)
	assert_eq(r["status"], &"ok")
	assert_eq((r["data"] as Dictionary)["name"], "x")
	assert_true(Fields.whole((r["data"] as Dictionary)["format"], 1, 1), "numbers arrive as floats and are checked as whole")
	assert_eq(r["text"], "{\"format\": 1, \"list\": [1, 2, 3], \"name\": \"x\"}")
	assert_eq(JsonFile.probe(path), &"ok")


func test_an_empty_file_is_bad() -> void:
	assert_eq(JsonFile.read(_write_text("e.json", ""), 1000)["status"], &"bad")


func test_a_file_over_its_cap_is_refused_unread() -> void:
	var text: String = "[" + ",".join(PackedStringArray(["1", "2", "3", "4", "5", "6", "7", "8", "9"])) + "]"
	var path: String = _write_text("big.json", text)
	assert_eq(JsonFile.read(path, text.length())["status"], &"ok")
	assert_eq(JsonFile.read(path, text.length() - 1)["status"], &"bad")


func test_a_nul_byte_is_refused() -> void:
	var bytes: PackedByteArray = "{\"a\": 1}".to_ascii_buffer()
	bytes.append(0)
	assert_eq(JsonFile.read(_write_raw("zero_byte.json", bytes), 1000)["status"], &"bad")
	var inside: PackedByteArray = "{\"a\": \"x".to_ascii_buffer()
	inside.append(0)
	inside.append_array("y\"}".to_ascii_buffer())
	assert_eq(JsonFile.read(_write_raw("zero_byte2.json", inside), 1000)["status"], &"bad")


func test_a_byte_of_0x80_or_above_is_refused() -> void:
	var bytes: PackedByteArray = "{\"a\": \"x".to_ascii_buffer()
	bytes.append(0xC3)
	bytes.append(0xA9)
	bytes.append_array("\"}".to_ascii_buffer())
	assert_eq(JsonFile.read(_write_raw("hi.json", bytes), 1000)["status"], &"bad")
	var bom: PackedByteArray = PackedByteArray([0xEF, 0xBB, 0xBF])
	bom.append_array("{}".to_ascii_buffer())
	assert_eq(JsonFile.read(_write_raw("bom.json", bom), 1000)["status"], &"bad")


func test_text_that_is_not_json_is_bad() -> void:
	for text: String in ["{", "{\"a\": }", "not json", "{'a': 1}", "[1, 2", "{\"a\": 1} trailing", "\"x\" 5"]:
		assert_eq(JsonFile.read(_write_text("t.json", text), 1000)["status"], &"bad", text)


func test_deep_nesting_is_refused_cleanly() -> void:
	var text: String = "[".repeat(3000) + "]".repeat(3000)
	assert_eq(JsonFile.read(_write_text("deep.json", text), 100000)["status"], &"bad")
	var objects: String = "{\"a\":".repeat(3000) + "1" + "}".repeat(3000)
	assert_eq(JsonFile.read(_write_text("deep2.json", objects), 100000)["status"], &"bad")


func test_a_value_that_is_not_an_object_still_reads_for_the_caller_to_check() -> void:
	var r: Dictionary = JsonFile.read(_write_text("arr.json", "[1, 2]"), 1000)
	assert_eq(r["status"], &"ok")
	assert_true(r["data"] is Array)


func test_a_directory_in_the_place_of_a_file_is_not_a_file() -> void:
	DirAccess.make_dir_recursive_absolute(DIR.path_join("dirfile.json"))
	var state: StringName = JsonFile.read(DIR.path_join("dirfile.json"), 1000)["status"]
	assert_true(state != &"ok", "a folder is never read as data")


# Text


func test_to_text_sorts_keys_and_refuses_non_ascii() -> void:
	assert_eq(JsonFile.to_text({"b": 1, "a": [true, "x"]}), JSON.stringify({"a": [true, "x"], "b": 1}, "", true))
	assert_true(JsonFile.to_text({"b": 1, "a": 2}).find("\"a\"") < JsonFile.to_text({"b": 1, "a": 2}).find("\"b\""))
	assert_eq(JsonFile.to_text({"a": "caf\u00e9"}), "")
	assert_eq(JsonFile.to_text({"a": "plain"}), "{\"a\":\"plain\"}")


# Writing


func test_write_then_read_round_trips() -> void:
	var path: String = DIR.path_join("w.json")
	var data: Dictionary = {"format": 1, "n": 42, "s": "text", "list": [1, 2, 3], "flag": true}
	assert_true(JsonFile.write_atomic(path, data))
	var r: Dictionary = JsonFile.read(path, 1000)
	assert_eq(r["status"], &"ok")
	assert_eq(r["text"], JsonFile.to_text(data))
	assert_true(Fields.whole((r["data"] as Dictionary)["n"], 42, 42))
	assert_false(FileAccess.file_exists(path + ".tmp"), "no temp file is left behind")


func test_the_old_file_becomes_the_backup_when_it_is_the_text_last_written() -> void:
	var path: String = DIR.path_join("b.json")
	assert_true(JsonFile.write_atomic(path, {"v": 1}))
	var first: String = JsonFile.to_text({"v": 1})
	assert_true(JsonFile.write_atomic(path, {"v": 2}, first))
	assert_eq(FileAccess.get_file_as_string(path + ".bak"), first)
	assert_eq(FileAccess.get_file_as_string(path), JsonFile.to_text({"v": 2}))
	# A third write moves the second one into the backup.
	assert_true(JsonFile.write_atomic(path, {"v": 3}, JsonFile.to_text({"v": 2})))
	assert_eq(FileAccess.get_file_as_string(path + ".bak"), JsonFile.to_text({"v": 2}))


func test_no_backup_without_matching_text() -> void:
	var path: String = DIR.path_join("c.json")
	_write_text("c.json", "{\"v\": 0}")
	assert_true(JsonFile.write_atomic(path, {"v": 1}), "no text to compare")
	assert_false(FileAccess.file_exists(path + ".bak"))
	assert_true(JsonFile.write_atomic(path, {"v": 2}, "something else entirely"))
	assert_false(FileAccess.file_exists(path + ".bak"), "the file did not hold that text, so it is not a backup of it")
	assert_eq(FileAccess.get_file_as_string(path), JsonFile.to_text({"v": 2}))


func test_a_failed_rename_leaves_the_newest_save_in_the_tmp_file() -> void:
	# A folder sits where the file should go, so the rename into place cannot succeed.
	var path: String = DIR.path_join("g.json")
	DirAccess.make_dir_recursive_absolute(path)
	var ok: bool = JsonFile.write_atomic(path, {"v": 7})
	assert_false(ok)
	assert_true(FileAccess.file_exists(path + ".tmp"))
	assert_eq(FileAccess.get_file_as_string(path + ".tmp"), JsonFile.to_text({"v": 7}))
	assert_eq(JsonFile.read(path + ".tmp", 1000)["status"], &"ok", "a complete save, ready for the next load")


func test_write_refuses_paths_outside_user_and_bad_data() -> void:
	assert_false(JsonFile.write_atomic("res://tests/rules/evil.json", {"a": 1}))
	assert_false(JsonFile.write_atomic("C:/Temp/evil.json", {"a": 1}))
	assert_false(JsonFile.write_atomic("user://../evil.json", {"a": 1}))
	assert_false(JsonFile.write_atomic("user://", {"a": 1}))
	assert_false(JsonFile.write_atomic(DIR.path_join("n.json"), {"a": "caf\u00e9"}), "not plain ASCII")
	assert_false(FileAccess.file_exists(DIR.path_join("n.json")))
	assert_false(FileAccess.file_exists(DIR.path_join("n.json.tmp")))
	assert_false(FileAccess.file_exists("res://tests/rules/evil.json"))


func test_remove() -> void:
	var path: String = _write_text("r.json", "{}")
	assert_true(JsonFile.remove(path))
	assert_false(FileAccess.file_exists(path))
	assert_true(JsonFile.remove(path), "already gone is fine")
	assert_false(JsonFile.remove("res://project.godot"), "never outside user://")
	assert_true(FileAccess.file_exists("res://project.godot"))


# Security review M1: no backslash, in or out


func test_a_backslash_anywhere_is_refused() -> void:
	var cases: Array = [
		"{\"a\": \"x\\ny\"}", "{\"a\": \"\\u0000\"}", "{\"a\": \"\\u00e9\"}", "{\"a\": \"x\\\"y\"}",
		"{\"a\": 1} \\", "{\"k\\u0065y\": 1}", "\\", "{\"a\": \"2026-11-0\\u0038\"}",
	]
	for text: String in cases:
		assert_eq(JsonFile.read(_write_text("bs.json", text), 1000000)["status"], &"bad", text)
	assert_eq(JsonFile.read(_write_text("ok.json", "{\"a\": \"plain\"}"), 1000)["status"], &"ok", "the same shape without it")


func test_a_file_of_many_escapes_is_refused_without_parsing_it() -> void:
	var text: String = "{\"a\": \"" + "\\u0000".repeat(40000) + "\"}"
	var path: String = _write_text("many.json", text)
	var started: int = Time.get_ticks_msec()
	assert_eq(JsonFile.read(path, 1000000)["status"], &"bad")
	assert_true(Time.get_ticks_msec() - started < 3000, "no parser error for each escape")


func test_to_text_refuses_a_quote_a_backslash_and_a_control_character() -> void:
	assert_eq(JsonFile.to_text({"a": "x\"y"}), "", "a quote is escaped with a backslash")
	assert_eq(JsonFile.to_text({"a": "x\\y"}), "")
	assert_eq(JsonFile.to_text({"a": "x\ty"}), "", "a tab")
	assert_eq(JsonFile.to_text({"a": "x\ny"}), "", "a newline")
	assert_eq(JsonFile.to_text({"a": "x\u0001y"}), "", "a control character")
	assert_eq(JsonFile.to_text({"x\"y": 1}), "", "in a key")
	assert_eq(JsonFile.to_text({"a": ["ok", "x\\y"]}), "", "deep inside")
	assert_ne(JsonFile.to_text({"a": "plain text 123", "b": [1, 2], "c": {"d": true}}), "")


func test_write_atomic_writes_nothing_for_such_text() -> void:
	for value: String in ["x\"y", "x\\y", "x\ty"]:
		var path: String = DIR.path_join("refused.json")
		assert_false(JsonFile.write_atomic(path, {"a": value}))
		assert_false(FileAccess.file_exists(path))
		assert_false(FileAccess.file_exists(path + ".tmp"))
	# A write that worked before is untouched by a refused one.
	var good: String = DIR.path_join("kept.json")
	assert_true(JsonFile.write_atomic(good, {"a": 1}))
	var before: String = FileAccess.get_file_as_string(good)
	assert_false(JsonFile.write_atomic(good, {"a": "x\\y"}, before))
	assert_eq(FileAccess.get_file_as_string(good), before)
	assert_false(FileAccess.file_exists(good + ".bak"))
