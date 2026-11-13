# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## Rules.event_kind (ARCH 4.1, 4.3): the kind of a move, read from the board before it is applied.

const Helper: GDScript = preload("res://tests/rules/helper.gd")


func _kind(mode: StringName, piles: Dictionary, from: int, to: int, count: int) -> StringName:
	var board: Board = Helper.make(mode, piles)
	var before: Board = board.copy()
	var move: int = Move.make(from, to, count)
	assert_true(Rules.is_legal(board, move), "%s %s is legal in the test position" % [mode, Move.text(move)])
	var kind: StringName = Rules.event_kind(board, move)
	assert_true(board.equals(before), "event_kind changes nothing")
	return kind


func test_every_klondike_kind() -> void:
	for mode: StringName in [Modes.KLONDIKE_1, Modes.KLONDIKE_3]:
		assert_eq(_kind(mode, {0: "-AS -2S"}, 0, 1, 1 if mode == Modes.KLONDIKE_1 else 2), &"draw")
		assert_eq(_kind(mode, {1: "2S 3S"}, 1, 0, 2), &"recycle")
		assert_eq(_kind(mode, {1: "AH"}, 1, 2, 1), &"to_foundation", "from the waste")
		assert_eq(_kind(mode, {6: "-3C AH"}, 6, 2, 1), &"to_foundation", "from a column")
		assert_eq(_kind(mode, {2: "AH 2H", 6: "3S"}, 2, 6, 1), &"from_foundation")
		assert_eq(_kind(mode, {1: "6H", 6: "7S"}, 1, 6, 1), &"to_column", "the waste to a column")
		assert_eq(_kind(mode, {6: "5C 6H", 7: "7S"}, 6, 7, 1), &"to_column", "a column to a column")
		assert_eq(_kind(mode, {1: "KS"}, 1, 6, 1), &"to_column", "a King into an empty column")


func test_every_spider_kind() -> void:
	for mode: StringName in [Modes.SPIDER_1, Modes.SPIDER_2, Modes.SPIDER_4]:
		assert_eq(_kind(mode, {0: "-AS -2S -3S -4S -5S -6S -7S -8S -9S -10S"}, 0, 0, 10), &"deal_row")
		assert_eq(_kind(mode, {1: "9S", 2: "10H"}, 1, 2, 1), &"to_column")
		assert_eq(_kind(mode, {1: "9S"}, 1, 2, 1), &"to_column", "into an empty column")


func test_every_freecell_kind() -> void:
	assert_eq(_kind(Modes.FREECELL, {8: "5H"}, 8, 0, 1), &"to_cell")
	assert_eq(_kind(Modes.FREECELL, {8: "5H AS"}, 8, 4, 1), &"to_foundation", "from a column")
	assert_eq(_kind(Modes.FREECELL, {0: "AS"}, 0, 4, 1), &"to_foundation", "from a free cell")
	assert_eq(_kind(Modes.FREECELL, {0: "5H", 8: "6C"}, 0, 8, 1), &"to_column", "a free cell to a column")
	assert_eq(_kind(Modes.FREECELL, {8: "5H", 9: "6C"}, 8, 9, 1), &"to_column", "a column to a column")
	assert_eq(_kind(Modes.FREECELL, {8: "9S 8H", 9: "10D"}, 8, 9, 2), &"to_column", "a group")
	assert_eq(_kind(Modes.FREECELL, {8: "5H"}, 8, 9, 1), &"to_column", "into an empty column")


func test_every_tripeaks_kind() -> void:
	assert_eq(_kind(Modes.TRIPEAKS, {0: "-9C", 1: "5C"}, 0, 1, 1), &"draw")
	assert_eq(_kind(Modes.TRIPEAKS, {1: "5C", 20: "6D"}, 20, 1, 1), &"to_waste")


func test_the_kinds_are_exactly_the_documented_set_per_game() -> void:
	var allowed: Dictionary = {
		&"klondike": [&"draw", &"recycle", &"to_foundation", &"from_foundation", &"to_column"],
		&"spider": [&"deal_row", &"to_column"],
		&"freecell": [&"to_cell", &"to_foundation", &"to_column"],
		&"tripeaks": [&"draw", &"to_waste"],
	}
	for mode: StringName in Modes.ALL:
		var rng: Pcg32 = Pcg32.new(14, 9)
		var board: Board = Deal.layout(mode, 5)
		var seen: Dictionary = {}
		for step: int in 400:
			var moves: PackedInt32Array = Rules.legal_moves(board)
			if moves.is_empty():
				break
			for move: int in moves:
				var kind: StringName = Rules.event_kind(board, move)
				assert_true((allowed[Modes.game_of(mode)] as Array).has(kind), "%s %s gave %s" % [mode, Move.text(move), kind])
				seen[kind] = true
			Rules.apply(board, Helper.pick(board, moves, rng, -1))
		assert_true(seen.size() >= 2, "%s showed more than one kind" % mode)


func test_game_events_carry_the_kind_of_the_board_before_the_move() -> void:
	for mode: StringName in Modes.ALL:
		var rng: Pcg32 = Pcg32.new(23, 4)
		var game: Game = Game.create(mode, 11)
		for step: int in 80:
			var moves: PackedInt32Array = Rules.legal_moves(game.board)
			if moves.is_empty() or game.is_won():
				break
			var move: int = Helper.pick(game.board, moves, rng, -1)
			var expected: StringName = Rules.event_kind(game.board, move)
			var events: Array[Dictionary] = game.play(move, false)
			assert_eq(events[0]["kind"], expected, "%s step %d" % [mode, step])
