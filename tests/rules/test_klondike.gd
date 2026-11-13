# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## Klondike Draw 1 and Draw 3: RULES 4, 9.3, 12.1, 12.2, 13. Piles: 0 stock, 1 waste,
## 2 to 5 foundations, 6 to 12 columns.

const Helper: GDScript = preload("res://tests/rules/helper.gd")


func _k(piles: Dictionary, mode: StringName = Modes.KLONDIKE_1) -> Board:
	return Helper.make(mode, piles)


func _uid(text: String) -> int:
	return Card.uid(Card.from_text(text))


# Stock and waste (RULES 4.2)


func test_draw_1_moves_one_card_face_up() -> void:
	var b: Board = _k({0: "-AS -2S -3S", 1: "KD"})
	assert_true(Helper.has(Rules.legal_moves(b), 0, 1, 1))
	var r: Dictionary = Helper.roundtrip(b, 0, 1, 1)
	assert_true(r["restored"])
	var after: Board = r["after"]
	assert_eq(after.size(0), 2)
	assert_eq(Helper.show(after, 1), "KD 3S")
	assert_eq(Rules.token_points(r["token"]), 0)
	assert_false(Rules.token_flipped(r["token"]))


func test_draw_3_moves_three_one_at_a_time_third_on_top() -> void:
	var b: Board = _k({0: "-AS -2S -3S -4S -5S"}, Modes.KLONDIKE_3)
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_true(Helper.has(moves, 0, 1, 3))
	assert_false(Helper.has(moves, 0, 1, 1), "a Draw 3 draw is always three when three are left")
	var r: Dictionary = Helper.roundtrip(b, 0, 1, 3)
	assert_true(r["restored"])
	var after: Board = r["after"]
	assert_eq(Helper.show(after, 1), "5S 4S 3S", "the third card moved ends on top")
	assert_eq(Helper.show(after, 0), "-AS -2S")


func test_draw_3_with_fewer_than_three_cards_draws_what_is_left() -> void:
	var b: Board = _k({0: "-AS -2S"}, Modes.KLONDIKE_3)
	assert_true(Helper.has(Rules.legal_moves(b), 0, 1, 2))
	assert_false(Rules.is_legal(b, Move.make(0, 1, 3)))
	assert_false(Rules.is_legal(b, Move.make(0, 1, 1)))
	var r: Dictionary = Helper.roundtrip(b, 0, 1, 2)
	assert_true(r["restored"])
	assert_eq(Helper.show(r["after"], 1), "2S AS")
	var one: Board = _k({0: "-AS"}, Modes.KLONDIKE_3)
	assert_true(Helper.has(Rules.legal_moves(one), 0, 1, 1))


func test_recycle_turns_the_waste_over_and_keeps_the_order() -> void:
	for mode: StringName in [Modes.KLONDIKE_1, Modes.KLONDIKE_3]:
		var b: Board = _k({1: "AS 2S 3S"}, mode)
		var moves: PackedInt32Array = Rules.legal_moves(b)
		assert_true(Helper.has(moves, 1, 0, 3), "recycle of the whole waste")
		var r: Dictionary = Helper.roundtrip(b, 1, 0, 3)
		assert_true(r["restored"])
		var after: Board = r["after"]
		# The waste's bottom card (AS) is the stock's top card, so it comes out first again.
		assert_eq(Helper.show(after, 0), "-3S -2S -AS")
		assert_eq(after.size(1), 0)
		assert_eq(Rules.token_points(r["token"]), 0)


func test_recycle_is_only_legal_with_an_empty_stock_and_the_whole_waste() -> void:
	var b: Board = _k({0: "-AS", 1: "2S 3S"})
	assert_false(Rules.is_legal(b, Move.make(1, 0, 2)), "stock not empty")
	var c: Board = _k({1: "2S 3S"})
	assert_true(Rules.is_legal(c, Move.make(1, 0, 2)))
	assert_false(Rules.is_legal(c, Move.make(1, 0, 1)), "not the whole waste")
	assert_false(Rules.is_legal(c, Move.make(1, 0, 3)))


func test_the_same_cards_come_out_in_the_same_order_every_pass() -> void:
	for mode: StringName in [Modes.KLONDIKE_1, Modes.KLONDIKE_3]:
		var b: Board = _k({0: "-AS -2S -3S -4S -5S -6S -7S"}, mode)
		var passes: Array[PackedInt32Array] = []
		for pass_number: int in 3:
			var order: PackedInt32Array = PackedInt32Array()
			while b.size(0) > 0:
				var move: int = Rules.tap_move(b, 0, -1, -1)
				Rules.apply(b, move)
				order.append(b.top(1) & 511)
			passes.append(order)
			var recycle: int = Rules.tap_move(b, 0, -1, -1)
			assert_eq(Move.from(recycle), 1)
			assert_eq(Move.to(recycle), 0)
			assert_eq(Move.count(recycle), 7)
			Rules.apply(b, recycle)
		assert_eq(passes[1], passes[0], "%s second pass" % mode)
		assert_eq(passes[2], passes[0], "%s third pass" % mode)


func test_draw_3_recycle_restores_the_original_stock() -> void:
	var b: Board = _k({0: "-AS -2S -3S -4S -5S -6S"}, Modes.KLONDIKE_3)
	Helper.play(b, 0, 1, 3)
	Helper.play(b, 0, 1, 3)
	assert_eq(Helper.show(b, 1), "6S 5S 4S 3S 2S AS")
	Helper.play(b, 1, 0, 6)
	assert_eq(b.top(0) & 511, _uid("6S"))
	assert_eq(Card.text(b.card(0, 0)), "AS")


func test_nothing_to_draw_or_recycle_means_no_such_move() -> void:
	var b: Board = _k({6: "KS"})
	for move: int in Rules.legal_moves(b):
		assert_true(Move.from(move) >= 6, "only column moves")
	assert_eq(Rules.tap_move(b, 0, -1, -1), Rules.EMPTY)
	assert_false(Rules.is_legal(b, Move.make(0, 1, 1)))
	assert_false(Rules.is_legal(b, Move.make(1, 0, 1)))


# Waste, foundations and columns (RULES 4.3, 4.4)


func test_foundation_takes_an_ace_then_its_own_suit_in_order() -> void:
	var b: Board = _k({1: "2H", 3: "AH", 4: "AS"})
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_true(Helper.has(moves, 1, 3, 1), "2H on AH")
	assert_false(Helper.has(moves, 1, 4, 1), "2H on AS: wrong suit")
	assert_false(Helper.has(moves, 1, 2, 1), "2H into an empty foundation: not an Ace")
	var c: Board = _k({1: "3H", 2: "AH 2H"})
	assert_true(Helper.has(Rules.legal_moves(c), 1, 2, 1))
	var d: Board = _k({1: "4H", 2: "AH 2H"})
	assert_false(Helper.has(Rules.legal_moves(d), 1, 2, 1), "skips a rank")


func test_an_ace_can_go_to_any_empty_foundation() -> void:
	var b: Board = _k({1: "AD", 3: "AS"})
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_true(Helper.has(moves, 1, 2, 1))
	assert_false(Helper.has(moves, 1, 3, 1), "foundation 1 holds the spade suit now")
	assert_true(Helper.has(moves, 1, 4, 1))
	assert_true(Helper.has(moves, 1, 5, 1))


func test_column_builds_down_in_alternating_colors() -> void:
	var b: Board = _k({6: "-4D 7S", 7: "-KC 6H", 8: "9C 8D 7C", 10: "8H", 11: "6D", 12: "7D"})
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_true(Helper.has(moves, 7, 6, 1), "6H on 7S")
	assert_true(Helper.has(moves, 8, 10, 1), "7C on 8H")
	assert_true(Helper.has(moves, 11, 6, 1), "6D on 7S")
	assert_false(Helper.has(moves, 8, 6, 1), "7C on 7S: same rank")
	assert_false(Helper.has(moves, 12, 10, 1), "7D on 8H: same color")
	assert_false(Helper.has(moves, 11, 12, 1), "6D on 7D: same color")
	assert_false(Helper.has(moves, 6, 7, 1), "7S on 6H: wrong direction")


func test_a_group_moves_with_everything_on_top_of_it() -> void:
	var b: Board = _k({6: "-3H 9C 8D 7C", 7: "10H", 8: "-2C JS", 9: "QD"})
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_true(Helper.has(moves, 6, 7, 3), "9C 8D 7C onto 10H")
	assert_false(Helper.has(moves, 6, 7, 2), "8D 7C cannot go on 10H")
	assert_false(Helper.has(moves, 6, 7, 1))
	assert_true(Helper.has(moves, 8, 9, 1), "JS onto QD")
	var r: Dictionary = Helper.roundtrip(b, 6, 7, 3)
	assert_true(r["restored"])
	assert_eq(Helper.show(r["after"], 7), "10H 9C 8D 7C")
	assert_eq(Helper.show(r["after"], 6), "3H", "the card under the group turned face up")
	assert_true(Rules.token_flipped(r["token"]))
	assert_eq(Rules.token_points(r["token"]), 5, "column to column earns 0, the flip earns 5")


func test_only_a_king_or_a_group_starting_with_a_king_goes_into_an_empty_column() -> void:
	var b: Board = _k({1: "KH", 6: "-2C QS JD", 7: "-5D 9C", 8: "-4S KC QD"})
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_true(Helper.has(moves, 1, 9, 1), "a King from the waste")
	assert_true(Helper.has(moves, 8, 9, 2), "KC QD together")
	assert_false(Helper.has(moves, 6, 9, 2), "QS JD starts with a Queen")
	assert_false(Helper.has(moves, 6, 9, 1))
	assert_false(Helper.has(moves, 7, 9, 1), "9C is not a King")
	assert_false(Helper.has(moves, 8, 9, 1), "QD alone is not a King")


func test_a_king_comes_down_from_a_foundation_into_an_empty_column() -> void:
	var cards: String = "AH 2H 3H 4H 5H 6H 7H 8H 9H 10H JH QH KH"
	var b: Board = _k({2: cards})
	assert_true(Helper.has(Rules.legal_moves(b), 2, 6, 1))
	assert_eq(Rules.tap_move(b, 2, 12, -1), Move.make(2, 6, 1))


func test_an_ace_can_sit_on_an_opposite_color_two() -> void:
	var b: Board = _k({1: "AS", 6: "-5C 2H", 7: "2S"})
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_true(Helper.has(moves, 1, 6, 1), "AS on 2H (RULES 4.3.4)")
	assert_false(Helper.has(moves, 1, 7, 1), "AS on 2S: same color")
	var c: Board = _k({2: "AH", 6: "2S"})
	assert_true(Helper.has(Rules.legal_moves(c), 2, 6, 1), "a foundation Ace back onto a 2")


func test_cards_come_down_from_a_foundation_but_not_elsewhere() -> void:
	var b: Board = _k({2: "AH 2H", 3: "AC", 6: "3S", 0: "-5S", 1: "9D"})
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_true(Helper.has(moves, 2, 6, 1), "2H onto 3S")
	for move: int in moves:
		if Move.from(move) >= 2 and Move.from(move) <= 5:
			assert_true(Move.to(move) >= 6, "a foundation card goes only to a column")
	assert_false(Rules.is_legal(b, Move.make(2, 1, 1)), "not to the waste")
	assert_false(Rules.is_legal(b, Move.make(2, 0, 1)), "not to the stock")
	assert_false(Rules.is_legal(b, Move.make(2, 3, 1)), "not to another foundation")
	assert_false(Rules.is_legal(b, Move.make(2, 4, 1)))
	assert_false(Rules.is_legal(b, Move.make(2, 6, 2)), "one card at a time")


func test_nothing_can_be_put_on_the_stock_or_the_waste() -> void:
	var b: Board = _k({0: "-5S", 1: "9D", 6: "KS", 7: "QD", 2: "AH"})
	for from: int in [1, 2, 6, 7]:
		for to: int in [0, 1]:
			assert_false(Rules.is_legal(b, Move.make(from, to, 1)), "%d to %d" % [from, to])


func test_legal_moves_never_name_a_pile_to_itself_or_a_bad_count() -> void:
	var b: Board = Deal.layout(Modes.KLONDIKE_3, 12)
	assert_false(Rules.is_legal(b, 0))
	assert_false(Rules.is_legal(b, -3))
	assert_false(Rules.is_legal(b, Move.make(6, 6, 1)))
	assert_false(Rules.is_legal(b, Move.make(6, 7, 0)))
	assert_false(Rules.is_legal(b, Move.make(6, 7, 30)))
	assert_false(Rules.is_legal(b, Move.make(40, 7, 1)), "no such pile")
	assert_false(Rules.is_legal(b, Move.make(6, 41, 1)), "no such pile")


# Flips and points (RULES 4.3.5, 9.3)


func test_a_face_down_card_on_top_turns_face_up_with_the_move() -> void:
	var b: Board = _k({6: "-9C -4D 7S", 7: "8H"})
	var r: Dictionary = Helper.roundtrip(b, 6, 7, 1)
	assert_true(r["restored"])
	assert_eq(Helper.show(r["after"], 6), "-9C 4D")
	assert_true(Rules.token_flipped(r["token"]))
	assert_eq(Rules.token_points(r["token"]), 5)
	assert_eq(Helper.show(b, 6), "-9C -4D 7S", "the undo turned it face down again")


func test_points_of_every_klondike_event() -> void:
	# A card reaches a foundation from the waste: 10.
	var b: Board = _k({1: "AH"})
	assert_eq(Rules.token_points(Helper.roundtrip(b, 1, 2, 1)["token"]), 10)
	# From a column: 10. With a card turning up under it: 15 (RULES 9.3.1).
	b = _k({6: "-3C AH"})
	var r: Dictionary = Helper.roundtrip(b, 6, 2, 1)
	assert_true(r["restored"])
	assert_eq(Rules.token_points(r["token"]), 15)
	b = _k({6: "3C AH"})
	assert_eq(Rules.token_points(Helper.roundtrip(b, 6, 2, 1)["token"]), 10)
	# The waste's top card to a column: 5.
	b = _k({1: "6H", 6: "7S"})
	assert_eq(Rules.token_points(Helper.roundtrip(b, 1, 6, 1)["token"]), 5)
	# A column to column move with nothing turning up: 0.
	b = _k({6: "5C 6H", 7: "7S"})
	assert_eq(Rules.token_points(Helper.roundtrip(b, 6, 7, 1)["token"]), 0)
	# A card leaves a foundation for a column: -10.
	b = _k({2: "AH 2H", 6: "3S"})
	r = Helper.roundtrip(b, 2, 6, 1)
	assert_true(r["restored"])
	assert_eq(Rules.token_points(r["token"]), -10)
	# A draw and a recycle: 0.
	b = _k({0: "-AS", 1: "2S"})
	assert_eq(Rules.token_points(Helper.roundtrip(b, 0, 1, 1)["token"]), 0)
	b = _k({1: "2S"})
	assert_eq(Rules.token_points(Helper.roundtrip(b, 1, 0, 1)["token"]), 0)
	# A King into an empty column from the waste is a waste to column move: 5.
	b = _k({1: "KS"})
	assert_eq(Rules.token_points(Helper.roundtrip(b, 1, 6, 1)["token"]), 5)


func test_taking_a_card_down_and_putting_it_back_is_worth_nothing_in_total() -> void:
	var b: Board = _k({2: "AH 2H", 6: "3S"})
	var down: int = Rules.apply(b, Move.make(2, 6, 1))
	var up: int = Rules.apply(b, Move.make(6, 2, 1))
	assert_eq(Rules.token_points(down) + Rules.token_points(up), 0)


# The held card (RULES 12.1.7)


func test_a_card_taken_down_from_a_foundation_is_held() -> void:
	var b: Board = _k({2: "AH 2H", 6: "3S"})
	assert_eq(b.held, -1)
	var r: Dictionary = Helper.roundtrip(b, 2, 6, 1)
	assert_eq((r["after"] as Board).held, _uid("2H"))
	assert_eq(b.held, -1, "the undo restored it")


func test_held_stops_when_the_card_moves_again() -> void:
	var b: Board = _k({2: "AH", 6: "3S 2H", 7: "3C"})
	b.held = _uid("2H")
	var r: Dictionary = Helper.roundtrip(b, 6, 7, 1)
	assert_true(r["restored"])
	assert_eq((r["after"] as Board).held, -1)
	r = Helper.roundtrip(b, 6, 2, 1)
	assert_true(r["restored"])
	assert_eq((r["after"] as Board).held, -1, "moving up to a foundation too")
	assert_eq(b.held, _uid("2H"))


func test_held_stops_when_it_moves_inside_a_group() -> void:
	var b: Board = _k({6: "-5C 3S 2H", 7: "4D"})
	b.held = _uid("2H")
	var r: Dictionary = Helper.roundtrip(b, 6, 7, 2)
	assert_true(r["restored"])
	assert_eq((r["after"] as Board).held, -1)


func test_held_stops_when_a_card_is_put_on_top_of_it() -> void:
	var b: Board = _k({1: "AS", 6: "3S 2H"})
	b.held = _uid("2H")
	var r: Dictionary = Helper.roundtrip(b, 1, 6, 1)
	assert_true(r["restored"])
	assert_eq((r["after"] as Board).held, -1)
	assert_eq(b.held, _uid("2H"))


func test_held_stays_through_other_moves() -> void:
	var b: Board = _k({0: "-5S", 1: "9D", 6: "3S 2H", 7: "KC", 8: "6D", 9: "7C"})
	b.held = _uid("2H")
	for move: int in [Move.make(0, 1, 1), Move.make(7, 10, 1), Move.make(8, 9, 1)]:
		var before: int = b.held
		var token: int = Rules.apply(b, move)
		assert_eq(b.held, before, "move %s" % Move.text(move))
		Rules.revert(b, move, token)


func test_a_new_take_down_replaces_the_held_card() -> void:
	var b: Board = _k({2: "AH 2H", 3: "AC 2C", 6: "3S", 7: "3D"})
	Rules.apply(b, Move.make(2, 6, 1))
	assert_eq(b.held, _uid("2H"))
	var token: int = Rules.apply(b, Move.make(3, 7, 1))
	assert_eq(b.held, _uid("2C"))
	Rules.revert(b, Move.make(3, 7, 1), token)
	assert_eq(b.held, _uid("2H"))


func test_auto_move_never_moves_the_held_card() -> void:
	var b: Board = _k({2: "AH", 6: "3S 2H"})
	assert_eq(Rules.next_auto_move(b), Move.make(6, 2, 1), "a 2 is safe")
	b.held = _uid("2H")
	assert_eq(Rules.next_auto_move(b), -1)


# Winning and no moves


func test_won_when_all_52_cards_are_on_the_foundations() -> void:
	var full: Dictionary = {}
	assert_false(Rules.is_won(Deal.layout(Modes.KLONDIKE_1, 5)))
	var ranks: String = "A 2 3 4 5 6 7 8 9 10 J Q K"
	for f: int in 4:
		var parts: PackedStringArray = PackedStringArray()
		for r: String in ranks.split(" "):
			parts.append(r + "CDHS"[f])
		full[2 + f] = " ".join(parts)
	var won: Board = _k(full)
	assert_true(Rules.is_won(won))
	full[5] = " ".join(full[5].split(" ").slice(0, 12))
	assert_false(Rules.is_won(_k(full)), "51 cards")


func test_no_legal_move_when_nothing_is_left_to_do() -> void:
	var b: Board = _k({6: "-5C 9S", 7: "-4D 8S"})
	assert_eq(Rules.legal_moves(b).size(), 0, "no stock, no waste, no fit")
	var c: Board = _k({6: "KS", 7: "KH"})
	assert_true(Helper.has(Rules.legal_moves(c), 6, 8, 1), "a King can go to an empty column")
	assert_eq(Rules.legal_moves(c).size(), 10, "two Kings, five empty columns")


func test_legal_moves_are_sorted_by_from_then_to_then_count() -> void:
	for number: int in [1, 2, 3, 4417]:
		var b: Board = Deal.layout(Modes.KLONDIKE_3, number)
		var moves: PackedInt32Array = Rules.legal_moves(b)
		for i: int in range(1, moves.size()):
			var a: int = moves[i - 1]
			var c: int = moves[i]
			var key_a: int = Move.from(a) * 1000000 + Move.to(a) * 1000 + Move.count(a)
			var key_c: int = Move.from(c) * 1000000 + Move.to(c) * 1000 + Move.count(c)
			assert_true(key_a < key_c, "%s before %s" % [Move.text(a), Move.text(c)])


func test_the_deal_1_opening_moves() -> void:
	# Klondike deal 1: C0 2D, C1 3D on top, ... stock top 4C. Draw is always legal.
	var b: Board = Deal.layout(Modes.KLONDIKE_1, 1)
	var moves: PackedInt32Array = Rules.legal_moves(b)
	assert_true(Helper.has(moves, 0, 1, 1))
	assert_false(Helper.has(moves, 1, 0, 1), "nothing to recycle yet")


# Auto-move: the strict safe rule (RULES 12.1.2 to 12.1.5)


func test_aces_are_safe_and_go_to_the_leftmost_empty_foundation() -> void:
	var b: Board = _k({6: "-2C AS"})
	assert_eq(Rules.next_auto_move(b), Move.make(6, 2, 1))
	b = _k({2: "AH", 6: "-2C AS"})
	assert_eq(Rules.next_auto_move(b), Move.make(6, 3, 1))


func test_a_two_is_safe_only_when_its_ace_is_up() -> void:
	assert_eq(Rules.next_auto_move(_k({6: "-9C 2S"})), -1, "no Ace on a foundation")
	assert_eq(Rules.next_auto_move(_k({2: "AS", 6: "-9C 2S"})), Move.make(6, 2, 1))
	assert_eq(Rules.next_auto_move(_k({2: "AH", 6: "-9C 2S"})), -1, "the Ace is the wrong suit")


func test_the_strict_rule_for_a_three_of_hearts() -> void:
	# Both black foundations at 2 or higher and diamonds at 1 or higher (RULES 12.1.2).
	var base: Dictionary = {2: "AH 2H", 3: "AC 2C", 4: "AS 2S", 5: "AD", 6: "-9C 3H"}
	assert_eq(Rules.next_auto_move(_k(base)), Move.make(6, 2, 1))
	var no_diamonds: Dictionary = base.duplicate()
	no_diamonds[5] = ""
	assert_eq(Rules.next_auto_move(_k(no_diamonds)), -1, "diamonds at 0 is not enough")
	var low_clubs: Dictionary = base.duplicate()
	low_clubs[3] = "AC"
	assert_eq(Rules.next_auto_move(_k(low_clubs)), -1, "clubs at 1 is not enough")
	var low_spades: Dictionary = base.duplicate()
	low_spades[4] = "AS"
	assert_eq(Rules.next_auto_move(_k(low_spades)), -1, "spades at 1 is not enough")


func test_the_strict_rule_for_a_six_of_hearts() -> void:
	# Black foundations at 5 or higher and diamonds at 4 or higher (the example of RULES 12.1.2).
	var hearts: String = "AH 2H 3H 4H 5H"
	var clubs: String = "AC 2C 3C 4C 5C"
	var spades: String = "AS 2S 3S 4S 5S"
	var diamonds: String = "AD 2D 3D 4D"
	var b: Board = _k({2: hearts, 3: clubs, 4: spades, 5: diamonds, 6: "-9C 6H"})
	assert_eq(Rules.next_auto_move(b), Move.make(6, 2, 1))
	b = _k({2: hearts, 3: clubs, 4: spades, 5: "AD 2D 3D", 6: "-9C 6H"})
	assert_eq(Rules.next_auto_move(b), -1, "diamonds at 3 is not enough")
	b = _k({2: hearts, 3: clubs, 4: "AS 2S 3S 4S", 5: diamonds, 6: "-9C 6H"})
	assert_eq(Rules.next_auto_move(b), -1, "spades at 4 is not enough")
	# A black six needs both red foundations at 5 and the other black one at 4.
	b = _k({2: hearts, 3: "AC 2C 3C 4C", 4: spades, 5: "AD 2D 3D 4D 5D", 6: "-9C 6S"})
	assert_eq(Rules.next_auto_move(b), Move.make(6, 4, 1), "a black six: both red foundations at 5, clubs at 4")
	b = _k({2: hearts, 3: "AC 2C 3C", 4: spades, 5: "AD 2D 3D 4D 5D", 6: "-9C 6S"})
	assert_eq(Rules.next_auto_move(b), -1, "clubs at 3 is not enough")


func test_auto_move_picks_the_lowest_rank_then_pile_order() -> void:
	var b: Board = _k({6: "-9C AS", 7: "-8C AH", 8: "-7C AD"})
	assert_eq(Rules.next_auto_move(b), Move.make(6, 2, 1), "ties go to the lower pile")
	b = _k({2: "AH", 6: "-9C AS", 7: "-8C 2H"})
	assert_eq(Rules.next_auto_move(b), Move.make(6, 3, 1), "the Ace is the lowest rank")
	b = _k({2: "AH", 3: "AS", 6: "-8C 2S", 7: "-9C 2H"})
	assert_eq(Rules.next_auto_move(b), Move.make(6, 3, 1), "equal ranks: the lower pile (column 0)")


func test_draw_1_auto_move_looks_at_the_waste_draw_3_does_not() -> void:
	var one: Board = _k({1: "AS", 0: "-9C"}, Modes.KLONDIKE_1)
	assert_eq(Rules.next_auto_move(one), Move.make(1, 2, 1))
	var three: Board = _k({1: "AS", 0: "-9C"}, Modes.KLONDIKE_3)
	assert_eq(Rules.next_auto_move(three), -1, "Draw 3 takes column cards only (RULES 12.1.4)")
	three = _k({1: "AS", 6: "-9C AH"}, Modes.KLONDIKE_3)
	assert_eq(Rules.next_auto_move(three), Move.make(6, 2, 1))


func test_auto_move_needs_a_card_that_fits() -> void:
	assert_eq(Rules.next_auto_move(_k({6: "-9C 9S"})), -1)
	assert_eq(Rules.next_auto_move(_k({})), -1)


func test_auto_move_reaches_every_safe_card_one_at_a_time() -> void:
	# A column with AH 2H 3H from the top down. The Ace goes first, then the rest.
	var b: Board = _k({6: "-4S 3H 2H AH", 3: "AC 2C", 4: "AS 2S", 5: "AD"})
	var seen: PackedStringArray = PackedStringArray()
	while true:
		var move: int = Rules.next_auto_move(b)
		if move < 0:
			break
		seen.append(Move.text(move))
		Rules.apply(b, move)
	assert_eq(",".join(seen), "621,621,621")
	assert_eq(Helper.show(b, 6), "4S")
	assert_true(b.top(6) != -1)
	assert_true(Card.is_up(b.top(6)), "the 4S turned face up under the last card")


# Finish (RULES 12.2)


func _endgame(mode: StringName, stock: String) -> Board:
	var hearts: String = "AH 2H 3H 4H 5H 6H 7H 8H 9H 10H"
	var full_clubs: String = "AC 2C 3C 4C 5C 6C 7C 8C 9C 10C JC QC KC"
	var full_diamonds: String = "AD 2D 3D 4D 5D 6D 7D 8D 9D 10D JD QD KD"
	var full_spades: String = "AS 2S 3S 4S 5S 6S 7S 8S 9S 10S JS QS KS"
	return _k({0: stock, 2: hearts, 3: full_clubs, 4: full_diamonds, 5: full_spades}, mode)


func test_finish_in_draw_1_draws_and_plays_to_the_win() -> void:
	var b: Board = _endgame(Modes.KLONDIKE_1, "-KH -QH -JH")
	var line: PackedInt32Array = Rules.finish_line(b)
	assert_eq(Move.line_text(line), "011121011121011121", "draw, up, draw, up, draw, up")
	var play: Board = b.copy()
	for move: int in line:
		assert_true(Rules.is_legal(play, move), Move.text(move))
		Rules.apply(play, move)
	assert_true(Rules.is_won(play))


func test_finish_in_draw_3_is_refused_when_the_stock_order_blocks_it() -> void:
	# The Jack is always the third card from the top, so it is never on top of the waste.
	var b: Board = _endgame(Modes.KLONDIKE_3, "-KH -QH -JH")
	assert_eq(Rules.finish_line(b).size(), 0)
	var c: Board = _endgame(Modes.KLONDIKE_3, "-JH -QH -KH")
	var line: PackedInt32Array = Rules.finish_line(c)
	assert_true(line.size() > 0, "here the Jack is the card left on top of the waste")
	var play: Board = c.copy()
	for move: int in line:
		Rules.apply(play, move)
	assert_true(Rules.is_won(play))


func _full_but_hearts(hearts: String, extra: Dictionary) -> Board:
	var piles: Dictionary = {
		2: hearts,
		3: "AC 2C 3C 4C 5C 6C 7C 8C 9C 10C JC QC KC",
		4: "AD 2D 3D 4D 5D 6D 7D 8D 9D 10D JD QD KD",
		5: "AS 2S 3S 4S 5S 6S 7S 8S 9S 10S JS QS KS",
	}
	piles.merge(extra)
	return _k(piles)


func test_finish_needs_every_column_card_face_up() -> void:
	var hearts: String = "AH 2H 3H 4H 5H 6H 7H 8H 9H 10H JH QH"
	assert_eq(Rules.finish_line(_full_but_hearts(hearts, {6: "-KH"})).size(), 0, "a face down column card")
	assert_eq(Rules.finish_line(_full_but_hearts(hearts, {6: "KH"})).size(), 1, "the same card face up: offered")


func test_finish_plays_the_lowest_rank_first_and_ends_in_a_win() -> void:
	var b: Board = _full_but_hearts("AH 2H 3H 4H 5H 6H 7H 8H 9H", {6: "KH QH", 7: "JH 10H"})
	var line: PackedInt32Array = Rules.finish_line(b)
	assert_eq(Move.line_text(line), "721721621621", "10H, JH, QH, KH")
	var play: Board = b.copy()
	for move: int in line:
		Rules.apply(play, move)
	assert_true(Rules.is_won(play))


func test_finish_is_empty_after_a_win() -> void:
	var b: Board = _k({2: "AH 2H 3H 4H 5H 6H 7H 8H 9H 10H JH QH KH", 3: "AC 2C 3C 4C 5C 6C 7C 8C 9C 10C JC QC KC", 4: "AD 2D 3D 4D 5D 6D 7D 8D 9D 10D JD QD KD", 5: "AS 2S 3S 4S 5S 6S 7S 8S 9S 10S JS QS KS"})
	assert_true(Rules.is_won(b))
	assert_eq(Rules.finish_line(b).size(), 0)


# Tap (RULES 13.1)


func test_tap_stock_draws_or_recycles_or_does_nothing() -> void:
	assert_eq(Rules.tap_move(_k({0: "-AS -2S"}), 0, -1, -1), Move.make(0, 1, 1))
	assert_eq(Rules.tap_move(_k({0: "-AS -2S -3S"}, Modes.KLONDIKE_3), 0, -1, -1), Move.make(0, 1, 3))
	assert_eq(Rules.tap_move(_k({1: "AS 2S"}), 0, -1, -1), Move.make(1, 0, 2))
	assert_eq(Rules.tap_move(_k({}), 0, -1, -1), Rules.EMPTY)


func test_tap_refusals() -> void:
	var b: Board = _k({1: "AS 3C", 2: "AH 2H", 6: "-KS -5D 7C", 7: "-4S", 8: "6D"})
	assert_eq(Rules.tap_move(b, 6, 0, -1), Rules.FACE_DOWN, "a face down column card")
	assert_eq(Rules.tap_move(b, 6, 1, -1), Rules.FACE_DOWN)
	assert_eq(Rules.tap_move(b, 9, -1, -1), Rules.EMPTY, "an empty column")
	assert_eq(Rules.tap_move(b, 1, 0, -1), Rules.NOT_MOVABLE, "a waste card under the top")
	assert_eq(Rules.tap_move(b, 2, 0, -1), Rules.NOT_MOVABLE, "a foundation card under the top")
	assert_eq(Rules.tap_move(b, 6, 2, -1), Rules.NO_TARGET, "7C has nowhere to go")
	assert_eq(Rules.tap_move(b, 99, 0, -1), Rules.EMPTY, "no such pile")


func test_tap_prefers_the_foundation_then_the_leftmost_column() -> void:
	# 2C fits foundation 1 and the red 3 in column 1.
	var b: Board = _k({1: "2C", 3: "AC", 6: "3D", 7: "3H"})
	assert_eq(Rules.tap_move(b, 1, 0, -1), Move.make(1, 3, 1))
	# Without the foundation: the leftmost non-empty column it fits.
	b = _k({1: "2C", 6: "3D", 7: "3H", 8: "KS"})
	assert_eq(Rules.tap_move(b, 1, 0, -1), Move.make(1, 6, 1))
	# An Ace goes to the leftmost empty foundation.
	b = _k({1: "AD", 2: "AH", 6: "2S"})
	assert_eq(Rules.tap_move(b, 1, 0, -1), Move.make(1, 3, 1), "foundation first, even with a 2 to sit on")


func test_tap_a_column_group_goes_to_a_column_never_a_foundation() -> void:
	var b: Board = _k({2: "AH", 6: "-9C 3C 2H", 7: "4D"})
	assert_eq(Rules.tap_move(b, 6, 2, -1), Move.make(6, 2, 1), "the top card, a single card, may go up")
	assert_eq(Rules.tap_move(b, 6, 1, -1), Move.make(6, 7, 2), "the group with 3C goes to the column")


func test_tap_king_goes_to_the_leftmost_empty_column() -> void:
	var b: Board = _k({1: "KS", 6: "-3C QD", 7: "4D"})
	assert_eq(Rules.tap_move(b, 1, 0, -1), Move.make(1, 8, 1))
	b = _k({6: "-3C KS"})
	assert_eq(Rules.tap_move(b, 6, 1, -1), Move.make(6, 7, 1), "a King on face down cards may move")


func test_tap_never_chooses_a_pointless_king_move() -> void:
	# RULES 13.1.2 and 10.4.1: a King already at the bottom of its column does not move to an empty one.
	var b: Board = _k({6: "KS QD"})
	assert_eq(Rules.tap_move(b, 6, 0, -1), Rules.NO_TARGET)
	assert_true(Helper.has(Rules.legal_moves(b), 6, 7, 2), "it is still a legal move, so a drag may do it")
	assert_eq(Rules.drop_move(b, 6, 0, 7), Move.make(6, 7, 2))


func test_tap_the_same_card_again_tries_the_next_spot() -> void:
	var b: Board = _k({1: "2C", 6: "3D", 7: "3H"})
	var first: int = Rules.tap_move(b, 1, 0, -1)
	assert_eq(first, Move.make(1, 6, 1))
	Rules.apply(b, first)
	# Now 2C sits on column 0. Tapping it again skips its own column and moves it to column 1.
	var second: int = Rules.tap_move(b, 6, 1, -1)
	assert_eq(second, Move.make(6, 7, 1))


func test_tap_a_foundation_card_comes_down_to_a_column() -> void:
	var b: Board = _k({2: "AH 2H", 6: "3S"})
	assert_eq(Rules.tap_move(b, 2, 1, -1), Move.make(2, 6, 1))
	b = _k({2: "AH 2H", 6: "9S"})
	assert_eq(Rules.tap_move(b, 2, 1, -1), Rules.NO_TARGET)


func test_a_hinted_tap_makes_the_hinted_move() -> void:
	var b: Board = _k({1: "2C", 3: "AC", 6: "3D", 7: "3H"})
	var hint: int = Move.make(1, 7, 1)
	assert_eq(Rules.tap_move(b, 1, 0, hint), hint, "the order would pick the foundation")
	assert_eq(Rules.tap_move(b, 1, 0, -1), Move.make(1, 3, 1))
	# A tap on another card is not the hinted one.
	var c: Board = _k({0: "-KS", 1: "2C", 6: "3D", 7: "3H"})
	assert_eq(Rules.tap_move(c, 6, 0, hint), Rules.NO_TARGET)
	# A hinted draw: a tap on the stock.
	assert_eq(Rules.tap_move(c, 0, -1, Move.make(0, 1, 1)), Move.make(0, 1, 1))
	# A hinted group: any card of the group.
	var d: Board = _k({6: "-5C 9C 8D 7C", 7: "10H", 8: "8H"})
	var group_hint: int = Move.make(6, 7, 3)
	assert_eq(Rules.tap_move(d, 6, 3, -1), Move.make(6, 8, 1), "alone, the 7C would go onto the 8H")
	assert_eq(Rules.tap_move(d, 6, 1, group_hint), group_hint)
	assert_eq(Rules.tap_move(d, 6, 3, group_hint), group_hint, "a tap on any card of the hinted group")
	# A hint that is not legal is ignored.
	assert_eq(Rules.tap_move(b, 1, 0, Move.make(1, 8, 1)), Move.make(1, 3, 1))


func test_a_hinted_recycle_is_taken_by_a_tap_on_the_stock() -> void:
	var b: Board = _k({1: "AS 2S"})
	var hint: int = Move.make(1, 0, 2)
	assert_eq(Rules.tap_move(b, 0, -1, hint), hint)


# Drop (RULES 13.2)


func test_drop_on_the_same_pile_is_same_pile_checked_first() -> void:
	var b: Board = _k({6: "-5C 7S"})
	assert_eq(Rules.drop_move(b, 6, 1, 6), Rules.SAME_PILE)
	assert_eq(Rules.drop_move(b, 6, 0, 6), Rules.SAME_PILE, "even a card that could not be lifted")
	assert_eq(Rules.drop_move(b, 7, 0, 7), Rules.SAME_PILE, "even an empty pile")


func test_drop_makes_a_legal_move_and_refuses_the_rest() -> void:
	var b: Board = _k({6: "-3H 9C 8D 7C", 7: "10H", 8: "5S", 9: "", 1: "KD"})
	assert_eq(Rules.drop_move(b, 6, 1, 7), Move.make(6, 7, 3), "the group from 9C")
	assert_eq(Rules.drop_move(b, 6, 2, 7), Rules.NO_TARGET, "8D does not fit 10H")
	assert_eq(Rules.drop_move(b, 6, 3, 8), Rules.NO_TARGET)
	assert_eq(Rules.drop_move(b, 1, 0, 9), Move.make(1, 9, 1), "a King into an empty column")
	assert_eq(Rules.drop_move(b, 6, 3, 9), Rules.NO_TARGET, "a 7 into an empty column")
	assert_eq(Rules.drop_move(b, 6, 3, 99), Rules.NO_TARGET, "no such pile")
	assert_eq(Rules.drop_move(b, 6, 3, -1), Rules.NO_TARGET)


func test_drop_a_foundation_move_takes_any_empty_foundation_for_an_ace() -> void:
	var b: Board = _k({6: "-5D AS", 2: "AH"})
	assert_eq(Rules.drop_move(b, 6, 1, 3), Move.make(6, 3, 1))
	assert_eq(Rules.drop_move(b, 6, 1, 5), Move.make(6, 5, 1))
	assert_eq(Rules.drop_move(b, 6, 1, 2), Rules.NO_TARGET, "foundation 0 holds hearts")


func test_a_drop_never_works_the_stock() -> void:
	var b: Board = _k({1: "AS"})
	assert_true(Rules.is_legal(b, Move.make(1, 0, 1)), "the recycle itself is legal")
	assert_eq(Rules.drop_move(b, 1, 0, 0), Rules.NO_TARGET, "but dropping the card on the stock is not it")
	var c: Board = _k({0: "-AS"})
	assert_eq(Rules.drop_move(c, 0, 0, 1), Rules.FACE_DOWN, "a stock card cannot be lifted")


func test_can_lift() -> void:
	var b: Board = _k({0: "-AS", 1: "AS 3C", 2: "AH 2H", 6: "-KS 7C 6D", 7: "-4S", 8: ""})
	assert_eq(Rules.can_lift(b, 6, 0), Rules.FACE_DOWN)
	assert_eq(Rules.can_lift(b, 6, 1), Rules.OK, "a group of two")
	assert_eq(Rules.can_lift(b, 6, 2), Rules.OK)
	assert_eq(Rules.can_lift(b, 6, 3), Rules.EMPTY, "past the top")
	assert_eq(Rules.can_lift(b, 8, 0), Rules.EMPTY)
	assert_eq(Rules.can_lift(b, 1, 1), Rules.OK, "the waste top")
	assert_eq(Rules.can_lift(b, 1, 0), Rules.NOT_MOVABLE)
	assert_eq(Rules.can_lift(b, 2, 1), Rules.OK)
	assert_eq(Rules.can_lift(b, 2, 0), Rules.NOT_MOVABLE)
	assert_eq(Rules.can_lift(b, 0, 0), Rules.FACE_DOWN, "a stock card")
	assert_eq(Rules.can_lift(b, 99, 0), Rules.EMPTY)
