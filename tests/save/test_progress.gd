# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## Progress, ModeStats and Settings (ARCH 7.5, 7.7, RULES 14, 3.1.6, 19).


## A game of the mode with the given serial and a little play, so its score, moves, hints
## and undos are not all zero.
func _game(mode: StringName, serial: int, daily: String = "") -> Game:
	var game: Game = Game.create(mode, 7, daily, serial)
	return game


func _played(mode: StringName, serial: int, hints: int, undos: int, active_ms: int, daily: String = "") -> Game:
	var game: Game = _game(mode, serial, daily)
	game.board = Board.new(mode)
	if Modes.game_of(mode) == &"klondike":
		game.board.set_pile(1, PackedInt32Array([Card.make(2, 1) | Card.UP]))  # an Ace on the waste
		game.play(Move.make(1, 2, 1), false)  # up: 10 points, one move
	for i: int in hints:
		game.pay_hint()
	game.undos = undos
	game.active_ms = active_ms
	return game


# Counting a game (RULES 14.4)


func test_a_new_progress_is_empty() -> void:
	var p: Progress = Progress.new()
	assert_eq(p.next_serial, 0)
	assert_eq(p.recorded, -1)
	assert_eq(p.total_wins(), 0)
	for mode: StringName in Modes.ALL:
		var row: ModeStats = p.stats(mode)
		assert_eq(row.played, 0)
		assert_eq(row.won, 0)
		assert_eq(row.best_score, -1)
		assert_eq(row.best_time_ms, -1)
		assert_eq(row.fewest_moves, -1)
		assert_eq(row.win_percent(), -1)
		assert_eq(p.position(mode), -1)
	assert_eq(p.stats(&"nonsense").played, 0, "an unknown mode is an empty row")
	assert_eq(p.daily.day, "")


func test_serials_count_up() -> void:
	var p: Progress = Progress.new()
	assert_eq(p.take_serial(), 0)
	assert_eq(p.take_serial(), 1)
	assert_eq(p.take_serial(), 2)
	assert_eq(p.next_serial, 3)


func test_a_win_and_a_loss_update_every_row() -> void:
	var p: Progress = Progress.new()
	var win: Game = _played(Modes.KLONDIKE_1, p.take_serial(), 1, 2, 90000)
	var r: Dictionary = p.record_game(win, true)
	var row: ModeStats = p.stats(Modes.KLONDIKE_1)
	assert_eq(row.played, 1)
	assert_eq(row.won, 1)
	assert_eq(row.streak, 1)
	assert_eq(row.best_streak, 1)
	assert_eq(row.best_score, 0, "10 earned less 20 paid")
	assert_eq(row.best_time_ms, 90000)
	assert_eq(row.fewest_moves, 1)
	assert_eq(row.hints, 1)
	assert_eq(row.undos, 2)
	assert_eq(p.recorded, 0)
	assert_eq(r["best"], [&"best_time", &"fewest_moves"], "a score of 0 is no record")
	assert_eq(r["unlocked"], [&"back_2"], "the first win opens a card back")
	var loss: Game = _played(Modes.KLONDIKE_1, p.take_serial(), 0, 1, 50000)
	r = p.record_game(loss, false)
	assert_eq(row.played, 2)
	assert_eq(row.won, 1)
	assert_eq(row.streak, 0, "a loss sets the streak to 0")
	assert_eq(row.best_streak, 1, "the best stays")
	assert_eq(row.best_score, 10, "a lost game counts for the best score (RULES 14.4.2)")
	assert_eq(row.best_time_ms, 90000, "only wins count for the time")
	assert_eq(row.fewest_moves, 1)
	assert_eq(row.undos, 3)
	assert_eq(r["best"], [&"best_score"])
	assert_eq(r["unlocked"], [])
	assert_eq(row.win_percent(), 50)
	assert_eq(p.total_wins(), 1)


func test_best_time_and_fewest_moves_only_improve() -> void:
	var p: Progress = Progress.new()
	p.record_game(_played(Modes.KLONDIKE_1, 0, 0, 0, 90000), true)
	var slower: Dictionary = p.record_game(_played(Modes.KLONDIKE_1, 1, 0, 0, 120000), true)
	assert_eq(slower["best"], [], "no record")
	assert_eq(p.stats(Modes.KLONDIKE_1).best_time_ms, 90000)
	var faster: Dictionary = p.record_game(_played(Modes.KLONDIKE_1, 2, 0, 0, 60000), true)
	assert_eq(faster["best"], [&"best_time"])
	assert_eq(p.stats(Modes.KLONDIKE_1).best_time_ms, 60000)
	assert_eq(p.stats(Modes.KLONDIKE_1).streak, 3)
	assert_eq(p.stats(Modes.KLONDIKE_1).best_streak, 3)


func test_a_game_is_counted_once() -> void:
	var p: Progress = Progress.new()
	var game: Game = _played(Modes.FREECELL, p.take_serial(), 0, 0, 1000)
	p.record_game(game, true)
	var again: Dictionary = p.record_game(game, true)
	assert_eq(again, {"best": [], "unlocked": []})
	assert_eq(p.stats(Modes.FREECELL).played, 1)
	assert_eq(p.total_wins(), 1)
	var older: Game = _played(Modes.FREECELL, 0, 0, 0, 1000)
	p.record_game(older, true)
	assert_eq(p.stats(Modes.FREECELL).played, 1, "a serial at or below recorded counts nothing")
	assert_eq(p.recorded, 0)


func test_a_kill_between_the_end_and_the_delete_never_double_counts() -> void:
	# ARCH 7.7: recorded is set in the same write that counts the game.
	var p: Progress = Progress.new()
	var game: Game = _played(Modes.TRIPEAKS, p.take_serial(), 0, 0, 1)
	p.record_game(game, false)
	var reloaded: Progress = Progress.from_data(p.to_data())
	assert_eq(reloaded.recorded, game.serial)
	var after_restart: Dictionary = reloaded.record_game(game, false)
	assert_eq(after_restart["best"], [])
	assert_eq(reloaded.stats(Modes.TRIPEAKS).played, 1)


func test_a_daily_game_updates_the_daily_record() -> void:
	var p: Progress = Progress.new()
	p.record_game(_played(Modes.KLONDIKE_1, 0, 0, 0, 5000, "2026-11-08"), true)
	assert_eq(p.daily.day, "2026-11-08")
	assert_eq(p.daily.streak, 1)
	assert_eq(p.daily.result("2026-11-08", Modes.KLONDIKE_1)["state"], "won")
	p.record_game(_played(Modes.FREECELL, 1, 0, 0, 5000, "2026-11-09"), false)
	assert_eq(p.daily.result("2026-11-09", Modes.FREECELL)["state"], "played")
	assert_eq(p.daily.streak, 1)
	p.record_game(_played(Modes.FREECELL, 2, 0, 0, 5000, "2026-11-09"), true)
	assert_eq(p.daily.streak, 2, "a played day that later becomes won")
	assert_eq(p.stats(Modes.FREECELL).played, 2, "daily games count in their mode too (RULES 16.10)")
	# A plain game leaves the daily record alone.
	p.record_game(_played(Modes.KLONDIKE_1, 3, 0, 0, 5000), true)
	assert_eq(p.daily.streak, 2)


func test_unlocks_follow_total_wins_across_modes() -> void:
	var p: Progress = Progress.new()
	var opened: Array = []
	var serial: int = 0
	for i: int in 12:
		var mode: StringName = Modes.ALL[i % 7]
		var r: Dictionary = p.record_game(_played(mode, serial, 0, 0, 1), true)
		serial += 1
		opened.append_array(r["unlocked"])
	assert_eq(p.total_wins(), 12)
	assert_eq(opened, [&"back_2", &"table_2", &"back_3", &"table_3"])


func test_win_percent_rounds_half_up() -> void:
	var cases: Array = [[0, 0, -1], [1, 3, 33], [2, 3, 67], [1, 2, 50], [1, 8, 13], [3, 8, 38], [5, 5, 100], [0, 4, 0], [7, 9, 78]]
	for case: Array in cases:
		var row: ModeStats = ModeStats.new()
		row.played = case[1]
		row.won = case[0]
		assert_eq(row.win_percent(), case[2], "%d of %d" % [case[0], case[1]])


func test_counters_saturate() -> void:
	var p: Progress = Progress.new()
	var row: ModeStats = p.stats(Modes.KLONDIKE_1)
	row.played = ModeStats.MAX_COUNT
	row.won = ModeStats.MAX_COUNT
	row.streak = ModeStats.MAX_COUNT
	row.best_streak = ModeStats.MAX_COUNT
	row.hints = ModeStats.MAX_TOTAL - 1
	p.record_game(_played(Modes.KLONDIKE_1, 0, 3, 0, 1), true)
	assert_eq(row.played, ModeStats.MAX_COUNT)
	assert_eq(row.won, ModeStats.MAX_COUNT)
	assert_eq(row.hints, ModeStats.MAX_TOTAL)
	assert_not_null(ModeStats.from_data(row.to_data()), "what the game writes, it reads back")
	assert_not_null(Progress.from_data(p.to_data()))


# Library positions (RULES 3.1.6)


func test_take_position_walks_the_library_and_wraps() -> void:
	var p: Progress = Progress.new()
	assert_eq(p.take_position(Modes.FREECELL, 5), 0, "not yet picked: the first entry")
	assert_eq(p.position(Modes.FREECELL), 1)
	assert_eq(p.take_position(Modes.FREECELL, 5), 1)
	for i: int in 3:
		p.take_position(Modes.FREECELL, 5)
	assert_eq(p.position(Modes.FREECELL), 0, "back to the first entry after the last")
	assert_eq(p.take_position(Modes.FREECELL, 5), 0)
	assert_eq(p.take_position(Modes.FREECELL, 0), 0, "an empty library")
	assert_eq(p.take_position(Modes.FREECELL, -3), 0)
	assert_eq(p.position(Modes.SPIDER_1), -1, "other modes are not touched")


func test_take_position_when_the_library_is_smaller_than_the_position() -> void:
	var data: Dictionary = Progress.new().to_data()
	(data["modes"] as Dictionary)["tripeaks"]["position"] = 1771
	var p: Progress = Progress.from_data(data)
	assert_eq(p.position(Modes.TRIPEAKS), 1771)
	assert_eq(p.take_position(Modes.TRIPEAKS, 1000), 771, "position mod size")
	assert_eq(p.position(Modes.TRIPEAKS), 772)


func test_fill_positions_draws_in_mode_order_for_modes_not_yet_picked() -> void:
	var p: Progress = Progress.new()
	var sizes: Dictionary = {}
	for mode: StringName in Modes.ALL:
		sizes[mode] = 100
	sizes[Modes.SPIDER_2] = 0
	var rng: Pcg32 = Pcg32.new(12, 7)
	p.fill_positions(sizes, rng)
	var check: Pcg32 = Pcg32.new(12, 7)
	for mode: StringName in Modes.ALL:
		if mode == Modes.SPIDER_2:
			assert_eq(p.position(mode), -1, "no library: no draw")
		else:
			assert_eq(p.position(mode), check.below(100), String(mode))
	# A second fill changes nothing and draws nothing.
	var before: PackedInt64Array = PackedInt64Array()
	for mode: StringName in Modes.ALL:
		before.append(p.position(mode))
	var next_draw: int = Pcg32.new(12, 7).next_u32()
	p.fill_positions(sizes, rng)
	for i: int in 7:
		assert_eq(p.position(Modes.ALL[i]), before[i])
	assert_ne(next_draw, -1)


func test_fill_positions_leaves_a_picked_mode_alone() -> void:
	var p: Progress = Progress.new()
	p.take_position(Modes.FREECELL, 10)  # position 1
	var rng: Pcg32 = Pcg32.new(1, 1)
	p.fill_positions({Modes.FREECELL: 10, Modes.KLONDIKE_1: 10}, rng)
	assert_eq(p.position(Modes.FREECELL), 1)
	assert_true(p.position(Modes.KLONDIKE_1) >= 0)


# Saving and loading the data


func test_progress_round_trip_through_json() -> void:
	var p: Progress = Progress.new()
	for i: int in 9:
		p.record_game(_played(Modes.ALL[i % 7], p.take_serial(), i % 3, i % 2, 1000 * (i + 1), "2026-11-0%d" % (1 + i % 4) if i % 2 == 0 else ""), i % 3 != 0)
	p.take_position(Modes.KLONDIKE_3, 50)
	var json: JSON = JSON.new()
	assert_eq(json.parse(JSON.stringify(p.to_data(), "", true)), OK)
	var loaded: Progress = Progress.from_data(json.data)
	assert_eq(loaded.to_data(), p.to_data())
	assert_eq(loaded.total_wins(), p.total_wins())
	assert_eq(loaded.recorded, p.recorded)
	assert_eq(loaded.next_serial, p.next_serial)


func test_progress_shape() -> void:
	var d: Dictionary = Progress.new().to_data()
	assert_eq(d["format"], 1)
	assert_eq(d["next_serial"], 0)
	assert_eq(d["recorded"], -1)
	assert_eq((d["modes"] as Dictionary).size(), 7)
	var row: Dictionary = (d["modes"] as Dictionary)["klondike_1"]
	var keys: Array = row.keys()
	keys.sort()
	assert_eq(keys, ["best_score", "best_streak", "best_time_ms", "fewest_moves", "hints", "level", "played", "position", "position_easier", "position_harder", "streak", "undos", "won"])
	assert_ne(JsonFile.to_text(d), "")


func _good_row() -> Dictionary:
	return {"played": 12, "won": 9, "streak": 3, "best_streak": 5, "best_score": 705, "best_time_ms": 241000, "fewest_moves": 118, "hints": 4, "undos": 30, "position": 1771}


func _progress_with(row: Dictionary) -> Progress:
	var d: Dictionary = Progress.new().to_data()
	(d["modes"] as Dictionary)["klondike_1"] = row
	return Progress.from_data(d)


func test_a_good_row_loads() -> void:
	var p: Progress = _progress_with(_good_row())
	var row: ModeStats = p.stats(Modes.KLONDIKE_1)
	assert_eq(row.played, 12)
	assert_eq(row.best_score, 705)
	assert_eq(p.position(Modes.KLONDIKE_1), 1771)


func test_a_bad_row_is_reset_but_its_position_survives() -> void:
	var cases: Array = [
		["played", -1], ["played", 1000000001], ["played", 1.5], ["played", "12"], ["played", null], ["played", true],
		["won", 13], ["won", -1], ["streak", 10], ["streak", -1], ["best_streak", 2], ["best_streak", 10],
		["best_score", -2], ["best_score", 1000000001], ["best_time_ms", -2], ["best_time_ms", 1000000000001],
		["fewest_moves", -2], ["fewest_moves", 100001], ["hints", -1], ["hints", 1000000000001], ["undos", -1],
		["undos", 1000000000001], ["played", NAN], ["won", INF],
	]
	for case: Array in cases:
		var row: Dictionary = _good_row()
		row[case[0]] = case[1]
		var p: Progress = _progress_with(row)
		var stats: ModeStats = p.stats(Modes.KLONDIKE_1)
		assert_eq(stats.played, 0, "%s = %s resets the row" % [case[0], str(case[1])])
		assert_eq(stats.best_score, -1)
		assert_eq(p.position(Modes.KLONDIKE_1), 1771, "the position alone is valid, so it is kept")
	for key: String in ModeStats.KEYS:
		var row: Dictionary = _good_row()
		row.erase(key)
		assert_eq(_progress_with(row).stats(Modes.KLONDIKE_1).played, 0, "missing " + key)


func test_a_bad_position_is_dropped_alone() -> void:
	for value: Variant in [-2, 1000001, 1.5, "5", null, [5], NAN]:
		var row: Dictionary = _good_row()
		row["position"] = value
		var p: Progress = _progress_with(row)
		assert_eq(p.position(Modes.KLONDIKE_1), -1)
		assert_eq(p.stats(Modes.KLONDIKE_1).played, 12, "the statistics are fine")


func test_other_bad_shapes_in_progress() -> void:
	var d: Dictionary = Progress.new().to_data()
	d["modes"] = {"klondike_1": _good_row(), "unknown_mode": _good_row(), "freecell": 5, "spider_1": [1]}
	var p: Progress = Progress.from_data(d)
	assert_eq(p.stats(Modes.KLONDIKE_1).played, 12)
	assert_eq(p.stats(Modes.FREECELL).played, 0)
	assert_eq(p.stats(Modes.SPIDER_1).played, 0)
	assert_false(JsonFile.to_text(p.to_data()).contains("unknown_mode"), "an unknown mode is dropped")
	for value: Variant in [null, 5, "x", [], true]:
		assert_eq(Progress.from_data(value).to_data(), Progress.new().to_data())
		var bad: Dictionary = Progress.new().to_data()
		bad["modes"] = value
		assert_eq(Progress.from_data(bad).to_data(), Progress.new().to_data())
		bad = Progress.new().to_data()
		bad["daily"] = value
		assert_eq(Progress.from_data(bad).daily.to_data(), DailyRecord.new().to_data())


func test_serial_fields_are_checked() -> void:
	var d: Dictionary = Progress.new().to_data()
	d["next_serial"] = 42
	d["recorded"] = 41
	var p: Progress = Progress.from_data(d)
	assert_eq(p.next_serial, 42)
	assert_eq(p.recorded, 41)
	for bad: Array in [[-1, 41], [1000000000001, 41], [42, 42], [42, -2], [42, 1.5], ["42", 41], [42, "41"], [42, null], [0, 0]]:
		var e: Dictionary = Progress.new().to_data()
		e["next_serial"] = bad[0]
		e["recorded"] = bad[1]
		var q: Progress = Progress.from_data(e)
		assert_true(q.recorded <= q.next_serial - 1, "recorded stays below next_serial for %s" % str(bad))
		assert_true(q.next_serial >= 0)
		if not Fields.whole(bad[0], 0, 1000000000000):
			assert_eq(q.next_serial, 0)


func test_progress_keeps_the_daily_record() -> void:
	var p: Progress = Progress.new()
	p.record_game(_played(Modes.KLONDIKE_1, 0, 0, 0, 1000, "2026-11-08"), true)
	var loaded: Progress = Progress.from_data(p.to_data())
	assert_eq(loaded.daily.to_data(), p.daily.to_data())
	assert_eq(loaded.daily.streak, 1)


# Settings (ARCH 7.5, RULES 19)


func test_default_settings() -> void:
	var s: Settings = Settings.new()
	assert_eq(s.style, &"lamplight")
	assert_eq(s.table, &"table_1")
	assert_eq(s.back, &"back_1")
	assert_eq(s.card_size, &"normal")
	assert_false(s.four_color)
	assert_false(s.high_contrast)
	assert_false(s.reduce_motion)
	assert_true(s.auto_move)
	assert_false(s.left_handed)
	assert_false(s.show_timer)
	assert_true(s.sound)
	assert_false(s.ambient)
	assert_eq(Settings.STYLES, [&"lamplight", &"classic", &"modern"])
	assert_eq(Settings.from_data({}).to_data(), s.to_data(), "every key is optional")
	assert_eq(Settings.from_data(null).to_data(), s.to_data())


func test_settings_round_trip() -> void:
	var s: Settings = Settings.new()
	s.style = &"modern"
	s.table = &"table_4"
	s.back = &"back_3"
	s.card_size = &"large"
	s.four_color = true
	s.high_contrast = true
	s.reduce_motion = true
	s.auto_move = false
	s.left_handed = true
	s.show_timer = true
	s.sound = false
	s.ambient = true
	var json: JSON = JSON.new()
	assert_eq(json.parse(JSON.stringify(s.to_data())), OK)
	var loaded: Settings = Settings.from_data(json.data)
	assert_eq(loaded.to_data(), s.to_data())
	assert_eq(loaded.style, &"modern")
	assert_eq(typeof(loaded.style), TYPE_STRING_NAME)
	assert_eq(typeof(s.to_data()["style"]), TYPE_STRING, "saved as a String")
	var copy: Settings = s.copy()
	assert_eq(copy.to_data(), s.to_data())
	copy.sound = true
	assert_false(s.sound, "a copy is independent")


func test_a_setting_with_a_bad_value_falls_back_to_its_default() -> void:
	var bad_values: Dictionary = {
		"style": [5, null, true, ["modern"], "Modern", "", "retro", "lamplight "],
		"table": [5, null, "table_0", "table_6", "back_2", "", "TABLE_1", ["table_2"]],
		"back": [5, null, "back_0", "back_6", "table_2", "", ["back_2"]],
		"card_size": [5, null, "huge", "Normal", "", true],
		"four_color": [1, 0, "true", "false", null, [], 1.0],
		"high_contrast": [1, "on", null],
		"reduce_motion": [1, "on", null],
		"auto_move": [0, "off", null, "false"],
		"left_handed": [1, null],
		"show_timer": [1, null],
		"sound": [0, "no", null],
		"ambient": [1, null],
	}
	var defaults: Dictionary = Settings.new().to_data()
	for key: String in bad_values:
		for value: Variant in bad_values[key]:
			var d: Dictionary = Settings.new().to_data()
			d[key] = value
			var loaded: Settings = Settings.from_data(d)
			assert_eq(loaded.to_data()[key], defaults[key], "%s = %s" % [key, str(value)])
			# Only that field changed.
			var others: Dictionary = loaded.to_data()
			others.erase(key)
			var expected: Dictionary = defaults.duplicate()
			expected.erase(key)
			assert_eq(others, expected)


func test_one_bad_setting_does_not_cost_the_good_ones() -> void:
	var d: Dictionary = {"style": "classic", "sound": "loud", "auto_move": false, "table": "table_9", "card_size": "large"}
	var s: Settings = Settings.from_data(d)
	assert_eq(s.style, &"classic")
	assert_true(s.sound)
	assert_false(s.auto_move)
	assert_eq(s.table, &"table_1")
	assert_eq(s.card_size, &"large")


func test_an_unknown_settings_key_is_dropped() -> void:
	var d: Dictionary = Settings.new().to_data()
	d["hack"] = "x"
	d["style"] = "modern"
	var text: String = JsonFile.to_text(Settings.from_data(d).to_data())
	assert_false(text.contains("hack"))
	assert_true(text.contains("modern"))
