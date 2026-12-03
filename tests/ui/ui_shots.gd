# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## Draws the front door, the game choice, the play screen of every game and Pause on the Fold5
## cover and inner screens and writes screenshots to a folder. Needs a display, so no
## --headless. A tool, not a test (the runner only runs test_*.gd). From the repo root:
##
##     godot --path . --script res://tests/ui/ui_shots.gd -- --out=docs/art/screens
##
## The App runs in a SubViewport of the screen's real pixel size, with the lpx view the app
## uses, so the atlas is baked at the size the phone uses. It saves to its own folder under
## user://, never to the real saves.

const COVER_VIEWPORT: Vector2 = Vector2(1080.0, 2767.0)
const COVER_SAFE: Rect2 = Rect2(0.0, 102.0, 1080.0, 2601.0)
const COVER_PX: Vector2i = Vector2i(904, 2316)
const INNER_VIEWPORT: Vector2 = Vector2(1998.0, 2400.0)
const INNER_SAFE: Rect2 = Rect2(0.0, 0.0, 1998.0, 2261.0)
const INNER_PX: Vector2i = Vector2i(1812, 2176)
const SAVE_DIR: String = "user://tests/ui_shots"

var _out: String = ""
var _sub: SubViewport = null
var _app: App = null


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless" or _out.is_empty():
		printerr("ui_shots.gd needs a display and --out=<folder>.")
		quit(1)
		return
	if not _out.is_absolute_path():
		_out = ProjectSettings.globalize_path("res://").path_join(_out)
	DirAccess.make_dir_recursive_absolute(_out)
	_sub = SubViewport.new()
	_sub.size = COVER_PX
	_sub.size_2d_override = Vector2i(COVER_VIEWPORT)
	_sub.size_2d_override_stretch = true
	_sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_sub)
	_app = App.new()
	_app.save_dir = SAVE_DIR
	_sub.add_child(_app)
	await _frames(5)
	_layout(COVER_VIEWPORT, COVER_SAFE)
	await _frames(60)
	_shot("app_front_door_cover.png")
	_app.open_about()
	await _frames(10)
	_shot("app_about_cover.png")
	_app.open_license(LicenseText.APP)
	await _frames(30)
	_shot("app_license_cover.png")
	_app.pop_page()
	_app.pop_page()
	_app.open_settings()
	await _frames(10)
	_shot("app_settings_cover.png")
	_app.pop_page()
	_app.open_game_choice()
	await _frames(30)
	_shot("app_game_choice_cover.png")
	_app.pop_page()
	for mode: StringName in [&"klondike_1", &"spider_4", &"freecell", &"tripeaks"]:
		_app.request_winnable(mode)
		await _frames(120)
		_shot("app_play_%s_cover.png" % mode)
		var screen: PlayScreen = _app.top_page() as PlayScreen
		if mode == &"klondike_1":
			screen.open_pause()
			await _frames(30)
			_shot("app_pause_cover.png")
			_app.close_all_modals()
		_app.end_game(false)
		_app.pop_page()
	_sub.size = INNER_PX
	_sub.size_2d_override = Vector2i(INNER_VIEWPORT)
	_layout(INNER_VIEWPORT, INNER_SAFE)
	await _frames(60)
	_shot("app_front_door_inner.png")
	_app.open_about()
	await _frames(10)
	_shot("app_about_inner.png")
	_app.pop_page()
	for mode: StringName in [&"klondike_3", &"spider_4", &"freecell", &"tripeaks"]:
		_app.request_winnable(mode)
		await _frames(120)
		_shot("app_play_%s_inner.png" % mode)
		_app.end_game(false)
		_app.pop_page()
	quit(0)


func _layout(window: Vector2, safe: Rect2) -> void:
	_app.safe_override = safe
	_app.apply_layout(window, safe)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _shot(file: String) -> void:
	var image: Image = _sub.get_texture().get_image()
	var path: String = _out.path_join(file)
	print("%s %dx%d: %s" % [path, image.get_width(), image.get_height(), error_string(image.save_png(path))])
