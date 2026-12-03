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


# Security review M1, L1, L2, N5


func test_escaped_and_backslash_files_are_refused() -> void:
	var cases: Dictionary = {
		"escaped NUL": "{\"format\": 1, \"a\": \"\\u0000\"}",
		"escaped e acute": "{\"format\": 1, \"a\": \"\\u00e9\"}",
		"escaped newline": "{\"format\": 1, \"a\": \"x\\ny\"}",
		"escaped quote": "{\"format\": 1, \"a\": \"x\\\"y\"}",
		"a lone backslash": "{\"format\": 1} \\",
		"escaped key": "{\"for\\u006dat\": 1}",
	}
	for label: String in cases:
		for name: String in ["settings.json", "progress.json", "game.json"]:
			_clean()
			DirAccess.make_dir_recursive_absolute(DIR)
			_text(name, cases[label])
			assert_eq(JsonFile.read(_path(name), 1000000)["status"], &"bad", "%s in %s" % [label, name])
			var store: SaveStore = SaveStore.new(DIR)
			match name:
				"settings.json":
					assert_eq(store.load_settings().to_data(), Settings.new().to_data(), label)
				"progress.json":
					assert_eq(store.load_progress().to_data(), Progress.new().to_data(), label)
				_:
					assert_null(store.load_game(), label)
					assert_false(_exists("game.json"), "a refused game save is deleted")


func test_a_file_of_many_escapes_is_refused_at_once() -> void:
	# 40,000 escapes would make the parser print an engine error each. The byte check comes first.
	var text: String = "{\"format\": 1, \"pad\": \"" + "\\u0000".repeat(40000) + "\"}"
	_text("progress.json", text)
	var started: int = Time.get_ticks_msec()
	var store: SaveStore = SaveStore.new(DIR)
	assert_eq(store.load_progress().to_data(), Progress.new().to_data())
	assert_true(Time.get_ticks_msec() - started < 3000, "refused without parsing")


func test_an_escaped_date_key_in_a_game_save_is_refused() -> void:
	var game: Game = Game.create(Modes.KLONDIKE_1, 5, "2026-11-08", 1)
	game.play(Rules.tap_move(game.board, 0, -1, -1), false)
	var text: String = JsonFile.to_text(game.to_data())
	assert_true(text.contains("\"2026-11-08\""))
	_text("game.json", text.replace("\"2026-11-08\"", "\"2026-11-0\\u0038\""))
	assert_null(SaveStore.new(DIR).load_game(), "the escaped date is a correct date, but the backslash is refused")
	assert_false(_exists("game.json"))
	_text("game.json", text)
	assert_not_null(SaveStore.new(DIR).load_game(), "the same text without the escape loads")


func test_no_save_text_holds_a_backslash() -> void:
	var settings: Settings = Settings.new()
	settings.style = &"modern"
	settings.table = &"table_5"
	settings.back = &"back_5"
	settings.card_size = &"large"
	settings.four_color = true
	settings.high_contrast = true
	settings.reduce_motion = true
	settings.auto_move = false
	settings.left_handed = true
	settings.show_timer = true
	settings.sound = false
	settings.ambient = true
	var progress: Progress = Progress.new()
	var serial: int = 0
	for mode: StringName in Modes.ALL:
		var game: Game = Game.create(mode, 17, "2026-11-08" if Daily.MODES.has(mode) else "", serial)
		serial += 1
		game.pay_hint()
		game.undos = 3
		game.add_active_ms(900)
		progress.record_game(game, serial % 2 == 0)
	progress.take_position(Modes.FREECELL, 40)
	for mode: StringName in Modes.ALL:  # the level keys of round D, for every mode
		progress.set_level_choice(mode, &"harder")
		progress.take_level_position(mode, &"easier", 1500)
		progress.take_level_position(mode, &"harder", 3500)
	var saved: Game = _game(12)
	for data: Dictionary in [settings.to_data(), progress.to_data(), saved.to_data()]:
		var text: String = JsonFile.to_text(data)
		assert_ne(text, "", "every file can be written")
		assert_false(text.contains("\\"), "no backslash")
	var store: SaveStore = SaveStore.new(DIR)
	assert_true(store.save_settings(settings))
	assert_true(store.save_progress(progress))
	assert_true(store.save_game(saved))
	for name: String in ["settings.json", "progress.json", "game.json"]:
		assert_eq(JsonFile.read(_path(name), 1000000)["status"], &"ok", name + " reads back")
		assert_false(_read(name).contains("\\"))


func test_a_newer_format_in_one_file_locks_only_that_file() -> void:
	var store: SaveStore = SaveStore.new(DIR)
	var progress: Progress = Progress.new()
	progress.take_serial()
	progress.take_serial()
	assert_true(store.save_progress(progress))
	var settings: Settings = Settings.new()
	settings.style = &"classic"
	assert_true(store.save_settings(settings))
	# progress.json at 2, settings.json at 1.
	var newer: String = _read("progress.json").replace("\"format\":1", "\"format\":2")
	assert_ne(newer, _read("progress.json"))
	_text("progress.json", newer)
	var again: SaveStore = SaveStore.new(DIR)
	assert_eq(again.load_settings().style, &"classic", "settings.json still loads")
	assert_eq(again.load_progress().to_data(), Progress.new().to_data(), "defaults for the newer file")
	assert_true(again.is_locked("progress.json"))
	assert_false(again.is_locked("settings.json"))
	assert_true(again.save_settings(Settings.new()), "settings.json can still be written")
	assert_false(again.save_progress(Progress.new()))
	assert_eq(_read("progress.json"), newer)
	# And the other way round: settings.json at 2, progress.json at 1.
	_clean()
	DirAccess.make_dir_recursive_absolute(DIR)
	store = SaveStore.new(DIR)
	assert_true(store.save_progress(progress))
	assert_true(store.save_settings(settings))
	var newer_settings: String = _read("settings.json").replace("\"format\":1", "\"format\":2")
	assert_ne(newer_settings, _read("settings.json"))
	_text("settings.json", newer_settings)
	again = SaveStore.new(DIR)
	assert_eq(again.load_progress().next_serial, 2, "progress.json still loads")
	assert_eq(again.load_settings().to_data(), Settings.new().to_data())
	assert_true(again.is_locked("settings.json"))
	assert_false(again.is_locked("progress.json"))
	assert_true(again.save_progress(progress))
	assert_false(again.save_settings(Settings.new()))


func _bad_replay_text() -> String:
	var data: Dictionary = _game(5).to_data()
	(data["steps"] as Array).append("063")  # parses, passes the cheap checks, fails the replay
	return JsonFile.to_text(data)


func test_a_tmp_that_fails_its_replay_deletes_all_three_copies_unreplayed() -> void:
	var store: SaveStore = SaveStore.new(DIR)
	store.save_game(_game(3))
	store.save_game(_game(6))  # now the file and the .bak both replay fine
	assert_true(_exists("game.json.bak"))
	_text("game.json.tmp", _bad_replay_text())
	assert_null(SaveStore.new(DIR).load_game(), "the .tmp is the one copy replayed; it fails, so the launch has no game")
	assert_false(_exists("game.json"))
	assert_false(_exists("game.json.bak"))
	assert_false(_exists("game.json.tmp"))


func test_a_file_that_fails_its_replay_deletes_the_bak_unreplayed() -> void:
	var good: Game = _game(3)
	_text("game.json", _bad_replay_text())
	_text("game.json.bak", JsonFile.to_text(good.to_data()))
	assert_null(SaveStore.new(DIR).load_game())
	assert_false(_exists("game.json"))
	assert_false(_exists("game.json.bak"), "the older copy is not tried")


func test_a_cut_off_tmp_still_falls_through_to_the_file() -> void:
	var good: Game = _game(4)
	_text("game.json", JsonFile.to_text(good.to_data()))
	_text("game.json.tmp", JsonFile.to_text(_game(8).to_data()).substr(0, 60))
	var loaded: Game = SaveStore.new(DIR).load_game()
	assert_not_null(loaded)
	assert_eq(loaded.to_data(), good.to_data())
	assert_false(_exists("game.json.tmp"))


func test_a_game_save_over_the_size_cap_is_refused_unread() -> void:
	assert_eq(SaveStore.MAX_BYTES["game.json"], 262144)
	_text("game.json", "{\"format\": 1, \"pad\": \"" + "x".repeat(262144) + "\"}")
	assert_null(SaveStore.new(DIR).load_game())
	assert_false(_exists("game.json"))


func test_a_game_at_the_history_ceiling_saves_and_loads_under_the_cap() -> void:
	var game: Game = Game.create(Modes.KLONDIKE_1, 1, "", 4)
	var steps: int = 0
	for i: int in Game.MAX_HISTORY_MOVES:
		if game.play(Rules.tap_move(game.board, 0, -1, -1), false).is_empty():
			fail("refused early")
			return
		steps += 1
	var store: SaveStore = SaveStore.new(DIR)
	assert_true(store.save_game(game))
	assert_true(FileAccess.get_file_as_string(_path("game.json")).length() < 262144)
	var loaded: Game = SaveStore.new(DIR).load_game()
	assert_not_null(loaded)
	if loaded != null:
		assert_eq(loaded.move_count(), Game.MAX_HISTORY_MOVES)


func test_each_file_is_compared_with_its_own_format_constant() -> void:
	assert_eq(Settings.FORMAT, 1)
	assert_eq(Progress.FORMAT, 1)
	assert_eq(Game.FORMAT, 1)
	var store: SaveStore = SaveStore.new(DIR)
	assert_eq(store._format_of("settings.json"), Settings.FORMAT)
	assert_eq(store._format_of("progress.json"), Progress.FORMAT)
	assert_eq(store._format_of("game.json"), Game.FORMAT)


func test_the_serial_ceiling_round_trips() -> void:
	var store: SaveStore = SaveStore.new(DIR)
	var progress: Progress = Progress.new()
	progress.next_serial = Progress.MAX_SERIAL - 1
	var game: Game = Game.create(Modes.FREECELL, 5, "", progress.take_serial())
	assert_eq(game.serial, Progress.MAX_SERIAL - 1)
	progress.record_game(game, true)
	assert_eq(progress.stats(Modes.FREECELL).played, 1)
	assert_true(store.save_progress(progress))
	var loaded: Progress = SaveStore.new(DIR).load_progress()
	assert_eq(loaded.recorded, Progress.MAX_SERIAL - 1)
	assert_eq(loaded.next_serial, Progress.MAX_SERIAL)
	# The next game takes the ceiling itself. It plays, saves and resumes, but is never counted.
	var last: Game = Game.create(Modes.FREECELL, 6, "", loaded.take_serial())
	assert_eq(last.serial, Progress.MAX_SERIAL)
	var result: Dictionary = loaded.record_game(last, true)
	assert_eq(result, {"best": [], "unlocked": []})
	assert_eq(loaded.stats(Modes.FREECELL).played, 1, "nothing changed")
	assert_eq(loaded.recorded, Progress.MAX_SERIAL - 1)
	assert_true(store.save_progress(loaded))
	var again: Progress = SaveStore.new(DIR).load_progress()
	assert_eq(again.recorded, Progress.MAX_SERIAL - 1)
	assert_eq(again.next_serial, Progress.MAX_SERIAL)
	assert_eq(again.to_data(), loaded.to_data(), "what the game writes, it reads back")
	# The game at the ceiling saves and resumes.
	last.play(Rules.legal_moves(last.board)[0], true)
	assert_true(store.save_game(last))
	var resumed: Game = SaveStore.new(DIR).load_game()
	assert_not_null(resumed)
	assert_eq(resumed.serial, Progress.MAX_SERIAL)
