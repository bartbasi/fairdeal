# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## Small positions built by hand, in every game: ones that can be won, where the
## solver must answer WIN with a line that wins, and ones built to be lost and small
## enough to search fully, where it must answer NO_WIN. Node limits only, so every
## result repeats on any machine.

const Helper: GDScript = preload("res://tests/solver/helper.gd")
const NODES: int = 200000


func _solve(board: Board) -> SolveResult:
	return Solver.solve(board, 0, NODES, 0)


func _assert_win(board: Board, message: String) -> void:
	var result: SolveResult = _solve(board)
	assert_eq(result.outcome, SolveResult.WIN, message)
	assert_true(Solver.wins(board, result.line), message + ": the line wins through Rules")


func _assert_lost(board: Board, message: String) -> void:
	var result: SolveResult = _solve(board)
	assert_eq(result.outcome, SolveResult.NO_WIN, message)
	assert_eq(result.line.size(), 0, message + ": no line with NO_WIN")


## Klondike: three suits on foundations, spades 7 to K one to a column, A to 6 in the
## stock with the Ace drawn first. Draw 1 reaches every stock card; Draw 3 shows only
## 3S and 6S, and nothing else can move, so it is lost.
func _klondike_stock_position(mode: StringName) -> Board:
	var piles: Dictionary = {0: "-6S -5S -4S -3S -2S -AS"}
	piles[2] = Helper.suit_cards(0)
	piles[3] = Helper.suit_cards(1)
	piles[4] = Helper.suit_cards(2)
	var faces: PackedStringArray = ["7S", "8S", "9S", "10S", "JS", "QS", "KS"]
	for i: int in 7:
		piles[6 + i] = faces[i]
	return Helper.make(mode, piles)


func test_klondike_the_same_stock_wins_in_draw_1_and_is_lost_in_draw_3() -> void:
	_assert_win(_klondike_stock_position(Modes.KLONDIKE_1), "Draw 1")
	_assert_lost(_klondike_stock_position(Modes.KLONDIKE_3), "Draw 3")


## Spades 7 to K on top of seven columns, everything else of hearts and spades face down
## under them, clubs and diamonds on foundations. No move at all.
func test_klondike_a_position_with_no_move_is_lost() -> void:
	var piles: Dictionary = {2: Helper.suit_cards(0), 3: Helper.suit_cards(1)}
	var down: PackedStringArray = ["-AH -2H -3H", "-4H -5H -6H", "-7H -8H -9H", "-10H -JH -QH", "-KH -AS -2S", "-3S -4S", "-5S -6S"]
	var tops: PackedStringArray = ["KS", "QS", "JS", "10S", "9S", "8S", "7S"]
	for i: int in 7:
		piles[6 + i] = down[i] + " " + tops[i]
	_assert_lost(Helper.make(Modes.KLONDIKE_1, piles), "nothing can move")


## 3H is face down under 4H. The only black 5 the 4H could go on is 5S, on top of its
## foundation. Taking 5S down onto 6H is the only way to win.
func test_klondike_a_card_must_come_down_from_a_foundation() -> void:
	var piles: Dictionary = {}
	piles[2] = Helper.suit_cards(0)
	piles[3] = Helper.suit_cards(1)
	piles[4] = Helper.pile("AS 2S 3S 4S 5S")
	piles[5] = Helper.pile("AH 2H")
	piles[6] = "-3H 4H"
	piles[7] = "6H"
	piles[8] = "5H"
	piles[0] = "-KS -KH -QS -QH -JS -JH -10S -10H -9S -9H -8S -8H -7S -7H -6S"
	var board: Board = Helper.make(Modes.KLONDIKE_1, piles)
	var result: SolveResult = _solve(board)
	assert_eq(result.outcome, SolveResult.WIN)
	assert_true(Solver.wins(board, result.line))
	var took_down: bool = false
	for m: int in result.line:
		if board.kind(Move.from(m)) == Board.Kind.FOUNDATION:
			took_down = true
	assert_true(took_down, "the line takes a card down from a foundation")


func test_klondike_deals_are_won_with_a_checked_line() -> void:
	for mode: StringName in [Modes.KLONDIKE_1, Modes.KLONDIKE_3]:
		var board: Board = Deal.layout(mode, 3)
		_assert_win(board, "%s deal 3" % mode)


## FreeCell: all four cells hold Kings, every column top is black, every Ace is buried.
## No move at all.
func test_freecell_a_position_with_no_move_is_lost() -> void:
	var board: Board = Helper.make(Modes.FREECELL, {
		0: "KC", 1: "KD", 2: "KH", 3: "KS",
		8: "AC QC", 9: "AD QS", 10: "AH JC", 11: "AS JS",
		12: "2C 10C", 13: "2D 10S", 14: "2H 9C", 15: "2S 9S",
	})
	_assert_lost(board, "nothing can move")


## Spades only, the Ace at the bottom of a column under twelve spades. Four free cells
## and seven empty columns hold eleven cards, one short.
func test_freecell_one_buried_ace_too_many_is_lost() -> void:
	var piles: Dictionary = {4: Helper.suit_cards(0), 5: Helper.suit_cards(1), 6: Helper.suit_cards(2)}
	piles[8] = "AS KS QS JS 10S 9S 8S 7S 6S 5S 4S 3S 2S"
	_assert_lost(Helper.make(Modes.FREECELL, piles), "twelve cards over the Ace")


## The same with the King under the Ace: eleven cards over the Ace fit exactly.
func test_freecell_eleven_cards_over_the_ace_can_be_won() -> void:
	var piles: Dictionary = {4: Helper.suit_cards(0), 5: Helper.suit_cards(1), 6: Helper.suit_cards(2)}
	piles[8] = "KS AS QS JS 10S 9S 8S 7S 6S 5S 4S 3S 2S"
	_assert_win(Helper.make(Modes.FREECELL, piles), "eleven cards over the Ace")


func test_freecell_deals_are_won_with_a_checked_line() -> void:
	for number: int in [1, 2, 4417]:
		_assert_win(Deal.layout(Modes.FREECELL, number), "deal %d" % number)


## Spider 1 suit: seven runs done, the last thirteen spades in four columns. Moving 3S
## turns up 8S, and the rest joins up into the eighth run.
func test_spider_a_last_run_can_be_won() -> void:
	var board: Board = Helper.make(Modes.SPIDER_1, {
		1: "KS/7 QS/7 JS/7 10S/7 9S/7", 2: "-8S/7 3S/7", 3: "7S/7 6S/7 5S/7 4S/7", 4: "2S/7 AS/7",
		11: Helper.spider_runs(7, 3, 0),
	})
	_assert_win(board, "the last run")


## Spider 4 suits: ten columns each holding one card, all fives and nines, the stock
## empty. No move at all.
func test_spider_a_position_with_no_move_is_lost() -> void:
	var board: Board = Helper.make(Modes.SPIDER_4, {
		1: "5S", 2: "5S/1", 3: "5H", 4: "5H/1", 5: "5C", 6: "5C/1", 7: "5D", 8: "5D/1", 9: "9S", 10: "9H",
	})
	_assert_lost(board, "nothing can move")


## Spider 4 suits: a 4H that can only move between fives, and nothing that could ever
## make a run.
func test_spider_a_small_position_with_moves_is_lost() -> void:
	var board: Board = Helper.make(Modes.SPIDER_4, {
		1: "-KC 5S 4H", 2: "-QC 5S/1", 3: "5H", 4: "-JC 5H/1", 5: "5C", 6: "5C/1", 7: "5D", 8: "5D/1", 9: "9S", 10: "9H",
	})
	_assert_lost(board, "a 4H moving between fives")


func test_spider_deals_are_won_with_a_checked_line() -> void:
	_assert_win(Deal.layout(Modes.SPIDER_1, 4), "Spider 1 suit deal 4")
	_assert_win(Deal.layout(Modes.SPIDER_2, 3), "Spider 2 suits deal 3")


## TriPeaks: only the bottom row is left, 6H 7C 8D on spots T18 to T20, the waste top a
## 5S and the stock empty. Play them in order.
func test_tripeaks_a_last_row_can_be_won() -> void:
	var board: Board = Helper.make(Modes.TRIPEAKS, {1: "5S", 20: "6H", 21: "7C", 22: "8D"})
	_assert_win(board, "three cards up from 5S")


## The waste top a 5H, the stock empty, and no card next to 5 in rank on the table.
func test_tripeaks_a_position_with_no_move_is_lost() -> void:
	var board: Board = Helper.make(Modes.TRIPEAKS, {1: "5H", 20: "9C", 21: "9D", 22: "KC", 23: "2D"})
	_assert_lost(board, "nothing fits")


## The waste top a 5S, the stock one 8S. Either 6H or 4D can go first, and either way
## the other card and the 9C can never all be played.
func test_tripeaks_a_small_position_with_choices_is_lost() -> void:
	var board: Board = Helper.make(Modes.TRIPEAKS, {0: "-8S", 1: "5S", 20: "6H", 21: "4D", 22: "9C"})
	_assert_lost(board, "every order loses")


func test_tripeaks_deals_are_won_with_a_checked_line() -> void:
	for number: int in [1, 2, 3, 4417]:
		_assert_win(Deal.layout(Modes.TRIPEAKS, number), "deal %d" % number)
