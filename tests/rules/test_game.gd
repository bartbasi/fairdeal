# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## Game (ARCH 4.2, 4.3): plays, events, auto-moves, Finish, undo, restart, the score with
## hint debt, and the stock streak.

const Helper: GDScript = preload("res://tests/rules/helper.gd")


## A game of the mode on deal 1 whose board is replaced by a hand built position. Its
## history starts empty, so undo and restart work on it, but to_data() would not replay.
func _game(mode: StringName, piles: Dictionary) -> Game:
	var game: Game = Game.create(mode, 1)
	game.board = Helper.make(mode, piles)
	return game


func _move(from: int, to: int, count: int) -> int:
	return Move.make(from, to, count)


# Creating


func test_create_checks_its_arguments() -> void:
	assert_not_null(Game.create(Modes.KLONDIKE_3, 4417))
	assert_null(Game.create(&"nonsense", 5))
	assert_null(Game.create(Modes.KLONDIKE_1, 0))
	assert_null(Game.create(Modes.KLONDIKE_1, 1000000))
	assert_null(Game.create(Modes.KLONDIKE_1, 5, "2026-13-01"))
	assert_null(Game.create(Modes.KLONDIKE_1, 5, "", -1))
	assert_null(Game.create(Modes.KLONDIKE_1, 5, "", 1000000000001))
	var game: Game = Game.create(Modes.FREECELL, 99, "2026-11-08", 7)
	assert_eq(game.mode, Modes.FREECELL)
	assert_eq(game.deal, 99)
	assert_eq(game.daily, "2026-11-08")
	assert_eq(game.serial, 7)
	assert_true(game.board.equals(Deal.layout(Modes.FREECELL, 99)))
	assert_false(game.started)
	assert_eq(game.score(), 0)
	assert_eq(game.move_count(), 0)
	assert_eq(game.step_count(), 0)
	assert_false(game.can_undo())
	assert_false(game.is_won())


# Playing and events (ARCH 4.3)


func test_an_illegal_move_changes_nothing_and_returns_no_events() -> void:
	var game: Game = Game.create(Modes.KLONDIKE_1, 1)
	var before: Board = game.board.copy()
	assert_eq(game.play(_move(6, 7, 1), true).size(), 0)
	assert_eq(game.play(0, true).size(), 0)
	assert_eq(game.play(-1, false).size(), 0)
	assert_true(game.board.equals(before))
	assert_false(game.started, "a refused move does not start the game")
	assert_eq(game.step_count(), 0)


func test_an_event_has_exactly_the_documented_keys() -> void:
	var game: Game = Game.create(Modes.KLONDIKE_1, 1)
	var events: Array[Dictionary] = game.play(_move(0, 1, 1), true)
	assert_eq(events.size(), 1)
	var e: Dictionary = events[0]
	var keys: Array = e.keys()
	keys.sort()
	assert_eq(keys, ["auto", "board", "flipped", "kind", "move", "points", "runs", "won"])
	assert_eq(e["move"], _move(0, 1, 1))
	assert_eq(e["kind"], &"draw")
	assert_eq(e["auto"], false)
	assert_eq(e["points"], 0)
	assert_eq(e["flipped"], false)
	assert_eq(e["runs"], 0)
	assert_eq(e["won"], false)
	assert_true((e["board"] as Board).equals(game.board))
	assert_false((e["board"] as Board) == game.board, "a copy, not the live board")
	assert_true(game.started)
	assert_eq(game.move_count(), 1)
	assert_eq(game.step_count(), 1)


func test_each_event_board_is_the_position_after_that_move() -> void:
	var game: Game = _game(Modes.KLONDIKE_1, {1: "9D", 6: "-4S 3H 2H AH", 3: "AC 2C", 4: "AS 2S", 5: "AD", 7: "10S"})
	var events: Array[Dictionary] = game.play(_move(1, 7, 1), true)
	assert_eq(events.size(), 4)
	assert_eq(Helper.show(events[0]["board"], 7), "10S 9D")
	assert_eq(Helper.show(events[1]["board"], 2), "AH")
	assert_eq(Helper.show(events[2]["board"], 2), "AH 2H")
	assert_eq(Helper.show(events[3]["board"], 2), "AH 2H 3H")
	assert_true((events[3]["board"] as Board).equals(game.board))


func test_event_kinds_in_every_game() -> void:
	# Klondike.
	var k: Game = _game(Modes.KLONDIKE_1, {0: "-AS", 1: "2S", 2: "AH 2H", 6: "3S", 7: "KC"})
	assert_eq(k.play(_move(0, 1, 1), false)[0]["kind"], &"draw")
	assert_eq(k.play(_move(2, 6, 1), false)[0]["kind"], &"from_foundation")
	assert_eq(k.play(_move(6, 2, 1), false)[0]["kind"], &"to_foundation")
	assert_eq(k.play(_move(1, 9, 1), false).size(), 0, "the Ace on the waste cannot go into an empty column")
	var recycle: Game = _game(Modes.KLONDIKE_1, {1: "2S 3S"})
	assert_eq(recycle.play(_move(1, 0, 2), false)[0]["kind"], &"recycle")
	var column: Game = _game(Modes.KLONDIKE_1, {1: "KS"})
	assert_eq(column.play(_move(1, 6, 1), false)[0]["kind"], &"to_column")
	# Spider.
	var s: Game = _game(Modes.SPIDER_4, {0: "-AS -2S -3S -4S -5S -6S -7S -8S -9S -10S", 1: "9S", 2: "-4C 8H", 3: "KD", 4: "KD", 5: "KD", 6: "KD", 7: "KD", 8: "KD", 9: "KD", 10: "KD"})
	assert_eq(s.play(_move(2, 1, 1), false)[0]["kind"], &"to_column")
	assert_eq(s.play(_move(0, 0, 10), false)[0]["kind"], &"deal_row")
	# FreeCell.
	var f: Game = _game(Modes.FREECELL, {8: "5H AS", 9: "6C"})
	assert_eq(f.play(_move(8, 4, 1), false)[0]["kind"], &"to_foundation")
	assert_eq(f.play(_move(8, 0, 1), false)[0]["kind"], &"to_cell")
	assert_eq(f.play(_move(0, 9, 1), false)[0]["kind"], &"to_column")
	# TriPeaks.
	var t: Game = _game(Modes.TRIPEAKS, {0: "-9C", 1: "5C", 20: "6D", 21: "9H"})
	assert_eq(t.play(_move(20, 1, 1), false)[0]["kind"], &"to_waste")
	assert_eq(t.play(_move(0, 1, 1), false)[0]["kind"], &"draw")


# Score (RULES 9)


func test_the_score_after_every_kind_of_klondike_move_and_after_undo() -> void:
	var game: Game = _game(Modes.KLONDIKE_1, {1: "6H", 8: "-4C 7S", 2: "AH", 9: "-9D 2H", 3: "AC", 10: "3S"})
	game.play(_move(1, 8, 1), false)  # the waste to a column: 5
	assert_eq(game.earned(), 5)
	assert_eq(game.score(), 5)
	game.play(_move(9, 2, 1), false)  # up with a card turning over: 10 + 5
	assert_eq(game.earned(), 20)
	game.play(_move(2, 10, 1), false)  # 2H down onto the 3S: -10
	assert_eq(game.earned(), 10)
	game.play(_move(10, 2, 1), false)  # and back up: +10
	assert_eq(game.earned(), 20)
	assert_eq(game.play(_move(8, 9, 2), false).size(), 0, "7S 6H cannot go onto the 9D")
	assert_eq(game.earned(), 20, "an illegal move earned nothing")
	assert_eq(game.score(), 20)
	var undone: PackedInt32Array = PackedInt32Array()
	while game.can_undo():
		game.undo()
		undone.append(game.score())
	assert_eq(undone, PackedInt32Array([10, 20, 5, 0]))


func test_undo_takes_back_the_points_of_the_whole_step() -> void:
	var game: Game = _game(Modes.KLONDIKE_1, {1: "9D", 6: "-4S 3H 2H AH", 3: "AC 2C", 4: "AS 2S", 5: "AD", 7: "10S"})
	var start: Board = game.board.copy()
	game.play(_move(1, 7, 1), true)
	assert_eq(game.earned(), 5 + 10 + 10 + 15)
	assert_eq(game.move_count(), 4)
	assert_eq(game.step_count(), 1)
	assert_true(game.undo())
	assert_eq(game.earned(), 0)
	assert_eq(game.score(), 0)
	assert_true(game.board.equals(start))
	assert_eq(game.move_count(), 0)


func test_spider_scores_flips_and_runs() -> void:
	var cards: PackedStringArray = PackedStringArray()
	for r: String in ["K", "Q", "J", "10", "9", "8", "7", "6", "5", "4", "3", "2"]:
		cards.append(r + "S")
	var game: Game = _game(Modes.SPIDER_1, {1: "-3C " + " ".join(cards), 2: "-9D AS"})
	var events: Array[Dictionary] = game.play(_move(2, 1, 1), true)
	assert_eq(events.size(), 1, "Spider has no auto-moves")
	assert_eq(events[0]["points"], 110)
	assert_eq(events[0]["runs"], 1)
	assert_true(events[0]["flipped"])
	assert_eq(game.score(), 110)
	game.undo()
	assert_eq(game.score(), 0)


func test_freecell_scores_only_cards_reaching_a_foundation() -> void:
	var game: Game = _game(Modes.FREECELL, {8: "5H AS", 9: "6C"})
	game.play(_move(8, 4, 1), false)
	assert_eq(game.score(), 10)
	game.play(_move(8, 0, 1), false)
	assert_eq(game.score(), 10, "a move to a cell earns nothing")
	game.undo()
	game.undo()
	assert_eq(game.score(), 0)


func test_tripeaks_scores_runs_and_the_stock_bonus_at_the_win() -> void:
	var game: Game = _game(Modes.TRIPEAKS, {0: "-9D -4D -8H", 1: "5C", 2: "6S"})
	assert_false(game.is_won())
	var events: Array[Dictionary] = game.play(_move(2, 1, 1), true)
	assert_true(events[0]["won"])
	assert_eq(events[0]["points"], 10 + 100)
	assert_true(game.is_won())
	assert_eq(game.bonus, 60, "three cards left in the stock, 20 each")
	assert_eq(game.earned(), 110)
	assert_eq(game.score(), 170)


func test_a_hint_costs_20_and_a_paid_check_costs_20() -> void:
	var game: Game = _game(Modes.KLONDIKE_1, {1: "AH"})
	game.play(_move(1, 2, 1), false)
	assert_eq(game.score(), 10)
	game.pay_hint()
	assert_eq(game.paid, Scoring.HINT_COST)
	assert_eq(game.hints, 1)
	assert_eq(game.score(), 0, "10 earned less 20 paid, shown as 0")
	game.pay_check()
	assert_eq(game.paid, 40)
	assert_eq(game.hints, 2, "a paid check counts as a hint (RULES 11.5)")


func test_undo_never_refunds_a_hint() -> void:
	var game: Game = _game(Modes.KLONDIKE_1, {1: "AH", 6: "-3C 2D", 7: "-5S -6D 7S", 3: "AD"})
	game.play(_move(6, 3, 1), false)  # 2D up, 3C turns over: 15
	assert_eq(game.score(), 15)
	game.pay_hint()
	assert_eq(game.score(), 0, "15 less 20, shown as 0")
	game.undo()
	assert_eq(game.earned(), 0)
	assert_eq(game.paid, 20, "undo does not refund")
	assert_eq(game.hints, 1)
	assert_eq(game.score(), 0)


func test_hint_undo_redo_does_not_make_the_hint_free() -> void:
	# RULES 9.2.6: a move earns 10, a hint drops the score to 0, undo and redo must not give the 10 back.
	var game: Game = _game(Modes.KLONDIKE_1, {1: "AH"})
	game.play(_move(1, 2, 1), false)
	assert_eq(game.score(), 10)
	game.pay_hint()
	assert_eq(game.score(), 0)
	game.undo()
	game.play(_move(1, 2, 1), false)
	assert_eq(game.earned(), 10)
	assert_eq(game.paid, 20)
	assert_eq(game.score(), 0, "the 10 points still owed are not forgiven")
	for i: int in 5:
		game.undo()
		game.play(_move(1, 2, 1), false)
		assert_eq(game.score(), 0, "undoing and redoing again changes nothing")


func test_debt_is_paid_from_the_next_points_earned() -> void:
	var game: Game = _game(Modes.FREECELL, {8: "AH", 9: "AS", 10: "AC", 11: "AD"})
	game.pay_hint()  # 20 owed with nothing earned
	assert_eq(game.score(), 0)
	assert_eq(game.paid, 20)
	game.play(_move(8, 4, 1), false)
	assert_eq(game.score(), 0, "10 earned, 20 owed")
	game.play(_move(9, 5, 1), false)
	assert_eq(game.earned(), 20)
	assert_eq(game.score(), 0, "the debt is exactly paid")
	game.play(_move(10, 6, 1), false)
	assert_eq(game.score(), 10, "now the points show")
	game.play(_move(11, 7, 1), false)
	assert_eq(game.score(), 20)
	game.undo()
	assert_eq(game.score(), 10)


func test_the_score_never_goes_below_zero_and_a_hint_is_never_refused() -> void:
	var game: Game = Game.create(Modes.SPIDER_1, 1)
	for i: int in 50:
		game.pay_hint()
		assert_eq(game.score(), 0)
	assert_eq(game.paid, 1000)
	assert_eq(game.hints, 50)
	for i: int in 10:
		game.pay_check()
	assert_eq(game.paid, 1200)
	assert_eq(game.score(), 0)
	assert_false(game.undo())


func test_every_game_never_shows_a_negative_score_through_walks() -> void:
	for mode: StringName in Modes.ALL:
		var rng: Pcg32 = Pcg32.new(41, 8)
		var game: Game = Game.create(mode, 3)
		for step: int in 150:
			var moves: PackedInt32Array = Rules.legal_moves(game.board)
			if moves.size() == 0 or game.is_won():
				break
			var roll: int = rng.below(10)
			if roll == 0:
				game.pay_hint()
			elif roll == 1:
				game.undo()
			else:
				game.play(Helper.pick(game.board, moves, rng, -1), true)
			assert_true(game.score() >= 0, "%s step %d" % [mode, step])
			assert_true(game.earned() >= 0, "%s step %d earned" % [mode, step])


func test_a_paid_check_changes_nothing_else() -> void:
	var game: Game = Game.create(Modes.KLONDIKE_1, 5)
	var board: Board = game.board.copy()
	game.pay_check()
	assert_true(game.board.equals(board))
	assert_eq(game.move_count(), 0)
	assert_false(game.started, "a check is not a move")
	assert_eq(game.undos, 0)


func test_counters_saturate_at_their_ceilings() -> void:
	var game: Game = Game.create(Modes.KLONDIKE_1, 5)
	game.paid = Game.MAX_PAID - 10
	game.pay_hint()
	assert_eq(game.paid, Game.MAX_PAID)
	game.hints = Game.MAX_HINTS
	game.pay_check()
	assert_eq(game.hints, Game.MAX_HINTS)
	game.add_active_ms(5000)
	assert_eq(game.active_ms, 1000, "at most 1000 per call")
	game.add_active_ms(-50)
	assert_eq(game.active_ms, 1000)
	game.active_ms = Game.MAX_ACTIVE_MS - 3
	game.add_active_ms(1000)
	assert_eq(game.active_ms, Game.MAX_ACTIVE_MS)
	game.undos = Game.MAX_UNDOS
	game.play(Move.make(0, 1, 1), false)
	game.undo()
	assert_eq(game.undos, Game.MAX_UNDOS)


# Auto-move (RULES 12.1)


func test_auto_moves_follow_the_player_move_in_one_step() -> void:
	var game: Game = _game(Modes.KLONDIKE_1, {1: "9D", 6: "-4S 3H 2H AH", 3: "AC 2C", 4: "AS 2S", 5: "AD", 7: "10S"})
	var events: Array[Dictionary] = game.play(_move(1, 7, 1), true)
	assert_eq(events.size(), 4)
	assert_false(events[0]["auto"])
	for i: int in range(1, 4):
		assert_true(events[i]["auto"], "event %d is automatic" % i)
		assert_eq(events[i]["kind"], &"to_foundation")
	assert_true(events[3]["flipped"], "the 4S turned over")
	assert_eq(game.step_count(), 1)
	assert_eq(game.move_count(), 4)
	assert_eq(game.steps_text(), PackedStringArray(["171621621621"]), "the player's move first, then its auto-moves")


func test_no_auto_moves_when_the_setting_is_off() -> void:
	var game: Game = _game(Modes.KLONDIKE_1, {1: "9D", 6: "-4S 3H 2H AH", 3: "AC 2C", 4: "AS 2S", 5: "AD", 7: "10S"})
	assert_eq(game.play(_move(1, 7, 1), false).size(), 1)
	assert_eq(game.move_count(), 1)


func test_auto_moves_run_in_freecell_but_not_in_spider_or_tripeaks() -> void:
	var f: Game = _game(Modes.FREECELL, {8: "5H AS", 9: "6C 2S", 0: "AH"})
	var events: Array[Dictionary] = f.play(_move(8, 1, 1), true)
	assert_eq(events.size(), 4, "the AS to a cell, then AH, AS and 2S up by themselves, lowest rank and lowest pile first")
	for i: int in range(1, 4):
		assert_true(events[i]["auto"])
	var s: Game = _game(Modes.SPIDER_1, {1: "9S", 2: "10S"})
	assert_eq(s.play(_move(1, 2, 1), true).size(), 1)
	var t: Game = _game(Modes.TRIPEAKS, {1: "5C", 20: "6D", 21: "4H"})
	assert_eq(t.play(_move(20, 1, 1), true).size(), 1)


func test_undo_does_not_run_auto_moves() -> void:
	var game: Game = _game(Modes.KLONDIKE_1, {1: "9D", 6: "-4S 3H 2H AH", 3: "AC 2C", 4: "AS 2S", 5: "AD", 7: "10S", 8: "KD"})
	game.play(_move(8, 9, 1), false)  # the King to an empty column
	game.play(_move(1, 7, 1), true)  # four moves in one step
	assert_true(game.undo())
	assert_eq(game.move_count(), 1, "only the first step is left")
	assert_eq(game.board.size(2), 0, "the Ace was not moved up again by the undo")


func test_auto_moves_stop_at_a_win() -> void:
	var game: Game = _game(Modes.KLONDIKE_1, {
		2: "AH 2H 3H 4H 5H 6H 7H 8H 9H 10H JH QH", 3: "AC 2C 3C 4C 5C 6C 7C 8C 9C 10C JC QC KC",
		4: "AD 2D 3D 4D 5D 6D 7D 8D 9D 10D JD QD KD", 5: "AS 2S 3S 4S 5S 6S 7S 8S 9S 10S JS QS KS", 7: "KH"})
	# The last King is one step away: moving it to an empty column lets the auto-move finish it.
	var events: Array[Dictionary] = game.play(_move(7, 6, 1), true)
	assert_eq(events.size(), 2)
	assert_true(events[1]["won"])
	assert_true(game.is_won())


# Finish (RULES 12.2)


func _endgame() -> Game:
	return _game(Modes.KLONDIKE_1, {
		0: "-KH -QH -JH", 2: "AH 2H 3H 4H 5H 6H 7H 8H 9H 10H", 3: "AC 2C 3C 4C 5C 6C 7C 8C 9C 10C JC QC KC",
		4: "AD 2D 3D 4D 5D 6D 7D 8D 9D 10D JD QD KD", 5: "AS 2S 3S 4S 5S 6S 7S 8S 9S 10S JS QS KS"})


func test_finish_is_one_step_of_automatic_moves_ending_in_a_win() -> void:
	var game: Game = _endgame()
	assert_true(game.can_finish())
	var events: Array[Dictionary] = game.finish()
	assert_eq(events.size(), 6)
	for e: Dictionary in events:
		assert_true(e["auto"], "every move of a Finish is automatic")
	assert_true(events[5]["won"])
	assert_false(events[4]["won"])
	assert_true(game.is_won())
	assert_eq(game.step_count(), 1)
	assert_true(game.started)
	assert_eq(game.earned(), 30, "three cards reaching a foundation")
	assert_false(game.can_finish())
	assert_eq(game.finish().size(), 0)


func test_finish_is_never_undone() -> void:
	var game: Game = _endgame()
	game.finish()
	assert_false(game.can_undo())
	assert_false(game.undo())
	var board: Board = game.board.copy()
	game.restart()
	assert_true(game.board.equals(board), "restart after a win changes nothing")
	assert_eq(game.play(Move.make(0, 1, 1), true).size(), 0)
	game.pay_hint()
	assert_eq(game.paid, 0, "no hints after a win")


func test_finish_in_other_games() -> void:
	var s: Game = _game(Modes.SPIDER_1, {1: "KS QS JS 10S 9S 8S 7S 6S", 2: "5S 4S", 3: "3S 2S AS"})
	var done: PackedInt32Array = PackedInt32Array()
	for i: int in 7:
		for r: int in range(13, 0, -1):
			done.append(Card.make(3, r, i) | Card.UP)
	s.board.set_pile(11, done)
	assert_true(s.can_finish())
	var events: Array[Dictionary] = s.finish()
	assert_eq(events.size(), 2)
	assert_true(s.is_won())
	var f: Game = _game(Modes.FREECELL, {
		4: "AC 2C 3C 4C 5C 6C 7C 8C 9C", 5: "AD 2D 3D 4D 5D 6D 7D 8D 9D 10D JD QD KD",
		6: "AH 2H 3H 4H 5H 6H 7H 8H 9H 10H JH QH KH", 7: "AS 2S 3S 4S 5S 6S 7S 8S 9S 10S JS QS KS", 8: "KC QC JC", 0: "10C"})
	assert_true(f.can_finish())
	assert_eq(f.finish().size(), 4)
	assert_true(f.is_won())
	var t: Game = Game.create(Modes.TRIPEAKS, 1)
	assert_false(t.can_finish())
	assert_eq(t.finish().size(), 0)


# Undo and restart (RULES 8.2, 8.4)


func test_undo_counts_and_restores_the_board_exactly() -> void:
	var game: Game = Game.create(Modes.KLONDIKE_3, 4417)
	var start: Board = game.board.copy()
	assert_false(game.undo(), "nothing to undo")
	assert_eq(game.undos, 0)
	var rng: Pcg32 = Pcg32.new(3, 3)
	var boards: Array[Board] = [start.copy()]
	for i: int in 30:
		var moves: PackedInt32Array = Rules.legal_moves(game.board)
		game.play(Helper.pick(game.board, moves, rng, -1), true)
		boards.append(game.board.copy())
	var steps: int = game.step_count()
	for i: int in steps:
		assert_true(game.undo())
		assert_true(game.board.equals(boards[steps - 1 - i]), "undo %d" % i)
	assert_eq(game.undos, steps)
	assert_true(game.board.equals(start))
	assert_true(game.started, "a game stays started after its moves are undone (RULES 1.9)")
	assert_false(game.undo())
	assert_eq(game.undos, steps)


func test_restart_goes_back_to_the_deal_and_keeps_the_rest() -> void:
	var game: Game = Game.create(Modes.FREECELL, 77, "", 9)
	var rng: Pcg32 = Pcg32.new(8, 8)
	for i: int in 12:
		var moves: PackedInt32Array = Rules.legal_moves(game.board)
		game.play(Helper.pick(game.board, moves, rng, -1), true)
	game.undo()
	game.pay_hint()
	game.add_active_ms(900)
	var undos: int = game.undos
	var hints: int = game.hints
	game.restart()
	assert_true(game.board.equals(Deal.layout(Modes.FREECELL, 77)))
	assert_eq(game.move_count(), 0)
	assert_eq(game.step_count(), 0)
	assert_eq(game.earned(), 0)
	assert_eq(game.paid, 20, "hints paid stay paid (RULES 8.4.2)")
	assert_eq(game.hints, hints)
	assert_eq(game.undos, undos, "restart does not add to the undo count")
	assert_eq(game.active_ms, 900)
	assert_true(game.started)
	assert_eq(game.score(), 0)
	assert_false(game.can_undo())
	assert_eq(game.serial, 9)
	assert_eq(game.stock_streak(), 0)


func test_restart_with_debt_keeps_the_score_at_zero_until_it_is_earned_back() -> void:
	var game: Game = Game.create(Modes.TRIPEAKS, 1)
	var moves: PackedInt32Array = Rules.legal_moves(game.board)
	game.play(moves[moves.size() - 1], true)  # the JD play, 10 points
	assert_eq(game.score(), 10)
	game.pay_hint()
	game.restart()
	assert_eq(game.score(), 0)
	game.play(moves[moves.size() - 1], true)
	assert_eq(game.score(), 0, "10 earned again, 20 paid")


func test_the_stock_streak() -> void:
	var game: Game = _game(Modes.KLONDIKE_1, {0: "-AS -2S -3S -4S", 6: "9S", 7: "8H", 1: "KS"})
	assert_eq(game.stock_streak(), 0)
	game.play(_move(0, 1, 1), false)
	game.play(_move(0, 1, 1), false)
	assert_eq(game.stock_streak(), 2)
	game.play(_move(7, 6, 1), false)
	assert_eq(game.stock_streak(), 0)
	game.play(_move(0, 1, 1), false)
	assert_eq(game.stock_streak(), 1)
	game.undo()
	assert_eq(game.stock_streak(), 0, "undo shortens it")
	game.undo()
	assert_eq(game.stock_streak(), 2)
	assert_eq(Game.create(Modes.FREECELL, 1).stock_streak(), 0, "no stock")
	var spider: Game = Game.create(Modes.SPIDER_1, 1)
	spider.play(Move.make(0, 0, 10), false)
	assert_eq(spider.stock_streak(), 1, "a row deal is a stock action")


func test_the_history_ceiling() -> void:
	var game: Game = Game.create(Modes.KLONDIKE_1, 1)
	# A draw is always legal while the stock has cards, a recycle when it is empty.
	for i: int in Game.MAX_HISTORY_MOVES:
		var move: int = Rules.tap_move(game.board, 0, -1, -1)
		var events: Array[Dictionary] = game.play(move, false)
		if events.is_empty():
			fail("the history was refused too early, at move %d" % i)
			return
	assert_eq(game.move_count(), Game.MAX_HISTORY_MOVES)
	assert_eq(game.play(Rules.tap_move(game.board, 0, -1, -1), false).size(), 0, "full")
	assert_true(game.undo(), "undo still works when full")


# The round trip

func _round_trip(game: Game) -> Game:
	var text: String = JSON.stringify(game.to_data(), "", true)
	var json: JSON = JSON.new()
	assert_eq(json.parse(text), OK)
	return Game.from_data(json.data)


func test_a_loaded_game_is_the_same_game_at_every_step() -> void:
	for mode: StringName in Modes.ALL:
		var rng: Pcg32 = Pcg32.new(61, 5)
		var game: Game = Game.create(mode, 17, "", 3)
		for step: int in 80:
			var moves: PackedInt32Array = Rules.legal_moves(game.board)
			if moves.size() == 0 or game.is_won():
				break
			var roll: int = rng.below(12)
			if roll == 0:
				game.undo()
			elif roll == 1:
				game.pay_hint()
			elif roll == 2:
				game.add_active_ms(300)
			else:
				game.play(Helper.pick(game.board, moves, rng, -1), rng.below(2) == 0)
			var loaded: Game = _round_trip(game)
			assert_not_null(loaded, "%s step %d loads" % [mode, step])
			if loaded == null:
				return
			assert_eq(loaded.to_data(), game.to_data(), "%s step %d data" % [mode, step])
			assert_true(loaded.board.equals(game.board), "%s step %d board" % [mode, step])
			assert_eq(loaded.score(), game.score())
			assert_eq(loaded.earned(), game.earned())
			assert_eq(loaded.move_count(), game.move_count())
			assert_eq(loaded.step_count(), game.step_count())
			assert_eq(loaded.stock_streak(), game.stock_streak())
			assert_eq(loaded.started, game.started)
			assert_eq(loaded.steps_text(), game.steps_text())
		# The loaded game undoes exactly like the original.
		var copy: Game = _round_trip(game)
		while game.can_undo():
			assert_true(copy.can_undo())
			game.undo()
			copy.undo()
			assert_true(copy.board.equals(game.board), "%s undo after load" % mode)
			assert_eq(copy.score(), game.score())
		assert_false(copy.can_undo())


func test_a_loaded_game_keeps_playing_like_the_original() -> void:
	var game: Game = Game.create(Modes.KLONDIKE_1, 5)
	var rng: Pcg32 = Pcg32.new(2, 2)
	for i: int in 25:
		game.play(Helper.pick(game.board, Rules.legal_moves(game.board), rng, -1), true)
	var loaded: Game = _round_trip(game)
	for i: int in 25:
		var moves: PackedInt32Array = Rules.legal_moves(game.board)
		var move: int = Helper.pick(game.board, moves, rng, -1)
		game.play(move, true)
		loaded.play(move, true)
		assert_true(loaded.board.equals(game.board))
		assert_eq(loaded.score(), game.score())


func test_the_saved_shape() -> void:
	var game: Game = Game.create(Modes.KLONDIKE_3, 4417, "", 41)
	game.play(Move.make(0, 1, 3), false)
	game.pay_hint()
	game.add_active_ms(500)
	var d: Dictionary = game.to_data()
	var keys: Array = d.keys()
	keys.sort()
	assert_eq(keys, ["active_ms", "daily", "deal", "format", "hints", "mode", "paid", "serial", "started", "steps", "undos"])
	assert_eq(d["format"], 1)
	assert_eq(d["mode"], "klondike_3")
	assert_eq(typeof(d["mode"]), TYPE_STRING, "a String, never a StringName")
	assert_eq(d["steps"], ["013"])
	assert_eq(d["paid"], 20)
	assert_eq(d["hints"], 1)
	assert_eq(d["started"], true)
	assert_eq(d["serial"], 41)
	assert_ne(JsonFile.to_text(d), "", "plain ASCII")


# Tampered saves: from_data is all or nothing


func _good() -> Dictionary:
	var game: Game = Game.create(Modes.KLONDIKE_3, 4417, "2026-11-08", 5)
	var rng: Pcg32 = Pcg32.new(4, 4)
	for i: int in 14:
		game.play(Helper.pick(game.board, Rules.legal_moves(game.board), rng, -1), true)
	game.pay_hint()
	game.undo()
	var d: Dictionary = game.to_data()
	assert_not_null(Game.from_data(d), "the untouched data loads")
	return d


func _refused(d: Dictionary, what: String) -> void:
	# Through JSON, as a real file would arrive: whole numbers become floats.
	var json: JSON = JSON.new()
	assert_eq(json.parse(JSON.stringify(d)), OK)
	assert_null(Game.from_data(json.data), what)
	assert_null(Game.from_data(d), what + " (as built)")


func test_from_data_refuses_data_that_is_not_a_dictionary() -> void:
	for value: Variant in [null, 5, "text", [1, 2], true, 1.5, PackedInt32Array([1])]:
		assert_null(Game.from_data(value))


func test_from_data_refuses_missing_and_extra_keys() -> void:
	for key: String in Game.DATA_KEYS:
		var d: Dictionary = _good()
		d.erase(key)
		_refused(d, "missing " + key)
	var extra: Dictionary = _good()
	extra["bonus"] = 5
	_refused(extra, "an extra key")


func test_from_data_refuses_wrong_types() -> void:
	var wrong: Dictionary = {
		"format": ["1", true, null, [1]], "serial": ["5", true, null, 1.5], "mode": [5, null, ["klondike_1"], true],
		"deal": ["4417", true, null, 4417.5], "daily": [5, null, false, ["2026-11-08"]], "started": [1, "true", null, 0],
		"paid": ["0", true, null, 2.5], "hints": ["0", false, null, 0.5], "undos": ["1", true, null, 1.5],
		"active_ms": ["5", true, null, 1.5], "steps": ["013", null, 5, {"a": 1}],
	}
	for key: String in wrong:
		for value: Variant in wrong[key]:
			var d: Dictionary = _good()
			d[key] = value
			_refused(d, "%s = %s" % [key, str(value)])


func test_from_data_refuses_out_of_range_values() -> void:
	var cases: Array = [
		["format", 0], ["format", 2], ["format", -1], ["serial", -1], ["serial", 1000000000001], ["deal", 0], ["deal", 1000000],
		["deal", -4417], ["paid", -1], ["paid", 1000000001], ["hints", -1], ["hints", 1000001], ["undos", -1],
		["undos", 1000000000001], ["active_ms", -1], ["active_ms", 1000000000001], ["mode", "klondike"], ["mode", ""],
		["mode", "KLONDIKE_1"], ["daily", "2026-02-30"], ["daily", "1999-12-31"], ["daily", "2201-01-01"], ["daily", "today"],
		["daily", " "], ["serial", 1e30], ["paid", 1e30], ["deal", 1e30],
	]
	for case: Array in cases:
		var d: Dictionary = _good()
		d[case[0]] = case[1]
		_refused(d, "%s = %s" % [case[0], str(case[1])])


func test_from_data_refuses_nan_and_infinity() -> void:
	for key: String in ["serial", "deal", "paid", "hints", "undos", "active_ms"]:
		for value: float in [NAN, INF, -INF]:
			var d: Dictionary = _good()
			d[key] = value
			assert_null(Game.from_data(d), "%s = %s" % [key, str(value)])


func test_from_data_refuses_bad_steps() -> void:
	var good: Dictionary = _good()
	var steps: Array = good["steps"]
	assert_true(steps.size() >= 3)
	var cases: Array = [
		["", "an empty step"], ["0", "too short"], ["01", "too short"], ["0113", "not a multiple of three"],
		["01A", "a capital letter"], ["010", "a count of 0"], ["01 ", "a space"], ["\u00e9\u00e91", "non ASCII"],
		["zzz", "pile 35 does not exist"], ["063", "an illegal move"], ["7" + "7" + "1", "a pile to itself"],
	]
	for case: Array in cases:
		var d: Dictionary = good.duplicate(true)
		(d["steps"] as Array).append(case[0])
		_refused(d, "an extra step: " + case[1])
		var d2: Dictionary = good.duplicate(true)
		(d2["steps"] as Array)[1] = case[0]
		_refused(d2, "a replaced step: " + case[1])
	var not_strings: Dictionary = good.duplicate(true)
	(not_strings["steps"] as Array).append(5)
	_refused(not_strings, "a number as a step")
	var nested: Dictionary = good.duplicate(true)
	(nested["steps"] as Array).append(["013"])
	_refused(nested, "an array as a step")
	var null_step: Dictionary = good.duplicate(true)
	(null_step["steps"] as Array).append(null)
	_refused(null_step, "null as a step")


func test_from_data_refuses_a_move_that_is_not_legal_at_that_point() -> void:
	# Recycling the waste when the waste is empty, at the very start of a game.
	var d: Dictionary = Game.create(Modes.KLONDIKE_1, 1).to_data()
	d["steps"] = ["101"]
	d["started"] = true
	_refused(d, "a recycle with nothing to recycle")
	# A legal first step followed by one that is not legal after it.
	var game: Game = Game.create(Modes.KLONDIKE_1, 1)
	var first: int = Rules.tap_move(game.board, 0, -1, -1)
	d["steps"] = [Move.text(first), "101"]
	_refused(d, "a recycle with a card waiting in the stock")


func test_from_data_refuses_started_false_with_a_history() -> void:
	var d: Dictionary = _good()
	d["started"] = false
	_refused(d, "steps but not started")
	var undone: Game = Game.create(Modes.FREECELL, 4)
	undone.play(Rules.legal_moves(undone.board)[0], true)
	undone.undo()
	var data: Dictionary = undone.to_data()
	assert_eq(data["steps"], [])
	assert_eq(data["started"], true)
	assert_not_null(Game.from_data(data), "undone to the start: still started")
	data["started"] = false
	assert_null(Game.from_data(data), "undos above 0 need started")
	var fresh: Dictionary = Game.create(Modes.FREECELL, 4).to_data()
	assert_not_null(Game.from_data(fresh))
	fresh["started"] = true
	assert_not_null(Game.from_data(fresh), "started with no steps is allowed")


func test_from_data_refuses_a_won_board() -> void:
	var line: PackedInt32Array = Helper.find_win(Modes.KLONDIKE_1, 2)
	assert_true(line.size() > 0, "a winning walk exists for the test")
	var steps: Array = []
	for move: int in line:
		steps.append(Move.text(move))
	var d: Dictionary = {
		"format": 1, "serial": 0, "mode": "klondike_1", "deal": 2, "daily": "", "started": true,
		"paid": 0, "hints": 0, "undos": 0, "active_ms": 0, "steps": steps,
	}
	_refused(d, "a game that ends in a win")
	var one_short: Dictionary = d.duplicate(true)
	(one_short["steps"] as Array).pop_back()
	assert_not_null(Game.from_data(one_short), "one move before the win loads")
	# One step holding every move is the same game, so it is refused too.
	var single: Dictionary = d.duplicate(true)
	single["steps"] = [Move.line_text(line)]
	_refused(single, "the whole win as one step")
	# A move after the win.
	var after: Dictionary = d.duplicate(true)
	(after["steps"] as Array).append("011")
	_refused(after, "a move after the win")


## Draws and recycles are always legal in Klondike: the first count moves of that walk.
func _stock_walk(count: int) -> PackedInt32Array:
	var board: Board = Deal.layout(Modes.KLONDIKE_1, 1)
	var line: PackedInt32Array = PackedInt32Array()
	for i: int in count:
		var move: int = Rules.tap_move(board, 0, -1, -1)
		Rules.apply(board, move)
		line.append(move)
	return line


func _klondike_data(steps: Array) -> Dictionary:
	return {
		"format": 1, "serial": 0, "mode": "klondike_1", "deal": 1, "daily": "", "started": true,
		"paid": 0, "hints": 0, "undos": 0, "active_ms": 0, "steps": steps,
	}


func test_from_data_enforces_the_history_ceilings() -> void:
	assert_eq(Game.MAX_HISTORY_MOVES, 20000)
	assert_eq(Game.MAX_STEP_MOVES, 2000)
	# 20,000 moves in all is the most, in steps of at most 2,000.
	var line: PackedInt32Array = _stock_walk(Game.MAX_HISTORY_MOVES)
	var steps: Array = []
	for i: int in 10:
		steps.append(Move.line_text(line.slice(i * 2000, (i + 1) * 2000)))
	var loaded: Game = Game.from_data(_klondike_data(steps))
	assert_not_null(loaded, "exactly the ceiling loads")
	if loaded != null:
		assert_eq(loaded.move_count(), Game.MAX_HISTORY_MOVES)
		assert_eq(loaded.step_count(), 10)
	var over: Array = steps.duplicate()
	over.append("011")
	assert_null(Game.from_data(_klondike_data(over)), "one move over the history ceiling")


func test_a_step_of_exactly_the_step_ceiling_loads_and_one_more_does_not() -> void:
	var line: PackedInt32Array = _stock_walk(Game.MAX_STEP_MOVES + 1)
	var exact: String = Move.line_text(line.slice(0, Game.MAX_STEP_MOVES))
	assert_eq(exact.length(), 6000)
	var loaded: Game = Game.from_data(_klondike_data([exact]))
	assert_not_null(loaded, "one step of 2,000 moves")
	if loaded != null:
		assert_eq(loaded.step_count(), 1)
		assert_eq(loaded.move_count(), 2000)
		assert_true(loaded.undo(), "one undo takes the whole step")
		assert_eq(loaded.move_count(), 0)
	var one_more: String = Move.line_text(line)
	assert_eq(one_more.length(), 6003, "a step text over 6,000 characters")
	assert_null(Game.from_data(_klondike_data([one_more])), "2,001 moves in one step")
	assert_null(Game.from_data(_klondike_data(["011".repeat(100000)])), "far over, refused before it is parsed")
	assert_null(Game.from_data(_klondike_data(["011".repeat(2001)])), "2,001 moves, even though each is legal")


func test_from_data_refuses_too_many_steps_and_too_many_moves() -> void:
	var many: Array = []
	for i: int in Game.MAX_HISTORY_MOVES + 1:
		many.append("011")
	assert_null(Game.from_data(_klondike_data(many)), "20,001 steps")
	var line: PackedInt32Array = _stock_walk(Game.MAX_HISTORY_MOVES)
	var steps: Array = []
	for i: int in 20:
		steps.append(Move.line_text(line.slice(i * 1000, (i + 1) * 1000)))
	assert_not_null(Game.from_data(_klondike_data(steps)), "20 steps of 1,000")
	steps.append("011")
	assert_null(Game.from_data(_klondike_data(steps)), "one move more in all")


func test_can_finish_and_finish_agree_at_the_history_ceiling() -> void:
	var game: Game = Game.create(Modes.KLONDIKE_1, 1)
	game.board = Helper.make(Modes.KLONDIKE_1, {
		0: "-KH -QH -JH", 2: "AH 2H 3H 4H 5H 6H 7H 8H 9H 10H", 3: "AC 2C 3C 4C 5C 6C 7C 8C 9C 10C JC QC KC",
		4: "AD 2D 3D 4D 5D 6D 7D 8D 9D 10D JD QD KD", 5: "AS 2S 3S 4S 5S 6S 7S 8S 9S 10S JS QS KS"})
	assert_true(game.can_finish())
	# Cycle the stock until Finish is no longer offered. It must stop because of the ceiling.
	var guard: int = 0
	while game.can_finish() and guard < Game.MAX_HISTORY_MOVES + 50:
		game.play(Rules.tap_move(game.board, 0, -1, -1), false)
		guard += 1
	assert_false(game.can_finish())
	var needed: int = Rules.finish_line(game.board).size()
	assert_true(needed > 0, "the play itself would still work")
	assert_true(game.move_count() + needed > Game.MAX_HISTORY_MOVES, "so the ceiling is the reason")
	assert_eq(game.finish().size(), 0, "finish() refuses with can_finish() false")
	assert_false(game.is_won())


func test_a_full_history_refuses_play_but_not_undo() -> void:
	var game: Game = Game.create(Modes.KLONDIKE_1, 1)
	for move: int in _stock_walk(Game.MAX_HISTORY_MOVES):
		if game.play(move, false).is_empty():
			fail("refused too early")
			return
	assert_eq(game.move_count(), Game.MAX_HISTORY_MOVES)
	assert_eq(game.play(Rules.tap_move(game.board, 0, -1, -1), true).size(), 0)
	assert_false(game.can_finish())
	assert_true(game.undo())
	assert_eq(game.move_count(), Game.MAX_HISTORY_MOVES - 1)
	game.restart()
	assert_eq(game.move_count(), 0)


func test_finish_lines_stay_under_the_step_ceiling() -> void:
	# Along real winning walks in both draw modes, look at every position where no column card is
	# face down: a Finish offered there is one step, and it must fit under MAX_STEP_MOVES.
	var offered: int = 0
	var longest: int = 0
	for case: Array in [[Modes.KLONDIKE_1, 2], [Modes.KLONDIKE_1, 3], [Modes.KLONDIKE_3, 3], [Modes.KLONDIKE_3, 2]]:
		var mode: StringName = case[0]
		var line: PackedInt32Array = Helper.find_win(mode, case[1])
		if line.is_empty():
			continue
		var board: Board = Deal.layout(mode, case[1])
		for move: int in line:
			var finish: PackedInt32Array = Rules.finish_line(board)
			if finish.size() > 0:
				offered += 1
				longest = maxi(longest, finish.size())
				assert_true(finish.size() <= Game.MAX_STEP_MOVES, "%s deal %d" % [mode, case[1]])
				var play: Board = board.copy()
				for f: int in finish:
					assert_true(Rules.is_legal(play, f))
					Rules.apply(play, f)
				assert_true(Rules.is_won(play))
			Rules.apply(board, move)
	assert_true(offered > 0, "the walks offered a Finish at some position")
	assert_true(longest <= 400, "far below the cap: the longest line was %d" % longest)


func test_an_auto_move_cascade_stays_under_the_step_ceiling() -> void:
	var game: Game = Game.create(Modes.KLONDIKE_1, 1)
	game.board = Helper.make(Modes.KLONDIKE_1, {
		6: "KC QC JC 10C 9C 8C 7C 6C 5C 4C 3C 2C AC", 7: "KD QD JD 10D 9D 8D 7D 6D 5D 4D 3D 2D AD",
		8: "KH QH JH 10H 9H 8H 7H 6H 5H 4H 3H 2H AH", 9: "KS QS JS 10S 9S 8S 7S 6S 5S 4S 3S 2S AS"})
	var events: Array[Dictionary] = game.play(Move.make(6, 2, 1), true)
	assert_eq(events.size(), 52, "the player's move and 51 automatic ones")
	assert_true(events.size() <= 53)
	assert_true(game.is_won())
	assert_true(game.move_count() <= Game.MAX_STEP_MOVES)
	assert_eq(game.step_count(), 1)


func test_a_game_with_the_serial_ceiling_is_created_and_round_trips() -> void:
	var game: Game = Game.create(Modes.FREECELL, 9, "", Game.MAX_SERIAL)
	assert_not_null(game)
	game.play(Rules.legal_moves(game.board)[0], true)
	var loaded: Game = _round_trip(game)
	assert_not_null(loaded)
	assert_eq(loaded.serial, Game.MAX_SERIAL)
	assert_eq(loaded.to_data(), game.to_data())
	assert_null(Game.create(Modes.FREECELL, 9, "", Game.MAX_SERIAL + 1))


func test_from_data_never_changes_the_data_it_is_given() -> void:
	var d: Dictionary = _good()
	var copy: Dictionary = d.duplicate(true)
	Game.from_data(d)
	assert_eq(d, copy)
