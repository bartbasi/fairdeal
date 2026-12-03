# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/ui/play_base.gd"
## The animated win (ARCH 10.2): with Reduce motion off the cards fly, the end screen waits for
## the view to settle, and the cards gather in the columns' width, off the HUD's side column.


func _win_with_motion(window: Vector2, safe: Rect2, mode: StringName, style: StringName = &"lamplight") -> PlayScreen:
	var app: App = make_app(window, safe)
	var changed: Settings = app.settings.copy()
	changed.style = style
	changed.reduce_motion = false
	changed.auto_move = false
	app.apply_settings(changed)
	var screen: PlayScreen = start(mode, app)
	for move: int in Helper.library().line(mode, screen.game.deal):
		play_by_input(screen, move)
	return screen


func _settle(screen: PlayScreen) -> int:
	var frames: int = 0
	while screen.view.is_busy() and frames < 300:
		screen.view._process(0.1)
		frames += 1
	return frames


func test_the_end_screen_waits_for_the_cards_and_opens_when_the_view_settles() -> void:
	var screen: PlayScreen = _win_with_motion(Helper.COVER_VIEWPORT, Helper.COVER_SAFE, &"klondike_1")
	assert_true(screen.game.is_won())
	assert_true(screen.view.is_busy(), "the cards are in flight")
	assert_eq(screen.app.modal_count(), 0, "no end screen while the cards fly")
	var frames: int = _settle(screen)
	assert_true(frames > 0 and frames < 300, "the cards land")
	assert_false(screen.view.is_busy())
	assert_true(screen.app.top_modal() is EndPanel, "the end screen opens when the view settles")
	assert_eq(screen.app.modal_count(), 1, "once")


func test_the_win_area_is_the_columns_width_and_the_whole_window_height() -> void:
	for inner: bool in [false, true]:
		clean()
		var window: Vector2 = Helper.INNER_VIEWPORT if inner else Helper.COVER_VIEWPORT
		var screen: PlayScreen = _win_with_motion(window, Helper.INNER_SAFE if inner else Helper.COVER_SAFE, &"freecell", &"modern")
		var area: Rect2 = screen.win_area()
		assert_eq(area, Rect2(screen.layout.columns.position.x, 0.0, screen.layout.columns.size.x, window.y))
		if inner:
			assert_true(area.position.x > 0.0, "the side column is left out")
		_settle(screen)
		var views: TableView = screen.view
		for uid: int in screen.game.board.pile_count() * 0 + 52:
			var rect: Rect2 = views.card_rect(uid)
			if rect.size == Vector2.ZERO:
				continue
			assert_true(rect.position.x >= area.position.x and rect.end.x <= area.end.x, "card %d gathers inside the columns' width (inner=%s)" % [uid, inner])
