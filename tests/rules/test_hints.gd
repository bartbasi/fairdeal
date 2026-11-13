# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## Hints.fallback (ARCH 4.4, RULES 10.3.4 to 10.3.10 and 10.4): the order of each game's
## categories, the tie breaks, the moves it never suggests, and the Klondike full pass.

const Helper: GDScript = preload("res://tests/rules/helper.gd")

const HEARTS: String = "AH 2H 3H 4H 5H 6H 7H 8H 9H 10H JH QH KH"
const CLUBS: String = "AC 2C 3C 4C 5C 6C 7C 8C 9C 10C JC QC KC"
const DIAMONDS: String = "AD 2D 3D 4D 5D 6D 7D 8D 9D 10D JD QD KD"


func _game(mode: StringName, piles: Dictionary) -> Game:
	var game: Game = Game.create(mode, 1)
	game.board = Helper.make(mode, piles)
	return game


func _m(from: int, to: int, count: int) -> int:
	return Move.make(from, to, count)


## Draw 3 with hearts, diamonds and clubs full, spades up to the 7S and every column
## empty. waste is listed bottom to top, stock_top_first from the top of the stock down.
func _spade_ending(waste: String, stock_top_first: String) -> Game:
	var stock: PackedStringArray = PackedStringArray()
	for word: String in stock_top_first.split(" ", false):
		stock.append("-" + word)
	stock.reverse()
	return _game(Modes.KLONDIKE_3, {
		0: " ".join(stock), 1: waste, 2: HEARTS, 3: DIAMONDS, 4: CLUBS, 5: "AS 2S 3S 4S 5S 6S 7S"})


func _is_stock_move(game: Game, move: int) -> bool:
	return move > 0 and (Move.from(move) == 0 or Move.to(move) == 0)


# The Klondike full pass (RULES 10.3.10, 12.2.6)


func test_the_full_pass_limit() -> void:
	for t: int in range(1, 25):
		var one: Board = Board.new(Modes.KLONDIKE_1)
		var three: Board = Board.new(Modes.KLONDIKE_3)
		for i: int in t:
			one.put(0, Card.make(3, 1 + i % 13, 0))
			three.put(0, Card.make(3, 1 + i % 13, 0))
		assert_eq(KlondikeRules.full_pass_limit(one), t + 1, "Draw 1, T = %d" % t)
		assert_eq(KlondikeRules.full_pass_limit(three), 2 * ceili(t / 3.0) + 1, "Draw 3, T = %d" % t)


func test_a_finish_the_old_limit_refused() -> void:
	# Waste KS QS (QS on top), stock from the top 8S 9S JS 10S.
	var game: Game = _spade_ending("KS QS", "8S 9S JS 10S")
	assert_true(game.can_finish())
	var play: Game = _spade_ending("KS QS", "8S 9S JS 10S")
	play.finish()
	assert_true(play.is_won())


func test_a_hint_for_the_same_position_keeps_drawing_until_the_8s_shows() -> void:
	var game: Game = _spade_ending("KS QS", "8S 9S JS 10S")
	var draw: int = _m(0, 1, 3)
	assert_eq(Hints.fallback(game), _m(0, 1, 3), "a draw first")
	game.play(draw, false)
	assert_eq(Hints.fallback(game), _m(0, 1, 1), "the last card of the stock")
	game.play(_m(0, 1, 1), false)
	var recycle: int = Hints.fallback(game)
	assert_eq(recycle, _m(1, 0, 6), "a recycle")
	game.play(recycle, false)
	assert_eq(game.stock_streak(), 3)
	var next_draw: int = Hints.fallback(game)
	assert_eq(next_draw, _m(0, 1, 3), "still a draw: the count is 3 and the limit is 5")
	game.play(next_draw, false)
	assert_eq(Hints.fallback(game), _m(1, 5, 1), "the 8S to its foundation")


func test_b_finish_with_one_waste_card() -> void:
	# Waste 10S. Stock from the top 9S 8S KS QS JS.
	var game: Game = _spade_ending("10S", "9S 8S KS QS JS")
	assert_true(game.can_finish())
	game.finish()
	assert_true(game.is_won())


func test_c1_finish_with_an_empty_stock() -> void:
	# Stock empty. Waste JS 10S 8S 9S KS QS, QS on top.
	var game: Game = _spade_ending("JS 10S 8S 9S KS QS", "")
	assert_true(game.can_finish())
	game.finish()
	assert_true(game.is_won())


func test_c2_finish_is_refused_and_the_hint_gives_up_after_five_stock_actions() -> void:
	# Stock empty. Waste 8S 9S 10S JS KS QS, QS on top.
	var game: Game = _spade_ending("8S 9S 10S JS KS QS", "")
	assert_false(game.can_finish(), "the play goes recycle, draw, draw, recycle, draw: five actions, no card up")
	for action: int in 5:
		var hint: int = Hints.fallback(game)
		assert_true(_is_stock_move(game, hint), "before action %d the hint is a draw or recycle" % (action + 1))
		assert_eq(game.stock_streak(), action)
		game.play(hint, false)
	assert_eq(game.stock_streak(), 5)
	assert_eq(Hints.fallback(game), -1, "after five stock actions: no helpful move found")


func test_a_move_that_is_not_a_stock_action_restarts_the_count() -> void:
	var game: Game = _spade_ending("8S 9S 10S JS KS QS", "")
	for i: int in 4:
		game.play(Hints.fallback(game), false)
	assert_eq(game.stock_streak(), 4)
	var g2: Game = _game(Modes.KLONDIKE_3, {0: "-9S", 6: "9S", 7: "8H"})
	g2.play(_m(0, 1, 1), false)
	assert_eq(g2.stock_streak(), 1)
	g2.play(_m(7, 6, 1), false)
	assert_eq(g2.stock_streak(), 0, "a column move is not a stock action")


func test_draw_1_limit_is_t_plus_1() -> void:
	var columns: Dictionary = {0: "-9S"}
	for c: int in range(6, 13):
		columns[c] = "KD"
	var game: Game = _game(Modes.KLONDIKE_1, columns)
	assert_eq(Hints.fallback(game), _m(0, 1, 1))
	game.play(_m(0, 1, 1), false)
	assert_eq(Hints.fallback(game), _m(1, 0, 1), "T is 1, the limit 2: one action done")
	game.play(_m(1, 0, 1), false)
	assert_eq(Hints.fallback(game), -1, "two actions: a full pass")


# Klondike categories (RULES 10.3.6)


func test_klondike_a_safe_foundation_move_comes_first() -> void:
	var game: Game = _game(Modes.KLONDIKE_1, {0: "-5D", 1: "5C", 6: "-3C AS", 7: "-4D 7S", 8: "8H", 9: "6D"})
	assert_eq(Hints.fallback(game), _m(6, 2, 1), "the Ace, not the flip, not the waste card")


func test_klondike_a_flip_comes_before_an_unsafe_foundation_move() -> void:
	var game: Game = _game(Modes.KLONDIKE_1, {2: "AH 2H 3H 4H 5H", 6: "9C 6H", 7: "-4D 7S", 8: "8H"})
	assert_eq(Hints.fallback(game), _m(7, 8, 1), "7S onto 8H turns the 4D up; the 6H to the foundation is not safe")


func test_klondike_an_unsafe_foundation_move_comes_before_the_waste() -> void:
	var game: Game = _game(Modes.KLONDIKE_1, {0: "-9S", 1: "5C", 2: "AH 2H 3H 4H 5H", 6: "-9C 6H", 7: "6D"})
	assert_eq(Hints.fallback(game), _m(6, 2, 1))


func test_klondike_the_waste_card_to_a_column_comes_before_a_draw() -> void:
	var game: Game = _game(Modes.KLONDIKE_1, {0: "-9S", 1: "5C", 7: "6D"})
	assert_eq(Hints.fallback(game), _m(1, 7, 1))


func test_klondike_a_draw_then_nothing() -> void:
	assert_eq(Hints.fallback(_game(Modes.KLONDIKE_1, {0: "-9S", 6: "KD"})), _m(0, 1, 1))
	assert_eq(Hints.fallback(_game(Modes.KLONDIKE_1, {6: "9S", 7: "KD"})), -1)


func test_klondike_never_suggests_a_pointless_move() -> void:
	# Taking a card down from a foundation (RULES 10.4.3), and a King already at the bottom
	# of its column into an empty one (10.4.1).
	assert_eq(Hints.fallback(_game(Modes.KLONDIKE_1, {2: "AH 2H", 6: "3S"})), -1)
	assert_eq(Hints.fallback(_game(Modes.KLONDIKE_1, {6: "KS"})), -1)
	assert_eq(Hints.fallback(_game(Modes.KLONDIKE_1, {6: "KS QD"})), -1)
	# With a card under it the King's move is real: it turns the 3C up.
	assert_eq(Hints.fallback(_game(Modes.KLONDIKE_1, {6: "-3C KS"})), _m(6, 7, 1))


func test_klondike_ties_go_to_the_lowest_rank_then_the_lowest_source() -> void:
	var game: Game = _game(Modes.KLONDIKE_1, {6: "-2C 9S", 7: "-3C 5S", 8: "10H", 9: "6H"})
	assert_eq(Hints.fallback(game), _m(7, 9, 1), "the 5S is the lower card")
	var aces: Game = _game(Modes.KLONDIKE_1, {6: "-9C AS", 7: "-8C AH"})
	assert_eq(Hints.fallback(aces), _m(6, 2, 1), "equal ranks: the lower pile")


func test_no_hint_after_a_win() -> void:
	var game: Game = _game(Modes.KLONDIKE_1, {2: HEARTS, 3: CLUBS, 4: DIAMONDS, 5: "AS 2S 3S 4S 5S 6S 7S 8S 9S 10S JS QS", 7: "KS"})
	game.play(_m(7, 5, 1), false)
	assert_true(game.is_won())
	assert_eq(Hints.fallback(game), -1)


# Spider (RULES 10.3.7)


func test_spider_completing_a_run_comes_first() -> void:
	var cards: PackedStringArray = PackedStringArray()
	for r: String in ["K", "Q", "J", "10", "9", "8", "7", "6", "5", "4", "3", "2"]:
		cards.append(r + "S")
	var game: Game = _game(Modes.SPIDER_1, {1: " ".join(cards), 2: "AS", 3: "-5C 7S", 4: "8S"})
	assert_eq(Hints.fallback(game), _m(2, 1, 1), "the run, though a flip is on offer")


func test_spider_a_flip_prefers_a_same_suit_target() -> void:
	var game: Game = _game(Modes.SPIDER_2, {1: "-2C 7S", 2: "8H", 3: "8S", 0: "-AS -2S -3S -4S -5S -6S -7S -8S -9S -10S"})
	assert_eq(Hints.fallback(game), _m(1, 3, 1), "the 8S, though the 8H is further left")
	var other: Game = _game(Modes.SPIDER_2, {1: "-2C 7S", 2: "8H", 3: "8H"})
	assert_eq(Hints.fallback(other), _m(1, 2, 1), "no same suit target: the leftmost")


func test_spider_emptying_a_column_counts_as_a_flip() -> void:
	var game: Game = _game(Modes.SPIDER_1, {1: "7S", 2: "8S", 3: "KD"})
	assert_eq(Hints.fallback(game), _m(1, 2, 1))


func test_spider_building_on_the_same_suit_unless_already_sitting_on_it() -> void:
	var build: Game = _game(Modes.SPIDER_2, {1: "5C 7H", 2: "8H", 3: "KD"})
	assert_eq(Hints.fallback(build), _m(1, 2, 1))
	var sitting: Game = _game(Modes.SPIDER_2, {1: "8H 7H", 2: "8H", 3: "KD"})
	assert_eq(Hints.fallback(sitting), -1, "the 7H already sits on a 8H")
	# Sitting on a card of another suit: moving to the same suit is a real gain.
	var improve: Game = _game(Modes.SPIDER_2, {1: "8S 7H", 2: "8H", 3: "KD"})
	assert_eq(Hints.fallback(improve), _m(1, 2, 1))


func test_spider_a_single_card_into_an_empty_column_before_a_row() -> void:
	var stock: String = "-AS -2S -3S -4S -5S -6S -7S -8S -9S -10S"
	var game: Game = _game(Modes.SPIDER_1, {0: stock, 1: "5C 9D"})
	assert_eq(Hints.fallback(game), _m(1, 2, 1))
	# The same without a stock: nothing to suggest.
	assert_eq(Hints.fallback(_game(Modes.SPIDER_1, {1: "5C 9D"})), -1)


func test_spider_the_row_deal_last() -> void:
	var piles: Dictionary = {0: "-AS -2S -3S -4S -5S -6S -7S -8S -9S -10S"}
	for c: int in range(1, 11):
		piles[c] = "KD"
	assert_eq(Hints.fallback(_game(Modes.SPIDER_4, piles)), _m(0, 0, 10))
	piles[10] = ""
	piles[1] = "KD QD"  # ten cards and an empty column: the deal is refused
	var blocked: Game = _game(Modes.SPIDER_4, piles)
	assert_false(Rules.is_legal(blocked.board, _m(0, 0, 10)))
	assert_eq(Hints.fallback(blocked), _m(1, 10, 1), "a single card into the empty column, never the refused deal")


func test_spider_never_moves_a_whole_column_into_an_empty_one() -> void:
	assert_eq(Hints.fallback(_game(Modes.SPIDER_1, {1: "9S 8S"})), -1)


# FreeCell (RULES 10.3.8)


func test_freecell_safe_foundation_then_other_foundation_then_cell_then_builds() -> void:
	var safe: Game = _game(Modes.FREECELL, {4: "AH 2H 3H 4H", 8: "5H", 9: "AS", 10: "7C", 11: "8D"})
	assert_eq(Hints.fallback(safe), _m(9, 5, 1), "the Ace is safe, the 5H is not")
	var unsafe: Game = _game(Modes.FREECELL, {4: "AH 2H 3H 4H", 0: "9C", 8: "5H", 10: "10D"})
	assert_eq(Hints.fallback(unsafe), _m(8, 4, 1), "another foundation move before a cell card to a column")
	var cell: Game = _game(Modes.FREECELL, {0: "9C", 8: "KD", 9: "10D", 10: "9S 8H", 11: "10H"})
	assert_eq(Hints.fallback(cell), _m(0, 9, 1), "a cell card to a column before a group build")
	var group: Game = _game(Modes.FREECELL, {8: "9S 8H", 9: "10D"})
	assert_eq(Hints.fallback(group), _m(8, 9, 2))


func test_freecell_never_suggests_a_move_from_one_fitting_card_to_another() -> void:
	# 9S 8H already sits on the 10D. Moving it onto the 10C is pointless (RULES 10.4.2).
	assert_eq(Hints.fallback(_game(Modes.FREECELL, {8: "10D 9S 8H", 9: "10C"})), -1)
	# Cells and empty columns are never suggested: nothing here is a foundation move or a build.
	assert_eq(Hints.fallback(_game(Modes.FREECELL, {8: "9S", 9: "KD"})), -1)


# TriPeaks (RULES 10.3.9)


func test_tripeaks_an_uncovering_play_first() -> void:
	# Spot Tk is pile k + 2. T5 alone covers T1 (T6 is gone), so playing it uncovers a card.
	var game: Game = _game(Modes.TRIPEAKS, {0: "-9D", 1: "5C", 3: "-AC", 7: "6D", 5: "4S"})
	assert_eq(Hints.fallback(game), _m(7, 1, 1), "T5 uncovers T1; T3 is a plain play on a lower spot")


func test_tripeaks_then_any_play_then_a_draw() -> void:
	# Two plain plays: the higher row (lower spot number) first.
	var plain: Game = _game(Modes.TRIPEAKS, {0: "-9D", 1: "5C", 20: "6D", 22: "4S"})
	assert_eq(Hints.fallback(plain), _m(20, 1, 1))
	assert_eq(Hints.fallback(_game(Modes.TRIPEAKS, {0: "-9D", 1: "5C", 20: "9D"})), _m(0, 1, 1), "a draw")
	assert_eq(Hints.fallback(_game(Modes.TRIPEAKS, {1: "5C", 20: "9D"})), -1)


# Tie keys of RULES 10.3.4: a card before an empty column, then rank, source, target


func _freecell_ending(extra: Dictionary) -> Game:
	var piles: Dictionary = {
		4: CLUBS, 5: DIAMONDS, 6: "AH 2H 3H 4H 5H 6H 7H", 7: "AS 2S 3S 4S 5S 6S 7S 8S",
		0: "9H", 9: "8H QS", 10: "9S KH", 11: "JH 10S", 12: "10H KS", 13: "QH JS",
	}
	piles.merge(extra, true)
	return _game(Modes.FREECELL, piles)


func test_freecell_tie_a_card_before_an_empty_column() -> void:
	# Test A. Column 0 and columns 6 and 7 are empty. The 9H goes onto the 10S in column 3,
	# not into the first empty column.
	var game: Game = _freecell_ending({})
	assert_eq(Hints.fallback(game), _m(0, 11, 1))


func test_freecell_tie_a_card_before_an_empty_column_over_a_lower_rank() -> void:
	# Test B. The 5D in cell 1 is the lower rank and could go into the only empty column, but
	# the 9H has a card to go onto, and that comes first.
	var game: Game = _freecell_ending({
		5: "AD 2D 3D", 1: "5D", 14: "4D 6D 7D 8D KD", 15: "9D 10D JD QD"})
	var empty_columns: int = 0
	for c: int in range(8, 16):
		if game.board.size(c) == 0:
			empty_columns += 1
	assert_eq(empty_columns, 1, "column 0 is the only empty column")
	assert_eq(game.board.size(1), 1)
	assert_true(Rules.is_legal(game.board, _m(1, 8, 1)), "the 5D could go into column 0")
	assert_eq(Hints.fallback(game), _m(0, 11, 1))


func test_spider_tie_other_cards_before_an_empty_column() -> void:
	var game: Game = _game(Modes.SPIDER_2, {
		2: "-2S 7H", 3: "4S 9H 10S AS", 4: "5S 2H 3S", 5: "6S 8H 5H", 6: "KH 8S", 7: "7S 9S JH",
		8: "10H QH KS", 9: "JS 4H AH", 10: "QS 6H 3H"})
	var done: PackedInt32Array = PackedInt32Array()
	for i: int in 6:
		for r: int in range(13, 0, -1):
			done.append(Card.make(3 if i < 3 else 2, r, i % 4) | Card.UP)
	game.board.set_pile(11, done)
	assert_eq(game.board.runs_done(), 6)
	assert_eq(game.board.size(1), 0, "column 0 is empty")
	assert_eq(game.board.size(0), 0, "the stock is empty")
	# The 7H turns the 2S up. It can go onto the 8S or into the empty column 0.
	assert_true(Rules.is_legal(game.board, _m(2, 1, 1)))
	assert_true(Rules.is_legal(game.board, _m(2, 6, 1)))
	assert_eq(Hints.fallback(game), _m(2, 6, 1))


func test_the_tie_keys_in_order_after_the_empty_column_key() -> void:
	# Two cell cards that both fit cards: the lower rank first, then the lower source.
	var game: Game = _game(Modes.FREECELL, {0: "9C", 1: "5C", 9: "10D", 10: "6D"})
	assert_eq(Hints.fallback(game), _m(1, 10, 1), "the 5C, a lower rank")
	var same_rank: Game = _game(Modes.FREECELL, {0: "9C", 1: "9S", 9: "10D", 10: "10H"})
	assert_eq(Hints.fallback(same_rank), _m(0, 9, 1), "equal ranks: the lower source, then the lower target")
