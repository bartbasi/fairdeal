# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## Opens every kind of modal panel in a real scene tree and lets real frames run, then reads the
## rects of the panel and of every button. The test runner works before the tree runs, so the unit
## tests of tests/ui/test_modals.gd cannot see what containers do over frames (QA H2). This tool can,
## with or without a display. Exit code 0 means every panel lay inside the safe area with every
## button inside it, at once and after the frames. A tool, not a test. From the repo root:
##
##     godot --headless --path . --script res://tests/ui/modal_frames.gd

const COVER_VIEWPORT: Vector2 = Vector2(1080.0, 2767.0)
const COVER_SAFE: Rect2 = Rect2(0.0, 102.0, 1080.0, 2601.0)
const COVER_PX: Vector2i = Vector2i(904, 2316)
const INNER_VIEWPORT: Vector2 = Vector2(1998.0, 2400.0)
const INNER_SAFE: Rect2 = Rect2(0.0, 0.0, 1998.0, 2261.0)
const INNER_PX: Vector2i = Vector2i(1812, 2176)
const SHORT_VIEWPORT: Vector2 = Vector2(1998.0, 700.0)
const SHORT_SAFE: Rect2 = Rect2(0.0, 0.0, 1998.0, 700.0)
const SHORT_PX: Vector2i = Vector2i(1812, 635)
const SAVE_DIR: String = "user://tests/modal_frames"

var _sub: SubViewport = null
var _app: App = null
var _problems: int = 0
var _checked: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _run() -> void:
	_sub = SubViewport.new()
	_sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_sub.size_2d_override_stretch = true
	root.add_child(_sub)
	_app = App.new()
	_app.save_dir = SAVE_DIR
	_app.make_audio = false
	_app.auto_front_door = false
	_sub.add_child(_app)
	await _frames(3)
	var changed: Settings = _app.settings.copy()
	changed.auto_move = false
	changed.reduce_motion = true
	_app.apply_settings(changed)
	await _each_window("cover", COVER_PX, COVER_VIEWPORT, COVER_SAFE, false)
	await _each_window("inner", INNER_PX, INNER_VIEWPORT, INNER_SAFE, false)
	await _each_window("short", SHORT_PX, SHORT_VIEWPORT, SHORT_SAFE, true)
	print("modal_frames: %d panels checked, %d problems" % [_checked, _problems])
	quit(1 if _problems > 0 else 0)


func _each_window(tag: String, pixels: Vector2i, window: Vector2, safe: Rect2, scrolls: bool) -> void:
	_sub.size = pixels
	_sub.size_2d_override = Vector2i(window)
	_app.safe_override = safe
	_app.apply_layout(window, safe)
	await _frames(3)
	_app.request_winnable(&"freecell")
	var screen: PlayScreen = _app.top_page() as PlayScreen
	await _frames(30)
	screen.play_move(_app.library.line(&"freecell", screen.game.deal)[0])
	await _frames(5)
	screen.open_pause()
	await _look(tag + " Pause", window, safe, scrolls)
	screen.ask_end_game()
	await _look(tag + " End game confirm", window, safe, scrolls)
	_app.close_all_modals()
	screen.ask_restart()
	await _look(tag + " Restart confirm", window, safe, scrolls)
	_app.close_all_modals()
	_app.open_number_dialog(&"freecell")
	await _look(tag + " Deal number", window, safe, scrolls)
	_app.close_all_modals()
	screen.won_result = {"best": [&"best_score", &"fewest_moves", &"best_time"], "unlocked": [&"table_2", &"back_2"]}
	var timer: Settings = _app.settings.copy()
	timer.show_timer = true
	_app.apply_settings(timer)
	EndPanel.open(_app, screen, true)
	await _look(tag + " You won", window, safe, scrolls)
	_app.close_all_modals()
	EndPanel.open(_app, screen, false)
	await _look(tag + " Game ended", window, safe, scrolls)
	_app.close_all_modals()
	timer.show_timer = false
	_app.apply_settings(timer)
	_app.end_game(false)
	_app.pop_page()
	# The no moves panel: TriPeaks deal 1, drawn until the rules find no move.
	_app.request_number(&"tripeaks", 1)
	var peaks: PlayScreen = _app.top_page() as PlayScreen
	await _frames(30)
	for i: int in 40:
		if Rules.legal_moves(peaks.game.board).is_empty():
			break
		peaks.tap(Vector2i(0, -1))
		await _frames(3)
	for i: int in 120:
		if _app.top_modal() != null:
			break
		await process_frame   # the last card is still landing: the panel opens when it has
	await _look(tag + " No more moves", window, safe, scrolls)
	_app.close_all_modals()
	_app.end_game(false)
	_app.pop_page()


## Reads the top modal right after it opened, then after 1, 5 and 60 frames.
func _look(name: String, window: Vector2, safe: Rect2, scrolls: bool) -> void:
	var waited: int = 0
	for step: int in [0, 1, 4, 55]:
		if step > 0:
			await _frames(step)
		waited += step
		_check(name, waited, window, safe, scrolls)


func _check(name: String, waited: int, window: Vector2, safe: Rect2, scrolls: bool) -> void:
	var modal: ModalPanel = _app.top_modal() as ModalPanel
	_checked += 1
	if modal == null:
		_fail("%s after %d frames: no modal is open" % [name, waited])
		return
	var rect: Rect2 = modal.panel_rect()
	if not safe.grow(0.5).encloses(rect):
		_fail("%s after %d frames: the panel %s is not inside the safe area %s of the window %s" % [name, waited, rect, safe, window])
	if scrolls:
		# What does not fit scrolls: a button below the panel's bottom is reached by scrolling, so only the
		# scroll area's own bar is read here.
		var bar: VScrollBar = modal._scroll.get_v_scroll_bar()
		if waited >= 5 and name.contains("Pause") and not bar.max_value > bar.page:
			_fail("%s after %d frames: the short window should scroll (max %s, page %s)" % [name, waited, bar.max_value, bar.page])
		if waited == 60:
			print("ok %s: panel %s in safe %s, scroll max %s page %s" % [name, rect, safe, bar.max_value, bar.page])
		return
	for button: TapButton in modal.buttons():
		var at: Rect2 = button.get_global_rect()
		if not rect.grow(0.5).encloses(at):
			_fail("%s after %d frames: the %s button %s is not inside the panel %s" % [name, waited, button.text, at, rect])
		if at.size.y < Layout.MIN_TOUCH - 1.0:
			_fail("%s after %d frames: the %s button is %s high" % [name, waited, button.text, at.size.y])
	if waited == 60:
		print("ok %s: panel %s in safe %s" % [name, rect, safe])


func _fail(message: String) -> void:
	_problems += 1
	printerr("PROBLEM " + message)
