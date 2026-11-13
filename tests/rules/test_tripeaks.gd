# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## TriPeaks: RULES 7, 9.6, 13.1.13. Piles: 0 stock, 1 waste, 2 to 29 tableau spots (spot
## Tk is pile k + 2). King and Ace wrap. The stock is played through once.

const Helper: GDScript = preload("res://tests/rules/helper.gd")

## RULES 3.6.5, written out again: the two cards that cover each spot.
const COVERS: Dictionary = {
	0: [3, 4], 1: [5, 6], 2: [7, 8], 3: [9, 10], 4: [10, 11], 5: [12, 13], 6: [13, 14],
	7: [15, 16], 8: [16, 17], 9: [18, 19], 10: [19, 20], 11: [20, 21], 12: [21, 22],
	13: [22, 23], 14: [23, 24], 15: [24, 25], 16: [25, 26], 17: [26, 27],
}


func _t(piles: Dictionary) -> Board:
	return Helper.make(Modes.TRIPEAKS, piles)


## Spot Tk as a pile number.
func _spot(k: int) -> int:
	return 2 + k


# The covering table (RULES 3.6.5)


func test_the_cover_tables_match_rules_3_6_5() -> void:
	for k: int in 28:
		if COVERS.has(k):
			assert_eq(TriPeaksRules.COVER_A[k], COVERS[k][0], "T%d first cover" % k)
			assert_eq(TriPeaksRules.COVER_B[k], COVERS[k][1], "T%d second cover" % k)
		else:
			assert_eq(TriPeaksRules.COVER_A[k], -1, "row 4 spot T%d is covered by nothing" % k)
			assert_eq(TriPeaksRules.COVER_B[k], -1)
	# The inverse table lists, for each spot, the spots it covers.
	for s: int in 28:
		var covered: Array[int] = []
		for k: int in COVERS:
			if COVERS[k].has(s):
				covered.append(k)
		covered.sort()
		var expected_a: int = covered[0] if covered.size() > 0 else -1
		var expected_b: int = covered[1] if covered.size() > 1 else -1
		assert_eq(TriPeaksRules.COVERS_A[s], expected_a, "T%d covers (first)" % s)
		assert_eq(TriPeaksRules.COVERS_B[s], expected_b, "T%d covers (second)" % s)
	for k: int in range(18, 28):
		assert_eq(TriPeaksRules.COVER_A[k], -1)


func test_a_deal_has_exactly_the_row_4_cards_uncovered() -> void:
	for number: int in [1, 2, 4417]:
		var b: Board = Deal.layout(Modes.TRIPEAKS, number)
		for k: int in 28:
			assert_eq(TriPeaksRules._uncovered(b, k), k >= 18, "T%d" % k)


# Playing a card (RULES 7.3)


func test_a_card_one_rank_up_or_down_plays_in_any_suit() -> void:
	var b: Board = _t({1: "5C", _spot(18): "6D", _spot(19): "4S", _spot(20): "5H", _spot(21): "7C", _spot(22): "3D"})
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_true(Helper.has(moves, _spot(18), 1, 1), "6D on 5C")
	assert_true(Helper.has(moves, _spot(19), 1, 1), "4S on 5C")
	assert_false(Helper.has(moves, _spot(20), 1, 1), "5H on 5C: the same rank")
	assert_false(Helper.has(moves, _spot(21), 1, 1), "7C on 5C")
	assert_false(Helper.has(moves, _spot(22), 1, 1), "3D on 5C")


func test_king_and_ace_wrap() -> void:
	var on_king: Board = _t({1: "KS", _spot(18): "AC", _spot(19): "QD", _spot(20): "2H", _spot(21): "JS"})
	var moves: PackedInt32Array = Rules.legal_moves(on_king)
	assert_true(Helper.has(moves, _spot(18), 1, 1), "an Ace on a King (RULES 7.3.2)")
	assert_true(Helper.has(moves, _spot(19), 1, 1), "a Queen on a King")
	assert_false(Helper.has(moves, _spot(20), 1, 1), "a 2 on a King")
	assert_false(Helper.has(moves, _spot(21), 1, 1))
	var on_ace: Board = _t({1: "AH", _spot(18): "KC", _spot(19): "2D", _spot(20): "QS", _spot(21): "AS"})
	moves = Rules.legal_moves(on_ace)
	assert_true(Helper.has(moves, _spot(18), 1, 1), "a King on an Ace")
	assert_true(Helper.has(moves, _spot(19), 1, 1), "a 2 on an Ace")
	assert_false(Helper.has(moves, _spot(20), 1, 1), "a Queen on an Ace")
	assert_false(Helper.has(moves, _spot(21), 1, 1), "an Ace on an Ace")
	# The ring does not wrap anywhere else: a 2 does not play on a Queen.
	var q: Board = _t({1: "QC", _spot(18): "2C", _spot(19): "KD", _spot(20): "JH"})
	moves = Rules.legal_moves(q)
	assert_false(Helper.has(moves, _spot(18), 1, 1))
	assert_true(Helper.has(moves, _spot(19), 1, 1))
	assert_true(Helper.has(moves, _spot(20), 1, 1))


func test_only_uncovered_cards_can_be_played() -> void:
	# T9 is covered by T18 and T19. Both rank 6 on a waste 5: only the uncovered one plays.
	var b: Board = _t({1: "5C", _spot(9): "-6H", _spot(18): "6D", _spot(19): "9S"})
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_false(Helper.has(moves, _spot(9), 1, 1), "the covered 6H cannot play")
	assert_true(Helper.has(moves, _spot(18), 1, 1))
	assert_eq(Rules.can_lift(b, _spot(9), 0), Rules.FACE_DOWN)
	assert_eq(Rules.tap_move(b, _spot(9), 0, -1), Rules.FACE_DOWN)
	assert_eq(Rules.drop_move(b, _spot(9), 0, 1), Rules.FACE_DOWN)
	assert_false(Rules.is_legal(b, Move.make(_spot(9), 1, 1)))


func test_a_play_moves_the_card_to_the_waste_and_cards_on_the_waste_stay() -> void:
	var b: Board = _t({1: "5C", _spot(18): "6D"})
	var r: Dictionary = Helper.roundtrip(b, _spot(18), 1, 1)
	assert_true(r["restored"])
	assert_eq(Helper.show(r["after"], 1), "5C 6D")
	assert_eq((r["after"] as Board).size(_spot(18)), 0)
	var moves: PackedInt32Array = Rules.legal_moves(r["after"])
	for m: int in moves:
		assert_true(Move.from(m) != 1, "no card leaves the waste")
	assert_false(Rules.is_legal(r["after"], Move.make(1, _spot(18), 1)))
	assert_false(Rules.is_legal(b, Move.make(_spot(18), 0, 1)), "not onto the stock")
	assert_false(Rules.is_legal(b, Move.make(_spot(18), 1, 2)))
	assert_false(Rules.is_legal(b, Move.make(_spot(18), _spot(19), 1)))


# Uncovering (RULES 7.2)


func test_a_card_turns_face_up_when_both_cards_covering_it_are_gone() -> void:
	# T0 is covered by T3 and T4 (left face up here: nothing covers them in this position).
	var b: Board = _t({1: "5C", _spot(0): "-8H", _spot(3): "6D", _spot(4): "7S"})
	var first: Dictionary = Helper.roundtrip(b, _spot(3), 1, 1)
	assert_true(first["restored"])
	assert_false(Rules.token_flipped(first["token"]), "T4 still covers T0")
	assert_false(Card.is_up((first["after"] as Board).top(_spot(0))))
	var after_first: Board = first["after"]
	var second: Dictionary = Helper.roundtrip(after_first, _spot(4), 1, 1)
	assert_true(second["restored"])
	assert_true(Rules.token_flipped(second["token"]), "the second cover left: T0 turns up")
	assert_true(Card.is_up((second["after"] as Board).top(_spot(0))))
	assert_eq(Helper.show(after_first, _spot(0)), "-8H", "and the undo turned it down again")


func test_a_card_covering_two_must_be_gone_before_either_is_uncovered() -> void:
	# T19 covers T9 and T10. T18 covers T9, T20 covers T10.
	var b: Board = _t({1: "5C", _spot(9): "-AC", _spot(10): "-KH", _spot(18): "6D", _spot(19): "7S", _spot(20): "8H"})
	Rules.apply(b, Move.make(_spot(18), 1, 1))
	assert_false(Card.is_up(b.top(_spot(9))), "T19 still covers T9")
	var t19: Dictionary = Helper.roundtrip(b, _spot(19), 1, 1)
	assert_true(t19["restored"])
	var mid: Board = t19["after"]
	assert_true(Card.is_up(mid.top(_spot(9))), "T18 and T19 are gone: T9 is up")
	assert_false(Card.is_up(mid.top(_spot(10))), "T20 still covers T10")
	var t20: Dictionary = Helper.roundtrip(mid, _spot(20), 1, 1)
	assert_true(t20["restored"])
	assert_true(Card.is_up((t20["after"] as Board).top(_spot(10))))


func test_one_play_can_turn_two_cards_up() -> void:
	# T10 covers T3 and T4. Both are covered by one other card each, here gone already.
	var b: Board = _t({1: "5C", _spot(3): "-AC", _spot(4): "-KH", _spot(10): "6D"})
	var r: Dictionary = Helper.roundtrip(b, _spot(10), 1, 1)
	assert_true(r["restored"])
	var after: Board = r["after"]
	assert_true(Card.is_up(after.top(_spot(3))))
	assert_true(Card.is_up(after.top(_spot(4))))


func test_the_deal_is_consistent_through_a_long_walk() -> void:
	# Play whatever is legal, preferring plays, until stuck. The face rule holds throughout.
	var rng: Pcg32 = Pcg32.new(77, 6)
	for number: int in [1, 2, 3, 4417]:
		var b: Board = Deal.layout(Modes.TRIPEAKS, number)
		for step: int in 200:
			var moves: PackedInt32Array = Rules.legal_moves(b)
			if moves.size() == 0:
				break
			var plays: PackedInt32Array = PackedInt32Array()
			for m: int in moves:
				if Move.from(m) != 0:
					plays.append(m)
			var pick: PackedInt32Array = plays if plays.size() > 0 else moves
			Rules.apply(b, pick[rng.below(pick.size())])
			assert_eq(Helper.problems(b), "", "deal %d step %d" % [number, step])


# Points (RULES 9.6)


func test_a_run_earns_10_20_30_and_a_draw_ends_it() -> void:
	# RULES 9.6.8: three cards (10 + 20 + 30), a draw, two cards (10 + 20): 90 in all.
	var b: Board = _t({
		1: "5C", 0: "-KC",
		_spot(18): "6D", _spot(19): "7S", _spot(20): "8H", _spot(21): "QD", _spot(22): "JS",
	})
	var total: int = 0
	var tokens: PackedInt32Array = PackedInt32Array()
	var moves: Array[int] = [
		Move.make(_spot(18), 1, 1), Move.make(_spot(19), 1, 1), Move.make(_spot(20), 1, 1),
		Move.make(0, 1, 1),
		Move.make(_spot(21), 1, 1), Move.make(_spot(22), 1, 1),
	]
	var expected_points: Array[int] = [10, 20, 30, 0, 10, 20]
	var expected_run: Array[int] = [1, 2, 3, 0, 1, 2]
	for i: int in moves.size():
		var token: int = Rules.apply(b, moves[i])
		tokens.append(token)
		assert_eq(Rules.token_points(token), expected_points[i], "move %d points" % i)
		assert_eq(b.run, expected_run[i], "move %d run" % i)
		total += Rules.token_points(token)
	assert_eq(total, 90)
	# Undo, newest first. Undoing the draw brings back the run it ended (RULES 9.6.6).
	var i: int = moves.size() - 1
	while i >= 0:
		Rules.revert(b, moves[i], tokens[i])
		if i == 3:
			assert_eq(b.run, 3, "the draw's undo brings the run back")
		i -= 1
	assert_eq(b.run, 0)


func test_a_run_has_no_cap() -> void:
	# Ten plays in a row from row 4: 10 + 20 + ... + 100 = 550. The tenth card earns 100.
	var chain: PackedStringArray = ["2C", "3C", "4C", "5C", "6C", "7C", "8C", "9C", "10C", "JC"]
	var piles: Dictionary = {1: "AC"}
	for i: int in 10:
		piles[_spot(18 + i)] = chain[i]
	var b: Board = _t(piles)
	var total: int = 0
	var last: int = 0
	for i: int in 10:
		last = Rules.token_points(Rules.apply(b, Move.make(_spot(18 + i), 1, 1)))
		total += last
	assert_eq(b.run, 10)
	assert_eq(last, 100)
	assert_eq(total, 550)


func test_clearing_a_peak_top_earns_100_more() -> void:
	for peak: int in [0, 1, 2]:
		var b: Board = _t({1: "5H", _spot(peak): "6S"})
		var r: Dictionary = Helper.roundtrip(b, _spot(peak), 1, 1)
		assert_true(r["restored"])
		assert_eq(Rules.token_points(r["token"]), 10 + 100, "peak top T%d" % peak)
	# Other spots do not.
	var other: Board = _t({1: "5H", _spot(3): "6S"})
	assert_eq(Rules.token_points(Helper.roundtrip(other, _spot(3), 1, 1)["token"]), 10)
	# The peak top comes with its run points: the third card of a run is 30 + 100.
	var run: Board = _t({1: "5H", _spot(18): "6S", _spot(19): "7S", _spot(0): "8S"})
	Rules.apply(run, Move.make(_spot(18), 1, 1))
	Rules.apply(run, Move.make(_spot(19), 1, 1))
	assert_eq(Rules.token_points(Rules.apply(run, Move.make(_spot(0), 1, 1))), 30 + 100)


func test_a_draw_earns_nothing() -> void:
	var b: Board = _t({0: "-5S"})
	assert_eq(Rules.token_points(Helper.roundtrip(b, 0, 1, 1)["token"]), 0)
	assert_eq(Scoring.TRIPEAKS_STOCK_CARD, 20)


# The stock (RULES 7.4)


func test_a_draw_turns_the_top_card_face_up_onto_the_waste() -> void:
	var b: Board = _t({0: "-5S -6S -7S", 1: "KC"})
	assert_true(Helper.has(Rules.legal_moves(b), 0, 1, 1))
	var r: Dictionary = Helper.roundtrip(b, 0, 1, 1)
	assert_true(r["restored"])
	assert_eq(Helper.show(r["after"], 1), "KC 7S", "the top of the stock is the last card listed")
	assert_eq(Helper.show(r["after"], 0), "-5S -6S")
	assert_false(Rules.token_flipped(r["token"]))


func test_the_stock_is_played_through_once_with_no_redeal() -> void:
	var b: Board = _t({0: "-5S", 1: "KC", _spot(18): "9D"})
	Rules.apply(b, Move.make(0, 1, 1))
	assert_eq(b.size(0), 0)
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_eq(moves.size(), 0, "no draw and no recycle: the 9D does not fit the 5S")
	assert_eq(Rules.tap_move(b, 0, -1, -1), Rules.EMPTY)
	assert_false(Rules.is_legal(b, Move.make(0, 1, 1)))
	assert_false(Rules.is_legal(b, Move.make(1, 0, 2)), "the waste never turns over")
	assert_false(Rules.is_legal(b, Move.make(1, 0, 1)))


func test_no_moves_when_the_stock_is_empty_and_nothing_fits() -> void:
	var b: Board = _t({1: "5C", _spot(18): "9D", _spot(19): "KS"})
	assert_eq(Rules.legal_moves(b).size(), 0)


func test_won_when_all_28_tableau_cards_are_gone() -> void:
	var b: Board = _t({1: "5C", 0: "-9D -4D", _spot(0): "6S"})
	assert_false(Rules.is_won(b))
	Rules.apply(b, Move.make(_spot(0), 1, 1))
	assert_true(Rules.is_won(b), "cards left in the stock do not matter")
	assert_false(Rules.is_won(Deal.layout(Modes.TRIPEAKS, 1)))


func test_the_last_card_to_go_is_always_a_peak_top() -> void:
	# Play greedily through many deals: whenever one card is left on the tableau it is T0, T1 or T2.
	var rng: Pcg32 = Pcg32.new(5, 6)
	for number: int in range(1, 40):
		var b: Board = Deal.layout(Modes.TRIPEAKS, number)
		for step: int in 300:
			var left: int = 0
			var last: int = -1
			for s: int in 28:
				if b.size(_spot(s)) > 0:
					left += 1
					last = s
			if left == 1:
				assert_true(last <= 2, "deal %d: the last card is T%d" % [number, last])
			var moves: PackedInt32Array = Rules.legal_moves(b)
			if moves.size() == 0:
				break
			Rules.apply(b, moves[rng.below(moves.size())])


# Tap and drop (RULES 13.1.13)


func test_tap_refusals_and_moves() -> void:
	var b: Board = _t({0: "-9C", 1: "5C", _spot(9): "-6H", _spot(18): "6D", _spot(19): "9S"})
	assert_eq(Rules.tap_move(b, _spot(18), 0, -1), Move.make(_spot(18), 1, 1))
	assert_eq(Rules.tap_move(b, _spot(19), 0, -1), Rules.NO_TARGET, "uncovered but it does not fit")
	assert_eq(Rules.tap_move(b, _spot(9), 0, -1), Rules.FACE_DOWN, "covered")
	assert_eq(Rules.tap_move(b, _spot(5), -1, -1), Rules.EMPTY, "an empty spot")
	assert_eq(Rules.tap_move(b, 0, -1, -1), Move.make(0, 1, 1), "the stock draws")
	assert_eq(Rules.tap_move(b, 1, 0, -1), Rules.NOT_MOVABLE, "a waste card never moves")
	assert_eq(Rules.tap_move(_t({}), 0, -1, -1), Rules.EMPTY, "an empty stock")


func test_a_hinted_tap() -> void:
	var b: Board = _t({0: "-9C", 1: "5C", _spot(18): "6D", _spot(19): "4S"})
	var hint: int = Move.make(_spot(19), 1, 1)
	assert_eq(Rules.tap_move(b, _spot(19), 0, hint), hint)
	assert_eq(Rules.tap_move(b, _spot(18), 0, hint), Move.make(_spot(18), 1, 1), "another card: the plain tap")
	assert_eq(Rules.tap_move(b, 0, -1, Move.make(0, 1, 1)), Move.make(0, 1, 1))


func test_drop() -> void:
	var b: Board = _t({0: "-9C", 1: "5C", _spot(9): "-6H", _spot(18): "6D", _spot(19): "9S"})
	assert_eq(Rules.drop_move(b, _spot(18), 0, 1), Move.make(_spot(18), 1, 1))
	assert_eq(Rules.drop_move(b, _spot(19), 0, 1), Rules.NO_TARGET)
	assert_eq(Rules.drop_move(b, _spot(18), 0, _spot(18)), Rules.SAME_PILE)
	assert_eq(Rules.drop_move(b, _spot(18), 0, 0), Rules.NO_TARGET, "onto the stock")
	assert_eq(Rules.drop_move(b, _spot(18), 0, _spot(19)), Rules.NO_TARGET, "onto another spot")
	assert_eq(Rules.drop_move(b, 1, 0, _spot(18)), Rules.NOT_MOVABLE, "a waste card")
	assert_eq(Rules.drop_move(b, 0, 0, 1), Rules.FACE_DOWN, "a stock card")


func test_can_lift() -> void:
	var b: Board = _t({0: "-9C", 1: "5C", _spot(9): "-6H", _spot(18): "6D"})
	assert_eq(Rules.can_lift(b, _spot(18), 0), Rules.OK)
	assert_eq(Rules.can_lift(b, _spot(9), 0), Rules.FACE_DOWN)
	assert_eq(Rules.can_lift(b, _spot(4), 0), Rules.EMPTY)
	assert_eq(Rules.can_lift(b, 1, 0), Rules.NOT_MOVABLE)
	assert_eq(Rules.can_lift(b, 0, 0), Rules.FACE_DOWN)


# The deal


func test_deal_1_opening_moves() -> void:
	# Waste 10H. Row 4: 7H 7C 6D 8S 10S JD 2H 3D 6C 2S. Only the JD fits (RULES 7.3.1).
	var b: Board = Deal.layout(Modes.TRIPEAKS, 1)
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_eq(Move.line_text(moves), Move.text(Move.make(0, 1, 1)) + Move.text(Move.make(_spot(23), 1, 1)))


func test_no_finish_in_tripeaks() -> void:
	assert_eq(Rules.finish_line(Deal.layout(Modes.TRIPEAKS, 1)).size(), 0)
	assert_eq(Rules.next_auto_move(Deal.layout(Modes.TRIPEAKS, 1)), -1)
	var done: Board = _t({1: "5C", 0: "-9D"})
	assert_true(Rules.is_won(done))
	assert_eq(Rules.finish_line(done).size(), 0)
