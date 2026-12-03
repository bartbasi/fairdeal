# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## The level fields of Progress (ARCH 7.5, 7.8, 13.1; RULES 20.4, 20.5, 20.10).


func _good_row() -> Dictionary:
	return {"played": 12, "won": 9, "streak": 3, "best_streak": 5, "best_score": 705, "best_time_ms": 241000, "fewest_moves": 118, "hints": 4, "undos": 30, "position": 1771}


## A progress whose klondike_1 row is the good row plus the given extra keys.
func _with(extra: Dictionary, row: Dictionary = {}) -> Progress:
	var entry: Dictionary = row if not row.is_empty() else _good_row()
	for key: String in extra:
		entry[key] = extra[key]
	var d: Dictionary = Progress.new().to_data()
	(d["modes"] as Dictionary)["klondike_1"] = entry
	return Progress.from_data(d)


func _through_json(p: Progress) -> Progress:
	var json: JSON = JSON.new()
	assert_eq(json.parse(JSON.stringify(p.to_data(), "", true)), OK)
	return Progress.from_data(json.data)


# Constants and defaults


func test_the_constants() -> void:
	assert_eq(Progress.ANY, &"any")
	assert_eq(Progress.LEVELS, [&"easier", &"harder"])
	assert_eq(Progress.CHOICES, [&"any", &"easier", &"harder"])
	assert_eq(Progress.FORMAT, 1, "the format stays 1")
	assert_eq(Progress.MAX_POSITION, 1000000)


func test_defaults() -> void:
	var p: Progress = Progress.new()
	for mode: StringName in Modes.ALL:
		assert_eq(p.level_choice(mode), &"any", String(mode))
		assert_eq(p.level_position(mode, &"easier"), -1)
		assert_eq(p.level_position(mode, &"harder"), -1)
	assert_eq(p.level_choice(&"nonsense"), &"any")
	assert_eq(p.level_position(&"nonsense", &"easier"), -1)
	assert_eq(p.level_position(&"freecell", &"middling"), -1)
	assert_eq(p.level_position(&"freecell", &""), -1)


func test_the_row_holds_the_three_keys_for_every_mode() -> void:
	var d: Dictionary = Progress.new().to_data()
	for mode: StringName in Modes.ALL:
		var row: Dictionary = (d["modes"] as Dictionary)[String(mode)]
		assert_eq(row["level"], "any")
		assert_eq(typeof(row["level"]), TYPE_STRING, "saved as a String")
		assert_eq(row["position_easier"], -1)
		assert_eq(row["position_harder"], -1)


# Round trip


func test_the_three_keys_round_trip_for_every_mode() -> void:
	var p: Progress = Progress.new()
	var i: int = 0
	for mode: StringName in Modes.ALL:
		p.set_level_choice(mode, Progress.CHOICES[i % 3])
		p.take_level_position(mode, &"easier", 1000 + i)  # position 1, then more
		for k: int in i:
			p.take_level_position(mode, &"easier", 1000 + i)
		for k: int in 2 * i + 1:
			p.take_level_position(mode, &"harder", 3000)
		i += 1
	var loaded: Progress = _through_json(p)
	assert_eq(loaded.to_data(), p.to_data())
	i = 0
	for mode: StringName in Modes.ALL:
		assert_eq(loaded.level_choice(mode), Progress.CHOICES[i % 3], String(mode))
		assert_eq(loaded.level_position(mode, &"easier"), i + 1)
		assert_eq(loaded.level_position(mode, &"harder"), 2 * i + 1)
		i += 1
	assert_false(JsonFile.to_text(p.to_data()).contains("\\"), "no backslash")
	assert_ne(JsonFile.to_text(p.to_data()), "")


func test_the_ceilings_round_trip() -> void:
	var loaded: Progress = _with({"level": "easier", "position_easier": 1000000, "position_harder": -1})
	assert_eq(loaded.level_choice(Modes.KLONDIKE_1), &"easier")
	assert_eq(loaded.level_position(Modes.KLONDIKE_1, &"easier"), 1000000)
	assert_eq(loaded.level_position(Modes.KLONDIKE_1, &"harder"), -1)
	assert_eq(_through_json(loaded).to_data(), loaded.to_data())


# Bad values fall back alone


func test_a_bad_choice_falls_back_alone() -> void:
	for value: Variant in ["Any", "EASIER", "Harder", "middle", "", " any", "easier ", 5, 1.5, null, true, ["easier"], {"a": 1}]:
		var p: Progress = _with({"level": value, "position_easier": 10, "position_harder": 20})
		assert_eq(p.level_choice(Modes.KLONDIKE_1), &"any", "level = %s" % str(value))
		assert_eq(p.level_position(Modes.KLONDIKE_1, &"easier"), 10)
		assert_eq(p.level_position(Modes.KLONDIKE_1, &"harder"), 20)
		assert_eq(p.stats(Modes.KLONDIKE_1).played, 12, "the statistics row is kept")
		assert_eq(p.position(Modes.KLONDIKE_1), 1771)


func test_a_bad_level_position_falls_back_alone() -> void:
	for value: Variant in [3.5, -2, 1000001, "5", null, [5], true, NAN, INF, -INF, 1e300]:
		var p: Progress = _with({"level": "harder", "position_easier": value, "position_harder": 20})
		assert_eq(p.level_position(Modes.KLONDIKE_1, &"easier"), -1, "position_easier = %s" % str(value))
		assert_eq(p.level_position(Modes.KLONDIKE_1, &"harder"), 20, "the other position is kept")
		assert_eq(p.level_choice(Modes.KLONDIKE_1), &"harder", "the choice is kept")
		assert_eq(p.stats(Modes.KLONDIKE_1).played, 12)
		assert_eq(p.position(Modes.KLONDIKE_1), 1771)
		var q: Progress = _with({"level": "harder", "position_easier": 10, "position_harder": value})
		assert_eq(q.level_position(Modes.KLONDIKE_1, &"harder"), -1, "position_harder = %s" % str(value))
		assert_eq(q.level_position(Modes.KLONDIKE_1, &"easier"), 10)
		assert_eq(q.level_choice(Modes.KLONDIKE_1), &"harder")


func test_a_bad_position_does_not_cost_the_level_keys() -> void:
	var p: Progress = _with({"position": 1000001, "level": "easier", "position_easier": 7, "position_harder": 9})
	assert_eq(p.position(Modes.KLONDIKE_1), -1)
	assert_eq(p.level_choice(Modes.KLONDIKE_1), &"easier")
	assert_eq(p.level_position(Modes.KLONDIKE_1, &"easier"), 7)
	assert_eq(p.level_position(Modes.KLONDIKE_1, &"harder"), 9)


func test_a_bad_statistics_row_keeps_all_three_keys() -> void:
	for key: String in ModeStats.KEYS:
		var row: Dictionary = _good_row()
		row[key] = -5
		var p: Progress = _with({"level": "harder", "position_easier": 11, "position_harder": 22}, row)
		assert_eq(p.stats(Modes.KLONDIKE_1).played, 0, "the row for %s is reset" % key)
		assert_eq(p.level_choice(Modes.KLONDIKE_1), &"harder", key)
		assert_eq(p.level_position(Modes.KLONDIKE_1, &"easier"), 11)
		assert_eq(p.level_position(Modes.KLONDIKE_1, &"harder"), 22)
	var missing: Dictionary = _good_row()
	missing.erase("hints")
	var q: Progress = _with({"level": "easier", "position_harder": 3}, missing)
	assert_eq(q.stats(Modes.KLONDIKE_1).played, 0)
	assert_eq(q.level_choice(Modes.KLONDIKE_1), &"easier")
	assert_eq(q.level_position(Modes.KLONDIKE_1, &"harder"), 3)


func test_each_key_is_optional() -> void:
	var p: Progress = _with({"position_harder": 5})
	assert_eq(p.level_choice(Modes.KLONDIKE_1), &"any")
	assert_eq(p.level_position(Modes.KLONDIKE_1, &"easier"), -1)
	assert_eq(p.level_position(Modes.KLONDIKE_1, &"harder"), 5)


func test_a_save_from_before_levels_loads_with_any_and_fresh_positions() -> void:
	# RULES 20.10.1: no level keys at all, in any mode.
	var d: Dictionary = Progress.new().to_data()
	for mode: StringName in Modes.ALL:
		var row: Dictionary = (d["modes"] as Dictionary)[String(mode)]
		row.erase("level")
		row.erase("position_easier")
		row.erase("position_harder")
		row["position"] = 42
	d["next_serial"] = 9
	d["recorded"] = 8
	var p: Progress = Progress.from_data(d)
	assert_eq(p.next_serial, 9)
	assert_eq(p.recorded, 8)
	for mode: StringName in Modes.ALL:
		assert_eq(p.level_choice(mode), &"any")
		assert_eq(p.level_position(mode, &"easier"), -1)
		assert_eq(p.level_position(mode, &"harder"), -1)
		assert_eq(p.position(mode), 42, "the old position is untouched")
	# Filled as on a fresh install.
	var sizes: Dictionary = {}
	for mode: StringName in Modes.ALL:
		sizes[mode] = {&"easier": 1500, &"harder": 3500}
	p.fill_level_positions(sizes, Pcg32.new(3, 7))
	for mode: StringName in Modes.ALL:
		assert_true(p.level_position(mode, &"easier") >= 0 and p.level_position(mode, &"easier") < 1500)
		assert_true(p.level_position(mode, &"harder") >= 0 and p.level_position(mode, &"harder") < 3500)


func test_a_level_key_of_a_wrong_mode_shape_is_ignored() -> void:
	var d: Dictionary = Progress.new().to_data()
	d["modes"] = {"klondike_1": 5, "freecell": {"level": "harder"}, "unknown_mode": {"level": "harder"}}
	var p: Progress = Progress.from_data(d)
	assert_eq(p.level_choice(Modes.KLONDIKE_1), &"any")
	assert_eq(p.level_choice(Modes.FREECELL), &"harder", "kept although the statistics row is missing keys")
	assert_eq(p.level_choice(&"unknown_mode"), &"any")
	assert_false(JsonFile.to_text(p.to_data()).contains("unknown_mode"))


# set_level_choice


func test_set_level_choice() -> void:
	var p: Progress = Progress.new()
	p.set_level_choice(Modes.SPIDER_2, &"easier")
	assert_eq(p.level_choice(Modes.SPIDER_2), &"easier")
	assert_eq(p.level_choice(Modes.SPIDER_1), &"any", "only that mode")
	p.set_level_choice(Modes.SPIDER_2, &"harder")
	assert_eq(p.level_choice(Modes.SPIDER_2), &"harder")
	p.set_level_choice(Modes.SPIDER_2, &"any")
	assert_eq(p.level_choice(Modes.SPIDER_2), &"any")


func test_set_level_choice_ignores_an_unknown_mode_and_a_bad_choice() -> void:
	var p: Progress = Progress.new()
	p.set_level_choice(Modes.FREECELL, &"harder")
	var before: Dictionary = p.to_data()
	p.set_level_choice(&"nonsense", &"easier")
	p.set_level_choice(Modes.FREECELL, &"Easier")
	p.set_level_choice(Modes.FREECELL, &"middle")
	p.set_level_choice(Modes.FREECELL, &"")
	assert_eq(p.to_data(), before)
	assert_eq(p.level_choice(&"nonsense"), &"any", "nothing was added")
	assert_eq(p.level_choice(Modes.FREECELL), &"harder")


func test_a_choice_for_any_mode_is_kept_as_written() -> void:
	# ARCH 7.5: Progress does not know which modes have levels. The App counts it as Any.
	var p: Progress = Progress.new()
	p.set_level_choice(Modes.TRIPEAKS, &"harder")
	assert_eq(_through_json(p).level_choice(Modes.TRIPEAKS), &"harder")


# fill_level_positions


func _sizes_all(easier: int, harder: int) -> Dictionary:
	var sizes: Dictionary = {}
	for mode: StringName in Modes.ALL:
		sizes[mode] = {&"easier": easier, &"harder": harder}
	return sizes


func test_fill_level_positions_draws_in_mode_then_level_order() -> void:
	var p: Progress = Progress.new()
	var sizes: Dictionary = _sizes_all(1500, 3500)
	var rng: Pcg32 = Pcg32.new(21, 7)
	p.fill_level_positions(sizes, rng)
	var check: Pcg32 = Pcg32.new(21, 7)
	for mode: StringName in Modes.ALL:
		assert_eq(p.level_position(mode, &"easier"), check.below(1500), String(mode) + " easier")
		assert_eq(p.level_position(mode, &"harder"), check.below(3500), String(mode) + " harder")
	assert_eq(rng.next_u32(), check.next_u32(), "exactly one below() for each position, and no more")


func test_fill_level_positions_skips_missing_modes_levels_and_empty_sizes() -> void:
	var p: Progress = Progress.new()
	var sizes: Dictionary = {
		Modes.KLONDIKE_3: {&"easier": 1500, &"harder": 3500},
		Modes.SPIDER_2: {&"harder": 4000},           # easier missing
		Modes.FREECELL: {&"easier": 0, &"harder": 5},  # easier empty
		Modes.TRIPEAKS: 7,                            # not a Dictionary
	}
	var rng: Pcg32 = Pcg32.new(5, 7)
	p.fill_level_positions(sizes, rng)
	var check: Pcg32 = Pcg32.new(5, 7)
	assert_eq(p.level_position(Modes.KLONDIKE_3, &"easier"), check.below(1500))
	assert_eq(p.level_position(Modes.KLONDIKE_3, &"harder"), check.below(3500))
	assert_eq(p.level_position(Modes.SPIDER_2, &"harder"), check.below(4000))
	assert_eq(p.level_position(Modes.FREECELL, &"harder"), check.below(5))
	assert_eq(rng.next_u32(), check.next_u32(), "nothing else drew")
	assert_eq(p.level_position(Modes.SPIDER_2, &"easier"), -1)
	assert_eq(p.level_position(Modes.FREECELL, &"easier"), -1)
	assert_eq(p.level_position(Modes.TRIPEAKS, &"easier"), -1)
	assert_eq(p.level_position(Modes.KLONDIKE_1, &"easier"), -1)


func test_fill_level_positions_keeps_positions_already_set() -> void:
	var p: Progress = Progress.new()
	p.take_level_position(Modes.KLONDIKE_1, &"easier", 100)  # position 1
	p.take_level_position(Modes.KLONDIKE_1, &"easier", 100)  # position 2
	var rng: Pcg32 = Pcg32.new(8, 7)
	p.fill_level_positions({Modes.KLONDIKE_1: {&"easier": 100, &"harder": 100}}, rng)
	assert_eq(p.level_position(Modes.KLONDIKE_1, &"easier"), 2, "kept")
	var check: Pcg32 = Pcg32.new(8, 7)
	assert_eq(p.level_position(Modes.KLONDIKE_1, &"harder"), check.below(100), "only the unset one drew")
	assert_eq(rng.next_u32(), check.next_u32())
	# A second fill draws nothing.
	var after: Dictionary = p.to_data()
	var next_draw: int = rng.next_u32()
	p.fill_level_positions(_sizes_all(100, 100), Pcg32.new(99, 7))
	assert_ne(p.to_data(), after, "other modes were still unset")
	var q: Progress = Progress.from_data(p.to_data())
	var still: Dictionary = q.to_data()
	var probe: Pcg32 = Pcg32.new(1, 1)
	q.fill_level_positions(_sizes_all(100, 100), probe)
	assert_eq(q.to_data(), still)
	assert_eq(probe.next_u32(), Pcg32.new(1, 1).next_u32(), "no draw once every position is set")
	assert_ne(next_draw, -1)


func test_fill_level_positions_caps_a_huge_size_at_max_position() -> void:
	var p: Progress = Progress.new()
	var rng: Pcg32 = Pcg32.new(4, 7)
	p.fill_level_positions({Modes.FREECELL: {&"easier": 5000000, &"harder": 3}}, rng)
	var check: Pcg32 = Pcg32.new(4, 7)
	assert_eq(p.level_position(Modes.FREECELL, &"easier"), check.below(Progress.MAX_POSITION))
	assert_true(p.level_position(Modes.FREECELL, &"easier") < Progress.MAX_POSITION)
	assert_eq(_through_json(p).to_data(), p.to_data(), "what is written is read back")


func test_fill_level_positions_does_not_touch_the_library_position() -> void:
	var p: Progress = Progress.new()
	p.fill_level_positions(_sizes_all(10, 10), Pcg32.new(2, 7))
	for mode: StringName in Modes.ALL:
		assert_eq(p.position(mode), -1)


# take_level_position


func test_take_level_position_walks_one_level_and_wraps() -> void:
	var p: Progress = Progress.new()
	assert_eq(p.take_level_position(Modes.KLONDIKE_3, &"easier", 4), 0, "not yet picked: the first entry")
	assert_eq(p.level_position(Modes.KLONDIKE_3, &"easier"), 1)
	assert_eq(p.take_level_position(Modes.KLONDIKE_3, &"easier", 4), 1)
	assert_eq(p.take_level_position(Modes.KLONDIKE_3, &"easier", 4), 2)
	assert_eq(p.take_level_position(Modes.KLONDIKE_3, &"easier", 4), 3)
	assert_eq(p.level_position(Modes.KLONDIKE_3, &"easier"), 0, "back to the first after the last")
	assert_eq(p.take_level_position(Modes.KLONDIKE_3, &"easier", 4), 0)
	assert_eq(p.level_position(Modes.KLONDIKE_3, &"harder"), -1, "the other level did not move")
	assert_eq(p.position(Modes.KLONDIKE_3), -1, "the library position did not move")
	assert_eq(p.level_position(Modes.KLONDIKE_1, &"easier"), -1, "other modes did not move")


func test_take_level_position_with_a_stored_position_past_the_end() -> void:
	# RULES 20.10.2: taken modulo the size.
	var p: Progress = _with({"position_harder": 1771})
	assert_eq(p.take_level_position(Modes.KLONDIKE_1, &"harder", 1000), 771)
	assert_eq(p.level_position(Modes.KLONDIKE_1, &"harder"), 772)
	var q: Progress = _with({"position_easier": 999999, "position_harder": 1000000})
	assert_eq(q.take_level_position(Modes.KLONDIKE_1, &"easier", 1000), 999)
	assert_eq(q.level_position(Modes.KLONDIKE_1, &"easier"), 0, "wraps")
	assert_eq(q.take_level_position(Modes.KLONDIKE_1, &"harder", 1000), 0)
	assert_eq(q.level_position(Modes.KLONDIKE_1, &"harder"), 1)
	# A position exactly at the size.
	var r: Progress = _with({"position_easier": 5})
	assert_eq(r.take_level_position(Modes.KLONDIKE_1, &"easier", 5), 0)
	assert_eq(r.level_position(Modes.KLONDIKE_1, &"easier"), 1)


func test_take_level_position_with_minus_one_and_a_one_deal_list() -> void:
	var p: Progress = Progress.new()
	assert_eq(p.level_position(Modes.FREECELL, &"harder"), -1)
	assert_eq(p.take_level_position(Modes.FREECELL, &"harder", 1), 0)
	assert_eq(p.level_position(Modes.FREECELL, &"harder"), 0)
	assert_eq(p.take_level_position(Modes.FREECELL, &"harder", 1), 0)
	assert_eq(p.level_position(Modes.FREECELL, &"harder"), 0)


func test_take_level_position_with_size_zero_or_less_changes_nothing() -> void:
	var p: Progress = _with({"position_easier": 7})
	var before: Dictionary = p.to_data()
	assert_eq(p.take_level_position(Modes.KLONDIKE_1, &"easier", 0), 0)
	assert_eq(p.take_level_position(Modes.KLONDIKE_1, &"easier", -3), 0)
	assert_eq(p.to_data(), before)
	var fresh: Progress = Progress.new()
	assert_eq(fresh.take_level_position(Modes.KLONDIKE_1, &"easier", 0), 0)
	assert_eq(fresh.level_position(Modes.KLONDIKE_1, &"easier"), -1, "still not picked")


func test_take_level_position_ignores_an_unknown_mode_or_level() -> void:
	var p: Progress = Progress.new()
	var before: Dictionary = p.to_data()
	assert_eq(p.take_level_position(&"nonsense", &"easier", 10), 0)
	assert_eq(p.take_level_position(Modes.FREECELL, &"middle", 10), 0)
	assert_eq(p.take_level_position(Modes.FREECELL, &"any", 10), 0)
	assert_eq(p.to_data(), before)


func test_take_level_position_never_moves_the_other_level_or_position() -> void:
	var p: Progress = Progress.new()
	p.take_position(Modes.SPIDER_1, 50)
	p.take_level_position(Modes.SPIDER_1, &"harder", 9)
	p.take_level_position(Modes.SPIDER_1, &"harder", 9)
	assert_eq(p.position(Modes.SPIDER_1), 1)
	assert_eq(p.level_position(Modes.SPIDER_1, &"easier"), -1)
	assert_eq(p.level_position(Modes.SPIDER_1, &"harder"), 2)
	p.take_position(Modes.SPIDER_1, 50)
	assert_eq(p.level_position(Modes.SPIDER_1, &"harder"), 2, "the library position does not move a level")


# pick_level


func test_a_fixed_choice_is_returned_with_no_draw() -> void:
	for choice: StringName in [&"easier", &"harder"]:
		var rng: Pcg32 = Pcg32.new(77, 7)
		assert_eq(Progress.pick_level(choice, 1484, 3516, rng), choice)
		assert_eq(Progress.pick_level(choice, 0, 0, rng), choice, "sizes do not matter for a fixed choice")
		assert_eq(rng.next_u32(), Pcg32.new(77, 7).next_u32(), "the generator's next output is unchanged")


func test_any_draws_exactly_once() -> void:
	for choice: StringName in [&"any", &"", &"nonsense"]:
		var rng: Pcg32 = Pcg32.new(31, 7)
		var level: StringName = Progress.pick_level(choice, 1484, 3516, rng)
		var check: Pcg32 = Pcg32.new(31, 7)
		var r: int = check.below(1484 + 3516)
		assert_eq(level, &"easier" if r < 1484 else &"harder")
		assert_eq(rng.next_u32(), check.next_u32(), "one below() and no more")


func test_any_with_an_empty_level_gives_nothing_and_draws_nothing() -> void:
	for sizes: Array in [[0, 5000], [5000, 0], [0, 0], [-1, 10], [10, -1]]:
		var rng: Pcg32 = Pcg32.new(9, 7)
		assert_eq(Progress.pick_level(&"any", sizes[0], sizes[1], rng), &"")
		assert_eq(rng.next_u32(), Pcg32.new(9, 7).next_u32())


func test_the_cut_between_the_levels() -> void:
	# With sizes 1 and 1, below(2) decides. Draws below the first size are Easier.
	var easier: int = 0
	var harder: int = 0
	var rng: Pcg32 = Pcg32.new(6, 7)
	for i: int in 200:
		var level: StringName = Progress.pick_level(&"any", 1, 1, rng)
		assert_true(level == &"easier" or level == &"harder")
		if level == &"easier":
			easier += 1
		else:
			harder += 1
	assert_true(easier > 0 and harder > 0)
	# The first draw of this seed decides by the cut at easier_size.
	assert_eq(Progress.pick_level(&"any", 1, 1, Pcg32.new(6, 7)), &"easier" if Pcg32.new(6, 7).below(2) < 1 else &"harder")


func test_any_over_many_draws_follows_the_sizes() -> void:
	var rng: Pcg32 = Pcg32.new(20261203, 7)
	var easier: int = 0
	for i: int in 10000:
		if Progress.pick_level(&"any", 1484, 3516, rng) == &"easier":
			easier += 1
	var percent: float = 100.0 * easier / 10000.0
	assert_near(percent, 29.68, 2.0, "Easier is 1484 of 5000, within 2 points")


func test_pick_level_repeats_for_the_same_seed() -> void:
	var a: Pcg32 = Pcg32.new(555, 7)
	var b: Pcg32 = Pcg32.new(555, 7)
	var first: Array = []
	var second: Array = []
	for i: int in 300:
		first.append(Progress.pick_level(&"any", 1500, 3500, a))
		second.append(Progress.pick_level(&"any", 1500, 3500, b))
	assert_eq(first, second)
	assert_true(first.has(&"easier") and first.has(&"harder"))


# RULES 20.5.7: the walk


## Plays one new winnable deal the way the App will (ARCH 10.3): the choice picks a level, the
## level's walk gives its index. Returns [level, index].
func _deal(p: Progress, mode: StringName, choice: StringName, sizes: Dictionary, rng: Pcg32) -> Array:
	var level: StringName = Progress.pick_level(choice, sizes[&"easier"], sizes[&"harder"], rng)
	return [level, p.take_level_position(mode, level, sizes[level])]


func test_a_levels_walk_gives_each_index_once_before_any_repeats_whatever_the_mix() -> void:
	var sizes: Dictionary = {&"easier": 7, &"harder": 11}
	var choices: Array[StringName] = [&"any", &"easier", &"harder"]
	for seed_value: int in 5:
		var rng: Pcg32 = Pcg32.new(1000 + seed_value, 7)
		var p: Progress = Progress.new()
		p.fill_level_positions({Modes.KLONDIKE_1: sizes}, rng)
		var seen: Dictionary = {&"easier": [], &"harder": []}
		var mix: Pcg32 = Pcg32.new(50 + seed_value, 3)  # picks the choice of each deal
		for i: int in 400:
			var choice: StringName = choices[mix.below(3)]
			var dealt: Array = _deal(p, Modes.KLONDIKE_1, choice, sizes, rng)
			var level: StringName = dealt[0]
			assert_true(level == &"easier" or level == &"harder", "a level")
			if choice != &"any":
				assert_eq(level, choice, "a fixed choice only gives its own level")
			var index: int = dealt[1]
			var size: int = sizes[level]
			assert_true(index >= 0 and index < size, "inside the level's list")
			var list: Array = seen[level]
			list.append(index)
			# Every window of `size` consecutive deals of a level holds each index once, and
			# so the first repeat comes only after the whole list has been given.
			if list.size() >= size:
				var window: Array = list.slice(list.size() - size)
				window.sort()
				var expected: Array = range(size)
				assert_eq(window, expected, "level %s, deal %d" % [level, i])
			# After a deal is given, it is not given again before every other deal has been.
			if list.size() > size:
				assert_eq(list[list.size() - 1], list[list.size() - 1 - size])


func test_a_walk_with_a_fixed_choice_gives_only_that_level() -> void:
	var sizes: Dictionary = {&"easier": 5, &"harder": 9}
	var p: Progress = Progress.new()
	var rng: Pcg32 = Pcg32.new(3, 7)
	var before: Pcg32 = Pcg32.new(3, 7)
	for i: int in 50:
		var dealt: Array = _deal(p, Modes.FREECELL, &"harder", sizes, rng)
		assert_eq(dealt[0], &"harder")
		assert_eq(dealt[1], i % 9, "in library order")
	assert_eq(p.level_position(Modes.FREECELL, &"easier"), -1, "the other level never moved")
	assert_eq(rng.next_u32(), before.next_u32(), "a fixed choice draws nothing")


func test_the_same_positions_and_choice_give_the_same_deal() -> void:
	var sizes: Dictionary = {&"easier": 6, &"harder": 13}
	for choice: StringName in [&"easier", &"harder", &"any"]:
		var a: Progress = Progress.from_data(_with({"position_easier": 4, "position_harder": 9}).to_data())
		var b: Progress = Progress.from_data(_with({"position_easier": 4, "position_harder": 9}).to_data())
		var ra: Pcg32 = Pcg32.new(88, 7)
		var rb: Pcg32 = Pcg32.new(88, 7)
		for i: int in 40:
			assert_eq(_deal(a, Modes.KLONDIKE_1, choice, sizes, ra), _deal(b, Modes.KLONDIKE_1, choice, sizes, rb), "%s deal %d" % [choice, i])
		assert_eq(a.to_data(), b.to_data())


func test_the_walk_resumes_after_a_save_and_load() -> void:
	var sizes: Dictionary = {&"easier": 5, &"harder": 8}
	var p: Progress = Progress.new()
	var rng: Pcg32 = Pcg32.new(14, 7)
	p.fill_level_positions({Modes.TRIPEAKS: sizes}, rng)
	var straight: Progress = Progress.from_data(p.to_data())
	var rs: Pcg32 = Pcg32.new(15, 7)
	var rl: Pcg32 = Pcg32.new(15, 7)
	for i: int in 60:
		var expected: Array = _deal(straight, Modes.TRIPEAKS, &"any", sizes, rs)
		assert_eq(_deal(p, Modes.TRIPEAKS, &"any", sizes, rl), expected)
		p = _through_json(p)  # a save and a load after every deal
	assert_eq(p.to_data(), straight.to_data())
