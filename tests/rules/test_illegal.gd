# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## A move that is not legal never changes a board. The one line "ERROR: Rules.apply: illegal
## move" in the test output comes from the first test on purpose (apply() calls push_error).


func test_apply_of_an_illegal_move_changes_nothing() -> void:
	# One mode is enough: the check sits in Rules.apply(), before any game's own code.
	var board: Board = Deal.layout(Modes.KLONDIKE_3, 1)
	var before: Board = board.copy()
	var legal: PackedInt32Array = Rules.legal_moves(board)
	assert_eq(Rules.apply(board, Move.make(7, 7, 1)), -1)
	assert_true(board.equals(before), "nothing changed")
	assert_eq(Rules.legal_moves(board), legal, "the list is the same")


func test_a_move_with_extra_high_bits_is_not_a_move() -> void:
	# The same move as a legal one, with a stray bit above the 18 a move uses.
	for mode: StringName in Modes.ALL:
		var board: Board = Deal.layout(mode, 1)
		var legal: int = Rules.legal_moves(board)[0]
		assert_true(Rules.is_legal(board, legal), mode)
		assert_false(Rules.is_legal(board, legal | (1 << 18)), "%s: bit 18" % mode)
		assert_false(Rules.is_legal(board, legal | (1 << 40)), "%s: bit 40" % mode)
		assert_false(Rules.is_legal(board, -legal), "%s: negative" % mode)
		assert_false(Rules.is_legal(board, 0), "%s: zero" % mode)
