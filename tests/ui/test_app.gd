# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## The App without a look (ARCH 10.3, 10.3.2): the launch order and its checks, saving when the
## app is left, and the back button order. Saves go to a folder under user://tests/ui/.

const Helper: GDScript = preload("res://tests/ui/helper.gd")
var DIR: String = "user://tests/ui/app_%d" % OS.get_process_id()   # one folder for each run of the suite
const BAD_LIBRARY: String = "res://tests/ui/no_such_library"
const SEED: int = 5

## A page or a modal that records what the App asks of it.
class Stub extends Control:
	var layouts: int = 0
	var last_window: Vector2 = Vector2.ZERO

	func apply_layout(window: Vector2, _safe: Rect2) -> void:
		layouts += 1
		last_window = window


## A page that opens Pause when back is pressed on it, as the play screen does.
class PlayStub extends Stub:
	var pause_calls: int = 0

	func open_pause() -> void:
		pause_calls += 1

var _apps: Array[App] = []
var _extra: Array = []   # untyped: a stub the App freed must not trip a typed array


func before_each() -> void:
	_clean()


func after_each() -> void:
	for app: App in _apps:
		if is_instance_valid(app):
			if app.is_inside_tree():
				app.get_parent().remove_child(app)
			app.free()
	_apps.clear()
	for node: Variant in _extra:
		if is_instance_valid(node):
			(node as Node).free()
	_extra.clear()
	_clean()


func _clean() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for sub: String in DirAccess.get_directories_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(sub))
	for file_name: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(file_name))
	DirAccess.remove_absolute(DIR)


## An App that has not been built yet.
func _fresh(real_library: bool = true) -> App:
	var app: App = App.new()
	app.save_dir = DIR
	app.make_audio = false
	app.auto_front_door = false
	app.rng = Pcg32.new(SEED, 7)
	if real_library:
		app.library = Helper.library()
	else:
		app.library_root = BAD_LIBRARY
	_apps.append(app)
	return app


func _app() -> App:
	var app: App = _fresh()
	app.build()
	return app


func _stub() -> Stub:
	var stub: Stub = Stub.new()
	_extra.append(stub)
	return stub


func _play_stub() -> PlayStub:
	var stub: PlayStub = PlayStub.new()
	_extra.append(stub)
	return stub


func _game_file_exists() -> bool:
	return FileAccess.file_exists(DIR.path_join("game.json"))


## A game with one move played, saved as the player would have left it.
func _played(mode: StringName, deal: int, serial: int, daily: String = "") -> Game:
	var game: Game = Game.create(mode, deal, daily, serial)
	var moves: PackedInt32Array = Rules.legal_moves(game.board)
	assert_true(moves.size() > 0, "a deal with a move")
	game.play(moves[0], true)
	game.started = true
	return game


func _store() -> SaveStore:
	return SaveStore.new(DIR)


# Launch ----------------------------------------------------------------------------------------


func test_a_new_install_picks_each_library_position_and_saves_progress() -> void:
	var app: App = _app()
	var rng: Pcg32 = Pcg32.new(SEED, 7)
	for mode: StringName in Modes.ALL:
		var size: int = Helper.library().size(mode)
		assert_true(size > 0, "the real library has deals")
		assert_eq(app.progress.position(mode), rng.below(size), "%s: drawn in Modes.ALL order" % mode)
	var saved: Progress = _store().load_progress()
	for mode: StringName in Modes.ALL:
		assert_eq(saved.position(mode), app.progress.position(mode), "%s: saved" % mode)


func test_a_second_launch_keeps_the_positions() -> void:
	var first: App = _app()
	var second: App = _fresh()
	second.rng = Pcg32.new(SEED + 99, 7)
	second.build()
	for mode: StringName in Modes.ALL:
		assert_eq(second.progress.position(mode), first.progress.position(mode), String(mode))


func test_the_clock_generator_is_a_pcg32() -> void:
	assert_not_null(App.clock_rng())


func test_the_look_follows_the_settings() -> void:
	var settings: Settings = Settings.new()
	settings.style = &"modern"
	settings.card_size = &"large"
	settings.four_color = true
	settings.high_contrast = true
	_store().save_settings(settings)
	var app: App = _app()
	var look: CardLook = app.look()
	assert_eq(look.style, &"modern")
	assert_eq(look.size, CardLook.LARGE)
	assert_true(look.four_color)
	assert_true(look.high_contrast)
	assert_ne(look, app.look(), "look() gives a copy each time")
	assert_true(look.equals(app.look()))


func test_a_table_or_back_that_is_not_open_falls_back_to_the_styles_own() -> void:
	var settings: Settings = Settings.new()
	settings.table = &"table_5"
	settings.back = &"back_5"
	_store().save_settings(settings)
	var app: App = _app()
	assert_eq(app.progress.total_wins(), 0)
	assert_eq(app.settings.table, &"table_1")
	assert_eq(app.settings.back, &"back_1")
	assert_eq(app.look().table, &"table_1")
	assert_eq(app.look().back, &"back_1")


func test_the_audio_service_is_made_and_given_the_style() -> void:
	var settings: Settings = Settings.new()
	settings.style = &"classic"
	_store().save_settings(settings)
	var app: App = _fresh()
	app.make_audio = true
	app.build()
	assert_not_null(app.audio)
	assert_eq(app.audio.current_style(), &"classic")
	assert_eq(app.audio.get_parent(), app, "the App's own child")


func test_a_theme_is_applied_to_the_root() -> void:
	var app: App = _app()
	assert_not_null(app.theme)


func test_build_twice_launches_once() -> void:
	var app: App = _app()
	var store: SaveStore = app.store
	app.build()
	assert_eq(app.store, store)
	assert_eq(app.get_child_count(), 3 if OS.is_debug_build() else 2, "two layers, and the probe in a debug build")


# The damaged library ---------------------------------------------------------------------------


func test_a_damaged_library_shows_the_message_and_starts_nothing() -> void:
	# A saved game is waiting, and it must not be read, resumed, counted or deleted.
	var waiting: Game = _played(&"klondike_1", 4417, 0)
	_store().save_game(waiting)
	var before: String = FileAccess.get_file_as_string(DIR.path_join("game.json"))
	var app: App = _fresh(false)
	app.build()
	assert_true(app.damaged)
	assert_false(app.library.problems.is_empty())
	assert_null(app.store, "no save store")
	assert_null(app.settings)
	assert_null(app.progress)
	assert_null(app.game, "no game is loaded")
	assert_false(app.has_game(), "no Continue card")
	assert_null(app.audio)
	assert_eq(FileAccess.get_file_as_string(DIR.path_join("game.json")), before, "the save is untouched")
	var found: bool = false
	for page: Node in app.get_child(0).get_children():
		var label: Label = page as Label
		if label != null and label.text == "This copy of Fair Deal Solitaire is damaged. Installing it again should fix it.":
			found = true
	assert_true(found, "the damaged message is on the screen")
	assert_eq(App.DAMAGED_TEXT, "This copy of Fair Deal Solitaire is damaged. Installing it again should fix it.")


func test_a_damaged_library_writes_nothing_ever() -> void:
	_clean()
	var app: App = _fresh(false)
	app.build()
	assert_false(DirAccess.dir_exists_absolute(DIR), "not even the folder is made")
	app.leave_app()
	app.apply_settings(Settings.new())
	app.save_game()
	assert_false(DirAccess.dir_exists_absolute(DIR), "leaving and applying settings write nothing")
	assert_eq(app.handle_back(), &"quit", "back leaves the app")


# The saved game and its checks ----------------------------------------------------------------


func test_the_saved_game_comes_back_exactly_and_gives_a_continue_card() -> void:
	var game: Game = _played(&"klondike_3", 4417, 0)
	game.add_active_ms(4321)
	game.pay_hint()
	assert_true(_store().save_game(game))
	var app: App = _app()
	assert_true(app.has_game())
	assert_eq(app.game.to_data(), game.to_data())
	assert_true(app.game.board.equals(game.board))


func test_no_saved_game_means_no_continue_card() -> void:
	var app: App = _app()
	assert_false(app.has_game())
	assert_null(app.game)


func test_a_daily_game_of_a_mode_that_has_no_daily_deal_is_deleted() -> void:
	_store().save_game(_played(&"klondike_3", 4417, 0, "2026-11-20"))
	assert_true(_game_file_exists())
	var app: App = _app()
	assert_null(app.game)
	assert_false(_game_file_exists(), "game.json is deleted")


func test_a_daily_game_whose_deal_is_not_the_days_deal_is_deleted() -> void:
	var key: String = "2026-11-20"
	var right: int = Helper.library().daily_deal(&"spider_1", key)
	assert_true(right > 0)
	var wrong: int = right + 1
	_store().save_game(_played(&"spider_1", wrong, 0, key))
	var app: App = _app()
	assert_null(app.game)
	assert_false(_game_file_exists())


func test_a_daily_game_with_the_days_deal_resumes() -> void:
	var key: String = "2026-11-20"
	var deal: int = Helper.library().daily_deal(&"spider_1", key)
	var game: Game = _played(&"spider_1", deal, 0, key)
	_store().save_game(game)
	var app: App = _app()
	assert_not_null(app.game)
	assert_eq(app.game.to_data(), game.to_data())
	assert_true(_game_file_exists())


func test_a_game_with_a_serial_at_or_below_recorded_is_deleted_and_the_next_one_resumes() -> void:
	var progress: Progress = Progress.new()
	progress.recorded = 5
	progress.next_serial = 6
	_store().save_progress(progress)
	for serial: int in [0, 4, 5]:
		_store().save_game(_played(&"klondike_1", 4417, serial))
		var app: App = _app()
		assert_null(app.game, "serial %d is already counted" % serial)
		assert_false(_game_file_exists(), "serial %d: game.json deleted" % serial)
	var game: Game = _played(&"klondike_1", 4417, 6)
	_store().save_game(game)
	var kept: App = _app()
	assert_not_null(kept.game, "serial 6 is above recorded")
	assert_eq(kept.game.to_data(), game.to_data())


func test_a_game_with_the_highest_serial_resumes() -> void:
	var progress: Progress = Progress.new()
	progress.recorded = 7
	progress.next_serial = Progress.MAX_SERIAL
	_store().save_progress(progress)
	var game: Game = _played(&"freecell", 4417, Game.MAX_SERIAL)
	_store().save_game(game)
	var app: App = _app()
	assert_not_null(app.game, "the saturated serial plays and resumes")
	assert_eq(app.game.serial, Game.MAX_SERIAL)
	assert_true(_game_file_exists())


# Leaving the app -------------------------------------------------------------------------------


func test_leaving_saves_the_game_with_its_latest_time() -> void:
	var app: App = _app()
	app.game = _played(&"spider_1", 4417, app.progress.take_serial())
	assert_false(_game_file_exists())
	for i: int in 98:
		app.game.add_active_ms(1000)   # one call takes at most a second
	app.game.add_active_ms(765)
	app.leave_app()
	var loaded: Game = _store().load_game()
	assert_not_null(loaded)
	assert_eq(loaded.to_data(), app.game.to_data())
	assert_eq(loaded.active_ms, 98765)


func test_leaving_with_no_game_writes_no_game_file() -> void:
	var app: App = _app()
	app.leave_app()
	assert_false(_game_file_exists())


func test_the_three_lifecycle_notifications_all_leave() -> void:
	for what: int in [Node.NOTIFICATION_APPLICATION_PAUSED, Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_WM_CLOSE_REQUEST]:
		_clean()
		var app: App = _app()
		app.game = _played(&"klondike_1", 4417, 0)
		var seen: Array[int] = [0]
		app.leaving.connect(func() -> void: seen[0] += 1)
		app.notification(what)
		assert_eq(seen[0], 1, "notification %d emits leaving once" % what)
		assert_true(_game_file_exists(), "notification %d saves" % what)
		_apps.erase(app)
		app.free()


func test_leaving_tells_the_screens_before_it_saves() -> void:
	var app: App = _app()
	app.game = _played(&"klondike_1", 4417, 0)
	var order: Array[String] = []
	app.leaving.connect(func() -> void: order.append("screens saw it, file %s" % FileAccess.file_exists(DIR.path_join("game.json"))))
	app.leave_app()
	assert_eq(order, ["screens saw it, file false"] as Array[String])
	assert_true(_game_file_exists())


func test_leaving_cancels_a_running_solve() -> void:
	var app: App = _app()
	var task: SolveTask = SolveTask.new()
	app.leaving.connect(task.cancel)
	task.start(Deal.layout(&"spider_4", 424242), 60000)
	app.leave_app()
	var result: SolveResult = task.finish()
	assert_eq(result.outcome, SolveResult.UNKNOWN)
	assert_eq(result.stopped_by, &"cancel", "the solve was cancelled")
	assert_true(task.is_done())
	app.leaving.disconnect(task.cancel)


func test_no_static_variable_in_the_ui_or_the_app_holds_a_solve_task() -> void:
	for folder: String in ["res://src/ui", "res://src/app"]:
		for file_name: String in DirAccess.get_files_at(folder):
			if not file_name.ends_with(".gd"):
				continue
			for line: String in FileAccess.get_file_as_string(folder.path_join(file_name)).split("\n"):
				if line.strip_edges().begins_with("static var"):
					assert_false(line.contains("SolveTask"), "%s holds a SolveTask in a static var" % file_name)


# Settings --------------------------------------------------------------------------------------


func test_apply_settings_saves_then_rebuilds_the_look_and_tells_the_screens() -> void:
	var app: App = _app()
	var changed: Settings = app.settings.copy()
	changed.card_size = &"large"
	changed.style = &"classic"
	changed.left_handed = true
	var seen: Array[Settings] = []
	app.settings_changed.connect(func(old: Settings) -> void: seen.append(old))
	app.apply_settings(changed)
	assert_eq(seen.size(), 1)
	assert_eq(seen[0].card_size, &"normal", "the signal carries the settings from before")
	assert_eq(app.look().size, CardLook.LARGE)
	assert_eq(app.look().style, &"classic")
	var saved: Settings = _store().load_settings()
	assert_eq(saved.card_size, &"large")
	assert_eq(saved.style, &"classic")
	assert_true(saved.left_handed)


# Screens and the back button ------------------------------------------------------------------


func test_back_closes_the_top_modal_first_then_one_page_then_quits() -> void:
	var app: App = _app()
	var front: Stub = _stub()
	var choice: Stub = _stub()
	var first: Stub = _stub()
	var second: Stub = _stub()
	app.push_page(front)
	app.push_page(choice)
	app.push_modal(first)
	app.push_modal(second)
	assert_true(app.overlay_open())
	assert_eq(app.handle_back(), &"modal")
	assert_eq(app.modal_count(), 1)
	assert_false(is_instance_valid(second) and second.get_parent() != null, "the top modal went first")
	assert_eq(app.handle_back(), &"modal")
	assert_eq(app.modal_count(), 0)
	assert_false(app.overlay_open())
	assert_eq(app.page_count(), 2, "the pages were not touched while a modal was open")
	assert_false(front.visible, "the page under the top one is hidden")
	assert_eq(app.handle_back(), &"page")
	assert_eq(app.page_count(), 1)
	assert_true(front.visible, "the front door shows again")
	assert_eq(app.handle_back(), &"quit", "nothing is left: the caller quits")
	assert_eq(app.page_count(), 1, "the first page stays")


func test_back_with_no_screens_quits() -> void:
	var app: App = _app()
	assert_eq(app.handle_back(), &"quit")


func test_back_on_a_page_with_pause_opens_pause_and_does_not_leave_it() -> void:
	var app: App = _app()
	var front: Stub = _stub()
	var play: PlayStub = _play_stub()
	app.push_page(front)
	app.push_page(play)
	assert_eq(app.handle_back(), &"modal", "pause opens")
	assert_eq(play.pause_calls, 1)
	assert_eq(app.page_count(), 2, "still on the play screen")
	# With the pause (a modal) open, back closes it, and the next back opens it again.
	var pause: Stub = _stub()
	app.push_modal(pause)
	assert_eq(app.handle_back(), &"modal")
	assert_eq(play.pause_calls, 1, "closing the pause does not open another")
	assert_eq(app.handle_back(), &"modal")
	assert_eq(play.pause_calls, 2)


func test_the_go_back_notification_takes_one_step() -> void:
	var app: App = _app()
	var front: Stub = _stub()
	var choice: Stub = _stub()
	app.push_page(front)
	app.push_page(choice)
	app.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_eq(app.page_count(), 1)


func test_apply_layout_reaches_every_open_page_and_modal() -> void:
	var app: App = _app()
	var page: Stub = _stub()
	var modal: Stub = _stub()
	app.push_page(page)
	app.push_modal(modal)
	app.apply_layout(Helper.COVER_VIEWPORT, Helper.COVER_SAFE)
	assert_eq(page.last_window, Helper.COVER_VIEWPORT)
	assert_eq(modal.last_window, Helper.COVER_VIEWPORT)
	app.apply_layout(Helper.INNER_VIEWPORT, Helper.INNER_SAFE)
	assert_eq(page.last_window, Helper.INNER_VIEWPORT)
	assert_eq(modal.layouts, 2)
	assert_eq(app.safe_area, Helper.INNER_SAFE)


func test_a_new_screen_gets_the_layout_the_app_already_knows() -> void:
	var app: App = _app()
	app.apply_layout(Helper.COVER_VIEWPORT, Helper.COVER_SAFE)
	var page: Stub = _stub()
	app.push_page(page)
	assert_eq(page.layouts, 1)
	assert_eq(page.last_window, Helper.COVER_VIEWPORT)
