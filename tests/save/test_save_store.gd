# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## SaveStore (ARCH 7.1 to 7.4): atomic writes, recovery from .tmp and .bak, locked and newer
## files, hostile files, and the saved game. Every test works in a folder under
## user://tests/save/ that is removed after it.

const Helper: GDScript = preload("res://tests/rules/helper.gd")
const DIR: String = "user://tests/save/store"


func before_each() -> void:
	_clean()
	DirAccess.make_dir_recursive_absolute(DIR)


func after_each() -> void:
	_clean()


func _clean() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for sub: String in DirAccess.get_directories_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(sub))
	for file_name: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(file_name))
	DirAccess.remove_absolute(DIR)


func _path(file_name: String) -> String:
	return DIR.path_join(file_name)


func _raw(file_name: String, bytes: PackedByteArray) -> void:
	var file: FileAccess = FileAccess.open(_path(file_name), FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()


func _text(file_name: String, text: String) -> void:
	_raw(file_name, text.to_ascii_buffer())


func _read(file_name: String) -> String:
	return FileAccess.get_file_as_string(_path(file_name))


func _exists(file_name: String) -> bool:
	return FileAccess.file_exists(_path(file_name))


func _game(steps: int = 8, seed_value: int = 5) -> Game:
	var game: Game = Game.create(Modes.KLONDIKE_3, 4417, "", 3)
	var rng: Pcg32 = Pcg32.new(seed_value, 5)
	for i: int in steps:
		game.play(Helper.pick(game.board, Rules.legal_moves(game.board), rng, -1), true)
	game.pay_hint()
	game.add_active_ms(700)
	return game


# Settings


func test_missing_files_give_defaults_and_no_game() -> void:
	var store: SaveStore = SaveStore.new(DIR)
	assert_eq(store.load_settings().to_data(), Settings.new().to_data())
	assert_eq(store.load_progress().to_data(), Progress.new().to_data())
	assert_null(store.load_game())
	for name: String in ["settings.json", "progress.json", "game.json"]:
		assert_false(store.is_locked(name))
		assert_false(_exists(name), "loading creates no file")


func test_settings_and_progress_save_and_load() -> void:
	var store: SaveStore = SaveStore.new(DIR)
	var s: Settings = Settings.new()
	s.style = &"classic"
	s.auto_move = false
	assert_true(store.save_settings(s))
	var p: Progress = Progress.new()
	p.take_serial()
	p.take_position(Modes.FREECELL, 9)
	assert_true(store.save_progress(p))
	var again: SaveStore = SaveStore.new(DIR)
	assert_eq(again.load_settings().to_data(), s.to_data())
	assert_eq(again.load_progress().to_data(), p.to_data())


func test_a_settings_file_with_bad_fields_loads_what_is_good() -> void:
	_text("settings.json", "{\"format\": 1, \"style\": \"modern\", \"sound\": \"loud\", \"table\": \"table_7\", \"extra\": 1}")
	var s: Settings = SaveStore.new(DIR).load_settings()
	assert_eq(s.style, &"modern")
	assert_true(s.sound)
	assert_eq(s.table, &"table_1")


# Atomic writing and recovery (ARCH 7.3, 7.4)


func test_a_write_leaves_no_tmp_and_the_second_write_keeps_a_backup() -> void:
	var store: SaveStore = SaveStore.new(DIR)
	var first: Game = _game(3)
	assert_true(store.save_game(first))
	assert_false(_exists("game.json.tmp"))
	assert_false(_exists("game.json.bak"), "nothing to back up yet")
	var first_text: String = _read("game.json")
	var second: Game = _game(6)
	assert_true(store.save_game(second))
	assert_eq(_read("game.json.bak"), first_text, "the previous save is the backup")
	assert_eq(_read("game.json"), JsonFile.to_text(second.to_data()))


func test_a_write_of_the_same_text_is_skipped() -> void:
	var store: SaveStore = SaveStore.new(DIR)
	var game: Game = _game(4)
	assert_true(store.save_game(game))
	assert_true(store.save_game(game))
	assert_false(_exists("game.json.bak"), "the second identical save wrote nothing, so there is no backup")
	assert_true(store.save_game(_game(5)))
	assert_true(_exists("game.json.bak"))


func test_a_failed_rename_keeps_the_newest_save_in_tmp_and_the_next_load_uses_it() -> void:
	var store: SaveStore = SaveStore.new(DIR)
	assert_true(store.save_game(_game(3)))
	# A folder in the place of the file makes the rename into place fail.
	DirAccess.remove_absolute(_path("game.json"))
	DirAccess.make_dir_recursive_absolute(_path("game.json"))
	var newest: Game = _game(9)
	assert_false(store.save_game(newest), "the write reports the failure")
	assert_true(_exists("game.json.tmp"), "the newest complete save is waiting in the .tmp")
	DirAccess.remove_absolute(_path("game.json"))
	var loaded: Game = SaveStore.new(DIR).load_game()
	assert_not_null(loaded)
	assert_eq(loaded.to_data(), newest.to_data(), "the .tmp wins on load")
	assert_true(_exists("game.json"), "and it was moved into place")
	assert_false(_exists("game.json.tmp"))


func test_a_valid_tmp_wins_over_the_file() -> void:
	var store: SaveStore = SaveStore.new(DIR)
	store.save_game(_game(3))
	var newer: Game = _game(7)
	_text("game.json.tmp", JsonFile.to_text(newer.to_data()))
	var loaded: Game = SaveStore.new(DIR).load_game()
	assert_eq(loaded.to_data(), newer.to_data())


func test_a_bad_tmp_is_deleted_and_the_file_is_used() -> void:
	var older: Game = _game(3)
	SaveStore.new(DIR).save_game(older)
	_text("game.json.tmp", "{\"format\": 1, \"half a save")
	var loaded: Game = SaveStore.new(DIR).load_game()
	assert_eq(loaded.to_data(), older.to_data())
	assert_false(_exists("game.json.tmp"), "a .tmp that fails its check is deleted")


func test_the_bak_is_used_when_the_file_is_damaged() -> void:
	var store: SaveStore = SaveStore.new(DIR)
	var first: Game = _game(3)
	store.save_game(first)
	store.save_game(_game(8))
	_text("game.json", "garbage")
	var loaded: Game = SaveStore.new(DIR).load_game()
	assert_not_null(loaded)
	assert_eq(loaded.to_data(), first.to_data(), "the backup holds the one before")


func test_the_bak_is_used_when_the_file_is_missing() -> void:
	var store: SaveStore = SaveStore.new(DIR)
	var first: Game = _game(3)
	store.save_game(first)
	store.save_game(_game(8))
	DirAccess.remove_absolute(_path("game.json"))
	assert_eq(SaveStore.new(DIR).load_game().to_data(), first.to_data())


func test_when_no_game_copy_is_valid_all_three_are_deleted() -> void:
	_text("game.json", "garbage")
	_text("game.json.bak", "{\"format\": 1}")
	_text("game.json.tmp", "[1, 2")
	var store: SaveStore = SaveStore.new(DIR)
	assert_null(store.load_game())
	assert_false(_exists("game.json"))
	assert_false(_exists("game.json.bak"))
	assert_false(_exists("game.json.tmp"))


func test_settings_and_progress_are_not_deleted_when_bad() -> void:
	_text("settings.json", "garbage")
	_text("progress.json", "{}")
	var store: SaveStore = SaveStore.new(DIR)
	assert_eq(store.load_settings().to_data(), Settings.new().to_data())
	assert_eq(store.load_progress().to_data(), Progress.new().to_data())
	assert_true(_exists("settings.json"), "a bad file is left for the next write to replace")
	assert_true(store.save_settings(Settings.new()))
	assert_eq(JsonFile.read(_path("settings.json"), 4096)["status"], &"ok")


func test_an_invalid_saved_game_is_refused_and_deleted() -> void:
	var data: Dictionary = _game(5).to_data()
	(data["steps"] as Array).append("063")  # a move that is not legal
	_text("game.json", JsonFile.to_text(data))
	var store: SaveStore = SaveStore.new(DIR)
	assert_null(store.load_game())
	assert_false(_exists("game.json"))


func test_a_won_game_is_never_written() -> void:
	var store: SaveStore = SaveStore.new(DIR)
	var line: PackedInt32Array = Helper.find_win(Modes.KLONDIKE_1, 2)
	var game: Game = Game.create(Modes.KLONDIKE_1, 2)
	for move: int in line:
		game.play(move, false)
	assert_true(game.is_won())
	assert_false(store.save_game(game))
	assert_false(_exists("game.json"))
	assert_false(_exists("game.json.tmp"))


func test_delete_game_removes_every_copy() -> void:
	var store: SaveStore = SaveStore.new(DIR)
	store.save_game(_game(3))
	store.save_game(_game(6))
	_text("game.json.tmp", "x")
	store.delete_game()
	assert_false(_exists("game.json"))
	assert_false(_exists("game.json.bak"))
	assert_false(_exists("game.json.tmp"))
	assert_null(SaveStore.new(DIR).load_game())
	# Saving after a delete works and writes no backup of the deleted text.
	assert_true(store.save_game(_game(4)))
	assert_false(_exists("game.json.bak"))


func test_a_saved_game_comes_back_exactly() -> void:
	var store: SaveStore = SaveStore.new(DIR)
	var game: Game = _game(20)
	game.undo()
	assert_true(store.save_game(game))
	var loaded: Game = SaveStore.new(DIR).load_game()
	assert_eq(loaded.to_data(), game.to_data())
	assert_true(loaded.board.equals(game.board))
	assert_eq(loaded.score(), game.score())
	assert_eq(loaded.paid, game.paid)
	assert_eq(loaded.undos, game.undos)
	assert_eq(loaded.active_ms, game.active_ms)
	assert_eq(loaded.started, game.started)


# Locked and newer files


func test_a_newer_format_is_left_alone() -> void:
	_text("settings.json", "{\"format\": 2, \"style\": \"modern\"}")
	_text("progress.json", "{\"format\": 7, \"next_serial\": 99}")
	var store: SaveStore = SaveStore.new(DIR)
	assert_eq(store.load_settings().to_data(), Settings.new().to_data(), "defaults in memory")
	assert_eq(store.load_progress().to_data(), Progress.new().to_data())
	assert_true(store.is_locked("settings.json"))
	assert_true(store.is_locked("progress.json"))
	assert_false(store.save_settings(Settings.new()), "an older build never overwrites a newer save")
	assert_false(store.save_progress(Progress.new()))
	assert_eq(_read("settings.json"), "{\"format\": 2, \"style\": \"modern\"}")
	assert_eq(_read("progress.json"), "{\"format\": 7, \"next_serial\": 99}")
	assert_false(store.is_locked("game.json"), "other files are not affected")


func test_a_newer_game_save_is_deleted() -> void:
	var data: Dictionary = _game(3).to_data()
	data["format"] = 2
	_text("game.json", JsonFile.to_text(data))
	var store: SaveStore = SaveStore.new(DIR)
	assert_null(store.load_game())
	assert_false(_exists("game.json"), "game.json is the exception to the locked rule")
	assert_false(store.is_locked("game.json"))


func test_a_newer_tmp_locks_the_file_too() -> void:
	SaveStore.new(DIR).save_settings(Settings.new())
	_text("settings.json.tmp", "{\"format\": 3}")
	var store: SaveStore = SaveStore.new(DIR)
	store.load_settings()
	assert_true(store.is_locked("settings.json"))
	assert_true(_exists("settings.json.tmp"), "left alone")
	assert_false(store.save_settings(Settings.new()))


## A store that reports one file as one that cannot be opened. Godot cannot make such a file
## here (the probe still opens a file held open elsewhere), so the answer is forced.
class LockedStore extends SaveStore:
	func _probe_locked(file_name: String) -> bool:
		return file_name == "settings.json"


func test_a_file_that_cannot_be_opened_is_locked_and_never_written() -> void:
	SaveStore.new(DIR).save_settings(Settings.new())
	var before: String = _read("settings.json")
	var store: SaveStore = LockedStore.new(DIR)
	assert_eq(store.load_settings().to_data(), Settings.new().to_data(), "defaults in memory")
	assert_true(store.is_locked("settings.json"))
	assert_false(store.is_locked("progress.json"))
	var changed: Settings = Settings.new()
	changed.sound = false
	assert_false(store.save_settings(changed))
	assert_false(_exists("settings.json.tmp"), "nothing was written, renamed or deleted")
	assert_false(_exists("settings.json.bak"))
	assert_eq(_read("settings.json"), before)
	assert_true(store.save_progress(Progress.new()), "the other files still work")


func test_a_locked_game_file_is_never_deleted() -> void:
	SaveStore.new(DIR).save_game(_game(3))
	var game_locked: SaveStore = GameLockedStore.new(DIR)
	_text("game.json.tmp", "garbage")
	assert_null(game_locked.load_game())
	assert_true(_exists("game.json"), "a locked game.json is not deleted, even when it is not valid for this build")
	assert_true(_exists("game.json.tmp"))
	game_locked.delete_game()
	assert_true(_exists("game.json"))
	assert_false(game_locked.save_game(_game(2)))


class GameLockedStore extends SaveStore:
	func _probe_locked(file_name: String) -> bool:
		return file_name == "game.json"


func test_a_store_outside_user_is_refused() -> void:
	for dir: String in ["res://tests/save/evil", "C:/Temp/fairdeal_evil", "user://../evil", ""]:
		var store: SaveStore = SaveStore.new(dir)
		assert_false(store.save_settings(Settings.new()), dir)
		assert_false(store.save_progress(Progress.new()), dir)
		assert_false(store.save_game(_game(2)), dir)
		assert_eq(store.load_settings().to_data(), Settings.new().to_data())
		assert_null(store.load_game())
		assert_true(store.is_locked("settings.json"))
		store.delete_game()
	assert_false(FileAccess.file_exists("res://tests/save/evil/settings.json"))
	assert_false(FileAccess.file_exists("C:/Temp/fairdeal_evil/settings.json"))


# Hostile files


func _hostile_files() -> Dictionary:
	var nul: PackedByteArray = "{\"format\": 1}".to_ascii_buffer()
	nul.append(0)
	var high: PackedByteArray = "{\"format\": 1, \"x\": \"".to_ascii_buffer()
	high.append(0xC3)
	high.append(0xA9)
	high.append_array("\"}".to_ascii_buffer())
	return {
		"empty": PackedByteArray(),
		"truncated": "{\"format\": 1, \"style\": \"mod".to_ascii_buffer(),
		"nul": nul,
		"high": high,
		"array": "[1, 2, 3]".to_ascii_buffer(),
		"string": "\"text\"".to_ascii_buffer(),
		"number": "42".to_ascii_buffer(),
		"null": "null".to_ascii_buffer(),
		"no format": "{\"style\": \"modern\"}".to_ascii_buffer(),
		"format text": "{\"format\": \"1\"}".to_ascii_buffer(),
		"format zero": "{\"format\": 0}".to_ascii_buffer(),
		"format float": "{\"format\": 1.5}".to_ascii_buffer(),
		"format array": "{\"format\": [1]}".to_ascii_buffer(),
		"deep": ("[".repeat(5000) + "]".repeat(5000)).to_ascii_buffer(),
		"deep objects": ("{\"format\": 1, \"a\":".repeat(2000) + "1" + "}".repeat(2000)).to_ascii_buffer(),
		"huge": ("{\"format\": 1, \"pad\": \"" + "x".repeat(2000000) + "\"}").to_ascii_buffer(),
	}


func test_hostile_files_never_crash_and_give_defaults() -> void:
	var hostile: Dictionary = _hostile_files()
	for label: String in hostile:
		for name: String in ["settings.json", "progress.json", "game.json"]:
			_clean()
			DirAccess.make_dir_recursive_absolute(DIR)
			_raw(name, hostile[label])
			var store: SaveStore = SaveStore.new(DIR)
			match name:
				"settings.json":
					assert_eq(store.load_settings().to_data(), Settings.new().to_data(), "%s as %s" % [label, name])
				"progress.json":
					assert_eq(store.load_progress().to_data(), Progress.new().to_data(), "%s as %s" % [label, name])
				_:
					assert_null(store.load_game(), "%s as %s" % [label, name])


func test_hostile_numbers_in_progress_and_settings_files() -> void:
	_text("progress.json", "{\"format\": 1, \"next_serial\": 1e30, \"recorded\": -1, \"modes\": {\"klondike_1\": {\"played\": 1e400}}, \"daily\": {\"day\": \"9999-99-99\"}}")
	var p: Progress = SaveStore.new(DIR).load_progress()
	assert_eq(p.to_data(), Progress.new().to_data())
	_text("settings.json", "{\"format\": 1, \"sound\": 1e400, \"style\": 1e5}")
	assert_eq(SaveStore.new(DIR).load_settings().to_data(), Settings.new().to_data())


func test_a_game_save_past_its_ceilings_is_refused() -> void:
	var good: Dictionary = _game(4).to_data()
	var cases: Array = [["paid", 1000000001], ["hints", 1000001], ["undos", 1000000000001], ["deal", 1000000], ["serial", -1]]
	for case: Array in cases:
		var d: Dictionary = good.duplicate(true)
		d[case[0]] = case[1]
		_text("game.json", JsonFile.to_text(d))
		assert_null(SaveStore.new(DIR).load_game(), "%s = %s" % [case[0], str(case[1])])
		assert_false(_exists("game.json"))
