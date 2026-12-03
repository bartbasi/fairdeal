# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/ui/play_base.gd"
## The flows around a game: hints and checks (ARCH 5.3) with stub results and with the worker
## thread, leaving a game as a loss, the daily deal, saving and resuming, folding mid-drag,
## the left-handed layout, the back button, Finish, the no moves panel and a full history.


## An App with two plain pages under the game, as the front door and game choice are in play.
func _app_with_pages() -> App:
	var app: App = make_app()
	app.push_page(Control.new())
	app.push_page(Control.new())
	return app


func _result(outcome: int, line: PackedInt32Array = PackedInt32Array()) -> SolveResult:
	var result: SolveResult = SolveResult.new()
	result.outcome = outcome
	result.line = line
	return result


## A Klondike position where a tap on a column card would pick a different move than the one given:
## returns [screen, the other move].
func _screen_where_a_hint_differs() -> Array:
	for deal: int in range(1, 400):
		var board: Board = Deal.layout(&"klondike_1", deal)
		for move: int in Rules.legal_moves(board):
			var from: int = Move.from(move)
			if from < 6 or Move.count(move) != 1:
				continue
			var top: int = board.size(from) - 1
			if Rules.tap_move(board, from, top, -1) != move:
				var app: App = make_app()
				app.game = Game.create(&"klondike_1", deal, "", app.progress.take_serial())
				app.continue_game()
				return [app.top_page(), move]
	fail("no position where the hint differs from the tap")
	return []


# Hints ---------------------------------------------------------------------------------------------


func test_a_hint_that_finds_a_win_shows_its_first_move_and_costs_20_points() -> void:
	var screen: PlayScreen = start(&"klondike_1")
	var line: PackedInt32Array = Helper.library().line(&"klondike_1", screen.game.deal)
	screen.apply_solve_result(&"hint", _result(SolveResult.WIN, line))
	assert_eq(screen.hint_move, line[0])
	assert_eq(screen.game.paid, Scoring.HINT_COST)
	assert_eq(screen.game.hints, 1)
	assert_eq(store().load_game().paid, Scoring.HINT_COST, "saved after a paid hint")
	# A second hint while the highlight shows does nothing and costs nothing (RULES 10.1.3).
	screen.request_hint()
	assert_false(screen.task_running())
	assert_eq(screen.game.paid, Scoring.HINT_COST)
	assert_eq(screen.game.score(), 0, "the score never goes below zero")


func test_a_hint_that_proves_no_win_says_so_and_still_costs() -> void:
	var screen: PlayScreen = start(&"klondike_1")
	screen.apply_solve_result(&"hint", _result(SolveResult.NO_WIN))
	assert_eq(screen.message(), Texts.NO_WAY)
	assert_eq(screen.game.paid, Scoring.HINT_COST)
	assert_eq(screen.hint_move, -1, "nothing is highlighted")


func test_a_hint_with_an_unknown_answer_uses_the_fallback() -> void:
	var screen: PlayScreen = start(&"klondike_1")
	var expected: int = Hints.fallback(screen.game)
	assert_true(expected > 0, "the fallback has a move on a new deal")
	screen.apply_solve_result(&"hint", _result(SolveResult.UNKNOWN))
	assert_eq(screen.hint_move, expected)
	assert_eq(screen.game.paid, Scoring.HINT_COST)


func test_the_hint_clears_on_any_move_undo_and_a_tap_elsewhere() -> void:
	var screen: PlayScreen = start(&"klondike_1")
	screen.apply_solve_result(&"hint", _result(SolveResult.UNKNOWN))
	assert_true(screen.hint_move > 0)
	tap_point(screen, Vector2(5.0, screen.layout.columns.end.y - 5.0))   # nowhere
	assert_eq(screen.hint_move, -1, "a tap elsewhere clears it (RULES 10.1.2)")
	screen.apply_solve_result(&"hint", _result(SolveResult.UNKNOWN))
	tap_pile(screen, 0)   # a draw
	assert_eq(screen.hint_move, -1, "a move clears it")
	screen.apply_solve_result(&"hint", _result(SolveResult.UNKNOWN))
	screen.request_undo()
	assert_eq(screen.hint_move, -1, "undo clears it")


func test_a_tap_on_the_hinted_card_makes_the_hinted_move() -> void:
	var found: Array = _screen_where_a_hint_differs()
	var screen: PlayScreen = found[0]
	var move: int = found[1]
	screen.apply_solve_result(&"hint", _result(SolveResult.WIN, PackedInt32Array([move])))
	assert_eq(screen.hint_move, move)
	var expected: Board = screen.game.board.copy()
	Rules.apply(expected, move)
	var from: int = Move.from(move)
	tap_pile(screen, from, screen.game.board.size(from) - 1)
	assert_true(screen.game.board.equals(expected), "RULES 13.1.6: the hinted move, not the usual one")


func test_a_hint_shows_again_after_a_resize() -> void:
	var screen: PlayScreen = start(&"klondike_1")
	screen.apply_solve_result(&"hint", _result(SolveResult.UNKNOWN))
	var move: int = screen.hint_move
	screen.apply_layout(Helper.INNER_VIEWPORT, Helper.INNER_SAFE)
	assert_eq(screen.hint_move, move, "the hint stays through a fold")


# Checks --------------------------------------------------------------------------------------------


func test_the_check_pays_for_yes_and_no_and_never_for_not_sure() -> void:
	var screen: PlayScreen = start(&"freecell")
	var board: Board = screen.game.board.copy()
	screen.apply_solve_result(&"check", _result(SolveResult.UNKNOWN))
	assert_eq(screen.message(), Texts.CHECK_UNSURE)
	assert_eq(screen.game.paid, 0, "not sure is free (RULES 11.3)")
	screen.apply_solve_result(&"check", _result(SolveResult.WIN))
	assert_eq(screen.message(), Texts.CHECK_YES)
	assert_eq(screen.game.paid, Scoring.CHECK_COST)
	screen.apply_solve_result(&"check", _result(SolveResult.NO_WIN))
	assert_eq(screen.message(), Texts.CHECK_NO)
	assert_eq(screen.game.paid, 2 * Scoring.CHECK_COST)
	assert_eq(screen.game.hints, 2, "a paid check counts as a hint (RULES 11.5)")
	assert_true(screen.game.board.equals(board), "the check never changes the board")


func _wait_for(screen: PlayScreen) -> void:
	var waited: int = 0
	while not screen.task_done() and waited < 8000:
		OS.delay_msec(5)
		waited += 5
	assert_true(screen.task_done(), "the worker answered in time")
	screen.poll_task()


func test_a_hint_and_a_check_run_on_the_worker_thread() -> void:
	var screen: PlayScreen = start(&"tripeaks")
	var before: Dictionary = screen.game.to_data()
	screen.request_hint()
	assert_true(screen.task_running())
	assert_true(screen.hud.hint_button.disabled, "a hint being found cannot be tapped again")
	_wait_for(screen)
	assert_false(screen.task_running())
	assert_true(screen.hint_move > 0 or screen.message() != "", "a hint or a message")
	assert_eq(screen.game.paid, Scoring.HINT_COST, "a winnable deal always gives a paid answer")
	assert_eq(screen.game.board.equals(Deal.layout(&"tripeaks", screen.game.deal)), true)
	assert_ne(screen.game.to_data(), before, "only the payment changed")
	screen.request_check()
	assert_true(screen.task_running())
	_wait_for(screen)
	assert_eq(screen.message(), Texts.CHECK_YES, "a TriPeaks deal of the library is checked in time")
	assert_eq(screen.game.paid, 2 * Scoring.CHECK_COST)


func test_a_move_cancels_a_running_hint_and_nothing_is_paid() -> void:
	var screen: PlayScreen = start(&"spider_4")
	screen.request_hint()
	assert_true(screen.task_running())
	tap_pile(screen, 0)   # a row deal
	assert_false(screen.task_running(), "the board changed: the task is cancelled")
	OS.delay_msec(100)
	screen.tick(0.1)
	assert_eq(screen.game.paid, 0)
	assert_eq(screen.hint_move, -1)


func test_leaving_the_app_cancels_a_running_solve_and_finishes_it() -> void:
	var app: App = make_app()
	var screen: PlayScreen = start(&"spider_4", app)
	screen.request_check()
	assert_true(screen.task_running())
	app.leave_app()
	assert_false(screen.task_running(), "cancelled and finished")
	assert_eq(screen.game.paid, 0)


func test_a_solve_is_finished_before_the_screen_is_freed() -> void:
	var app: App = _app_with_pages()
	var screen: PlayScreen = start(&"spider_4", app)
	screen.request_check()
	app.pop_page()   # the play screen goes
	assert_eq(app.page_count(), 2)
	assert_false(screen.task_running(), "its task was finished with it")


# Leaving a game ------------------------------------------------------------------------------------


func test_leaving_a_started_game_asks_first_and_counts_a_loss() -> void:
	var app: App = _app_with_pages()
	var screen: PlayScreen = start(&"klondike_1", app)
	tap_pile(screen, 0)
	assert_true(screen.game.started)
	var played_mode: StringName = screen.game.mode
	screen.ask_end_game()
	var dialog: ConfirmDialog = app.top_modal() as ConfirmDialog
	assert_not_null(dialog)
	assert_true(dialog.shows_text(Texts.END_TITLE))
	assert_true(dialog.shows_text(Texts.END_TEXT))
	assert_eq(Texts.END_TEXT, "It will count as not won.")
	assert_not_null(dialog.button_named(Texts.END_BUTTON))
	assert_not_null(dialog.button_named(Texts.KEEP_BUTTON))
	assert_eq(app.progress.stats(played_mode).played, 0, "nothing is counted before the confirm")
	dialog.close()   # keep playing
	assert_not_null(app.game)
	assert_eq(app.progress.stats(played_mode).played, 0)
	screen.ask_end_game()
	(app.top_modal() as ConfirmDialog).confirm()
	assert_eq(app.progress.stats(played_mode).played, 1, "a loss")
	assert_eq(app.progress.stats(played_mode).won, 0)
	assert_null(app.game)
	assert_false(FileAccess.file_exists(DIR.path_join("game.json")))
	assert_eq(store().load_progress().stats(played_mode).played, 1)
	assert_eq(app.page_count(), 3, "the play screen stays under the end screen")
	var ended: EndPanel = app.top_modal() as EndPanel
	assert_not_null(ended, "End game opens the end screen (RULES 14.1.7)")
	assert_true(ended.shows_text(Texts.GAME_ENDED))
	assert_false(ended.shows_text(Texts.YOU_WON))
	assert_not_null(ended.button_named(Texts.NEXT_DEAL))
	assert_not_null(ended.button_named(Texts.PLAY_AGAIN))
	assert_not_null(ended.button_named(Texts.SHOW_ME_HOW))
	assert_not_null(ended.button_named(Texts.CHOOSE_GAME))
	ended.choose_game()
	assert_eq(app.page_count(), 2, "back on the game choice")
	assert_eq(app.modal_count(), 0)


func test_a_game_never_started_ends_without_a_confirm_and_is_not_counted() -> void:
	var app: App = _app_with_pages()
	var screen: PlayScreen = start(&"freecell", app)
	assert_false(screen.game.started)
	screen.ask_end_game()
	assert_true(app.top_modal() is EndPanel, "no confirm, and the end screen shows (RULES 14.1.7)")
	assert_eq(app.modal_count(), 1)
	assert_eq(app.progress.stats(&"freecell").played, 0, "not counted (RULES 14.1.4)")
	assert_null(app.game)
	assert_eq(app.page_count(), 3)


func test_a_new_deal_over_a_started_game_asks_then_starts_it_and_counts_the_old_one_lost() -> void:
	var app: App = make_app()
	var screen: PlayScreen = start(&"klondike_1", app)
	tap_pile(screen, 0)
	var old_serial: int = screen.game.serial
	app.request_winnable(&"freecell")
	assert_true(app.top_modal() is ConfirmDialog)
	assert_eq(app.game.mode, &"klondike_1", "still the old game")
	(app.top_modal() as ConfirmDialog).close()
	assert_eq(app.game.serial, old_serial)
	app.request_winnable(&"freecell")
	(app.top_modal() as ConfirmDialog).confirm()
	assert_eq(app.progress.stats(&"klondike_1").played, 1)
	assert_eq(app.game.mode, &"freecell")
	assert_true(app.game.serial > old_serial)
	assert_true(app.top_page() is PlayScreen)
	assert_eq(app.page_count(), 1)


func test_the_main_menu_keeps_the_game() -> void:
	var app: App = _app_with_pages()
	var screen: PlayScreen = start(&"klondike_1", app)
	tap_pile(screen, 0)
	screen.leave_to_menu()
	assert_eq(app.page_count(), 1, "the front door")
	assert_not_null(app.game, "RULES 14.1.5: going to the front door never ends a game")
	assert_true(FileAccess.file_exists(DIR.path_join("game.json")))
	assert_eq(app.progress.stats(&"klondike_1").played, 0)


# Daily deal ----------------------------------------------------------------------------------------


func test_a_daily_deal_is_the_days_library_deal_and_a_win_records_it() -> void:
	var app: App = make_app()
	app.request_daily(&"freecell")
	var screen: PlayScreen = app.top_page() as PlayScreen
	assert_eq(screen.game.daily, TODAY)
	assert_eq(screen.game.deal, Helper.library().daily_deal(&"freecell", TODAY))
	play_line(screen, Helper.library().line(&"freecell", screen.game.deal))
	assert_true(screen.game.is_won())
	var result: Dictionary = app.progress.daily.result(TODAY, &"freecell")
	assert_eq(result["state"], "won")
	assert_eq(result["score"], screen.game.score())
	assert_eq(app.progress.daily.shown_streak(TODAY), 1)
	var end: EndPanel = app.top_modal() as EndPanel
	assert_true(end.shows_text("Daily streak: 1"))


# Saving and resuming -----------------------------------------------------------------------------


func test_a_game_is_saved_after_every_step_and_resumes_exactly_after_a_kill() -> void:
	var app: App = make_app()
	var screen: PlayScreen = start(&"spider_2", app)
	var line: PackedInt32Array = Helper.library().line(&"spider_2", screen.game.deal)
	for i: int in 12:
		play_by_input(screen, line[i])
	screen.request_undo()
	screen.apply_solve_result(&"hint", _result(SolveResult.UNKNOWN))
	screen.game.add_active_ms(777)
	# No leave_app(): the app was killed. Every step was saved as it was made.
	var second: App = make_app()
	assert_true(second.has_game(), "a Continue card")
	assert_eq(second.game.mode, &"spider_2")
	assert_eq(second.game.to_data()["steps"], screen.game.to_data()["steps"], "the same history")
	assert_eq(second.game.undos, 1)
	assert_eq(second.game.paid, screen.game.paid)
	assert_true(second.game.board.equals(screen.game.board))
	second.continue_game()
	var resumed: PlayScreen = second.top_page() as PlayScreen
	assert_not_null(resumed)
	assert_true(resumed.game.board.equals(screen.game.board), "the exact position")
	assert_eq(resumed.layout.placements(resumed.game.board).size(), Helper.card_total(resumed.game.board), "every card placed")
	# No deal animation for a resumed game: every card is already home.
	assert_false(resumed.view.is_busy())


func test_leaving_the_app_saves_the_latest_active_time_and_stops_the_clock() -> void:
	var app: App = make_app()
	var screen: PlayScreen = start(&"klondike_1", app)
	tap_pile(screen, 0)
	screen.tick(0.2)
	screen.tick(0.2)
	assert_true(screen.game.active_ms >= 400 - 1, "the timer counts while the screen shows")
	app.leave_app()
	var saved: int = store().load_game().active_ms
	assert_eq(saved, screen.game.active_ms, "saved with the latest time")
	screen.tick(1.0)
	assert_eq(screen.game.active_ms, saved, "the clock is stopped while the app is away")
	screen.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	screen.tick(0.2)
	assert_true(screen.game.active_ms > saved)


func test_the_clock_stops_while_pause_is_open_and_before_the_first_move() -> void:
	var app: App = make_app()
	var screen: PlayScreen = start(&"klondike_1", app)
	screen.tick(0.2)
	assert_eq(screen.game.active_ms, 0, "starts at the first move (RULES 14.3.2)")
	tap_pile(screen, 0)
	screen.open_pause()
	assert_true(app.top_modal() is PausePanel)
	screen.tick(0.2)
	assert_eq(screen.game.active_ms, 0, "Pause is open")
	app.close_all_modals()
	screen.tick(1.0)
	assert_eq(screen.game.active_ms, 250, "a frame counts for at most 250 ms")


# Folding and sides ---------------------------------------------------------------------------------


func test_a_fold_mid_drag_keeps_the_game_and_places_every_card() -> void:
	var screen: PlayScreen = start(&"spider_4")
	var line: PackedInt32Array = Helper.library().line(&"spider_4", screen.game.deal)
	play_by_input(screen, line[0])
	screen.apply_solve_result(&"hint", _result(SolveResult.UNKNOWN))
	var data: Dictionary = screen.game.to_data()
	var hint: int = screen.hint_move
	for size_pair: Array in [[Helper.INNER_VIEWPORT, Helper.INNER_SAFE], [Helper.COVER_VIEWPORT, Helper.COVER_SAFE], [Helper.INNER_VIEWPORT, Helper.INNER_SAFE], [Helper.COVER_VIEWPORT, Helper.COVER_SAFE]]:
		# A finger is down and dragging a card when the phone folds.
		var board: Board = screen.game.board
		var pile: int = 1
		for p: int in range(1, 11):
			if board.size(p) > 0 and Rules.can_lift(board, p, board.size(p) - 1) == Rules.OK:
				pile = p
				break
		var point: Vector2 = card_point(screen, pile, board.size(pile) - 1)
		screen.press(point)
		screen.move(point + Vector2(60.0, 60.0))
		screen.apply_layout(size_pair[0], size_pair[1])
		assert_eq(screen.game.to_data(), data, "the fold changed nothing in the game")
		screen.release(point + Vector2(60.0, 60.0))   # the finger lifts after the fold
		assert_eq(screen.game.to_data(), data, "a drag cut short by the fold makes no move")
		assert_eq(screen.layout.landscape, size_pair[0] == Helper.INNER_VIEWPORT)
		var placements: Dictionary = screen.layout.placements(screen.game.board)
		assert_eq(screen.view.card_count(), placements.size(), "every card is placed")
		for uid: int in placements:
			assert_eq(screen.view.card_rect(uid), placements[uid]["rect"], "card %d is home" % uid)
		assert_eq(screen.hint_move, hint, "the hint stays")


func test_left_handed_mirrors_the_table_and_the_controls() -> void:
	var app: App = make_app()
	var screen: PlayScreen = start(&"klondike_1", app)
	var stock_x: float = screen.layout.pile_rects[0].position.x
	var menu_x: float = screen.hud.menu_button.position.x
	var undo_x: float = screen.hud.undo_button.position.x
	var changed: Settings = app.settings.copy()
	changed.left_handed = true
	app.apply_settings(changed)
	assert_true(screen.layout.left_handed)
	assert_true(screen.layout.pile_rects[0].position.x > stock_x, "the stock moved to the right")
	assert_true(screen.hud.menu_button.position.x > menu_x, "the menu button moved to the right")
	assert_true(screen.hud.undo_button.position.x >= undo_x)
	assert_eq(screen.layout.pile_rects[6].position.x < screen.layout.pile_rects[12].position.x, true, "columns keep their order")
	# Folding with it on keeps it.
	screen.apply_layout(Helper.INNER_VIEWPORT, Helper.INNER_SAFE)
	assert_true(screen.layout.left_handed and screen.layout.landscape)
	assert_true(screen.hud.menu_button.position.x > Helper.INNER_VIEWPORT.x / 2.0, "the side column is on the right")


func test_a_card_size_change_builds_a_new_layout_and_leaves_the_game_alone() -> void:
	var app: App = make_app()
	var screen: PlayScreen = start(&"spider_1", app)
	var data: Dictionary = screen.game.to_data()
	var changed: Settings = app.settings.copy()
	changed.card_size = &"large"
	app.apply_settings(changed)
	assert_eq(screen.layout.strip, 110.0)
	assert_eq(screen.game.to_data(), data)
	changed = app.settings.copy()
	changed.style = &"classic"
	app.apply_settings(changed)
	assert_eq(screen.game.to_data(), data, "a style switch never touches the game")


# The back button -----------------------------------------------------------------------------------


func test_back_opens_pause_then_closes_it_and_resume_closes_it() -> void:
	var app: App = _app_with_pages()
	var screen: PlayScreen = start(&"klondike_1", app)
	assert_eq(app.handle_back(), &"modal")
	var pause: PausePanel = app.top_modal() as PausePanel
	assert_not_null(pause, "back opens Pause")
	assert_eq(app.page_count(), 3, "still on the play screen")
	assert_eq(app.handle_back(), &"modal")
	assert_eq(app.modal_count(), 0, "back closes Pause")
	app.handle_back()
	(app.top_modal() as PausePanel).button_named(Texts.RESUME).tapped.emit()
	assert_eq(app.modal_count(), 0, "Resume closes Pause")
	assert_eq(app.top_page(), screen)


func test_pause_has_resume_restart_end_game_main_menu_and_a_quiet_coffee_row() -> void:
	var app: App = make_app()
	var screen: PlayScreen = start(&"klondike_1", app)
	screen.open_pause()
	var pause: PausePanel = app.top_modal() as PausePanel
	for text: String in [Texts.RESUME, Texts.RESTART_DEAL, Texts.END_BUTTON, Texts.MAIN_MENU]:
		assert_not_null(pause.button_named(text), text)
	assert_not_null(pause.coffee_button)
	assert_eq(pause.coffee_button.theme_type_variation, UiTheme.QUIET_BUTTON)
	var before: Dictionary = screen.game.to_data()
	pause.coffee_button.tapped.emit()
	assert_eq(opened, [Links.COFFEE_URL] as Array[String])
	assert_eq(screen.game.to_data(), before, "the coffee row never changes the game")
	assert_true(app.top_modal() == pause, "and never closes or opens anything")
	screen.open_pause()
	assert_eq(app.modal_count(), 1, "Pause does not open twice")


func test_back_on_the_end_screen_goes_to_the_game_choice() -> void:
	var app: App = _app_with_pages()
	var screen: PlayScreen = start(&"tripeaks", app)
	play_line(screen, Helper.library().line(&"tripeaks", screen.game.deal))
	assert_true(app.top_modal() is EndPanel)
	assert_eq(app.handle_back(), &"modal")
	assert_eq(app.modal_count(), 0)
	assert_eq(app.page_count(), 2, "the play screen is gone")


# Finish, no moves, full history ------------------------------------------------------------------


func test_finish_shows_when_the_rules_offer_it_and_one_tap_wins() -> void:
	var screen: PlayScreen = start(&"freecell")
	var line: PackedInt32Array = Helper.library().line(&"freecell", screen.game.deal)
	var offered: bool = false
	for move: int in line:
		assert_eq(screen.hud.finish_button.visible, screen.game.can_finish(), "the button follows the rules")
		if screen.game.can_finish():
			offered = true
			break
		play_by_input(screen, move)
	assert_true(offered, "Finish is offered before the line ends")
	screen.hud.finish_tapped.emit()
	assert_true(screen.game.is_won())
	screen.view.flush()
	assert_eq(screen.app.progress.stats(&"freecell").won, 1)
	assert_true(screen.app.top_modal() is EndPanel)


func test_the_no_moves_panel_offers_undo_restart_and_new_deal_and_shows_once() -> void:
	for deal: int in range(1, 200):
		var game: Game = Game.create(&"tripeaks", deal)
		while game.board.size(0) > 0:
			game.play(Move.make(0, 1, 1), false)
		if not Rules.legal_moves(game.board).is_empty():
			continue
		var app: App = make_app()
		app.game = Game.create(&"tripeaks", deal, "", app.progress.take_serial())
		app.continue_game()
		var screen: PlayScreen = app.top_page() as PlayScreen
		while screen.game.board.size(0) > 0:
			screen.play_move(Move.make(0, 1, 1))
		screen.view.flush()
		var panel: ModalPanel = app.top_modal() as ModalPanel
		assert_not_null(panel, "the panel shows")
		assert_true(panel.shows_text(Texts.NO_MORE_MOVES), "TriPeaks wording (RULES 7.5.3)")
		for text: String in [Texts.UNDO, Texts.RESTART_DEAL, Texts.END_BUTTON]:
			assert_not_null(panel.button_named(text), text)
		panel.close()
		assert_eq(app.modal_count(), 0, "closing returns to play")
		screen.check_no_moves()
		assert_eq(app.modal_count(), 0, "it does not show again for the same position")
		screen.request_undo()
		screen.view.flush()
		assert_eq(app.modal_count(), 0, "undo goes on playing")
		return
	fail("no TriPeaks deal with no moves after the stock")


func test_a_full_history_shows_its_message_and_nothing_is_lost() -> void:
	var app: App = make_app()
	var game: Game = Game.create(&"klondike_1", 4417, "", app.progress.take_serial())
	while game.move_count() < Game.MAX_HISTORY_MOVES:
		var move: int = Move.make(0, 1, 1) if game.board.size(0) > 0 else Move.make(1, 0, game.board.size(1))
		game.play(move, false)
	app.game = game
	app.continue_game()
	var screen: PlayScreen = app.top_page() as PlayScreen
	var before: Dictionary = game.to_data()
	assert_false(screen.play_move(Move.make(0, 1, 1) if game.board.size(0) > 0 else Move.make(1, 0, game.board.size(1))))
	assert_eq(screen.message(), Texts.FULL_HISTORY)
	assert_eq(screen.cue_count, 1)
	assert_eq(game.to_data(), before)
	screen.request_undo()
	assert_eq(game.move_count(), Game.MAX_HISTORY_MOVES - 1, "undo still works")
