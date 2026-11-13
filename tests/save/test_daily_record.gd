# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## DailyRecord (ARCH 7.5 steps 1 to 4, RULES 16.4 to 16.7) and Unlocks (RULES 15).


func _record() -> DailyRecord:
	return DailyRecord.new()


func test_the_first_win_starts_the_streak() -> void:
	var r: DailyRecord = _record()
	r.record_end("2026-11-08", Modes.KLONDIKE_1, true, 650, 131, 300500)
	assert_eq(r.day, "2026-11-08")
	assert_eq(r.streak, 1)
	assert_eq(r.best_streak, 1)
	assert_eq(r.last_win, "2026-11-08")
	assert_eq(r.result("2026-11-08", Modes.KLONDIKE_1), {"state": "won", "score": 650, "moves": 131, "time_ms": 300500})
	assert_eq(r.result("2026-11-08", Modes.FREECELL), {}, "no result for another mode")
	assert_eq(r.result("2026-11-09", Modes.KLONDIKE_1), {}, "no result for another day")


func test_the_streak_steps_of_rules_16_5() -> void:
	var r: DailyRecord = _record()
	r.record_end("2026-11-08", Modes.KLONDIKE_1, true, 1, 1, 1)
	r.record_end("2026-11-09", Modes.FREECELL, true, 1, 1, 1)
	assert_eq(r.streak, 2, "the day after")
	r.record_end("2026-11-09", Modes.TRIPEAKS, true, 1, 1, 1)
	assert_eq(r.streak, 2, "a second win the same day changes nothing")
	r.record_end("2026-11-11", Modes.SPIDER_1, true, 1, 1, 1)
	assert_eq(r.streak, 1, "a gap of two days starts again")
	assert_eq(r.best_streak, 2, "the best stays")
	assert_eq(r.last_win, "2026-11-11")
	r.record_end("2026-11-12", Modes.SPIDER_1, true, 1, 1, 1)
	r.record_end("2026-11-13", Modes.SPIDER_1, true, 1, 1, 1)
	assert_eq(r.streak, 3)
	assert_eq(r.best_streak, 3)


func test_the_streak_crosses_month_and_year_ends() -> void:
	var r: DailyRecord = _record()
	r.record_end("2027-12-31", Modes.KLONDIKE_1, true, 1, 1, 1)
	r.record_end("2028-01-01", Modes.KLONDIKE_1, true, 1, 1, 1)
	r.record_end("2028-01-02", Modes.KLONDIKE_1, true, 1, 1, 1)
	assert_eq(r.streak, 3)
	var leap: DailyRecord = _record()
	leap.record_end("2028-02-28", Modes.KLONDIKE_1, true, 1, 1, 1)
	leap.record_end("2028-02-29", Modes.KLONDIKE_1, true, 1, 1, 1)
	leap.record_end("2028-03-01", Modes.KLONDIKE_1, true, 1, 1, 1)
	assert_eq(leap.streak, 3)


func test_a_win_for_an_earlier_date_never_raises_the_streak() -> void:
	var r: DailyRecord = _record()
	r.record_end("2026-11-10", Modes.KLONDIKE_1, true, 500, 100, 1000)
	r.record_end("2026-11-09", Modes.FREECELL, true, 200, 50, 500)
	assert_eq(r.streak, 1)
	assert_eq(r.last_win, "2026-11-10", "L is only 1 day after: nothing is cut")
	assert_eq(r.day, "2026-11-09", "the results move to the date of the game (RULES 16.11.2)")
	assert_eq(r.result("2026-11-09", Modes.FREECELL)["state"], "won")
	assert_eq(r.result("2026-11-09", Modes.KLONDIKE_1), {}, "the other date's results were cleared")
	assert_eq(r.result("2026-11-10", Modes.KLONDIKE_1), {})
	# A loss for another date clears and replaces the results too, and never touches the streak.
	r.record_end("2026-11-01", Modes.TRIPEAKS, false, 0, 1, 1)
	assert_eq(r.day, "2026-11-01")
	assert_eq(r.results.size(), 1)
	assert_eq(r.streak, 1)
	assert_eq(r.last_win, "2026-11-10")


func test_a_future_result_day_is_replaced_by_the_result_for_today() -> void:
	var r: DailyRecord = _record()
	r.record_end("2026-11-20", Modes.KLONDIKE_1, true, 1, 1, 1)
	assert_eq(r.day, "2026-11-20")
	r.record_end("2026-11-12", Modes.FREECELL, false, 120, 40, 95000)
	assert_eq(r.day, "2026-11-12")
	assert_eq(r.result("2026-11-12", Modes.FREECELL)["state"], "played", "today's daily is never blocked")
	assert_eq(r.result("2026-11-20", Modes.KLONDIKE_1), {})
	assert_eq(r.streak, 1, "a game that is not won changes nothing")
	assert_eq(r.last_win, "2026-11-20")


func test_a_played_day_never_moves_the_streak() -> void:
	var r: DailyRecord = _record()
	r.record_end("2026-11-08", Modes.KLONDIKE_1, true, 1, 1, 1)
	r.record_end("2026-11-09", Modes.FREECELL, false, 120, 40, 95000)
	assert_eq(r.streak, 1)
	assert_eq(r.last_win, "2026-11-08")
	assert_eq(r.result("2026-11-09", Modes.FREECELL)["state"], "played")


func test_a_played_day_that_later_becomes_won_counts_for_the_streak() -> void:
	var r: DailyRecord = _record()
	r.record_end("2026-11-08", Modes.KLONDIKE_1, true, 1, 1, 1)
	r.record_end("2026-11-09", Modes.FREECELL, false, 120, 40, 95000)
	assert_eq(r.streak, 1)
	r.record_end("2026-11-09", Modes.FREECELL, true, 520, 90, 400000)
	assert_eq(r.result("2026-11-09", Modes.FREECELL), {"state": "won", "score": 520, "moves": 90, "time_ms": 400000})
	assert_eq(r.streak, 2, "RULES 16.4.2: the later win counts like any first win of the day")
	assert_eq(r.best_streak, 2)


func test_a_won_result_never_changes() -> void:
	var r: DailyRecord = _record()
	r.record_end("2026-11-08", Modes.KLONDIKE_1, true, 650, 131, 300500)
	r.record_end("2026-11-08", Modes.KLONDIKE_1, true, 999, 10, 10)
	assert_eq(r.result("2026-11-08", Modes.KLONDIKE_1), {"state": "won", "score": 650, "moves": 131, "time_ms": 300500})
	r.record_end("2026-11-08", Modes.KLONDIKE_1, false, 5, 5, 5)
	assert_eq(r.result("2026-11-08", Modes.KLONDIKE_1)["state"], "won", "a later loss does not undo it")
	assert_eq(r.streak, 1)


func test_a_played_result_keeps_the_first_play() -> void:
	var r: DailyRecord = _record()
	r.record_end("2026-11-08", Modes.TRIPEAKS, false, 100, 20, 5000)
	r.record_end("2026-11-08", Modes.TRIPEAKS, false, 900, 90, 9000)
	assert_eq(r.result("2026-11-08", Modes.TRIPEAKS), {"state": "played", "score": 100, "moves": 20, "time_ms": 5000})


func test_a_new_day_empties_the_results() -> void:
	var r: DailyRecord = _record()
	r.record_end("2026-11-08", Modes.KLONDIKE_1, true, 1, 1, 1)
	r.record_end("2026-11-08", Modes.FREECELL, false, 1, 1, 1)
	assert_eq(r.results.size(), 2)
	r.record_end("2026-11-09", Modes.SPIDER_1, false, 1, 1, 1)
	assert_eq(r.day, "2026-11-09")
	assert_eq(r.results.size(), 1)
	assert_eq(r.result("2026-11-08", Modes.KLONDIKE_1), {})


func test_modes_outside_the_daily_list_and_bad_keys_are_ignored() -> void:
	var r: DailyRecord = _record()
	r.record_end("2026-11-08", Modes.KLONDIKE_3, true, 1, 1, 1)
	r.record_end("2026-11-08", Modes.SPIDER_4, true, 1, 1, 1)
	r.record_end("not a date", Modes.KLONDIKE_1, true, 1, 1, 1)
	r.record_end("", Modes.KLONDIKE_1, true, 1, 1, 1)
	r.record_end("2026-02-30", Modes.KLONDIKE_1, true, 1, 1, 1)
	assert_eq(r.day, "")
	assert_eq(r.streak, 0)
	assert_eq(r.results.size(), 0)


func test_values_are_held_inside_their_ceilings() -> void:
	var r: DailyRecord = _record()
	r.record_end("2026-11-08", Modes.KLONDIKE_1, true, 99999999999, 99999999, 99999999999999)
	var result: Dictionary = r.result("2026-11-08", Modes.KLONDIKE_1)
	assert_eq(result["score"], 1000000000)
	assert_eq(result["moves"], 1000000)
	assert_eq(result["time_ms"], 1000000000000)
	r.record_end("2026-11-09", Modes.KLONDIKE_1, false, -5, -5, -5)
	assert_eq(r.result("2026-11-09", Modes.KLONDIKE_1)["score"], 0)
	assert_not_null(DailyRecord.from_data(r.to_data()))
	assert_eq(DailyRecord.from_data(r.to_data()).to_data(), r.to_data(), "what the game writes, it reads back")


func test_the_shown_streak() -> void:
	var r: DailyRecord = _record()
	assert_eq(r.shown_streak("2026-11-08"), 0, "no win yet")
	r.record_end("2026-11-07", Modes.KLONDIKE_1, true, 1, 1, 1)
	r.record_end("2026-11-08", Modes.KLONDIKE_1, true, 1, 1, 1)
	assert_eq(r.shown_streak("2026-11-08"), 2, "today is the last win")
	assert_eq(r.shown_streak("2026-11-09"), 2, "today is the day after: still alive")
	assert_eq(r.shown_streak("2026-11-10"), 0, "a day was missed")
	assert_eq(r.shown_streak("2026-11-07"), 2, "a clock set back: the last win is after today, so the streak shows (RULES 16.11.3)")
	assert_eq(r.shown_streak("2026-01-01"), 2)
	assert_eq(r.shown_streak("garbage"), 0)


func test_record_round_trip() -> void:
	var r: DailyRecord = _record()
	r.record_end("2026-11-08", Modes.KLONDIKE_1, true, 650, 131, 300500)
	r.record_end("2026-11-08", Modes.FREECELL, false, 120, 40, 95000)
	var again: DailyRecord = DailyRecord.from_data(r.to_data())
	assert_eq(again.to_data(), r.to_data())
	var json: JSON = JSON.new()
	assert_eq(json.parse(JSON.stringify(r.to_data())), OK)
	assert_eq(DailyRecord.from_data(json.data).to_data(), r.to_data(), "through JSON, where numbers are floats")
	assert_eq(DailyRecord.from_data(null).to_data(), _record().to_data())


func _good_data() -> Dictionary:
	return {
		"day": "2026-11-08",
		"results": {"klondike_1": {"state": "won", "score": 650, "moves": 131, "time_ms": 300500}},
		"streak": 3, "best_streak": 7, "last_win": "2026-11-08",
	}


func test_a_bad_daily_object_is_reset_to_empty() -> void:
	var empty: Dictionary = _record().to_data()
	assert_ne(DailyRecord.from_data(_good_data()).to_data(), empty, "the good one loads")
	var cases: Array = [
		["day", "2026-13-01"], ["day", 5], ["day", null], ["last_win", "yesterday"], ["last_win", 5], ["streak", -1],
		["streak", 100001], ["streak", 1.5], ["streak", "3"], ["streak", 8], ["best_streak", 2], ["best_streak", 100001],
		["best_streak", true], ["results", []], ["results", "x"], ["results", null],
		["results", {"klondike_3": {"state": "won", "score": 1, "moves": 1, "time_ms": 1}}],
		["results", {"klondike_1": {"state": "lost", "score": 1, "moves": 1, "time_ms": 1}}],
		["results", {"klondike_1": {"state": "won", "score": -1, "moves": 1, "time_ms": 1}}],
		["results", {"klondike_1": {"state": "won", "score": 1000000001, "moves": 1, "time_ms": 1}}],
		["results", {"klondike_1": {"state": "won", "score": 1, "moves": 1000001, "time_ms": 1}}],
		["results", {"klondike_1": {"state": "won", "score": 1, "moves": 1, "time_ms": 1000000000001}}],
		["results", {"klondike_1": {"state": "won", "score": 1, "moves": 1}}],
		["results", {"klondike_1": {"state": 5, "score": 1, "moves": 1, "time_ms": 1}}],
		["results", {"klondike_1": 5}], ["results", {5: {"state": "won", "score": 1, "moves": 1, "time_ms": 1}}],
	]
	for case: Array in cases:
		var d: Dictionary = _good_data()
		d[case[0]] = case[1]
		assert_eq(DailyRecord.from_data(d).to_data(), empty, "%s = %s" % [case[0], str(case[1])])
	var no_day: Dictionary = _good_data()
	no_day["day"] = ""
	assert_eq(DailyRecord.from_data(no_day).to_data(), empty, "results with no day")
	for key: String in ["day", "results", "streak", "best_streak", "last_win"]:
		var missing: Dictionary = _good_data()
		missing.erase(key)
		assert_eq(DailyRecord.from_data(missing).to_data(), empty, "missing " + key)


# Unlocks (RULES 15, ARCH 7.8)


func test_unlock_thresholds() -> void:
	var expected: Array = [[1, &"back_2"], [3, &"table_2"], [6, &"back_3"], [10, &"table_3"], [20, &"back_4"], [35, &"table_4"], [50, &"back_5"], [75, &"table_5"]]
	assert_eq(Unlocks.THRESHOLDS, expected)
	for entry: Array in expected:
		var id: StringName = entry[1]
		var needed: int = entry[0]
		assert_false(Unlocks.is_open(id, needed - 1), "%s at %d wins" % [id, needed - 1])
		assert_true(Unlocks.is_open(id, needed), "%s at %d wins" % [id, needed])
		assert_true(Unlocks.is_open(id, needed + 100))
		assert_eq(Unlocks.wins_needed(id, needed - 1), 1)
		assert_eq(Unlocks.wins_needed(id, needed), 0)
	assert_true(Unlocks.is_open(&"table_1", 0), "Style's own table is always open")
	assert_true(Unlocks.is_open(&"back_1", 0))
	assert_false(Unlocks.is_open(&"table_9", 1000), "an unknown id")
	assert_false(Unlocks.is_open(&"", 1000))
	assert_eq(Unlocks.wins_needed(&"table_9", 0), 0)
	assert_eq(Unlocks.wins_needed(&"back_2", 0), 1)
	assert_eq(Unlocks.wins_needed(&"table_5", 70), 5)


func test_id_lists() -> void:
	assert_eq(Unlocks.TABLES, [&"table_1", &"table_2", &"table_3", &"table_4", &"table_5"])
	assert_eq(Unlocks.BACKS, [&"back_1", &"back_2", &"back_3", &"back_4", &"back_5"])
	assert_eq(Unlocks.THRESHOLDS.size(), 8)
	for entry: Array in Unlocks.THRESHOLDS:
		assert_true(Unlocks.TABLES.has(entry[1]) or Unlocks.BACKS.has(entry[1]))


func test_newly_open() -> void:
	assert_eq(Unlocks.newly_open(0, 1), [&"back_2"])
	assert_eq(Unlocks.newly_open(2, 3), [&"table_2"])
	assert_eq(Unlocks.newly_open(1, 2), [])
	assert_eq(Unlocks.newly_open(0, 6), [&"back_2", &"table_2", &"back_3"])
	assert_eq(Unlocks.newly_open(5, 5), [])
	assert_eq(Unlocks.newly_open(74, 75), [&"table_5"])
	assert_eq(Unlocks.newly_open(0, 1000).size(), 8)
	assert_eq(Unlocks.newly_open(10, 3), [], "wins never go down")


# RULES 16.11: saved dates after today and the 2 day limit


func _wins(r: DailyRecord, first: int, last: int) -> void:
	for day: int in range(first, last + 1):
		r.record_end("2026-11-%02d" % day, Modes.KLONDIKE_1, true, 1, 1, 1)


func test_example_1_the_clock_set_ahead_and_back() -> void:
	var r: DailyRecord = _record()
	_wins(r, 7, 11)
	assert_eq(r.streak, 5)
	assert_eq(r.last_win, "2026-11-11")
	r.record_end("2026-11-20", Modes.KLONDIKE_1, true, 1, 1, 1)
	assert_eq(r.streak, 1, "20 Nov is not the day after 11 Nov")
	assert_eq(r.last_win, "2026-11-20")
	assert_eq(r.shown_streak("2026-11-12"), 1)
	for mode: StringName in Daily.MODES:
		assert_eq(r.result("2026-11-12", mode), {}, "not played yet for any game on 12 Nov")
	r.record_end("2026-11-12", Modes.FREECELL, true, 520, 90, 400000)
	assert_eq(r.day, "2026-11-12")
	assert_eq(r.result("2026-11-12", Modes.FREECELL)["state"], "won")
	assert_eq(r.result("2026-11-12", Modes.KLONDIKE_1), {})
	assert_eq(r.streak, 1, "k = 1 minus 6 is below 1: 0, then 1 for the win")
	assert_eq(r.last_win, "2026-11-12")
	r.record_end("2026-11-13", Modes.FREECELL, true, 520, 90, 400000)
	assert_eq(r.streak, 2)
	assert_true(r.best_streak >= 5, "the best never goes down")


func test_example_2_a_flight_west() -> void:
	var r: DailyRecord = _record()
	_wins(r, 6, 13)
	assert_eq(r.streak, 8)
	assert_eq(r.last_win, "2026-11-13")
	assert_eq(r.shown_streak("2026-11-12"), 8)
	assert_eq(r.result("2026-11-12", Modes.KLONDIKE_1), {}, "the results are for 13 Nov")
	r.record_end("2026-11-12", Modes.KLONDIKE_1, true, 650, 131, 300500)
	assert_eq(r.day, "2026-11-12")
	assert_eq(r.streak, 8, "L is only 1 day after 12 Nov: nothing is cut, and a win before L adds nothing")
	assert_eq(r.last_win, "2026-11-13")
	assert_eq(r.shown_streak("2026-11-13"), 8)
	r.record_end("2026-11-14", Modes.KLONDIKE_1, true, 1, 1, 1)
	assert_eq(r.streak, 9)


func test_example_3_trying_to_farm() -> void:
	var r: DailyRecord = _record()
	_wins(r, 3, 12)
	assert_eq(r.streak, 10)
	_wins(r, 13, 16)
	assert_eq(r.streak, 14)
	assert_eq(r.last_win, "2026-11-16")
	assert_eq(r.shown_streak("2026-11-12"), 14, "for four future deals really won")
	# Branch 1: no daily from 12 to 16, then a win on 17.
	var later: DailyRecord = DailyRecord.from_data(r.to_data())
	later.record_end("2026-11-17", Modes.KLONDIKE_1, true, 1, 1, 1)
	assert_eq(later.streak, 15, "the same as winning every day from 13 to 17")
	# Branch 2: a win on 12 Nov again.
	r.record_end("2026-11-12", Modes.FREECELL, true, 1, 1, 1)
	assert_eq(r.streak, 12, "k = 14 minus 2, and the win itself adds nothing")
	assert_eq(r.last_win, "2026-11-14")
	r.record_end("2026-11-13", Modes.KLONDIKE_1, true, 1, 1, 1)
	r.record_end("2026-11-14", Modes.KLONDIKE_1, true, 1, 1, 1)
	assert_eq(r.streak, 12, "wins on 13 and 14 Nov add nothing")
	r.record_end("2026-11-15", Modes.KLONDIKE_1, true, 1, 1, 1)
	assert_eq(r.streak, 13, "the same as winning every day from 13 to 15")
	assert_true(r.best_streak >= 14)


func test_the_2_day_limit_edges() -> void:
	# L exactly 2 days after W: kept whole.
	var exact: DailyRecord = _record()
	_wins(exact, 10, 12)
	assert_eq(exact.streak, 3)
	exact.record_end("2026-11-10", Modes.FREECELL, true, 1, 1, 1)
	assert_eq(exact.streak, 3)
	assert_eq(exact.last_win, "2026-11-12")
	# L 3 days after W: cut to k with L = W + 2.
	var three: DailyRecord = _record()
	_wins(three, 11, 13)
	three.record_end("2026-11-10", Modes.FREECELL, true, 1, 1, 1)
	assert_eq(three.streak, 2, "k = 3 minus 1")
	assert_eq(three.last_win, "2026-11-12")
	# k of 0 or below: cleared, then the win makes 1.
	var gone: DailyRecord = _record()
	_wins(gone, 14, 15)
	gone.record_end("2026-11-10", Modes.FREECELL, true, 1, 1, 1)
	assert_eq(gone.streak, 1, "k = 2 minus 3 is below 1")
	assert_eq(gone.last_win, "2026-11-10")
	var zero: DailyRecord = _record()
	_wins(zero, 13, 15)
	zero.record_end("2026-11-10", Modes.FREECELL, true, 1, 1, 1)
	assert_eq(zero.streak, 1, "k = 3 minus 3 is 0")
	assert_eq(zero.last_win, "2026-11-10")
	# The cut works across a month end.
	var month: DailyRecord = _record()
	for key: String in ["2026-11-29", "2026-11-30", "2026-12-01", "2026-12-02"]:
		month.record_end(key, Modes.KLONDIKE_1, true, 1, 1, 1)
	assert_eq(month.streak, 4)
	month.record_end("2026-11-28", Modes.FREECELL, true, 1, 1, 1)
	assert_eq(month.streak, 2, "E is 30 Nov, L 2 Dec: k = 4 minus 2")
	assert_eq(month.last_win, "2026-11-30")


func test_a_cut_never_lowers_the_best_streak() -> void:
	var r: DailyRecord = _record()
	_wins(r, 1, 9)
	assert_eq(r.best_streak, 9)
	r.record_end("2026-11-25", Modes.KLONDIKE_1, true, 1, 1, 1)
	assert_eq(r.streak, 1)
	r.record_end("2026-11-02", Modes.FREECELL, true, 1, 1, 1)
	assert_eq(r.streak, 1, "cut to nothing, then 1")
	assert_eq(r.best_streak, 9)


func test_only_a_daily_win_cuts_the_streak() -> void:
	var r: DailyRecord = _record()
	_wins(r, 1, 6)
	r.record_end("2026-10-01", Modes.FREECELL, false, 1, 1, 1)
	assert_eq(r.streak, 6, "a daily that is not won never cuts")
	assert_eq(r.last_win, "2026-11-06")
	r.record_end("2026-10-01", Modes.KLONDIKE_3, true, 1, 1, 1)
	assert_eq(r.streak, 6, "a game outside the daily modes never cuts")
	assert_eq(r.shown_streak("2026-10-01"), 6, "viewing never cuts")
	assert_eq(r.streak, 6)


# Daily.key_of (ARCH 7.8)


func test_key_of_round_trips_over_the_whole_range() -> void:
	for day: int in range(-9497, 63917):
		var key: String = Daily.key_of(day)
		if key == "" or Daily.day_number(key) != day:
			fail("day %d gave [%s]" % [day, key])
			return
	assert_eq(Daily.key_of(-9497), "2000-01-01")
	assert_eq(Daily.key_of(63916), "2200-12-31")
	assert_eq(Daily.key_of(0), "2026-01-01")
	assert_eq(Daily.key_of(311), "2026-11-08")
	assert_eq(Daily.key_of(-1), "2025-12-31")
	assert_eq(Daily.key_of(789), "2028-02-29", "a leap day")
	assert_eq(Daily.key_of(790), "2028-03-01")
	assert_eq(Daily.key_of(364), "2026-12-31")
	assert_eq(Daily.key_of(365), "2027-01-01")


func test_key_of_outside_the_range_is_empty() -> void:
	assert_eq(Daily.key_of(-9498), "")
	assert_eq(Daily.key_of(63917), "")
	assert_eq(Daily.key_of(-1000000), "")
	assert_eq(Daily.key_of(1000000), "")


func test_key_of_a_valid_key_round_trips_the_other_way() -> void:
	for key: String in ["2000-02-29", "2100-02-28", "2100-03-01", "2200-02-28", "2024-12-31", "2026-02-28", "2026-03-01"]:
		assert_true(Fields.date_key(key), key)
		assert_eq(Daily.key_of(Daily.day_number(key)), key)
