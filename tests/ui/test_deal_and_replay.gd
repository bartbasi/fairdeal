# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/ui/play_base.gd"
## The deal number dialog (ARCH 3.5, RULES 3) and "Show me how" (RULES 17, ARCH 5.4, 5.5).


func _dialog(app: App, mode: StringName) -> DealNumberDialog:
	app.open_number_dialog(mode)
	return app.top_modal() as DealNumberDialog


func _type(dialog: DealNumberDialog, text: String) -> void:
	dialog.field.text = text
	dialog.field.text_changed.emit(text)


## A number in 1 to 999999 that is not in the mode's library.
func _random_number(mode: StringName) -> int:
	var number: int = 424242
	while Helper.library().has(mode, number):
		number += 1
	return number


# The deal number dialog ----------------------------------------------------------------------------


func test_the_number_is_read_as_digits_only_up_to_six_and_leading_zeros_are_dropped() -> void:
	assert_eq(DealNumberDialog.number_of(""), 0)
	assert_eq(DealNumberDialog.number_of("0"), 0)
	assert_eq(DealNumberDialog.number_of("000000"), 0)
	assert_eq(DealNumberDialog.number_of("007"), 7)
	assert_eq(DealNumberDialog.number_of("4417"), 4417)
	assert_eq(DealNumberDialog.number_of("999999"), 999999)
	assert_eq(DealNumberDialog.number_of("12ab34"), 1234)
	assert_eq(DealNumberDialog.number_of("12 34"), 1234)
	assert_eq(DealNumberDialog.number_of("-5"), 5)
	assert_eq(DealNumberDialog.number_of("1234567"), 123456, "the first six digits")
	assert_eq(DealNumberDialog.number_of("1e5"), 15)
	assert_eq(DealNumberDialog.number_of("../../x"), 0)
	assert_eq(DealNumberDialog.number_of("%s" % "9".repeat(40)), 999999)
	assert_eq(DealNumberDialog.digits_of("a1b2"), "12")


func test_an_empty_field_or_zero_shows_the_hint_and_the_play_button_waits() -> void:
	var app: App = make_app()
	var dialog: DealNumberDialog = _dialog(app, &"spider_2")
	assert_true(dialog.play_button.disabled)
	assert_true(dialog.note_label.visible)
	assert_eq(dialog.note_label.text, "Type a number from 1 to 999999.")
	assert_true(dialog.shows_text("Spider 2 suits"), "the mode is shown, picked first")
	_type(dialog, "0")
	assert_true(dialog.play_button.disabled)
	assert_true(dialog.note_label.visible)
	_type(dialog, "00")
	assert_true(dialog.play_button.disabled)
	assert_eq(dialog.field.virtual_keyboard_type, LineEdit.KEYBOARD_TYPE_NUMBER)
	assert_eq(dialog.field.max_length, 6)


func test_typing_filters_to_digits_and_says_winnable_or_random() -> void:
	var app: App = make_app()
	var dialog: DealNumberDialog = _dialog(app, &"klondike_1")
	var winnable: int = Helper.library().deal_at(&"klondike_1", 3)
	_type(dialog, "x%dy" % winnable)
	assert_eq(dialog.field.text, str(winnable), "anything but digits is dropped")
	assert_false(dialog.play_button.disabled)
	assert_eq(dialog.kind_label.text, Texts.WINNABLE_NOTE)
	_type(dialog, str(_random_number(&"klondike_1")))
	assert_eq(dialog.kind_label.text, Texts.RANDOM_NOTE)


func test_play_starts_that_deal_of_that_mode_and_never_moves_the_library_position() -> void:
	var app: App = make_app()
	var position: int = app.progress.position(&"spider_1")
	var dialog: DealNumberDialog = _dialog(app, &"spider_1")
	_type(dialog, "0123")
	dialog.play_button.tapped.emit()
	assert_eq(app.modal_count(), 0)
	var screen: PlayScreen = app.top_page() as PlayScreen
	assert_not_null(screen)
	assert_eq(screen.game.mode, &"spider_1")
	assert_eq(screen.game.deal, 123)
	assert_eq(screen.game.daily, "")
	assert_eq(app.progress.position(&"spider_1"), position, "typing a number does not move the position (RULES 3.1.6)")


func test_play_with_no_number_does_nothing_and_cancel_closes() -> void:
	var app: App = make_app()
	app.push_page(Control.new())
	var dialog: DealNumberDialog = _dialog(app, &"freecell")
	dialog.play()
	assert_eq(app.modal_count(), 1)
	assert_eq(app.page_count(), 1)
	dialog.button_named(Texts.CANCEL).tapped.emit()
	assert_eq(app.modal_count(), 0)


func test_a_typed_number_over_a_started_game_asks_first() -> void:
	var app: App = make_app()
	var screen: PlayScreen = start(&"klondike_1", app)
	tap_pile(screen, 0)
	var dialog: DealNumberDialog = _dialog(app, &"freecell")
	_type(dialog, "77")
	dialog.play()
	assert_true(app.top_modal() is ConfirmDialog, "RULES 14.1.2")
	assert_eq(app.game.mode, &"klondike_1")


func test_the_game_choice_has_a_type_a_number_button_for_each_game() -> void:
	var app: App = make_app()
	app.push_page(Control.new())
	app.open_game_choice()
	var choice: GameChoice = app.top_page() as GameChoice
	for game_id: StringName in Texts.GAMES:
		assert_not_null(choice.number_buttons[game_id], String(game_id))
	choice.select_mode(&"spider_4")
	choice.number_buttons[&"spider"].tapped.emit()
	var dialog: DealNumberDialog = app.top_modal() as DealNumberDialog
	assert_not_null(dialog)
	assert_eq(dialog.mode, &"spider_4", "the mode picked on the card")


# Show me how ---------------------------------------------------------------------------------------


func _end_after_win(app: App, mode: StringName) -> PlayScreen:
	var screen: PlayScreen = start(mode, app)
	play_line(screen, Helper.library().line(mode, screen.game.deal))
	assert_true(app.top_modal() is EndPanel)
	return screen


func test_show_me_how_plays_the_stored_line_to_a_win_and_changes_nothing() -> void:
	for mode: StringName in [&"klondike_1", &"spider_1", &"freecell", &"tripeaks"]:
		clean()
		var app: App = make_app()
		var screen: PlayScreen = _end_after_win(app, mode)
		var progress: Dictionary = app.progress.to_data()
		var settings: Dictionary = app.settings.to_data()
		(app.top_modal() as EndPanel).button_named(Texts.SHOW_ME_HOW).tapped.emit()
		assert_eq(app.modal_count(), 0, "%s: the end screen steps aside" % mode)
		var replay: ReplayScreen = app.top_page() as ReplayScreen
		assert_not_null(replay, mode)
		assert_eq(replay.state, &"ready")
		assert_true(replay.playing, "a stored line plays at once")
		var line: PackedInt32Array = Helper.library().line(mode, screen.game.deal)
		var guard: int = 0
		while replay.state == &"ready" and guard < line.size() * 5 + 10:
			replay.tick(ReplayScreen.MAX_FRAME_SECONDS)
			replay.view.flush()
			guard += 1
		assert_eq(replay.state, &"done", "%s: it ends on the win" % mode)
		assert_true(replay.replay.is_done())
		assert_eq(replay.replay.position(), line.size())
		assert_true(Rules.is_won(replay.replay.board()))
		assert_eq(app.progress.to_data(), progress, "%s: statistics, unlocks and the daily result are untouched (RULES 17.3)" % mode)
		assert_eq(app.settings.to_data(), settings)
		assert_null(app.game)
		app.handle_back()
		assert_true(app.top_page() is PlayScreen, "back to the play screen")
		assert_true(app.top_modal() is EndPanel, "%s: the end screen is back" % mode)


func test_play_pause_and_step() -> void:
	var app: App = make_app()
	var screen: PlayScreen = _end_after_win(app, &"freecell")
	screen.show_replay()
	var replay: ReplayScreen = app.top_page() as ReplayScreen
	assert_eq(replay.play_button.text, Texts.PAUSE)
	replay.toggle_play()
	assert_false(replay.playing)
	assert_eq(replay.play_button.text, Texts.PLAY)
	var before: int = replay.replay.position()
	replay.tick(5.0)
	assert_eq(replay.replay.position(), before, "paused: no move")
	replay.step_once()
	assert_eq(replay.replay.position(), before + 1, "one step is one move")
	assert_false(replay.playing)
	replay.step_once()
	assert_eq(replay.replay.position(), before + 2)
	replay.toggle_play()
	replay.tick(0.0)
	assert_eq(replay.replay.position(), before + 3, "playing goes on from here")
	assert_true(replay.play_button.get_combined_minimum_size().y >= 0.0)
	for button: TapButton in [replay.back_button, replay.play_button, replay.step_button]:
		assert_true(button.size.x >= Layout.MIN_TOUCH and button.size.y >= Layout.MIN_TOUCH, button.text)


func test_a_deal_not_in_the_library_searches_with_a_cancel_and_the_rules_17_4_answers() -> void:
	var app: App = make_app()
	var number: int = _random_number(&"tripeaks")
	app.push_page(Control.new())
	app.open_replay(&"tripeaks", number)
	var replay: ReplayScreen = app.top_page() as ReplayScreen
	assert_eq(replay.state, &"search")
	assert_true(replay.searching())
	assert_eq(replay.message_label.text, Texts.SEARCHING)
	assert_true(replay.cancel_button.visible)
	assert_false(replay.play_button.visible)
	replay.cancel_search()
	assert_false(replay.searching())
	assert_eq(app.page_count(), 1, "Cancel returns to where the replay was opened")
	# The answers, from made up results.
	var cases: Array = [[SolveResult.NO_WIN, Texts.CANT_BE_WON], [SolveResult.UNKNOWN, Texts.NO_LINE_IN_TIME]]
	for case: Array in cases:
		app.open_replay(&"tripeaks", number)
		var shown: ReplayScreen = app.top_page() as ReplayScreen
		shown.shutdown()
		var result: SolveResult = SolveResult.new()
		result.outcome = case[0]
		shown.apply_result(result)
		assert_eq(shown.state, &"failed")
		assert_eq(shown.message_label.text, case[1])
		assert_true(shown.play_button.disabled)
		app.pop_page()
	assert_eq(Texts.CANT_BE_WON, "This deal can't be won. That's why our default deals are checked first.")
	assert_eq(Texts.NO_LINE_IN_TIME, "We couldn't find a winning line in time.")
	assert_eq(Texts.SEARCHING, "Looking for a winning line")


func test_a_found_line_plays_and_a_bad_line_shows_the_replay_could_not_be_played() -> void:
	var app: App = make_app()
	var number: int = _random_number(&"tripeaks")
	app.open_replay(&"tripeaks", number)
	var replay: ReplayScreen = app.top_page() as ReplayScreen
	replay.shutdown()
	var result: SolveResult = SolveResult.new()
	result.outcome = SolveResult.WIN
	var solved: SolveResult = Solver.solve(Deal.layout(&"tripeaks", number), 3000, 0, Solver.PHONE_MAX_STATES)
	if solved.outcome == SolveResult.WIN:
		result.line = solved.line
		replay.apply_result(result)
		assert_eq(replay.state, &"ready")
		var guard: int = 0
		while replay.state == &"ready" and guard < 500:
			replay.tick(1.0)
			guard += 1
		assert_eq(replay.state, &"done")
	var bad: ReplayScreen = ReplayScreen.create(app, &"tripeaks", number)
	var wrong: SolveResult = SolveResult.new()
	wrong.outcome = SolveResult.WIN
	wrong.line = PackedInt32Array([Move.make(1, 2, 1)])
	bad.apply_result(wrong)
	bad.step_once()
	assert_eq(bad.state, &"failed")
	assert_eq(bad.message_label.text, Texts.REPLAY_FAILED)
	bad.free()


func test_a_replay_follows_a_fold_and_a_settings_change() -> void:
	var app: App = make_app()
	var screen: PlayScreen = _end_after_win(app, &"spider_1")
	screen.show_replay()
	var replay: ReplayScreen = app.top_page() as ReplayScreen
	replay.step_once()
	var position: int = replay.replay.position()
	app.apply_layout(Helper.INNER_VIEWPORT, Helper.INNER_SAFE)
	assert_true(replay.layout.landscape)
	assert_eq(replay.replay.position(), position, "folding keeps the replay")
	var changed: Settings = app.settings.copy()
	changed.left_handed = true
	changed.style = &"classic"
	app.apply_settings(changed)
	assert_true(replay.layout.left_handed)
	assert_eq(replay.replay.position(), position)
	for button: TapButton in [replay.back_button, replay.play_button, replay.step_button]:
		assert_true(button.size.x >= Layout.MIN_TOUCH and button.size.y >= Layout.MIN_TOUCH, button.text)
