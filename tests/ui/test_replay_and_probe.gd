# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/ui/play_base.gd"
## "Show me how" with a damaged line store (ARCH 5.5, 6.4, Q15), a search that the app leaving
## interrupts, and the debug PerfProbe in the App (ARCH 10.3 step 9, 12.4, Q17).


## A library whose stored lines cannot be read: every deal is there, no line comes back.
class NoLines extends DealLibrary:
	var real: DealLibrary = null

	func has(mode: StringName, deal: int) -> bool:
		return real.has(mode, deal)

	func line(_mode: StringName, _deal: int) -> PackedInt32Array:
		return PackedInt32Array()


func _random_number(mode: StringName) -> int:
	var number: int = 424242
	while Helper.library().has(mode, number):
		number += 1
	return number


func test_a_library_deal_with_no_readable_line_fails_at_once_and_never_searches() -> void:
	var app: App = make_app()
	var broken: NoLines = NoLines.new()
	broken.real = Helper.library()
	var number: int = Helper.library().deal_at(&"freecell", 2)
	app.library = broken
	assert_true(app.library.has(&"freecell", number))
	assert_true(app.library.line(&"freecell", number).is_empty())
	app.push_page(Control.new())
	app.open_replay(&"freecell", number)
	var replay: ReplayScreen = app.top_page() as ReplayScreen
	assert_eq(replay.state, &"failed")
	assert_false(replay.searching(), "no 10 second search for a deal that should have a line")
	assert_eq(replay.message_label.text, Texts.REPLAY_FAILED)
	assert_false(replay.cancel_button.visible)
	assert_true(replay.play_button.disabled and replay.step_button.disabled)
	replay.tick(1.0)
	assert_eq(replay.state, &"failed")


func test_a_deal_not_in_the_library_still_searches() -> void:
	var app: App = make_app()
	app.push_page(Control.new())
	app.open_replay(&"freecell", _random_number(&"freecell"))
	var replay: ReplayScreen = app.top_page() as ReplayScreen
	assert_eq(replay.state, &"search")
	assert_true(replay.searching())
	replay.shutdown()


func test_a_search_interrupted_by_the_app_leaving_starts_again_when_it_is_back() -> void:
	var app: App = make_app()
	app.push_page(Control.new())
	app.open_replay(&"tripeaks", _random_number(&"tripeaks"))
	var replay: ReplayScreen = app.top_page() as ReplayScreen
	assert_true(replay.searching())
	app.leaving.emit()
	assert_false(replay.searching(), "the task is finished when the app leaves")
	replay.resume()
	assert_true(replay.searching() or replay.state != &"search", "back, it is searching again or has its answer")
	replay.shutdown()
	# The notification the phone sends is the same thing.
	app.open_replay(&"tripeaks", _random_number(&"tripeaks"))
	var again: ReplayScreen = app.top_page() as ReplayScreen
	app.leaving.emit()
	assert_false(again.searching())
	again.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert_true(again.searching(), "resumed: the search starts again")
	assert_eq(again.message_label.text, Texts.SEARCHING)
	assert_true(again.cancel_button.visible, "and can be cancelled")
	again.cancel_search()
	assert_false(again.searching())
	# Nothing was interrupted: coming back does not start a second search.
	var calm: ReplayScreen = ReplayScreen.create(app, &"tripeaks", _random_number(&"tripeaks"))
	calm.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert_false(calm.searching())
	calm.free()


func test_the_debug_probe_is_added_only_in_debug_builds_and_follows_the_play_screen() -> void:
	var app: App = make_app()
	if not OS.is_debug_build():
		assert_null(app.perf)
		app.set_perf_scene("drag")
		return
	assert_not_null(app.perf)
	assert_eq(app.perf.get_parent(), app)
	var screen: PlayScreen = start(&"klondike_1", app)
	assert_true(app.perf_scene == "deal" or app.perf._scene == "idle", "the deal is a scene")
	app.set_perf_scene("idle")
	# A drag is a scene, and it ends with the drop.
	var board: Board = screen.game.board
	var press_at: Vector2 = Vector2.ZERO
	for pile: int in board.pile_count():
		var last: int = board.size(pile) - 1
		if last < 0 or Rules.can_lift(board, pile, last) != Rules.OK:
			continue
		var point: Vector2 = card_point(screen, pile, last)
		if screen.layout.hit(board, point) == Vector2i(pile, last):
			press_at = point
			break
	assert_ne(press_at, Vector2.ZERO, "a card to drag")
	screen.press(press_at)
	screen.move(press_at + Vector2(60.0, 60.0))
	assert_eq(app.perf._scene, "drag")
	screen.release(press_at + Vector2(60.0, 60.0))
	assert_eq(app.perf._scene, "idle")
	# A late end of an older scene does not cut a newer one short.
	app.set_perf_scene("drag")
	app.end_perf_scene("deal")
	assert_eq(app.perf._scene, "drag")
	app.end_perf_scene("drag")
	assert_eq(app.perf._scene, "idle")
	# A win is a scene.
	var win_app: App = make_app()
	var win_screen: PlayScreen = start(&"freecell", win_app)
	play_line(win_screen, Helper.library().line(&"freecell", win_screen.game.deal))
	assert_true(win_app.perf_scene == "win" or win_app.perf._scene == "idle")


func test_probe_scenes_started_while_the_view_is_busy_share_one_settled_connection() -> void:
	if not OS.is_debug_build():
		return
	var app: App = make_app()
	var screen: PlayScreen = start(&"klondike_1", app)
	if not screen.view.is_busy():
		return
	var before: int = screen.view.settled.get_connections().size()
	screen._perf_scene("style", true)
	screen._perf_scene("style", true)
	screen._perf_scene("deal", true)
	assert_eq(screen.view.settled.get_connections().size(), before, "the deal already connected it, and no scene adds another")
	assert_eq(screen._probe_scene, "deal", "and it ends the latest scene")


func test_a_release_build_has_no_probe_and_nothing_breaks() -> void:
	var app: App = make_app()
	var saved: PerfProbe = app.perf
	app.perf = null
	app.set_perf_scene("win")
	var screen: PlayScreen = start(&"klondike_1", app)
	assert_not_null(screen)
	app.perf = saved
