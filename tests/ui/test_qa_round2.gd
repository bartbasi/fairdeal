# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/ui/play_base.gd"
## QA round two, L1: the no moves panel when Pause was opened during the last landing and Settings or
## Info was opened from it. The panel shows once the player is back on the play screen with no overlay
## or page above it, and never above a page (RULES 8.6.1).


## TriPeaks deal 1 with the animations on, drawn until the rules find no move. The last card is still
## landing: the view is busy, and the check is waiting for it.
func dead_end_screen() -> PlayScreen:
	clean()   # one game at a time: a saved game of an earlier loop pass would ask before it is replaced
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


func _page(app: App, kind: StringName) -> Control:
	return InfoScreen.create(app) if kind == &"info" else SettingsScreen.create(app)


## Pause is open, the page goes up from it, and the page closes again: Pause is back, the player closes it.
func _back_to_the_play_screen(screen: PlayScreen) -> void:
	var app: App = screen.app
	app.pop_page()
	assert_eq(app.top_page(), screen, "back on the play screen")
	assert_true(app.top_modal() is PausePanel, "Pause comes back")
	(app.top_modal() as PausePanel).close()


func _assert_the_panel_is_up(screen: PlayScreen, where: String) -> void:
	var app: App = screen.app
	assert_eq(app.modal_count(), 1, "%s: one panel" % where)
	var panel: ModalPanel = app.top_modal() as ModalPanel
	assert_false(panel is PausePanel, "%s: it is not Pause" % where)
	assert_true(panel.shows_text(Texts.NO_MORE_MOVES), "%s: the no moves panel" % where)
	app.handle_back()
	assert_eq(app.modal_count(), 0)
	screen.view.flush()
	assert_eq(app.modal_count(), 0, "%s: it shows once for the position" % where)


func test_pause_then_a_page_then_back_shows_the_panel_when_the_cards_landed_under_pause() -> void:
	for kind: StringName in [&"settings", &"info"]:
		var screen: PlayScreen = dead_end_screen()
		var app: App = screen.app
		screen.open_pause()
		screen.view.flush()   # the card lands while Pause is open
		assert_eq(app.modal_count(), 1, "Pause only")
		screen.open_page_from_pause(_page(app, kind))
		assert_eq(app.modal_count(), 0, "%s: no panel opened and lost while Pause closed" % kind)
		assert_false(app.top_page() == screen)
		_back_to_the_play_screen(screen)
		_assert_the_panel_is_up(screen, "%s after the card landed under Pause" % kind)


func test_a_card_that_lands_while_a_page_is_open_shows_no_panel_over_it() -> void:
	for kind: StringName in [&"settings", &"info"]:
		var screen: PlayScreen = dead_end_screen()
		var app: App = screen.app
		screen.open_pause()
		screen.open_page_from_pause(_page(app, kind))
		assert_true(screen.view.is_busy(), "the card is still landing")
		screen.view.flush()   # it lands with the page open
		assert_eq(app.modal_count(), 0, "%s: no panel above the page" % kind)
		assert_true(app.top_page() is SettingsScreen or app.top_page() is InfoScreen)
		_back_to_the_play_screen(screen)
		_assert_the_panel_is_up(screen, "%s after the card landed over the page" % kind)


func test_the_panel_waits_through_a_second_page_and_shows_back_on_the_play_screen() -> void:
	var screen: PlayScreen = dead_end_screen()
	var app: App = screen.app
	screen.open_pause()
	screen.open_page_from_pause(SettingsScreen.create(app))
	app.open_about()   # a page above the page
	screen.view.flush()
	assert_eq(app.modal_count(), 0, "nothing opens over two pages")
	app.pop_page()
	assert_eq(app.modal_count(), 0, "nor over Settings")
	_back_to_the_play_screen(screen)
	_assert_the_panel_is_up(screen, "after two pages")


func test_resume_without_a_page_still_shows_the_panel() -> void:
	var screen: PlayScreen = dead_end_screen()
	var app: App = screen.app
	screen.open_pause()
	screen.view.flush()
	(app.top_modal() as PausePanel).close()
	_assert_the_panel_is_up(screen, "plain resume")
