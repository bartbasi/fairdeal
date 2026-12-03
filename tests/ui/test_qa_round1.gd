# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/ui/play_base.gd"
## QA round 1 (docs/reviews/qa-2026-12-03.md): M1, the Draw 3 waste fan (RULES 4.2.3, 8.1.3), M2 and
## L4, the no moves check that belongs to a position (RULES 8.6.1), and L2, the FreeCell counter
## once the game is over. H1 and H2 are in test_modals.gd, L3 in test_words.gd.


## Klondike Draw 3, deal 1, one tap on the stock: three cards in the waste.
func fan_screen() -> PlayScreen:
	var app: App = make_app()
	app.request_number(&"klondike_3", 1)
	var screen: PlayScreen = app.top_page() as PlayScreen
	tap_pile(screen, 0)
	assert_eq(screen.game.board.size(1), 3, "the waste holds three cards")
	return screen


## A point on the strip of a lower fan card that shows, at its middle height: the part of its rect the
## next card leaves free, whichever way the fan goes.
func strip_point(screen: PlayScreen, index: int) -> Vector2:
	var board: Board = screen.game.board
	var rect: Rect2 = screen.layout.card_rect(board, 1, index)
	var next: Rect2 = screen.layout.card_rect(board, 1, index + 1)
	var x: float = (rect.position.x + next.position.x) / 2.0 if next.position.x > rect.position.x else (next.end.x + rect.end.x) / 2.0
	return Vector2(x, rect.get_center().y)


# M1 -----------------------------------------------------------------------------------------------


func test_a_tap_on_a_waste_card_under_the_top_one_shows_the_no_cue_and_moves_nothing() -> void:
	var screen: PlayScreen = fan_screen()
	var board: Board = screen.game.board
	for index: int in [0, 1]:
		var moves: int = screen.game.move_count()
		var cues: int = screen.cue_count
		var point: Vector2 = strip_point(screen, index)
		assert_eq(screen.layout.hit(board, point), Vector2i(1, index), "a point on waste card %d is that card" % index)
		tap_point(screen, point)
		assert_eq(screen.game.move_count(), moves, "nothing moved")
		assert_eq(screen.cue_count, cues + 1, "the no cue showed")
		assert_eq(screen.last_cue, PackedInt32Array([Card.uid(board.card(1, index))]), "on the card that was tapped")


func test_a_drag_that_starts_on_a_waste_card_under_the_top_one_is_refused_with_the_cue() -> void:
	var screen: PlayScreen = fan_screen()
	var moves: int = screen.game.move_count()
	var cues: int = screen.cue_count
	var start_at: Vector2 = strip_point(screen, 0)
	screen.press(start_at)
	screen.move(start_at + Vector2(0.0, 200.0))
	screen.release(start_at + Vector2(0.0, 400.0))
	assert_eq(screen.game.move_count(), moves)
	assert_eq(screen.cue_count, cues + 1)


func test_the_top_waste_card_still_plays_and_a_point_beside_the_fan_is_the_top_card() -> void:
	var screen: PlayScreen = fan_screen()
	var board: Board = screen.game.board
	var top: Rect2 = screen.layout.card_rect(board, 1, 2)
	var gap: float = screen.layout.pitch - screen.layout.card_size.x
	assert_eq(screen.layout.hit(board, top.get_center()), Vector2i(1, 2))
	assert_eq(screen.layout.hit(board, Vector2(top.position.x - gap / 2.0 + 1.0, top.get_center().y)), Vector2i(1, 2), "the forgiving margin of a single card stays")
	assert_eq(screen.layout.hit(board, Vector2(top.end.x + gap / 2.0 - 1.0, top.get_center().y)), Vector2i(1, 2))
	var moves: int = screen.game.move_count()
	tap_pile(screen, 1, 2)
	assert_eq(screen.game.move_count(), moves + 1, "the top card goes to its best place")


func test_the_draw_3_fan_gives_each_card_its_own_strip_in_every_layout() -> void:
	var game: Game = Game.create(&"klondike_3", 1, "", 1)
	assert_true(game.play(Move.make(0, 1, 3), false).size() > 0)
	var board: Board = game.board
	for left_handed: bool in [false, true]:
		for on_cover: bool in [true, false]:
			for large: bool in [false, true]:
				var layout: TableLayout = Helper.cover(&"klondike_3", large, left_handed) if on_cover else Helper.inner(&"klondike_3", large, left_handed)
				var label: String = "left %s, cover %s, large %s" % [left_handed, on_cover, large]
				var top: Rect2 = layout.card_rect(board, 1, 2)
				var y: float = top.get_center().y
				assert_eq(layout.hit(board, top.get_center()), Vector2i(1, 2), label)
				# The visible strip of the card under the top one: the part of its rect the top card leaves free.
				var under: Rect2 = layout.card_rect(board, 1, 1)
				var strip_x: float = (under.position.x + top.position.x) / 2.0 if top.position.x > under.position.x else (under.end.x + top.end.x) / 2.0
				assert_eq(layout.hit(board, Vector2(strip_x, y)), Vector2i(1, 1), "%s: the middle card's strip" % label)
				var low: Rect2 = layout.card_rect(board, 1, 0)
				var low_x: float = (low.position.x + under.position.x) / 2.0 if under.position.x > low.position.x else (low.end.x + under.end.x) / 2.0
				assert_eq(layout.hit(board, Vector2(low_x, y)), Vector2i(1, 0), "%s: the bottom card's strip" % label)


func test_draw_1_keeps_its_whole_slot_as_the_waste() -> void:
	var game: Game = Game.create(&"klondike_1", 1, "", 1)
	assert_true(game.play(Move.make(0, 1, 1), false).size() > 0)
	var layout: TableLayout = Helper.cover(&"klondike_1")
	var touch: Rect2 = layout.touch_rect(1)
	assert_eq(layout.hit(game.board, touch.get_center()), Vector2i(1, 0))
	assert_eq(layout.hit(game.board, touch.position + Vector2(1.0, 1.0)), Vector2i(1, 0))


# M2 and L4 ----------------------------------------------------------------------------------------


## TriPeaks deal 1 with the animations on, drawn until the rules find no move. The last card is still
## landing: the view is busy, and the check is waiting for it.
func dead_end_screen() -> PlayScreen:
	var app: App = make_app()
	app.settings.reduce_motion = false
	app.request_number(&"tripeaks", 1)
	var screen: PlayScreen = app.top_page() as PlayScreen
	screen.view.set_reduced_motion(false)
	var draws: int = 0
	while draws < 40 and not Rules.legal_moves(screen.game.board).is_empty():
		tap_pile(screen, 0)
		draws += 1
		if app.modal_count() > 0:
			break
	assert_true(Rules.legal_moves(screen.game.board).is_empty(), "the draws ended in a position with no move (%d draws)" % draws)
	assert_true(screen.view.is_busy(), "the last card is still landing")
	assert_eq(app.modal_count(), 0, "so the panel has not opened yet")
	return screen


func test_an_undo_during_the_landing_does_not_open_the_panel_on_the_position_it_leaves() -> void:
	var screen: PlayScreen = dead_end_screen()
	var app: App = screen.app
	var moves: int = screen.game.move_count()
	screen.request_undo()
	assert_eq(screen.game.move_count(), moves - 1, "the undo took one step")
	assert_eq(app.modal_count(), 0, "no panel over a position that has a legal move")
	assert_false(Rules.legal_moves(screen.game.board).is_empty())
	screen.view.flush()
	assert_eq(app.modal_count(), 0, "and none when the cards have landed")
	assert_eq(screen.game.move_count(), moves - 1)


func test_pause_during_the_landing_then_resume_opens_the_panel_for_that_position() -> void:
	var screen: PlayScreen = dead_end_screen()
	var app: App = screen.app
	screen.open_pause()
	assert_true(app.top_modal() is PausePanel)
	screen.view.flush()   # the cards land while Pause is open
	assert_eq(app.modal_count(), 1, "Pause only")
	(app.top_modal() as PausePanel).close()
	assert_eq(app.modal_count(), 1, "the panel opened when Pause closed")
	var panel: ModalPanel = app.top_modal()
	assert_false(panel is PausePanel)
	assert_true(panel.shows_text(Texts.NO_MORE_MOVES))
	assert_not_null(panel.button_named(Texts.UNDO), "its buttons match the position under it: there is a step to undo")
	assert_not_null(panel.button_named(Texts.RESTART_DEAL))
	assert_not_null(panel.button_named(Texts.END_BUTTON))
	var moves: int = screen.game.move_count()
	app.handle_back()
	assert_eq(app.modal_count(), 0)
	assert_eq(screen.game.move_count(), moves)
	screen.view.flush()
	assert_eq(app.modal_count(), 0, "it shows once for each position")


func test_the_panels_undo_goes_back_one_step_and_no_second_panel_opens() -> void:
	var screen: PlayScreen = dead_end_screen()
	var app: App = screen.app
	screen.view.flush()
	screen.check_no_moves()
	assert_eq(app.modal_count(), 1)
	var moves: int = screen.game.move_count()
	(app.top_modal() as ModalPanel).button_named(Texts.UNDO).tapped.emit()
	assert_eq(screen.game.move_count(), moves - 1)
	assert_eq(app.modal_count(), 0)
	screen.view.flush()
	assert_eq(app.modal_count(), 0)


func test_a_restart_from_pause_during_the_landing_opens_no_panel_on_the_old_position() -> void:
	var screen: PlayScreen = dead_end_screen()
	var app: App = screen.app
	screen.open_pause()
	screen.ask_restart()
	(app.top_modal() as ConfirmDialog).confirm()
	assert_eq(screen.game.move_count(), 0, "the deal started over")
	assert_eq(app.modal_count(), 0, "and no panel is left from the position before it")
	screen.view.flush()
	if not Rules.legal_moves(screen.game.board).is_empty():
		assert_eq(app.modal_count(), 0)


func test_end_game_from_pause_during_the_landing_shows_only_the_end_screen() -> void:
	var screen: PlayScreen = dead_end_screen()
	var app: App = screen.app
	screen.open_pause()
	screen.ask_end_game()
	(app.top_modal() as ConfirmDialog).confirm()
	assert_eq(app.modal_count(), 1)
	assert_true(app.top_modal() is EndPanel)


# L2 -----------------------------------------------------------------------------------------------


func _hud_text(screen: PlayScreen) -> String:
	return screen.hud.info_label.text + "\n" + screen.hud.extra_label.text


func test_the_freecell_counter_is_gone_once_the_game_is_over() -> void:
	var app: App = make_app()
	var screen: PlayScreen = start(&"freecell", app)
	screen.play_move(app.library.line(&"freecell", screen.game.deal)[0])
	assert_true(_hud_text(screen).contains("Move up to"), "shown while the game is on: " + _hud_text(screen))
	screen.ask_end_game()
	(app.top_modal() as ConfirmDialog).confirm()
	assert_false(_hud_text(screen).contains("Move up to"), "gone after End game: " + _hud_text(screen))
	var won: PlayScreen = start(&"freecell", app)
	play_line(won, app.library.line(&"freecell", won.game.deal))
	assert_true(won.game.is_won())
	assert_false(_hud_text(won).contains("Move up to"), "gone after a win: " + _hud_text(won))
	assert_true(_hud_text(won).contains("Score"), "the score stays")
