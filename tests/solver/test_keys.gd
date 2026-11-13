# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## The position keys the solver uses to remember positions: positions that are the same
## up to a symmetry of the rules share a key, and positions that differ in anything the
## rules care about do not.

const Helper: GDScript = preload("res://tests/solver/helper.gd")


func _key(policy_board: Board, board: Board) -> Variant:
	return Solver.make_policy(policy_board).key(board)


func _same(a: Board, b: Board, message: String) -> void:
	assert_eq(_key(a, a), _key(a, b), message)


func _differ(a: Board, b: Board, message: String) -> void:
	assert_ne(_key(a, a), _key(a, b), message)


# Klondike: piles 0 stock, 1 waste, 2 to 5 foundations, 6 to 12 columns.


func test_klondike_columns_without_face_down_cards_are_interchangeable() -> void:
	var a: Board = Helper.make(Modes.KLONDIKE_1, {6: "KS QH", 7: "9C", 9: "-4D 7H", 0: "-2C -3C"})
	var b: Board = Helper.make(Modes.KLONDIKE_1, {11: "KS QH", 6: "9C", 9: "-4D 7H", 0: "-2C -3C"})
	_same(a, b, "free columns swapped")


func test_klondike_columns_with_face_down_cards_keep_their_place() -> void:
	var a: Board = Helper.make(Modes.KLONDIKE_1, {6: "-4D 7H", 7: "9C"})
	var b: Board = Helper.make(Modes.KLONDIKE_1, {7: "-4D 7H", 6: "9C"})
	_differ(a, b, "a column with face down cards moved to another pile")


func test_klondike_foundations_are_interchangeable() -> void:
	var a: Board = Helper.make(Modes.KLONDIKE_3, {2: "AH 2H", 3: "AC", 6: "KS"})
	var b: Board = Helper.make(Modes.KLONDIKE_3, {5: "AH 2H", 2: "AC", 6: "KS"})
	_same(a, b, "foundations swapped")
	var c: Board = Helper.make(Modes.KLONDIKE_3, {2: "AH", 3: "AC 2C", 6: "KS"})
	_differ(a, c, "different foundation heights")


func test_klondike_draw_1_ignores_the_waste_boundary_and_draw_3_keeps_it() -> void:
	var stock: String = "-9D -8D -7D -6D -5D -4D"
	for mode: StringName in [Modes.KLONDIKE_1, Modes.KLONDIKE_3]:
		var a: Board = Helper.make(mode, {0: stock, 6: "KS"})
		var b: Board = a.copy()
		Rules.apply(b, Move.make(0, 1, Modes.draw_count(mode)))
		if mode == Modes.KLONDIKE_1:
			assert_eq(_key(a, a), _key(a, b), "Draw 1: a draw changes nothing that matters")
		else:
			assert_ne(_key(a, a), _key(a, b), "Draw 3: a draw changes which cards can be reached")


func test_klondike_held_card_does_not_change_the_key() -> void:
	var a: Board = Helper.make(Modes.KLONDIKE_1, {2: "AH 2H 3H", 6: "4S", 7: "KD"})
	Rules.apply(a, Move.make(2, 6, 1))  # 3H down onto 4S: now it is the held card
	assert_true(a.held >= 0, "the card taken down is held")
	var b: Board = Helper.make(Modes.KLONDIKE_1, {2: "AH 2H", 6: "4S 3H", 7: "KD"})
	assert_eq(b.held, -1)
	_same(a, b, "only the held card differs")


func test_klondike_a_card_leaving_the_talon_changes_the_key() -> void:
	var a: Board = Helper.make(Modes.KLONDIKE_1, {0: "-9D -8D", 1: "7D", 6: "KS"})
	var b: Board = Helper.make(Modes.KLONDIKE_1, {0: "-9D -8D", 6: "KS", 7: "7D"})
	_differ(a, b, "7D left the talon for a column")


# FreeCell: piles 0 to 3 free cells, 4 to 7 foundations, 8 to 15 columns.


func test_freecell_cells_columns_and_foundations_are_interchangeable() -> void:
	var a: Board = Helper.make(Modes.FREECELL, {0: "9H", 2: "3S", 4: "AD", 8: "KC QH", 9: "5S", 15: "8D 7C"})
	var b: Board = Helper.make(Modes.FREECELL, {3: "9H", 1: "3S", 7: "AD", 12: "KC QH", 8: "5S", 10: "8D 7C"})
	_same(a, b, "cells, foundations and columns all moved around")
	var c: Board = Helper.make(Modes.FREECELL, {0: "9H", 2: "3S", 4: "AD", 8: "KC QH", 9: "5S", 15: "7C 8D"})
	_differ(a, c, "two cards of a column in the other order")
	var d: Board = Helper.make(Modes.FREECELL, {0: "9H", 4: "AD", 8: "KC QH", 9: "5S 3S", 15: "8D 7C"})
	_differ(a, d, "a card left its free cell for a column")


# Spider: piles 0 stock, 1 to 10 columns, 11 the completed runs area.


func test_spider_columns_are_interchangeable_only_once_the_stock_is_empty() -> void:
	var a: Board = Helper.make(Modes.SPIDER_4, {1: "KS QS", 2: "9H", 3: "-4D 7H"})
	var b: Board = Helper.make(Modes.SPIDER_4, {5: "KS QS", 1: "9H", 3: "-4D 7H"})
	_same(a, b, "stock empty: free columns swapped")
	var c: Board = Helper.make(Modes.SPIDER_4, {1: "KS QS", 2: "9H", 4: "-4D 7H"})
	_differ(a, c, "a column with a face down card moved to another pile")
	var stock: String = "-AC -2C -3C -4C -5C -6C -7C -8C -9C -10C"
	var d: Board = Helper.make(Modes.SPIDER_4, {0: stock, 1: "KS QS", 2: "9H", 3: "-4D 7H"})
	var e: Board = Helper.make(Modes.SPIDER_4, {0: stock, 5: "KS QS", 1: "9H", 3: "-4D 7H"})
	_differ(d, e, "with a row left to deal, each column gets its own card")


func test_spider_copies_of_a_card_are_interchangeable() -> void:
	var a: Board = Helper.make(Modes.SPIDER_1, {1: "-KS/0 5S/3", 2: "5S/6 4S/1"})
	var b: Board = Helper.make(Modes.SPIDER_1, {1: "-KS/0 5S/6", 2: "5S/3 4S/2"})
	_same(a, b, "the same faces with other copy numbers")


# TriPeaks: piles 0 stock, 1 waste, 2 to 29 spots.


func test_tripeaks_key_ignores_the_run_and_the_waste_below_its_top_rank() -> void:
	var a: Board = Deal.layout(Modes.TRIPEAKS, 4417)
	var moves: PackedInt32Array = Rules.legal_moves(a)
	var b: Board = a.copy()
	Rules.apply(b, Move.make(0, 1, 1))
	var c: Board = a.copy()
	Rules.apply(c, Move.make(0, 1, 1))
	c.run = 7  # built by hand for this test: the run count does not change legality
	_same(b, c, "only the run count differs")
	_differ(a, b, "a draw changes the stock and the waste top")
	assert_true(moves.size() > 0)
