# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## Replay: "Show me how" plays a winning line from the deal, one checked move at a time,
## and fails cleanly on a line that is not legal or does not win.

const EVENT_KEYS: Array = ["auto", "board", "flipped", "kind", "move", "points", "runs", "won"]


func _line(mode: StringName, deal: int) -> PackedInt32Array:
	var result: SolveResult = Solver.solve(Deal.layout(mode, deal), 0, 30000, 0)
	assert_eq(result.outcome, SolveResult.WIN, "%s deal %d solves" % [mode, deal])
	return result.line


func test_a_replay_plays_a_line_to_a_win_in_every_game() -> void:
	for c: Array in [[Modes.KLONDIKE_3, 3], [Modes.SPIDER_1, 4], [Modes.FREECELL, 1], [Modes.TRIPEAKS, 1]]:
		var line: PackedInt32Array = _line(c[0], c[1])
		var replay: Replay = Replay.create(c[0], c[1], line)
		assert_not_null(replay)
		assert_eq(replay.length(), line.size())
		var last: Dictionary = {}
		var steps: int = 0
		while not replay.is_done() and not replay.failed() and steps <= line.size():
			var event: Dictionary = replay.step()
			assert_false(event.is_empty(), "%s: step %d gives an event" % [c[0], steps])
			if event.is_empty():
				break
			var keys: Array = event.keys()
			keys.sort()
			assert_eq(keys, EVENT_KEYS, "%s: the event shape of ARCH 4.3" % c[0])
			assert_eq(event["move"], line[steps])
			assert_false(event["auto"], "replay moves are the solver's, not auto-moves")
			last = event
			steps += 1
		assert_true(replay.is_done(), "%s: done" % c[0])
		assert_false(replay.failed(), "%s: not failed" % c[0])
		assert_eq(replay.position(), line.size())
		assert_true(last["won"], "%s: the last move wins" % c[0])
		assert_true(Rules.is_won(replay.board()))
		assert_eq(replay.step(), {}, "nothing to play after the win")


## For every move of a few stored lines, Game.play() with auto-move off and Replay.step()
## give the same event: the same kind (both from Rules.event_kind()), points, flips, runs,
## win and board.
func test_replay_events_match_game_events_on_stored_lines() -> void:
	var library: DealLibrary = DealLibrary.load_from()
	for mode: StringName in Modes.ALL:
		for index: int in [0, library.size(mode) - 1]:
			var deal: int = library.deal_at(mode, index)
			var line: PackedInt32Array = library.line(mode, deal)
			assert_false(line.is_empty(), "%s deal %d has a line" % [mode, deal])
			var game: Game = Game.create(mode, deal)
			var replay: Replay = Replay.create(mode, deal, line)
			for i: int in line.size():
				var played: Array[Dictionary] = game.play(line[i], false)
				var stepped: Dictionary = replay.step()
				var name: String = "%s deal %d move %d" % [mode, deal, i]
				assert_eq(played.size(), 1, name + ": one event from Game")
				if played.size() != 1 or stepped.is_empty():
					fail(name + ": no event to compare")
					break
				var expected: Dictionary = played[0]
				for key: String in ["move", "kind", "auto", "points", "flipped", "runs", "won"]:
					assert_eq(stepped[key], expected[key], name + ": " + key)
				assert_true((stepped["board"] as Board).equals(expected["board"] as Board), name + ": board")
			assert_true(replay.is_done() and game.is_won(), "%s deal %d: both end won" % [mode, deal])


func test_event_kinds_follow_the_moves() -> void:
	var replay: Replay = Replay.create(Modes.KLONDIKE_1, 1, PackedInt32Array([Move.make(0, 1, 1)]))
	assert_eq(replay.step()["kind"], &"draw")
	var spider: Replay = Replay.create(Modes.SPIDER_4, 1, PackedInt32Array([Move.make(0, 0, 10)]))
	assert_eq(spider.step()["kind"], &"deal_row")
	var tripeaks: Replay = Replay.create(Modes.TRIPEAKS, 1, PackedInt32Array([Move.make(0, 1, 1)]))
	assert_eq(tripeaks.step()["kind"], &"draw")


func test_a_replay_fails_on_a_move_that_is_not_legal() -> void:
	var line: PackedInt32Array = PackedInt32Array([Move.make(8, 9, 13)])  # 13 cards from a 7 card column
	var replay: Replay = Replay.create(Modes.FREECELL, 1, line)
	assert_eq(replay.step(), {})
	assert_true(replay.failed())
	assert_false(replay.is_done())
	assert_eq(replay.position(), 0)
	var board: Board = Deal.layout(Modes.FREECELL, 1)
	assert_true(replay.board().equals(board), "the board did not change")


func test_a_replay_fails_when_its_line_ends_before_the_win() -> void:
	var line: PackedInt32Array = _line(Modes.TRIPEAKS, 1)
	var short: PackedInt32Array = line.slice(0, line.size() - 1)
	var replay: Replay = Replay.create(Modes.TRIPEAKS, 1, short)
	for i: int in short.size():
		assert_false(replay.step().is_empty())
	assert_true(replay.failed())
	assert_false(replay.is_done())


func test_an_empty_line_fails() -> void:
	var replay: Replay = Replay.create(Modes.TRIPEAKS, 1, PackedInt32Array())
	assert_true(replay.failed())
	assert_eq(replay.step(), {})


func test_a_replay_of_an_invalid_deal_is_null() -> void:
	assert_null(Replay.create(Modes.FREECELL, 0, PackedInt32Array([Move.make(8, 0, 1)])))
	assert_null(Replay.create(Modes.FREECELL, 1000000, PackedInt32Array([Move.make(8, 0, 1)])))
	assert_null(Replay.create(&"pyramid", 1, PackedInt32Array([Move.make(8, 0, 1)])))
