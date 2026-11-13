# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## Draws the cover Spider slice on the Fold5 cover and inner screens and writes screenshots
## to docs/art/screens/slice_*.png. Needs a display, so no --headless. A tool, not a test
## (the runner only runs test_*.gd). From the repo root:
##
##     godot --path . --script res://tests/ui/ui_shots.gd -- --out=docs/art/screens
##
## The slice is drawn in a SubViewport of the screen's real pixel size, with the lpx view
## the app uses, so the atlas is baked at the size the phone uses.

const SCENE: PackedScene = preload("res://scenes/ui/cover_slice.tscn")
const COVER_VIEWPORT: Vector2 = Vector2(1080.0, 2767.0)
const COVER_SAFE: Rect2 = Rect2(0.0, 102.0, 1080.0, 2601.0)
const COVER_PX: Vector2i = Vector2i(904, 2316)
const INNER_VIEWPORT: Vector2 = Vector2(1998.0, 2400.0)
const INNER_SAFE: Rect2 = Rect2(0.0, 0.0, 1998.0, 2261.0)
const INNER_PX: Vector2i = Vector2i(1812, 2176)

var _out: String = ""
var _sub: SubViewport = null
var _slice: CoverSlice = null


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
	_slice = SCENE.instantiate() as CoverSlice
	_slice.safe_override = COVER_SAFE
	_sub.add_child(_slice)
	await _frames(200)
	_shot("slice_cover_normal.png")

	# A row deal by tapping the stock, then a column move by tap, as a player would.
	_slice.tap(Vector2i(0, -1))
	await _frames(90)
	_shot("slice_cover_row_deal.png")
	var deal_before: int = _slice.game.deal
	var moved: int = 0
	for pile: int in range(1, 11):
		var top: int = _slice.game.board.size(pile) - 1
		var code: int = Rules.tap_move(_slice.game.board, pile, top, -1)
		if code > 0:
			_slice.tap(Vector2i(pile, top))
			moved += 1
			break
	await _frames(60)

	_slice.set_card_size(CardLook.LARGE)
	await _frames(30)
	_shot("slice_cover_large.png")
	_slice.toggle_long_view()
	await _frames(30)
	_shot("slice_cover_long_large.png")
	_slice.set_card_size(CardLook.NORMAL)
	await _frames(30)
	_shot("slice_cover_long_normal.png")
	_slice.toggle_long_view()
	await _frames(10)

	# Unfold: the window becomes the inner screen. The game stays.
	_slice.safe_override = INNER_SAFE
	_sub.size = INNER_PX
	_sub.size_2d_override = Vector2i(INNER_VIEWPORT)
	await _frames(60)
	_shot("slice_inner_normal.png")
	_slice.set_card_size(CardLook.LARGE)
	await _frames(30)
	_shot("slice_inner_large.png")
	_slice.toggle_long_view()
	await _frames(30)
	_shot("slice_inner_long_large.png")
	_slice.toggle_long_view()

	# Fold again.
	_slice.safe_override = COVER_SAFE
	_sub.size = COVER_PX
	_sub.size_2d_override = Vector2i(COVER_VIEWPORT)
	await _frames(60)
	_shot("slice_cover_after_fold.png")
	print("deal kept: %s, layout landscape: %s, tap moves made: %d" % [_slice.game.deal == deal_before, _slice.layout.landscape, moved])
	quit(0)


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _shot(file: String) -> void:
	var image: Image = _sub.get_texture().get_image()
	var path: String = _out.path_join(file)
	print("%s %dx%d: %s" % [path, image.get_width(), image.get_height(), error_string(image.save_png(path))])
