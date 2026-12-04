# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## QA round two, M1, in a real scene tree with real frames. A toggle flips inside Godot's own button,
## after TapButton's _gui_input, and the test runner works before the tree runs, so the unit tests
## cannot see it. This tool puts a finger on the real buttons (the mode row and the level row of the
## game choice screen, a Settings row, and an ordinary button) and checks that a slide of more than
## TapButton.DEADZONE that ends on a button changes no choice and leaves no pressed look, while a tap
## still does. tests/ui/test_row_buttons.gd runs it in a child process. Exit code 0 means all checks
## passed. A tool, not a test. From the repo root:
##
##     godot --headless --path . --script res://tests/ui/row_frames.gd

const Helper: GDScript = preload("res://tests/ui/helper.gd")
const WINDOW: Vector2 = Vector2(1080.0, 2767.0)
const SAFE: Rect2 = Rect2(0.0, 102.0, 1080.0, 2601.0)
const SAVE_DIR: String = "user://tests/row_frames"
const SLIDE: float = 80.0

var _sub: SubViewport = null
var _app: App = null
var _checks: int = 0
var _problems: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _run() -> void:
	var fixture: String = "user://tests/row_frames_library"
	_sub = SubViewport.new()
	_sub.size = Vector2i(WINDOW)
	_sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_sub)
	_app = App.new()
	_app.save_dir = SAVE_DIR
	_app.make_audio = false
	_app.auto_front_door = false
	_app.rng = Pcg32.new(11, 7)
	# A build with a level row has a fixture library to give levels to the modes; an older one has only the shipped data.
	if Helper.has_method(&"fixture_library"):
		_app.library = Helper.call(&"fixture_library", fixture, {&"klondike_1": true, &"klondike_3": true, &"freecell": true})
	else:
		_app.library = Helper.library()
	_app.today_override = "2026-11-20"
	_sub.add_child(_app)
	await _frames(3)
	_app.safe_override = SAFE
	_app.apply_layout(WINDOW, SAFE)
	await _frames(3)
	await _game_choice()
	await _settings()
	print("row_frames: %d checks, %d problems" % [_checks, _problems])
	if Helper.has_method(&"remove_fixture"):
		Helper.call(&"remove_fixture", fixture)
	if DirAccess.dir_exists_absolute(SAVE_DIR):
		for file_name: String in DirAccess.get_files_at(SAVE_DIR):
			DirAccess.remove_absolute(SAVE_DIR.path_join(file_name))
		DirAccess.remove_absolute(SAVE_DIR)
	quit(1 if _problems > 0 else 0)


func _game_choice() -> void:
	_app.open_game_choice()
	var choice: GameChoice = _app.top_page() as GameChoice
	await _frames(5)
	var draw1: TapButton = choice.mode_buttons[&"klondike_1"]
	var draw3: TapButton = choice.mode_buttons[&"klondike_3"]
	await _tap(draw3)
	_expect(choice.selected_mode(&"klondike") == &"klondike_3" and draw3.button_pressed and not draw1.button_pressed, "a tap on Draw 3 picks it")
	await _tap(draw1)
	_expect(choice.selected_mode(&"klondike") == &"klondike_1" and draw1.button_pressed and not draw3.button_pressed, "a tap on Draw 1 picks it back")
	for by: Vector2 in [Vector2(SLIDE, 0.0), Vector2(0.0, SLIDE / 2.0), Vector2(SLIDE, SLIDE / 2.0)]:
		await _drag(draw3, by)
		_expect(choice.selected_mode(&"klondike") == &"klondike_1", "mode row, slide %s: the choice is unchanged" % by)
		_expect(not draw3.button_pressed and draw1.button_pressed, "mode row, slide %s: Draw 3 does not look chosen" % by)
		_expect(draw3.get_draw_mode() != BaseButton.DRAW_PRESSED, "mode row, slide %s: no pressed look after the lift" % by)
	await _drag(draw3, Vector2(SLIDE, 0.0))
	(choice.winnable_buttons[&"klondike"] as TapButton).tapped.emit()
	_expect(_app.game != null and _app.game.board.mode == &"klondike_1", "New winnable deal deals what the card shows")
	_app.end_game(false)
	while _app.page_count() > 1:
		_app.pop_page()
	choice = _app.top_page() as GameChoice
	await _frames(3)
	# The level row, on a build that has one (looked up by name, so this file also runs on a build without it).
	if "level_buttons" in choice:
		await _level_row(choice)
	# An ordinary button: a slide starts nothing.
	var pages: int = _app.page_count()
	await _drag(choice.number_buttons[&"klondike"] as TapButton, Vector2(SLIDE, 0.0))
	_expect(_app.page_count() == pages and _app.top_modal() == null, "an ordinary button: a slide opens nothing")


func _level_row(choice: GameChoice) -> void:
	var levels: Dictionary = choice.get(&"level_buttons")[&"klondike"]
	var any: TapButton = levels[&"any"]
	var harder: TapButton = levels[&"harder"]
	_expect(_app.call(&"level_choice", &"klondike_1") == &"any" and any.button_pressed, "the level row starts on Any")
	await _drag(harder, Vector2(SLIDE, 0.0))
	_expect(_app.call(&"level_choice", &"klondike_1") == &"any", "level row: a slide keeps the saved choice")
	_expect(not harder.button_pressed and any.button_pressed, "level row: a slide shows no change")
	await _tap(harder)
	_expect(_app.call(&"level_choice", &"klondike_1") == &"harder" and harder.button_pressed and not any.button_pressed, "level row: a tap still picks")


func _settings() -> void:
	_app.open_settings()
	var screen: SettingsScreen = _app.top_page() as SettingsScreen
	await _frames(5)
	var normal: TapButton = screen.choices["card_size:normal"]
	var large: TapButton = screen.choices["card_size:large"]
	_expect(_app.settings.card_size == &"normal" and normal.button_pressed, "Settings starts on Normal")
	await _drag(large, Vector2(SLIDE, 0.0))
	_expect(_app.settings.card_size == &"normal", "Settings row: a slide changes no setting")
	_expect(not large.button_pressed and normal.button_pressed, "Settings row: a slide shows no change")
	await _tap(large)
	_expect(_app.settings.card_size == &"large" and large.button_pressed and not normal.button_pressed, "Settings row: a tap still changes it")


## Brings the button into view in its scroll list and returns its rect in the window.
func _reveal(button: Control) -> Rect2:
	var node: Node = button.get_parent()
	while node != null:
		var scroll: ScrollContainer = node as ScrollContainer
		if scroll != null:
			scroll.ensure_control_visible(button)
			break
		node = node.get_parent()
	await _frames(3)
	return button.get_global_rect()


func _mouse(pressed: bool, at: Vector2) -> InputEventMouseButton:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = at
	event.global_position = at
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	return event


func _motion(from: Vector2, to: Vector2) -> InputEventMouseMotion:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	event.position = to
	event.global_position = to
	event.relative = to - from
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	return event


## A finger down near the left edge of the button, a slide of `by` in steps (still on the button), a lift.
func _drag(button: Control, by: Vector2) -> void:
	var rect: Rect2 = await _reveal(button)
	var start: Vector2 = rect.position + Vector2(10.0, rect.size.y / 2.0)
	_expect(rect.size.x > SLIDE + 40.0 and rect.size.y > SLIDE / 2.0 + 20.0, "the button is big enough for the slide: %s" % rect)
	_sub.push_input(_mouse(true, start))
	await process_frame
	var at: Vector2 = start
	for i: int in 4:
		var next: Vector2 = start + by * (float(i + 1) / 4.0)
		_sub.push_input(_motion(at, next))
		at = next
		await process_frame
	_sub.push_input(_mouse(false, at))
	await _frames(2)


func _tap(button: Control) -> void:
	var rect: Rect2 = await _reveal(button)
	var at: Vector2 = rect.get_center()
	_sub.push_input(_mouse(true, at))
	await process_frame
	_sub.push_input(_mouse(false, at))
	await _frames(2)


func _expect(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_problems += 1
		printerr("PROBLEM " + what)
