# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## Fields (ARCH 7.8) and Daily (RULES 16, ARCH 7.8 vectors).


func test_whole_accepts_ints_and_whole_floats_in_range() -> void:
	assert_true(Fields.whole(5, 0, 10))
	assert_true(Fields.whole(0, 0, 10))
	assert_true(Fields.whole(10, 0, 10))
	assert_true(Fields.whole(5.0, 0, 10))
	assert_true(Fields.whole(1000000000000.0, 0, 1000000000000))
	assert_true(Fields.whole(-1, -1, 5))


func test_whole_refuses_everything_else() -> void:
	assert_false(Fields.whole(11, 0, 10))
	assert_false(Fields.whole(-1, 0, 10))
	assert_false(Fields.whole(5.5, 0, 10))
	assert_false(Fields.whole(NAN, 0, 10))
	assert_false(Fields.whole(INF, 0, 10))
	assert_false(Fields.whole(-INF, -100, 10))
	assert_false(Fields.whole(1e30, 0, 1000000000000))
	assert_false(Fields.whole(true, 0, 10), "a bool is not a number")
	assert_false(Fields.whole("5", 0, 10))
	assert_false(Fields.whole(null, 0, 10))
	assert_false(Fields.whole([5], 0, 10))
	assert_false(Fields.whole({}, 0, 10))
	assert_false(Fields.whole(&"5", 0, 10))


func test_to_int() -> void:
	assert_eq(Fields.to_int(7.0), 7)
	assert_eq(Fields.to_int(7), 7)
	assert_eq(Fields.to_int(1000000000000.0), 1000000000000)


func test_date_key_accepts_real_dates_in_range() -> void:
	for key: String in ["2026-11-08", "2000-01-01", "2200-12-31", "2024-02-29", "2000-02-29", "2100-02-28", "2026-12-31"]:
		assert_true(Fields.date_key(key), key)


func test_date_key_refuses_the_rest() -> void:
	for key: String in ["1999-12-31", "2201-01-01", "2026-13-01", "2026-00-10", "2026-02-29", "2100-02-29", "2026-04-31",
			"2026-11-00", "2026-1-08", "20261108", "2026/11/08", "2026-11-08 ", " 2026-11-08", "", "abcd-ef-gh", "2026-11-0\uff18",
			"+026-11-08", "2026-11-+8"]:
		assert_false(Fields.date_key(key), "[%s]" % key)
	assert_false(Fields.date_key(20261108))
	assert_false(Fields.date_key(null))
	assert_false(Fields.date_key(["2026-11-08"]))
	assert_true(Fields.date_key(&"2026-11-08"), "a StringName holds the same text")


func test_day_number_vectors() -> void:
	var cases: Array = [
		["2026-01-01", 0], ["2026-11-08", 311], ["2025-12-31", -1], ["2026-12-31", 364], ["2027-01-01", 365],
		["2028-02-29", 789], ["2028-03-01", 790], ["2000-01-01", -9497], ["2200-12-31", 63916],
	]
	for case: Array in cases:
		assert_eq(Daily.day_number(case[0]), case[1], case[0])


func test_day_numbers_are_consecutive_across_every_month_end() -> void:
	var previous: int = Daily.day_number("2000-01-01")
	for year: int in range(2000, 2031):
		for month: int in range(1, 13):
			for day: int in range(1, Fields.days_in_month(year, month) + 1):
				var key: String = "%04d-%02d-%02d" % [year, month, day]
				var number: int = Daily.day_number(key)
				if not (year == 2000 and month == 1 and day == 1):
					assert_eq(number, previous + 1, key)
				previous = number


func test_day_number_of_a_bad_key_is_zero() -> void:
	assert_eq(Daily.day_number("nonsense"), 0)
	assert_eq(Daily.day_number(""), 0)


func test_entry_wraps_for_every_day() -> void:
	var days: Array[int] = [0, 311, -1, 364, 365, 789, 790, -9497, 63916]
	var expected: Array[int] = [0, 311, 4999, 364, 365, 789, 790, 503, 3916]
	for i: int in days.size():
		assert_eq(Daily.entry(days[i], 5000), expected[i], "day %d" % days[i])
	assert_eq(Daily.entry(7, 1), 0)
	assert_eq(Daily.entry(7, 0), 0)
	assert_eq(Daily.entry(-1, 3), 2)


func test_today_key_from_a_date_dictionary() -> void:
	assert_eq(Daily.today_key({"year": 2026, "month": 11, "day": 8, "weekday": 0, "dst": false}), "2026-11-08")
	assert_eq(Daily.today_key({"year": 2026, "month": 2, "day": 29}), "", "not a real date")
	assert_eq(Daily.today_key({"year": 1999, "month": 1, "day": 1}), "", "before 2000")
	assert_eq(Daily.today_key({"year": 2026, "month": 11}), "", "a missing key")
	assert_eq(Daily.today_key({"year": "2026", "month": 11, "day": 8}), "", "a wrong type")
	assert_eq(Daily.today_key({}), "")


func test_the_daily_modes() -> void:
	assert_eq(Daily.MODES.size(), 4)
	for mode: StringName in [Modes.KLONDIKE_1, Modes.SPIDER_1, Modes.FREECELL, Modes.TRIPEAKS]:
		assert_true(Daily.MODES.has(mode))
