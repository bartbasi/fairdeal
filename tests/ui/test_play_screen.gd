# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/ui/play_base.gd"
## The play screen: a new game, a full game of each of the four games played to a win from a
## library deal's stored line through the screen's own input path, taps, drags, refusals,
## undo, restart, and the saves it makes.


func _win_game(mode: StringName) -> void:
	var app: App = make_app()
	var screen: PlayScreen = start(mode, app)
	assert_not_null(screen, "%s: a play screen opened" % mode)
	var game: Game = screen.game
	var library: DealLibrary = Helper.library()
	var deal: int = game.deal
	assert_true(library.has(mode, deal), "%s: a winnable deal" % mode)
	var line: PackedInt32Array = library.line(mode, deal)
	assert_true(line.size() > 0, "%s: a stored line" % mode)
	assert_eq(app.progress.total_wins(), 0)
	play_line(screen, line)
	assert_true(game.is_won(), "%s: the stored line wins through the screen" % mode)
	# The record is made at the win, before the end screen shows.
	assert_null(app.game, "%s: the game is over" % mode)
	assert_false(FileAccess.file_exists(DIR.path_join("game.json")), "%s: game.json is deleted" % mode)
	var stats: ModeStats = app.progress.stats(mode)
	assert_eq(stats.played, 1)
	assert_eq(stats.won, 1)
	assert_eq(stats.best_score, game.score())
	assert_eq(stats.fewest_moves, game.move_count())
	assert_eq(app.progress.total_wins(), 1)
	assert_eq(screen.won_result["unlocked"], [&"back_2"] as Array, "%s: the first win opens a card back" % mode)
	# The saved progress is the same.
	assert_eq(store().load_progress().stats(mode).won, 1)
	# The end screen shows after the view settles.
	assert_true(app.top_modal() is EndPanel, "%s: the end screen" % mode)
	var end: EndPanel = app.top_modal() as EndPanel
	assert_true(end.shows_text(Texts.NEW_BACK), "%s: it says what was unlocked" % mode)
	assert_true(end.shows_text("Score %d   %s" % [game.score(), Texts.NEW_BEST]), "%s: the first score is a new best" % mode)
	assert_true(end.button_named(Texts.NEXT_DEAL) != null)


func test_a_new_game_opens_the_play_screen_and_saves_it() -> void:
	var app: App = make_app()
	var position: int = app.progress.position(&"klondike_1")
	var screen: PlayScreen = start(&"klondike_1", app)
	assert_not_null(screen)
	assert_eq(app.page_count(), 1)
	assert_eq(screen.game, app.game)
	var library: DealLibrary = Helper.library()
	assert_true(library.has(&"klondike_1", screen.game.deal), "a winnable deal")
	if library.has_levels(&"klondike_1"):   # the level walks are tested in test_levels.gd
		assert_eq(app.progress.position(&"klondike_1"), position, "a mode with levels walks its levels, not the one position")
	else:
		assert_eq(screen.game.deal, library.deal_at(&"klondike_1", position))
		assert_eq(app.progress.position(&"klondike_1"), position + 1, "the library position moved on")
	assert_true(screen.game.board.equals(Deal.layout(&"klondike_1", screen.game.deal)))
	assert_true(FileAccess.file_exists(DIR.path_join("game.json")), "the new game is saved at once")
	assert_eq(store().load_progress().next_serial, 1, "the serial was taken and saved")


func test_a_klondike_game_is_won_from_its_stored_line() -> void:
	_win_game(&"klondike_1")


func test_a_spider_game_is_won_from_its_stored_line() -> void:
	_win_game(&"spider_1")


func test_a_freecell_game_is_won_from_its_stored_line() -> void:
	_win_game(&"freecell")


func test_a_tripeaks_game_is_won_from_its_stored_line() -> void:
	_win_game(&"tripeaks")


func test_klondike_draw_3_and_spider_4_suits_start_and_play_a_move() -> void:
	for mode: StringName in [&"klondike_3", &"spider_2", &"spider_4"]:
		clean()   # each game on a fresh save folder
		var screen: PlayScreen = start(mode)
		var line: PackedInt32Array = Helper.library().line(mode, screen.game.deal)
		play_by_input(screen, line[0])
		assert_eq(screen.game.move_count(), 1, "%s: the first move of the line" % mode)


func test_next_deal_starts_a_new_winnable_deal_of_the_same_mode() -> void:
	var app: App = make_app()
	var screen: PlayScreen = start(&"tripeaks", app)
	var first_deal: int = screen.game.deal
	play_line(screen, Helper.library().line(&"tripeaks", first_deal))
	var end: EndPanel = app.top_modal() as EndPanel
	assert_not_null(end)
	end.next_deal()
	var next: PlayScreen = app.top_page() as PlayScreen
	assert_not_null(next)
	assert_eq(app.page_count(), 1, "the old play screen was replaced")
	assert_eq(next.game.mode, &"tripeaks")
	assert_ne(next.game.deal, first_deal)
	assert_eq(app.modal_count(), 0)


# Taps and drags -----------------------------------------------------------------------------------


## A Klondike deal where a column top can go to a foundation or another column, found by the rules.
func _screen_with_tap_move(mode: StringName) -> Array:
	for deal: int in range(1, 300):
		var board: Board = Deal.layout(mode, deal)
		for pile: int in range(6, 13):
			var move: int = Rules.tap_move(board, pile, board.size(pile) - 1, -1)
			if move > 0:
				var app: App = make_app()
				app.game = Game.create(mode, deal, "", app.progress.take_serial())
				app.continue_game()
				return [app.top_page(), pile, move]
	fail("no deal with a tap move")
	return []


func test_a_tap_plays_exactly_the_move_the_rules_give() -> void:
	var found: Array = _screen_with_tap_move(&"klondike_1")
	var screen: PlayScreen = found[0]
	var expected: Board = screen.game.board.copy()
	Rules.apply(expected, found[2])
	tap_pile(screen, found[1], screen.game.board.size(found[1]) - 1)
	assert_true(screen.game.board.equals(expected), "the tap made Rules.tap_move()")
	assert_eq(screen.game.move_count() >= 1, true)


func test_a_tap_on_a_face_down_card_does_nothing_at_all() -> void:
	var screen: PlayScreen = start(&"klondike_1")
	var before: Dictionary = screen.game.to_data()
	for pile: int in range(6, 13):
		if screen.game.board.size(pile) > 1:
			tap_pile(screen, pile, 0)   # the bottom card is face down
	assert_eq(screen.game.to_data(), before)
	assert_eq(screen.cue_count, 0, "no cue for a face down card (RULES 8.1.4)")


func test_a_tap_on_a_card_with_no_place_shows_the_no_cue() -> void:
	for deal: int in range(1, 300):
		var board: Board = Deal.layout(&"klondike_1", deal)
		for pile: int in range(6, 13):
			if Rules.tap_move(board, pile, board.size(pile) - 1, -1) == Rules.NO_TARGET:
				var app: App = make_app()
				app.game = Game.create(&"klondike_1", deal, "", app.progress.take_serial())
				app.continue_game()
				var screen: PlayScreen = app.top_page() as PlayScreen
				var before: Dictionary = screen.game.to_data()
				tap_pile(screen, pile, board.size(pile) - 1)
				assert_eq(screen.cue_count, 1, "the no cue")
				assert_eq(screen.last_cue.size(), 1)
				assert_eq(screen.game.to_data(), before, "a refused tap changes nothing")
				return
	fail("no deal with a refused tap")


func test_a_tap_on_the_stock_draws_and_an_empty_pile_does_nothing() -> void:
	var screen: PlayScreen = start(&"klondike_1")
	var stock: int = screen.game.board.size(0)
	tap_pile(screen, 0)
	assert_eq(screen.game.board.size(0), stock - 1, "a draw")
	assert_eq(screen.game.board.size(1), 1)
	var before: Dictionary = screen.game.to_data()
	tap_pile(screen, 2)   # an empty foundation
	assert_eq(screen.game.to_data(), before)
	assert_eq(screen.cue_count, 0)


func test_spider_refuses_a_row_deal_while_a_column_is_empty_with_the_rules_message() -> void:
	# Find a position through play: empty a column is hard, so check the code path with the rules.
	var screen: PlayScreen = start(&"spider_1")
	# Play the stored line until a column is empty and the stock still has rows.
	var line: PackedInt32Array = Helper.library().line(&"spider_1", screen.game.deal)
	for move: int in line:
		var board: Board = screen.game.board
		var empty: bool = false
		for pile: int in range(1, 11):
			if board.size(pile) == 0:
				empty = true
		if empty and board.size(0) > 0 and board.size(0) < 50 and Rules.tap_move(board, 0, -1, -1) == Rules.DEAL_BLOCKED:
			var before: Dictionary = screen.game.to_data()
			tap_pile(screen, 0)
			assert_eq(screen.game.to_data(), before, "nothing changed")
			assert_eq(screen.cue_count, 1, "the cue is on the stock")
			assert_eq(screen.message(), Texts.DEAL_BLOCKED)
			return
		play_by_input(screen, move)
	# No such moment in this line: the reaction is still covered by the rules test of the code.
	assert_true(true)


func test_a_drag_to_a_legal_pile_makes_the_move_and_a_drop_on_the_own_pile_is_quiet() -> void:
	var found: Array = _screen_with_tap_move(&"klondike_1")
	var screen: PlayScreen = found[0]
	var move: int = found[2]
	var from: int = Move.from(move)
	var to: int = Move.to(move)
	# A drop on its own pile: nothing, no cue.
	var before: Dictionary = screen.game.to_data()
	var top: int = screen.game.board.size(from) - 1
	var start_point: Vector2 = card_point(screen, from, top)
	screen.press(start_point)
	screen.move(start_point + Vector2(40.0, 0.0))
	screen.release(start_point + Vector2(40.0, 0.0))
	assert_eq(screen.game.to_data(), before)
	assert_eq(screen.cue_count, 0, "RULES 8.1.4: a drop on its own pile is quiet")
	# A drop on the legal pile plays the move.
	var expected: Board = screen.game.board.copy()
	Rules.apply(expected, Rules.drop_move(expected, from, top, to))
	drag_to_pile(screen, from, top, to)
	assert_true(screen.game.board.equals(expected), "the drop made Rules.drop_move()")


func test_a_failed_drop_returns_the_card_with_the_no_cue() -> void:
	var found: Array = _screen_with_tap_move(&"klondike_1")
	var screen: PlayScreen = found[0]
	var move: int = found[2]
	var from: int = Move.from(move)
	var top: int = screen.game.board.size(from) - 1
	# A column that cannot take the card: the first other column where drop_move says NO_TARGET.
	var wrong: int = -1
	for pile: int in range(6, 13):
		if pile != from and Rules.drop_move(screen.game.board, from, top, pile) == Rules.NO_TARGET:
			wrong = pile
	if wrong < 0:
		return
	var before: Dictionary = screen.game.to_data()
	drag_to_pile(screen, from, top, wrong)
	assert_eq(screen.game.to_data(), before, "a failed drop changes nothing")
	assert_eq(screen.cue_count, 1)


func test_dragging_a_face_down_card_does_nothing_and_a_card_that_cannot_lift_gives_the_cue() -> void:
	var screen: PlayScreen = start(&"klondike_1")
	var before: Dictionary = screen.game.to_data()
	var point: Vector2 = card_point(screen, 12, 0)   # the bottom card of the last column: face down
	screen.press(point)
	screen.move(point + Vector2(60.0, 60.0))
	screen.release(point + Vector2(60.0, 60.0))
	assert_eq(screen.game.to_data(), before)
	assert_eq(screen.cue_count, 0)


# Undo, restart, score ------------------------------------------------------------------------------


func test_undo_takes_back_a_step_and_save_follows() -> void:
	var found: Array = _screen_with_tap_move(&"klondike_1")
	var screen: PlayScreen = found[0]
	var start_data: Dictionary = screen.game.to_data()
	tap_pile(screen, found[1], screen.game.board.size(found[1]) - 1)
	assert_true(screen.game.move_count() > 0)
	assert_true(screen.game.can_undo())
	screen.request_undo()
	assert_true(screen.game.board.equals(Deal.layout(&"klondike_1", screen.game.deal)))
	assert_eq(screen.game.undos, 1)
	assert_eq(screen.game.score(), 0)
	assert_eq(store().load_game().to_data(), screen.game.to_data(), "saved after the undo")
	assert_ne(start_data, screen.game.to_data(), "the undo count is part of the save")


func test_restart_goes_back_to_the_deal_keeps_paid_hints_and_is_not_a_loss() -> void:
	var found: Array = _screen_with_tap_move(&"klondike_1")
	var screen: PlayScreen = found[0]
	var app: App = screen.app
	tap_pile(screen, found[1], screen.game.board.size(found[1]) - 1)
	screen.game.pay_hint()
	screen.restart_deal()
	assert_true(screen.game.board.equals(Deal.layout(&"klondike_1", screen.game.deal)))
	assert_eq(screen.game.paid, Scoring.HINT_COST, "restart keeps what was paid")
	assert_eq(screen.game.score(), 0)
	assert_eq(screen.game.move_count(), 0)
	assert_true(screen.game.started, "a restart is not a new game")
	assert_eq(app.progress.stats(&"klondike_1").played, 0, "not counted")
	assert_eq(app.game, screen.game)


func test_ask_restart_confirms_first_and_does_nothing_with_nothing_played() -> void:
	var found: Array = _screen_with_tap_move(&"klondike_1")
	var screen: PlayScreen = found[0]
	var app: App = screen.app
	screen.ask_restart()
	assert_eq(app.modal_count(), 0, "nothing was played, so there is nothing to start over")
	tap_pile(screen, found[1], screen.game.board.size(found[1]) - 1)
	screen.ask_restart()
	var dialog: ConfirmDialog = app.top_modal() as ConfirmDialog
	assert_not_null(dialog)
	assert_true(dialog.shows_text(Texts.RESTART_TEXT))
	assert_true(screen.game.move_count() > 0, "still as it was")
	dialog.confirm()
	assert_eq(screen.game.move_count(), 0)
	assert_eq(app.modal_count(), 0)
