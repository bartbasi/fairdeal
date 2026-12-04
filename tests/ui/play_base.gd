# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## Fixtures for the play screen tests: an App with its own save folder, a seeded generator and no
## sound, a game started through the App, and a way to play a move the way a finger does (a tap
## on the stock or a spot, or a drag to a pile). Not a test file itself.

const Helper: GDScript = preload("res://tests/ui/helper.gd")
## One folder for each run of the suite, so two runs at once (another agent's, say) never share saves.
var DIR: String = "user://tests/ui/play_%d" % OS.get_process_id()
const SCALE: float = 0.837
const SEED: int = 11
const TODAY: String = "2026-11-20"

var apps: Array[App] = []
var opened: Array[String] = []


func before_each() -> void:
	clean()
	opened.clear()
	Links.opener = func(url: String) -> void: opened.append(url)


func after_each() -> void:
	Links.opener = Callable()
	for app: App in apps:
		if is_instance_valid(app):
			if app.is_inside_tree():
				app.get_parent().remove_child(app)
			app.free()
	apps.clear()
	clean()


func clean() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for file_name: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(file_name))
	DirAccess.remove_absolute(DIR)


## A built App on the cover window, with the real library, no sound and no front door.
func make_app(window: Vector2 = Helper.COVER_VIEWPORT, safe: Rect2 = Helper.COVER_SAFE, library: DealLibrary = null) -> App:
	var app: App = App.new()
	app.save_dir = DIR
	app.make_audio = false
	app.auto_front_door = false
	app.rng = Pcg32.new(SEED, 7)
	app.library = library if library != null else Helper.library()
	app.today_override = TODAY
	app.pixel_scale_override = SCALE
	apps.append(app)
	app.build()
	app.apply_layout(window, safe)
	app.settings.auto_move = false   # a stored line has no auto-moves
	app.settings.reduce_motion = true   # the win animation returns at once, so the end screen shows
	return app


## A game of `mode` on the first entry of its library, started through the App. Returns its screen.
func start(mode: StringName, app: App = null) -> PlayScreen:
	var host: App = app if app != null else make_app()
	host.request_winnable(mode)
	return host.top_page() as PlayScreen


func store() -> SaveStore:
	return SaveStore.new(DIR)


# Playing the way a finger does ----------------------------------------------------------------


func tap_point(screen: PlayScreen, point: Vector2) -> void:
	screen.press(point)
	screen.release(point)


## A tap on a pile: the stock or an empty spot at its middle, a card at the top of its strip.
func tap_pile(screen: PlayScreen, pile: int, index: int = -1) -> void:
	var board: Board = screen.game.board
	if index < 0 or board.size(pile) == 0:
		tap_point(screen, screen.layout.touch_rect(pile).get_center())
	else:
		tap_point(screen, card_point(screen, pile, index))


func card_point(screen: PlayScreen, pile: int, index: int) -> Vector2:
	var rect: Rect2 = screen.layout.card_rect(screen.game.board, pile, index)
	return rect.position + Vector2(rect.size.x / 2.0, 2.0)


## Drags the cards from `index` of `pile` and lets go with the group's center on `to`.
func drag_to_pile(screen: PlayScreen, pile: int, index: int, to: int) -> void:
	var board: Board = screen.game.board
	var first: Rect2 = screen.layout.card_rect(board, pile, index)
	var last: Rect2 = screen.layout.card_rect(board, pile, board.size(pile) - 1)
	var center: Vector2 = first.merge(last).get_center()
	var start: Vector2 = card_point(screen, pile, index)
	var target: Vector2 = screen.layout.touch_rect(to).get_center()
	screen.press(start)
	screen.move(start + Vector2(40.0, 40.0))
	screen.release(start + (target - center))


## One move of a stored line, by the finger's own path: a tap for the stock and TriPeaks, else a drag.
func play_by_input(screen: PlayScreen, move: int) -> void:
	var board: Board = screen.game.board
	var from: int = Move.from(move)
	var to: int = Move.to(move)
	var count: int = Move.count(move)
	if board.kind(from) == Board.Kind.STOCK or board.kind(to) == Board.Kind.STOCK:
		tap_pile(screen, 0)
	elif Modes.game_of(board.mode) == &"tripeaks":
		tap_pile(screen, from, 0)
	else:
		drag_to_pile(screen, from, board.size(from) - count, to)


## Plays a stored line, then lets the view finish so the win flow runs.
func play_line(screen: PlayScreen, line: PackedInt32Array) -> void:
	for move: int in line:
		var before: int = screen.game.move_count()
		play_by_input(screen, move)
		if screen.game.is_won():
			break
		if screen.game.move_count() != before + 1:
			fail("move %s was not played by input (%d moves before, %d after)" % [Move.text(move), before, screen.game.move_count()])
			return
	screen.view.flush()
