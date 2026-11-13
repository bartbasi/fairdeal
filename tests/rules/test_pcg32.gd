# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## Pcg32 against the vectors of docs/ARCHITECTURE.md section 3.7 (computed with a Python
## reference and with Godot).


func _first(initstate: int, initseq: int, count: int) -> PackedInt64Array:
	var rng: Pcg32 = Pcg32.new(initstate, initseq)
	var out: PackedInt64Array = PackedInt64Array()
	for i: int in count:
		out.append(rng.next_u32())
	return out


func test_published_demo_vector() -> void:
	# The pcg32-demo output for seed 42, sequence 54.
	var expected: Array[int] = [0xa15c02b7, 0x7b47f409, 0xba1d3330, 0x83d2f293, 0xbfa4784b, 0xcbed606e]
	var got: PackedInt64Array = _first(42, 54, 6)
	for i: int in expected.size():
		assert_eq(got[i], expected[i], "output %d" % i)


func test_vector_1_1() -> void:
	assert_eq(_first(1, 1, 4), PackedInt64Array([3380776849, 361947764, 3223725655, 2781001427]))


func test_vector_4417_1() -> void:
	assert_eq(_first(4417, 1, 4), PackedInt64Array([4157555053, 1307885014, 2729742435, 2643580507]))


func test_vector_999999_5() -> void:
	assert_eq(_first(999999, 5, 4), PackedInt64Array([2780898791, 3195166709, 85857409, 493206581]))


func test_vector_0_0() -> void:
	assert_eq(_first(0, 0, 4), PackedInt64Array([3837872008, 932996374, 1548399547, 1612522464]))


func test_outputs_are_always_in_range() -> void:
	var rng: Pcg32 = Pcg32.new(123456789, 4294967295)
	for i: int in 2000:
		var v: int = rng.next_u32()
		assert_true(v >= 0 and v <= 0xFFFFFFFF, "draw %d" % i)


func test_extreme_seeds_work() -> void:
	# The largest legal seeds exercise the carry paths. The result must repeat.
	var a: PackedInt64Array = _first(4294967295, 4294967295, 50)
	var b: PackedInt64Array = _first(4294967295, 4294967295, 50)
	assert_eq(a, b)
	assert_ne(_first(4294967295, 4294967295, 4), _first(4294967294, 4294967295, 4))


func test_below_vector() -> void:
	var rng: Pcg32 = Pcg32.new(7, 2)
	assert_eq(rng.below(52), 48)
	assert_eq(rng.below(51), 7)
	assert_eq(rng.below(13), 11)
	assert_eq(rng.below(2), 1)
	assert_eq(rng.below(1), 0)
	assert_eq(rng.below(104), 81)
	assert_eq(rng.below(1000000), 338146)
	assert_eq(rng.below(3), 2)


func test_below_stays_in_bound() -> void:
	var rng: Pcg32 = Pcg32.new(99, 7)
	for bound: int in [1, 2, 3, 7, 52, 104, 999999, 1000000, 2147483647, 4294967295]:
		for i: int in 50:
			var v: int = rng.below(bound)
			assert_true(v >= 0 and v < bound, "below(%d) gave %d" % [bound, v])


func test_below_one_still_consumes_a_draw() -> void:
	# The count of draws is part of the contract: below(1) takes one.
	var a: Pcg32 = Pcg32.new(5, 5)
	var b: Pcg32 = Pcg32.new(5, 5)
	a.below(1)
	b.next_u32()
	assert_eq(a.next_u32(), b.next_u32())


func test_same_seed_same_stream_different_seed_different_stream() -> void:
	assert_eq(_first(11, 1, 20), _first(11, 1, 20))
	assert_ne(_first(11, 1, 5), _first(12, 1, 5))
	assert_ne(_first(11, 1, 5), _first(11, 2, 5))
