# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## Spider, 1, 2 and 4 suits: RULES 5, 9.4, 12.2.3, 12.2.7, 13. Piles: 0 stock, 1 to 10
## columns, 11 the completed runs area.

const Helper: GDScript = preload("res://tests/rules/helper.gd")
const RANKS: PackedStringArray = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]


func _s(piles: Dictionary, mode: StringName = Modes.SPIDER_4) -> Board:
	return Helper.make(mode, piles)


## "KS QS ... 2S AS" from rank high down to rank low in one suit.
func _seq(suit: String, high: int, low: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for r: int in range(high, low - 1, -1):
		parts.append(RANKS[r - 1] + suit)
	return " ".join(parts)


## Fills the runs area with a number of finished runs, King first.
func _with_runs(board: Board, count: int) -> void:
	var cards: PackedInt32Array = PackedInt32Array()
	for i: int in count:
		for r: int in range(13, 0, -1):
			cards.append(Card.make(3, r, i) | Card.UP)
	board._set_pile(11, cards)


## Ten columns, each with the one card, so no column is empty.
func _filler(except: Array) -> Dictionary:
	var piles: Dictionary = {}
	for c: int in range(1, 11):
		if not except.has(c):
			piles[c] = "KD"
	return piles


# Moving cards (RULES 5.2, 5.3)


func test_single_cards_and_same_suit_groups_move_onto_one_rank_higher() -> void:
	var b: Board = _s({1: "9S 8S 7S", 2: "10H", 3: "8D", 4: "-3C 6H"})
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_true(Helper.has(moves, 1, 2, 3), "9S 8S 7S onto 10H, any suit")
	assert_true(Helper.has(moves, 1, 3, 1), "7S onto 8D")
	assert_false(Helper.has(moves, 1, 3, 2), "8S 7S onto 8D: rank")
	assert_false(Helper.has(moves, 1, 4, 1), "7S onto 6H: wrong direction")
	assert_true(Helper.has(moves, 4, 1, 1), "6H onto 7S")
	assert_false(Helper.has(moves, 4, 3, 1))
	assert_false(Helper.has(moves, 3, 2, 1), "8D onto 10H skips a rank")
	for count: int in [1, 2, 3]:
		assert_true(Helper.has(moves, 1, 5, count), "any group into an empty column")
	assert_false(Helper.has(moves, 1, 5, 4), "there are only three cards")


func test_a_group_must_be_one_suit_and_in_order() -> void:
	var b: Board = _s({1: "8S 7H", 2: "9D", 3: "8D"})
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_true(Helper.has(moves, 1, 3, 1), "the 7H alone goes onto the 8D")
	assert_false(Helper.has(moves, 1, 2, 2), "8S 7H are two suits: they cannot move together")
	assert_eq(Rules.can_lift(b, 1, 0), Rules.NOT_MOVABLE)
	assert_eq(Rules.can_lift(b, 1, 1), Rules.OK)
	assert_eq(Rules.tap_move(b, 1, 0, -1), Rules.NOT_MOVABLE)


func test_a_7_of_hearts_builds_on_an_8_of_spades() -> void:
	var b: Board = _s({1: "8S", 2: "7H"})
	assert_true(Helper.has(Rules.legal_moves(b), 2, 1, 1), "RULES 5.2.3")


func test_nothing_goes_onto_an_ace_and_a_king_only_into_an_empty_column() -> void:
	var b: Board = _s({1: "AS", 2: "2H", 3: "KD", 4: "QS"})
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_false(Helper.has(moves, 2, 1, 1), "2H onto AS")
	assert_true(Helper.has(moves, 1, 2, 1), "AS onto 2H: an Ace builds on a 2 like any card")
	assert_true(Helper.has(moves, 4, 3, 1), "QS onto KD")
	assert_false(Helper.has(moves, 3, 4, 1), "KD onto QS")
	assert_true(Helper.has(moves, 3, 5, 1), "a King into an empty column")
	for to: int in range(1, 5):
		assert_false(Helper.has(moves, 3, to, 1), "a King has no card to go on")


func test_a_long_group_moves_in_one_move() -> void:
	var b: Board = _s({1: _seq("S", 12, 1), 2: "KD"}, Modes.SPIDER_1)
	assert_true(Helper.has(Rules.legal_moves(b), 1, 2, 12), "QS to AS onto KD: twelve cards")
	var r: Dictionary = Helper.roundtrip(b, 1, 2, 12)
	assert_true(r["restored"])
	assert_eq(Helper.show(r["after"], 2), "KD " + _seq("S", 12, 1))


func test_a_face_down_card_cannot_be_moved() -> void:
	var b: Board = _s({1: "-9S 8S", 2: "10H"})
	assert_eq(Rules.can_lift(b, 1, 0), Rules.FACE_DOWN)
	assert_eq(Rules.tap_move(b, 1, 0, -1), Rules.FACE_DOWN)
	assert_eq(Rules.drop_move(b, 1, 0, 2), Rules.FACE_DOWN)
	assert_false(Helper.has(Rules.legal_moves(b), 1, 2, 2))


func test_a_move_turns_the_card_under_it_face_up_and_scores_5() -> void:
	var b: Board = _s({1: "-9S -4D 3C", 2: "4H"})
	var r: Dictionary = Helper.roundtrip(b, 1, 2, 1)
	assert_true(r["restored"])
	assert_eq(Helper.show(r["after"], 1), "-9S 4D")
	assert_true(Rules.token_flipped(r["token"]))
	assert_eq(Rules.token_points(r["token"]), 5)
	assert_eq(Rules.token_runs(r["token"]), 0)
	var plain: Board = _s({1: "4D 3C", 2: "4H"})
	assert_eq(Rules.token_points(Helper.roundtrip(plain, 1, 2, 1)["token"]), 0, "a plain move earns nothing")


func test_moves_between_columns_never_touch_the_stock_or_the_runs_area() -> void:
	var b: Board = _s({1: "9S", 2: "10H", 0: "-AS -2S -3S -4S -5S -6S -7S -8S -9S -10S"})
	assert_false(Rules.is_legal(b, Move.make(1, 0, 1)))
	assert_false(Rules.is_legal(b, Move.make(1, 11, 1)))
	assert_false(Rules.is_legal(b, Move.make(0, 1, 1)))
	assert_false(Rules.is_legal(b, Move.make(1, 1, 1)))
	assert_false(Rules.is_legal(b, Move.make(0, 0, 9)), "a deal is exactly ten")


# Dealing a row (RULES 5.4)


func test_a_row_deal_puts_one_face_up_card_on_each_column_column_0_first() -> void:
	var stock: String = "-AS -2S -3S -4S -5S -6S -7S -8S -9S -10S"
	var piles: Dictionary = _filler([])
	piles[0] = stock
	var b: Board = _s(piles)
	assert_true(Helper.has(Rules.legal_moves(b), 0, 0, 10))
	var r: Dictionary = Helper.roundtrip(b, 0, 0, 10)
	assert_true(r["restored"])
	var after: Board = r["after"]
	assert_eq(after.size(0), 0)
	# The stock's top card (10S, the last listed) goes to column 0, the next to column 1.
	var order: PackedStringArray = ["10S", "9S", "8S", "7S", "6S", "5S", "4S", "3S", "2S", "AS"]
	for c: int in 10:
		assert_eq(after.size(1 + c), 2)
		assert_eq(Card.text(after.top(1 + c)), order[c], "column %d" % c)
		assert_true(Card.is_up(after.top(1 + c)))
	assert_eq(Rules.token_points(r["token"]), 0, "a row deal earns nothing")
	assert_false(Rules.token_flipped(r["token"]))


func test_dealt_cards_land_on_anything_including_aces_and_kings() -> void:
	var piles: Dictionary = _filler([1])
	piles[1] = "AS"
	piles[0] = "-5S -5H -5D -5C -5S -5H -5D -5C -5S -KH"
	var b: Board = _s(piles)
	assert_true(Rules.is_legal(b, Move.make(0, 0, 10)))
	Rules.apply(b, Move.make(0, 0, 10))
	assert_eq(Helper.show(b, 1), "AS KH", "a King on an Ace")


func test_no_row_while_a_column_is_empty_with_ten_or_more_cards() -> void:
	var piles: Dictionary = _filler([10])
	piles[0] = "-AS -2S -3S -4S -5S -6S -7S -8S -9S -10S"
	piles[1] = "KD QD"  # ten cards on the table in nine columns
	var b: Board = _s(piles)
	assert_false(Rules.is_legal(b, Move.make(0, 0, 10)))
	assert_false(Helper.has(Rules.legal_moves(b), 0, 0, 10))
	assert_eq(Rules.tap_move(b, 0, -1, -1), Rules.DEAL_BLOCKED)
	assert_eq(_table_cards(b), 10)


func _table_cards(b: Board) -> int:
	var total: int = 0
	for c: int in range(1, 11):
		total += b.size(c)
	return total


func test_a_row_can_be_dealt_with_an_empty_column_when_fewer_than_10_cards_are_on_the_table() -> void:
	var piles: Dictionary = _filler([10])  # nine cards, one empty column
	piles[0] = "-AS -2S -3S -4S -5S -6S -7S -8S -9S -10S"
	var b: Board = _s(piles)
	assert_eq(_table_cards(b), 9)
	assert_true(Rules.is_legal(b, Move.make(0, 0, 10)))
	assert_eq(Rules.tap_move(b, 0, -1, -1), Move.make(0, 0, 10))
	var r: Dictionary = Helper.roundtrip(b, 0, 0, 10)
	assert_true(r["restored"])
	# An empty board with a stock left: still allowed.
	var empty: Board = _s({0: "-AS -2S -3S -4S -5S -6S -7S -8S -9S -10S"})
	assert_true(Rules.is_legal(empty, Move.make(0, 0, 10)))


func test_the_boundary_is_ten_cards() -> void:
	# Nine cards and an empty column: allowed. Ten cards and an empty column: refused.
	var nine: Dictionary = _filler([10])
	nine[0] = "-AS -2S -3S -4S -5S -6S -7S -8S -9S -10S"
	assert_true(Rules.is_legal(_s(nine), Move.make(0, 0, 10)))
	var ten: Dictionary = nine.duplicate()
	ten[9] = "KD QD"
	assert_false(Rules.is_legal(_s(ten), Move.make(0, 0, 10)))
	# Two empty columns, nine cards: allowed.
	var two_empty: Dictionary = _filler([9, 10])
	two_empty[0] = nine[0]
	assert_true(Rules.is_legal(_s(two_empty), Move.make(0, 0, 10)))


func test_an_empty_stock_does_nothing() -> void:
	var b: Board = _s(_filler([]))
	assert_false(Helper.has(Rules.legal_moves(b), 0, 0, 10))
	assert_eq(Rules.tap_move(b, 0, -1, -1), Rules.EMPTY)
	assert_false(Rules.is_legal(b, Move.make(0, 0, 10)))


func test_the_stock_holds_five_rows() -> void:
	var b: Board = Deal.layout(Modes.SPIDER_4, 9)
	var rows: int = 0
	while Rules.is_legal(b, Move.make(0, 0, 10)):
		Rules.apply(b, Move.make(0, 0, 10))
		rows += 1
	assert_eq(rows, 5)
	assert_eq(b.size(0), 0)
	assert_eq(Rules.tap_move(b, 0, -1, -1), Rules.EMPTY)


# Completed runs leave the table (RULES 5.5)


func test_a_completed_run_leaves_the_table_with_the_move() -> void:
	var b: Board = _s({1: "-3C " + _seq("S", 13, 2), 2: "-9D AS"}, Modes.SPIDER_1)
	var r: Dictionary = Helper.roundtrip(b, 2, 1, 1)
	assert_true(r["restored"])
	var after: Board = r["after"]
	assert_eq(after.runs_done(), 1)
	assert_eq(after.size(11), 13)
	assert_eq(Helper.show(after, 11), _seq("S", 13, 1), "King first")
	assert_eq(Helper.show(after, 1), "3C", "the card under the run turned face up")
	assert_eq(Helper.show(after, 2), "9D", "and the one under the Ace")
	assert_eq(Rules.token_runs(r["token"]), 1)
	assert_true(Rules.token_flipped(r["token"]))
	assert_eq(Rules.token_points(r["token"]), 5 + 100 + 5, "a flip, the run, the flip under the run")


func test_a_run_needs_one_suit_and_all_13_cards_face_up() -> void:
	var mixed: Board = _s({1: "KS QS JS 10S 9S 8S 7S 6S 5H 4S 3S 2S", 2: "AS"})
	var r: Dictionary = Helper.roundtrip(mixed, 2, 1, 1)
	assert_eq(Rules.token_runs(r["token"]), 0, "a heart in the run")
	assert_eq((r["after"] as Board).runs_done(), 0)
	var short: Board = _s({1: _seq("S", 12, 2), 2: "AS"})
	assert_eq(Rules.token_runs(Helper.roundtrip(short, 2, 1, 1)["token"]), 0, "only 12 cards")
	var down: Board = _s({1: "-KS " + _seq("S", 12, 2), 2: "AS"})
	assert_eq(Rules.token_runs(Helper.roundtrip(down, 2, 1, 1)["token"]), 0, "the King is face down")
	var b: Board = _s({1: "5H " + _seq("S", 13, 2), 2: "AS"})
	assert_eq(Rules.token_runs(Helper.roundtrip(b, 2, 1, 1)["token"]), 1, "a run on top of other cards")


func test_a_row_deal_can_complete_runs_in_several_columns() -> void:
	var piles: Dictionary = _filler([1, 2])
	piles[1] = _seq("S", 13, 2)
	piles[2] = "-4C " + _seq("H", 13, 2)
	# The stock top (the last listed) goes to column 0, the next to column 1.
	piles[0] = "-5S -5H -5D -5C -5S -5H -5D -5C -AH -AS"
	var b: Board = _s(piles)
	var r: Dictionary = Helper.roundtrip(b, 0, 0, 10)
	assert_true(r["restored"])
	var after: Board = r["after"]
	assert_eq(after.runs_done(), 2)
	assert_eq(Rules.token_runs(r["token"]), 2)
	assert_eq(Helper.show(after, 11), _seq("S", 13, 1) + " " + _seq("H", 13, 1), "column 0 first")
	assert_eq(after.size(1), 0)
	assert_eq(Helper.show(after, 2), "4C", "the card under the second run turned face up")
	assert_eq(Rules.token_points(r["token"]), 200 + 5, "two runs and one flip")
	assert_true(Rules.token_flipped(r["token"]))


func test_a_run_that_leaves_can_expose_another_run() -> void:
	# RULES 5.5.3: the check repeats on the same column until no run is left.
	var column: String = "-5C " + _seq("H", 13, 1) + " " + _seq("S", 13, 2)
	var b: Board = _s({1: column, 2: "AS"}, Modes.SPIDER_2)
	var r: Dictionary = Helper.roundtrip(b, 2, 1, 1)
	assert_true(r["restored"])
	var after: Board = r["after"]
	assert_eq(after.runs_done(), 2)
	assert_eq(Rules.token_runs(r["token"]), 2)
	assert_eq(Helper.show(after, 11), _seq("S", 13, 1) + " " + _seq("H", 13, 1))
	assert_eq(Helper.show(after, 1), "5C", "turned face up after the second run left")
	assert_eq(Rules.token_points(r["token"]), 205)
	assert_true(Rules.token_flipped(r["token"]))


func test_runs_leave_whatever_the_move_that_completed_them() -> void:
	# A group of several cards completing the run: 4S 3S 2S 1S onto 5S.
	var b: Board = _s({1: "-9D " + _seq("S", 13, 5), 2: _seq("S", 4, 1)}, Modes.SPIDER_1)
	var r: Dictionary = Helper.roundtrip(b, 2, 1, 4)
	assert_true(r["restored"])
	assert_eq(Rules.token_runs(r["token"]), 1)
	assert_eq(Rules.token_points(r["token"]), 100 + 5)
	assert_eq((r["after"] as Board).size(2), 0)


func test_the_game_is_won_when_the_eighth_run_leaves() -> void:
	var b: Board = _s({1: _seq("S", 13, 2), 2: "AS"}, Modes.SPIDER_1)
	_with_runs(b, 7)
	assert_false(Rules.is_won(b))
	var r: Dictionary = Helper.roundtrip(b, 2, 1, 1)
	assert_true(r["restored"])
	assert_true(Rules.is_won(r["after"]))
	assert_eq((r["after"] as Board).runs_done(), 8)
	assert_false(Rules.is_won(b), "the undo took the win back")
	assert_false(Rules.is_won(Deal.layout(Modes.SPIDER_1, 3)))


func test_a_run_in_the_runs_area_never_comes_back_except_by_undo() -> void:
	var b: Board = _s({1: _seq("S", 13, 2), 2: "AS", 3: "-4D 5D"}, Modes.SPIDER_1)
	Rules.apply(b, Move.make(2, 1, 1))
	for move: int in Rules.legal_moves(b):
		assert_true(Move.from(move) != 11 and Move.to(move) != 11)
	assert_eq(b.runs_done(), 1)


func test_points_of_a_spider_game_add_up_to_1020() -> void:
	# RULES 9.4.1: 8 runs and 44 flips. Checked on the pieces: a flip is 5 and a run 100.
	assert_eq(8 * Scoring.SPIDER_RUN + 44 * Scoring.SPIDER_FLIP, 1020)


# Tap and drop (RULES 13)


func test_tap_prefers_the_same_suit_then_any_suit_then_an_empty_column() -> void:
	var b: Board = _s({1: "-2C 7S", 2: "8D", 3: "8S", 4: "8H"})
	assert_eq(Rules.tap_move(b, 1, 1, -1), Move.make(1, 3, 1), "8S is the same suit, though 8D is further left")
	var c: Board = _s({1: "-2C 7S", 2: "8D", 3: "8H"})
	assert_eq(Rules.tap_move(c, 1, 1, -1), Move.make(1, 2, 1), "the leftmost of any suit")
	var d: Board = _s({1: "-2C 7S", 2: "9D"})
	assert_eq(Rules.tap_move(d, 1, 1, -1), Move.make(1, 3, 1), "the leftmost empty column")


func test_tap_skips_its_own_column() -> void:
	var b: Board = _s({1: "8S 7S", 2: "-3C 8D"})
	# The 7S sits on a card it could sit on. Tapping it again moves it to the next spot.
	assert_eq(Rules.tap_move(b, 1, 1, -1), Move.make(1, 2, 1))


func test_tap_never_picks_a_pointless_empty_column_move() -> void:
	# A group that is the whole column does not move into an empty column (RULES 10.4.1).
	var b: Board = _s({1: "9S 8S"})
	assert_eq(Rules.tap_move(b, 1, 0, -1), Rules.NO_TARGET)
	assert_true(Helper.has(Rules.legal_moves(b), 1, 2, 2), "still a legal drag")
	assert_eq(Rules.drop_move(b, 1, 0, 2), Move.make(1, 2, 2))
	var c: Board = _s({1: "-4C 9S 8S"})
	assert_eq(Rules.tap_move(c, 1, 1, -1), Move.make(1, 2, 2), "with a card under it the move is real")


func test_tap_refusals() -> void:
	var b: Board = _s({1: "-9S 8S", 2: "5H 3S", 3: "KD"})
	assert_eq(Rules.tap_move(b, 1, 0, -1), Rules.FACE_DOWN)
	assert_eq(Rules.tap_move(b, 2, 0, -1), Rules.NOT_MOVABLE, "5H does not head a same suit sequence")
	assert_eq(Rules.tap_move(b, 9, -1, -1), Rules.EMPTY)
	assert_eq(Rules.tap_move(b, 0, -1, -1), Rules.EMPTY, "no stock")
	assert_eq(Rules.tap_move(b, 11, -1, -1), Rules.EMPTY, "no runs yet")
	var full: Dictionary = _filler([])
	full[1] = "-9S 9H"
	full[2] = "9C"
	var c: Board = _s(full)
	assert_eq(Rules.tap_move(c, 1, 1, -1), Rules.NO_TARGET, "9H has no 10 to go on and no empty column")


func test_a_hinted_tap_and_a_hinted_row_deal() -> void:
	var b: Board = _s({1: "-2C 7S", 2: "8D", 3: "8S", 0: "-AS -2S -3S -4S -5S -6S -7S -8S -9S -10S"})
	var hint: int = Move.make(1, 2, 1)
	assert_eq(Rules.tap_move(b, 1, 1, hint), hint, "the hint wins over the same suit rule")
	assert_eq(Rules.tap_move(b, 1, 1, -1), Move.make(1, 3, 1))
	var deal: int = Move.make(0, 0, 10)
	var full: Dictionary = _filler([])
	full[0] = "-AS -2S -3S -4S -5S -6S -7S -8S -9S -10S"
	var c: Board = _s(full)
	assert_eq(Rules.tap_move(c, 0, -1, deal), deal)


func test_drop_moves_and_refusals() -> void:
	var b: Board = _s({1: "9S 8S 7S", 2: "10H", 3: "5C", 0: "-AS -2S -3S -4S -5S -6S -7S -8S -9S -10S"})
	assert_eq(Rules.drop_move(b, 1, 0, 2), Move.make(1, 2, 3))
	assert_eq(Rules.drop_move(b, 1, 0, 3), Rules.NO_TARGET)
	assert_eq(Rules.drop_move(b, 1, 0, 1), Rules.SAME_PILE)
	assert_eq(Rules.drop_move(b, 1, 0, 0), Rules.NO_TARGET, "a drop on the stock is not a deal")
	assert_eq(Rules.drop_move(b, 1, 0, 11), Rules.NO_TARGET, "the runs area takes nothing")
	assert_eq(Rules.drop_move(b, 1, 1, 4), Move.make(1, 4, 2), "8S 7S into an empty column")


func test_can_lift_spider() -> void:
	var b: Board = _s({1: "-9S 8S 7S", 2: "5H 3S", 0: "-AS"})
	assert_eq(Rules.can_lift(b, 1, 0), Rules.FACE_DOWN)
	assert_eq(Rules.can_lift(b, 1, 1), Rules.OK)
	assert_eq(Rules.can_lift(b, 1, 2), Rules.OK)
	assert_eq(Rules.can_lift(b, 2, 0), Rules.NOT_MOVABLE)
	assert_eq(Rules.can_lift(b, 2, 1), Rules.OK)
	assert_eq(Rules.can_lift(b, 5, 0), Rules.EMPTY)
	assert_eq(Rules.can_lift(b, 0, 0), Rules.FACE_DOWN)


# Finish (RULES 12.2.3, 12.2.7)


func test_finish_plays_whole_columns_onto_each_other_to_the_win() -> void:
	var b: Board = _s({1: _seq("S", 13, 6), 2: _seq("S", 5, 4), 3: _seq("S", 3, 1)}, Modes.SPIDER_1)
	_with_runs(b, 7)
	var line: PackedInt32Array = Rules.finish_line(b)
	assert_eq(Move.line_text(line), "212313", "column 1 first; the leftmost column whose bottom card fits")
	var play: Board = b.copy()
	for move: int in line:
		assert_true(Rules.is_legal(play, move))
		Rules.apply(play, move)
	assert_true(Rules.is_won(play))


func test_finish_is_refused_when_the_condition_does_not_hold() -> void:
	var good: Dictionary = {1: _seq("S", 13, 6), 2: _seq("S", 5, 1)}
	var b: Board = _s(good, Modes.SPIDER_1)
	_with_runs(b, 7)
	assert_true(Rules.finish_line(b).size() > 0)
	var with_stock: Board = _s(good, Modes.SPIDER_1)
	_with_runs(with_stock, 7)
	with_stock._set_pile(0, Helper.pile("-AS -2S -3S -4S -5S -6S -7S -8S -9S -10S"))
	assert_eq(Rules.finish_line(with_stock).size(), 0, "the stock is not empty")
	var face_down: Dictionary = good.duplicate()
	face_down[1] = "-KS " + _seq("S", 12, 6)
	var c: Board = _s(face_down, Modes.SPIDER_1)
	_with_runs(c, 7)
	assert_eq(Rules.finish_line(c).size(), 0, "a face down card")
	var broken: Dictionary = good.duplicate()
	broken[2] = "5S 3S 2S AS"
	var d: Board = _s(broken, Modes.SPIDER_1)
	_with_runs(d, 7)
	assert_eq(Rules.finish_line(d).size(), 0, "a column that is not one sequence")
	var done: Board = _s({}, Modes.SPIDER_1)
	_with_runs(done, 8)
	assert_eq(Rules.finish_line(done).size(), 0, "already won")


func test_finish_in_a_two_suit_game_matches_suits() -> void:
	# Hearts column 1 needs the hearts column, not the spades one that would fit by rank.
	var b: Board = _s({1: _seq("H", 13, 3), 2: _seq("S", 13, 3), 3: "2H AH", 4: "2S AS"}, Modes.SPIDER_2)
	_with_runs(b, 6)
	# Column 1 (top 3H) needs a column whose bottom is the 2H, which is column 3 (column 2
	# holds spades). Then column 2 (top 3S) takes column 4.
	var line: PackedInt32Array = Rules.finish_line(b)
	assert_eq(Move.line_text(line), "312422")
	var play: Board = b.copy()
	for move: int in line:
		Rules.apply(play, move)
	assert_true(Rules.is_won(play))


# Order and bookkeeping


func test_legal_moves_are_sorted_and_all_pass_is_legal() -> void:
	var b: Board = _s({1: "9S 8S 7S", 2: "10H", 3: "8D", 4: "-3C 6H", 0: "-AS -2S -3S -4S -5S -6S -7S -8S -9S -10S"})
	var moves: PackedInt32Array = Rules.legal_moves(b)
	for i: int in range(1, moves.size()):
		var a: int = moves[i - 1]
		var c: int = moves[i]
		var key_a: int = Move.from(a) * 1000000 + Move.to(a) * 1000 + Move.count(a)
		var key_c: int = Move.from(c) * 1000000 + Move.to(c) * 1000 + Move.count(c)
		assert_true(key_a < key_c, "order of %s and %s" % [Move.text(a), Move.text(c)])
	for m: int in moves:
		assert_true(Rules.is_legal(b, m), Move.text(m))
