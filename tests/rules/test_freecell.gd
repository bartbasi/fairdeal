# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## FreeCell: RULES 6, 9.5, 12, 13. Piles: 0 to 3 free cells, 4 to 7 foundations, 8 to 15
## columns.

const Helper: GDScript = preload("res://tests/rules/helper.gd")

## A column of seven cards in one valid sequence, bottom first. From the top: 7C 8H 9S 10D
## JC QH KS, so a group of k cards has these bottom cards: 7C, 8H, 9S, 10D, JC, QH, KS.
const SEVEN: String = "KS QH JC 10D 9S 8H 7C"


func _f(piles: Dictionary) -> Board:
	return Helper.make(Modes.FREECELL, piles)


## The seven card column in column 0 (pile 8), targets for groups of 2 to 6 cards in
## columns 1 to 5 (piles 9 to 13), and the given number of free cells and empty columns
## (columns 6 and 7, piles 14 and 15, are the ones that may be empty). Filled cells hold
## cards that go nowhere. Filled columns hold a card that goes nowhere.
func _limit_position(empty_cells: int, empty_columns: int) -> Board:
	var piles: Dictionary = {8: SEVEN, 9: "9C", 10: "10H", 11: "JS", 12: "QD", 13: "KC"}
	var fillers: Array[String] = ["2D", "3D", "4D", "5D"]
	for i: int in 4 - empty_cells:
		piles[i] = fillers[i]
	for i: int in 2 - empty_columns:
		piles[14 + i] = "AH" if i == 0 else "AS"
	return _f(piles)


# Single cards (RULES 6.1 to 6.3)


func test_a_column_top_card_goes_to_any_empty_free_cell() -> void:
	var b: Board = _f({8: "9S 5H", 0: "2C"})
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_false(Helper.has(moves, 8, 0, 1), "cell 0 is taken")
	for cell: int in [1, 2, 3]:
		assert_true(Helper.has(moves, 8, cell, 1))
	assert_false(Helper.has(moves, 8, 1, 2), "one card at a time into a cell")
	var r: Dictionary = Helper.roundtrip(b, 8, 1, 1)
	assert_true(r["restored"])
	assert_eq(Helper.show(r["after"], 1), "5H")
	assert_eq(Rules.token_points(r["token"]), 0)


func test_a_cell_card_goes_to_a_foundation_or_a_column_never_another_cell() -> void:
	var b: Board = _f({0: "6H", 8: "7C", 9: "9D", 4: "AH 2H 3H 4H 5H"})
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_true(Helper.has(moves, 0, 4, 1), "6H up on 5H")
	assert_true(Helper.has(moves, 0, 8, 1), "6H onto 7C")
	assert_false(Helper.has(moves, 0, 9, 1), "6H onto 9D")
	assert_false(Helper.has(moves, 0, 1, 1), "cell to cell")
	assert_false(Helper.has(moves, 0, 2, 1))
	assert_false(Rules.is_legal(b, Move.make(0, 1, 1)))


func test_a_single_card_goes_on_one_rank_higher_in_the_other_color() -> void:
	var b: Board = _f({8: "7C", 9: "8H", 10: "8S", 11: "9D", 12: "6H"})
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_true(Helper.has(moves, 8, 9, 1), "7C on 8H")
	assert_false(Helper.has(moves, 8, 10, 1), "7C on 8S: same color")
	assert_false(Helper.has(moves, 8, 11, 1), "7C on 9D: wrong rank")
	assert_true(Helper.has(moves, 12, 8, 1), "6H on 7C")
	assert_false(Helper.has(moves, 9, 8, 1), "8H on 7C: wrong direction")


func test_any_card_goes_into_an_empty_column() -> void:
	var b: Board = _f({8: "5H 3C", 0: "9D"})
	var moves: PackedInt32Array = Rules.legal_moves(b)
	for empty: int in range(9, 16):
		assert_true(Helper.has(moves, 8, empty, 1), "3C into column %d" % empty)
		assert_true(Helper.has(moves, 0, empty, 1), "9D from a cell into column %d" % empty)


func test_foundation_rules_in_freecell() -> void:
	var b: Board = _f({8: "AS 2H", 9: "AH", 0: "2S"})
	var moves: PackedInt32Array = Rules.legal_moves(b)
	for f: int in range(4, 8):
		assert_true(Helper.has(moves, 9, f, 1), "an Ace goes to any empty foundation")
		assert_false(Helper.has(moves, 8, f, 1), "2H is not an Ace")
		assert_false(Helper.has(moves, 0, f, 1), "2S is not an Ace")
	var c: Board = _f({8: "AS 2H", 4: "AH", 5: "AS", 0: "2S"})
	moves = Rules.legal_moves(c)
	assert_true(Helper.has(moves, 8, 4, 1), "2H on AH")
	assert_false(Helper.has(moves, 8, 5, 1))
	assert_true(Helper.has(moves, 0, 5, 1), "2S on AS from a cell")


func test_points_only_for_a_card_reaching_a_foundation() -> void:
	var b: Board = _f({8: "5C AH", 0: "AD", 9: "6D"})
	assert_eq(Rules.token_points(Helper.roundtrip(b, 8, 4, 1)["token"]), 10, "from a column")
	assert_eq(Rules.token_points(Helper.roundtrip(b, 0, 4, 1)["token"]), 10, "from a cell")
	assert_eq(Rules.token_points(Helper.roundtrip(b, 8, 1, 1)["token"]), 0, "to a cell")
	assert_eq(Rules.token_points(Helper.roundtrip(b, 8, 10, 1)["token"]), 0, "to an empty column")
	assert_eq(Rules.token_points(Helper.roundtrip(b, 0, 10, 1)["token"]), 0, "cell to column")
	assert_false(Rules.token_flipped(Helper.roundtrip(b, 8, 4, 1)["token"]))
	assert_eq(Rules.token_runs(Helper.roundtrip(b, 8, 4, 1)["token"]), 0)
	assert_eq(52 * Scoring.FREECELL_TO_FOUNDATION, 520)


func test_cards_never_come_back_down_from_a_foundation() -> void:
	var b: Board = _f({4: "AH 2H", 8: "3S", 9: ""})
	for move: int in Rules.legal_moves(b):
		assert_false(Move.from(move) >= 4 and Move.from(move) <= 7, "no move from a foundation")
	for to: int in range(0, 16):
		assert_false(Rules.is_legal(b, Move.make(4, to, 1)), "foundation to pile %d" % to)
	assert_eq(Rules.can_lift(b, 4, 1), Rules.NOT_MOVABLE)
	assert_eq(Rules.tap_move(b, 4, 1, -1), Rules.NOT_MOVABLE, "RULES 13.1.12")
	assert_eq(Rules.drop_move(b, 4, 1, 8), Rules.NOT_MOVABLE)


func test_won_when_all_52_cards_are_on_the_foundations() -> void:
	var piles: Dictionary = {}
	for f: int in 4:
		var parts: PackedStringArray = PackedStringArray()
		for r: String in "A 2 3 4 5 6 7 8 9 10 J Q K".split(" "):
			parts.append(r + "CDHS"[f])
		piles[4 + f] = " ".join(parts)
	assert_true(Rules.is_won(_f(piles)))
	piles[7] = " ".join((piles[7] as String).split(" ").slice(0, 12))
	assert_false(Rules.is_won(_f(piles)))
	assert_false(Rules.is_won(Deal.layout(Modes.FREECELL, 1)))


# Group moves and their limit (RULES 6.4)


func test_a_group_must_be_a_valid_sequence() -> void:
	# 9S 8H is a sequence. 9S 8S is not (same color). 9S 7H is not (a rank is skipped).
	var b: Board = _f({8: "9S 8H", 9: "10D", 10: "9S 8S", 11: "9S 7H"})
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_true(Helper.has(moves, 8, 9, 2))
	assert_false(Helper.has(moves, 10, 9, 2), "same color")
	assert_false(Helper.has(moves, 11, 9, 2), "a skipped rank")
	assert_eq(Rules.can_lift(b, 10, 0), Rules.NOT_MOVABLE)
	assert_eq(Rules.can_lift(b, 11, 0), Rules.NOT_MOVABLE)
	assert_eq(Rules.can_lift(b, 8, 0), Rules.OK)


func test_the_limit_onto_a_card_is_free_cells_plus_one_times_two_to_the_empty_columns() -> void:
	# RULES 6.4.3 examples: F 4 and E 0 gives 5; F 2 and E 1 gives 6; F 0 and E 2 gives 4.
	var cases: Array = [[4, 0, 5, 0], [2, 1, 6, 3], [0, 2, 4, 2], [3, 1, 8, 4], [0, 0, 1, 0], [4, 2, 20, 10], [1, 0, 2, 0]]
	for case: Array in cases:
		var b: Board = _limit_position(case[0], case[1])
		var lim: Vector2i = Rules.freecell_limits(b)
		assert_eq(lim.x, case[2], "onto a card with F %d and E %d" % [case[0], case[1]])
		assert_eq(lim.y, case[3], "into an empty column with F %d and E %d" % [case[0], case[1]])


func test_group_moves_stop_exactly_at_the_limit() -> void:
	# Targets: 9C takes a group of 2, 10H of 3, JS of 4, QD of 5, KC of 6 (column 0 holds SEVEN).
	var targets: Array = [[2, 9], [3, 10], [4, 11], [5, 12], [6, 13]]
	var cases: Array = [[4, 0, 5], [2, 1, 6], [0, 2, 4], [2, 0, 3], [0, 0, 1], [3, 0, 4], [1, 1, 4]]
	for case: Array in cases:
		var b: Board = _limit_position(case[0], case[1])
		var moves: PackedInt32Array = Rules.legal_moves(b)
		for target: Array in targets:
			var legal: bool = target[0] <= case[2]
			assert_eq(Helper.has(moves, 8, target[1], target[0]), legal, "F %d E %d group of %d" % [case[0], case[1], target[0]])
			assert_eq(Rules.is_legal(b, Move.make(8, target[1], target[0])), legal)


func test_a_group_over_the_limit_cannot_be_picked_up() -> void:
	var b: Board = _limit_position(0, 0)  # the limit is 1
	assert_eq(Rules.can_lift(b, 8, 6), Rules.OK, "7C alone")
	assert_eq(Rules.can_lift(b, 8, 5), Rules.OVER_LIMIT, "8H 7C is over the limit")
	assert_eq(Rules.can_lift(b, 8, 0), Rules.OVER_LIMIT)
	assert_eq(Rules.tap_move(b, 8, 5, -1), Rules.OVER_LIMIT)
	assert_eq(Rules.drop_move(b, 8, 5, 9), Rules.OVER_LIMIT)
	var roomy: Board = _limit_position(4, 0)  # the limit is 5
	assert_eq(Rules.can_lift(roomy, 8, 2), Rules.OK, "five cards")
	assert_eq(Rules.can_lift(roomy, 8, 1), Rules.OVER_LIMIT, "six cards")


func test_into_an_empty_column_the_empty_column_does_not_count() -> void:
	# RULES 6.4.3: one empty column in all, three free cells: onto a card 8, into the empty one 4.
	var piles: Dictionary = {8: SEVEN, 9: "9C", 10: "10H", 11: "JS", 12: "QD", 13: "KC", 14: "AH", 0: "2D"}
	var b: Board = _f(piles)
	assert_eq(Rules.freecell_limits(b), Vector2i(8, 4))
	var moves: PackedInt32Array = Rules.legal_moves(b)
	for count: int in [1, 2, 3, 4]:
		assert_true(Helper.has(moves, 8, 15, count), "%d cards into the empty column" % count)
	for count: int in [5, 6, 7]:
		assert_false(Helper.has(moves, 8, 15, count), "%d cards: over the lower limit" % count)
	# The five card group can be lifted (it is within 8) but dropping it there fails for size.
	assert_eq(Rules.can_lift(b, 8, 2), Rules.OK)
	assert_eq(Rules.drop_move(b, 8, 2, 15), Rules.OVER_LIMIT)
	assert_eq(Rules.drop_move(b, 8, 3, 15), Move.make(8, 15, 4))
	# Onto a card the same five cards are fine.
	assert_eq(Rules.drop_move(b, 8, 2, 12), Move.make(8, 12, 5))


func test_a_single_column_move_to_an_empty_column_uses_the_lower_limit() -> void:
	# No free cell is empty and one column is: the lower limit is 1.
	var piles: Dictionary = {8: "9S 8H", 9: "10D", 0: "2D", 1: "3D", 2: "4D", 3: "5D", 10: "AC"}
	for c: int in range(11, 15):
		piles[c] = "AC"
	var b: Board = _f(piles)
	assert_eq(Rules.freecell_limits(b), Vector2i(2, 1))
	assert_true(Rules.is_legal(b, Move.make(8, 9, 2)), "onto the 10D: two cards")
	assert_false(Rules.is_legal(b, Move.make(8, 15, 2)), "into the empty column: one card")
	assert_eq(Rules.drop_move(b, 8, 0, 15), Rules.OVER_LIMIT)


func test_limits_are_zero_outside_freecell() -> void:
	assert_eq(Rules.freecell_limits(Deal.layout(Modes.KLONDIKE_1, 1)), Vector2i.ZERO)


func test_a_group_move_is_one_move_and_undoes_in_one_step() -> void:
	var b: Board = _limit_position(4, 0)
	var r: Dictionary = Helper.roundtrip(b, 8, 12, 5)
	assert_true(r["restored"])
	assert_eq(Helper.show(r["after"], 12), "QD JC 10D 9S 8H 7C")
	assert_eq(Helper.show(r["after"], 8), "KS QH")


# Tap (RULES 13.1.10 and 13.1.11)


func test_tap_prefers_the_foundation() -> void:
	var b: Board = _f({8: "5H 2C", 9: "3D", 4: "AC"})
	assert_eq(Rules.tap_move(b, 8, 1, -1), Move.make(8, 4, 1), "2C up, though it fits the 3D too")


func test_tap_then_the_leftmost_non_empty_column_then_a_free_cell_then_an_empty_column() -> void:
	var b: Board = _f({8: "5H 7C", 9: "8H", 10: "8D"})
	assert_eq(Rules.tap_move(b, 8, 1, -1), Move.make(8, 9, 1), "the leftmost column it fits")
	var c: Board = _f({8: "5H 7C", 9: "9S"})
	assert_eq(Rules.tap_move(c, 8, 1, -1), Move.make(8, 0, 1), "a free cell is preferred to an empty column")
	var d: Board = _f({8: "5H 7C", 9: "9S", 0: "2D", 1: "3D"})
	assert_eq(Rules.tap_move(d, 8, 1, -1), Move.make(8, 2, 1), "the leftmost empty cell")
	var e: Board = _f({8: "5H 7C", 9: "9S", 0: "2D", 1: "3D", 2: "4D", 3: "6D"})
	assert_eq(Rules.tap_move(e, 8, 1, -1), Move.make(8, 10, 1), "no cell left: the leftmost empty column")


func test_tap_a_group_goes_to_a_column_or_an_empty_column_never_a_cell() -> void:
	var b: Board = _f({8: "5H 9S 8H", 9: "10D"})
	assert_eq(Rules.tap_move(b, 8, 1, -1), Move.make(8, 9, 2))
	var c: Board = _f({8: "5H 9S 8H"})
	assert_eq(Rules.tap_move(c, 8, 1, -1), Move.make(8, 9, 2), "into the leftmost empty column")
	var piles: Dictionary = {8: "5H 9S 8H", 0: "2D", 1: "3D", 2: "4D", 3: "6D"}
	for col: int in range(10, 16):
		piles[col] = "AC"
	var d: Board = _f(piles)  # no free cell, one empty column (9): onto a card 2, into the empty column 1
	assert_eq(Rules.tap_move(d, 8, 1, -1), Rules.NO_TARGET, "two cards can be lifted but not put into the empty column")
	assert_eq(Rules.drop_move(d, 8, 1, 9), Rules.OVER_LIMIT, "a drop there fails for size")
	var e_piles: Dictionary = {8: "5H 10S 9H 8S", 0: "2D", 1: "3D", 2: "4D", 3: "6D"}
	for col: int in range(9, 16):
		e_piles[col] = "AC"
	assert_eq(Rules.tap_move(_f(e_piles), 8, 1, -1), Rules.OVER_LIMIT, "three cards when only one can move")


func test_tap_refusals() -> void:
	var piles: Dictionary = {8: "5H 9S", 4: "AH 2H", 0: "KD", 1: "QD", 2: "JD", 3: "10D"}
	for col: int in range(9, 16):
		piles[col] = "AC"
	var b: Board = _f(piles)
	assert_eq(Rules.tap_move(b, 8, 1, -1), Rules.NO_TARGET, "9S has no place")
	assert_eq(Rules.tap_move(b, 4, 1, -1), Rules.NOT_MOVABLE, "a foundation card")
	assert_eq(Rules.tap_move(b, 4, 0, -1), Rules.NOT_MOVABLE)
	assert_eq(Rules.tap_move(Helper.make(Modes.FREECELL, {}), 8, -1, -1), Rules.EMPTY)
	assert_eq(Rules.tap_move(b, 8, 0, -1), Rules.NOT_MOVABLE, "5H 9S is not a sequence")


func test_tap_never_picks_a_pointless_empty_column_move() -> void:
	# The only card of column 0, no free cell, no other target: nothing to do but a pointless move.
	var piles: Dictionary = {8: "9S", 0: "2D", 1: "3D", 2: "4D", 3: "6D"}
	var b: Board = _f(piles)
	assert_eq(Rules.tap_move(b, 8, 0, -1), Rules.NO_TARGET)
	assert_true(Helper.has(Rules.legal_moves(b), 8, 9, 1), "still legal for a drag")
	assert_eq(Rules.drop_move(b, 8, 0, 9), Move.make(8, 9, 1))
	# With a card under it the move is real.
	var c: Board = _f({8: "5H 9S", 0: "2D", 1: "3D", 2: "4D", 3: "6D"})
	assert_eq(Rules.tap_move(c, 8, 1, -1), Move.make(8, 9, 1))


func test_tap_a_cell_card() -> void:
	var b: Board = _f({0: "2C", 4: "AC", 8: "3D"})
	assert_eq(Rules.tap_move(b, 0, 0, -1), Move.make(0, 4, 1), "foundation first")
	var c: Board = _f({0: "2C", 8: "3D", 9: "3H"})
	assert_eq(Rules.tap_move(c, 0, 0, -1), Move.make(0, 8, 1), "the leftmost column")
	var d: Board = _f({0: "2C", 8: "5S", 9: "5H"})
	assert_eq(Rules.tap_move(d, 0, 0, -1), Move.make(0, 10, 1), "the leftmost empty column, never another cell")
	var piles: Dictionary = {0: "2C", 8: "5S"}
	for col: int in range(9, 16):
		piles[col] = "5H"
	assert_eq(Rules.tap_move(_f(piles), 0, 0, -1), Rules.NO_TARGET)


func test_a_hinted_tap() -> void:
	var b: Board = _f({8: "5H 7C", 9: "8H", 10: "8D"})
	var hint: int = Move.make(8, 10, 1)
	assert_eq(Rules.tap_move(b, 8, 1, hint), hint)
	assert_eq(Rules.tap_move(b, 8, 1, -1), Move.make(8, 9, 1))
	assert_eq(Rules.tap_move(b, 8, 0, hint), Rules.NOT_MOVABLE, "not a card of the hinted group")


# Drop


func test_drop() -> void:
	var b: Board = _f({8: "5H 9S 8H", 9: "10D", 0: "2C", 4: "AC"})
	assert_eq(Rules.drop_move(b, 8, 1, 9), Move.make(8, 9, 2))
	assert_eq(Rules.drop_move(b, 8, 1, 8), Rules.SAME_PILE)
	assert_eq(Rules.drop_move(b, 8, 1, 0), Rules.NO_TARGET, "two cards into a cell")
	assert_eq(Rules.drop_move(b, 8, 2, 1), Move.make(8, 1, 1), "one card into an empty cell")
	assert_eq(Rules.drop_move(b, 8, 2, 0), Rules.NO_TARGET, "a taken cell")
	assert_eq(Rules.drop_move(b, 0, 0, 4), Move.make(0, 4, 1), "2C on AC from a cell")
	assert_eq(Rules.drop_move(b, 0, 0, 5), Rules.NO_TARGET, "2C into an empty foundation")
	assert_eq(Rules.drop_move(b, 0, 0, 1), Rules.NO_TARGET, "cell to cell")
	assert_eq(Rules.drop_move(b, 8, 2, 99), Rules.NO_TARGET)
	assert_eq(Rules.drop_move(b, 12, 0, 8), Rules.EMPTY, "dragging from an empty column")


# Auto-move (RULES 12.1.2, 12.1.4, 12.1.5)


func test_auto_move_aces_and_twos_are_safe() -> void:
	assert_eq(Rules.next_auto_move(_f({8: "5H AS"})), Move.make(8, 4, 1))
	assert_eq(Rules.next_auto_move(_f({8: "5H 2S"})), -1, "no Ace up")
	assert_eq(Rules.next_auto_move(_f({4: "AS", 8: "5H 2S"})), Move.make(8, 4, 1))
	assert_eq(Rules.next_auto_move(_f({0: "AH", 8: "5H 9S"})), Move.make(0, 4, 1), "a free cell card")


func test_auto_move_a_red_six_needs_both_black_foundations_at_five() -> void:
	# RULES 12.1.2, FreeCell: both foundations of the opposite color hold at least r minus 1.
	var hearts: String = "AH 2H 3H 4H 5H"
	var clubs: String = "AC 2C 3C 4C 5C"
	var spades: String = "AS 2S 3S 4S 5S"
	assert_eq(Rules.next_auto_move(_f({4: hearts, 5: clubs, 6: spades, 8: "9C 6H"})), Move.make(8, 4, 1))
	assert_eq(Rules.next_auto_move(_f({4: hearts, 5: clubs, 6: "AS 2S 3S 4S", 8: "9C 6H"})), -1, "spades at 4")
	# FreeCell does not look at the other red suit, unlike Klondike: diamonds at 0 is fine.
	assert_eq(Rules.next_auto_move(_f({4: hearts, 5: clubs, 6: spades, 8: "9C 6H"})), Move.make(8, 4, 1))
	# A black seven needs both red foundations at 6.
	var red6: String = "AH 2H 3H 4H 5H 6H"
	var d6: String = "AD 2D 3D 4D 5D 6D"
	assert_eq(Rules.next_auto_move(_f({4: red6, 5: d6, 6: "AS 2S 3S 4S 5S 6S", 8: "9C 7S"})), Move.make(8, 6, 1))
	assert_eq(Rules.next_auto_move(_f({4: red6, 5: "AD 2D 3D 4D 5D", 6: "AS 2S 3S 4S 5S 6S", 8: "9C 7S"})), -1)


func test_auto_move_lowest_rank_first_then_pile_order_cells_before_columns() -> void:
	assert_eq(Rules.next_auto_move(_f({8: "5H AS", 9: "7D AH"})), Move.make(8, 4, 1), "equal ranks: the lower pile")
	assert_eq(Rules.next_auto_move(_f({0: "AD", 8: "5H AS"})), Move.make(0, 4, 1), "a cell comes before a column")
	assert_eq(Rules.next_auto_move(_f({4: "AS", 8: "9H AD", 9: "5C 2S"})), Move.make(8, 5, 1), "the Ace before the 2")


func test_auto_move_needs_a_card_that_fits() -> void:
	assert_eq(Rules.next_auto_move(_f({8: "9S 9H"})), -1)
	assert_eq(Rules.next_auto_move(_f({})), -1)


# Finish (RULES 12.2.4, 12.2.8)


func test_finish_plays_the_lowest_card_each_time() -> void:
	var piles: Dictionary = _all_but_clubs_ten_up()
	piles[8] = "KC QC JC 10C"
	var line: PackedInt32Array = Rules.finish_line(_f(piles))
	assert_eq(Move.line_text(line), "841841841841", "10C, JC, QC, KC from column 0 to foundation 0")
	piles[8] = "KC QC JC"
	piles[0] = "10C"
	line = Rules.finish_line(_f(piles))
	assert_eq(Move.line_text(line), "041841841841", "the cell card is the lowest")
	var play: Board = _f(piles)
	for move: int in line:
		Rules.apply(play, move)
	assert_true(Rules.is_won(play))


func test_finish_condition_each_card_is_not_higher_than_the_one_under_it() -> void:
	var piles: Dictionary = _all_but_clubs_ten_up()
	piles[8] = "KC QC 10C JC"
	assert_eq(Rules.finish_line(_f(piles)).size(), 0, "JC sits on 10C")
	var empty: Board = _f(_all_but_clubs_ten_up())
	assert_eq(Rules.finish_line(empty).size(), 0, "cards missing: nothing to play to the win")


func test_finish_is_empty_after_a_win() -> void:
	var piles: Dictionary = _all_but_clubs_ten_up()
	piles[4] = "AC 2C 3C 4C 5C 6C 7C 8C 9C 10C JC QC KC"
	assert_eq(Rules.finish_line(_f(piles)).size(), 0)


func _all_but_clubs_ten_up() -> Dictionary:
	return {
		4: "AC 2C 3C 4C 5C 6C 7C 8C 9C",
		5: "AD 2D 3D 4D 5D 6D 7D 8D 9D 10D JD QD KD",
		6: "AH 2H 3H 4H 5H 6H 7H 8H 9H 10H JH QH KH",
		7: "AS 2S 3S 4S 5S 6S 7S 8S 9S 10S JS QS KS",
	}


# Order


func test_legal_moves_are_sorted_and_all_pass_is_legal() -> void:
	for number: int in [1, 2, 3, 11982]:
		var b: Board = Deal.layout(Modes.FREECELL, number)
		var moves: PackedInt32Array = Rules.legal_moves(b)
		assert_true(moves.size() > 0)
		for i: int in range(1, moves.size()):
			var a: int = moves[i - 1]
			var c: int = moves[i]
			var key_a: int = Move.from(a) * 1000000 + Move.to(a) * 1000 + Move.count(a)
			var key_c: int = Move.from(c) * 1000000 + Move.to(c) * 1000 + Move.count(c)
			assert_true(key_a < key_c, "order of %s and %s" % [Move.text(a), Move.text(c)])
		for m: int in moves:
			assert_true(Rules.is_legal(b, m), Move.text(m))
