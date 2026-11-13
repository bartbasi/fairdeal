# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## Draws a Spider 4 suits game with TableView on the Fold5 cover and writes screenshots,
## and times a few things. Needs a display, so no --headless. A tool for the render
## engineer, not a test (the runner only runs test_*.gd). From the repo root:
##
##     godot --path . --script res://tests/render/render_shots.gd -- --out=docs/art/screens
##
## The table is drawn in a SubViewport of 904 x 2316 px, the cover's real size, with a 1080 x 2767 lpx view, so there are 0.837
## pixels per lpx, so the atlas is baked at the size the phone uses.

const VIEWPORT: Vector2 = Vector2(1080.0, 2767.0)
const SAFE: Rect2 = Rect2(0.0, 102.0, 1080.0, 2601.0)

var _out: String = ""
var _view: TableView = null
var _sub: SubViewport = null
var _layout: TableLayout = null
var _game: Game = null
var _look: CardLook = CardLook.new()


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless" or _out.is_empty():
		printerr("render_shots.gd needs a display and --out=<folder>.")
		quit(1)
		return
	if not _out.is_absolute_path():
		_out = ProjectSettings.globalize_path("res://").path_join(_out)
	DirAccess.make_dir_recursive_absolute(_out)

	_game = Game.create(&"spider_4", 4417)
	_view = TableView.new()
	_sub = SubViewport.new()
	_sub.size = Vector2i(904, 2316)
	_sub.size_2d_override = Vector2i(VIEWPORT)
	_sub.size_2d_override_stretch = true
	_sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_sub)
	_sub.add_child(_view)
	var probe: PerfProbe = PerfProbe.new()
	root.add_child(probe)
	_build_layout()
	await _frames(4)
	_shot("render_cover_normal.png")
	# Bake time of each style, Normal and Large, each twice (the first pays the font cache).
	for style: StringName in CardLook.STYLES:
		for size: int in [CardLook.NORMAL, CardLook.LARGE]:
			for pass_number: int in 2:
				var other: CardLook = _look.copy()
				other.style = style
				other.size = size
				other.four_color = pass_number == 1
				_view.set_look(other)
				await _frames(3)
				print("bake %s size %d pass %d: atlas %.1f ms, table %.1f ms" % [style, size, pass_number, float(_view.atlas().bake_usec) / 1000.0, float(_view.table_bake_usec) / 1000.0])
		var shown: CardLook = _look.copy()
		shown.style = style
		_view.set_look(shown)
		await _frames(3)
		_shot("render_cover_style_%s.png" % style)
	_view.set_look(_look)
	await _frames(3)

	# A look change: a new atlas, no card moves. One frame later the table must be whole.
	var before: Dictionary = _positions()
	var large: CardLook = _look.copy()
	large.size = CardLook.LARGE
	_look = large
	_view.set_look(large)
	_build_layout()
	await _frames(1)
	_shot("render_cover_large_one_frame_after.png")
	await _frames(3)
	_shot("render_cover_large.png")
	print("positions kept after set_look: %s" % (_positions() == before))

	# A drag, a hint and the reduced motion outline.
	var board: Board = _game.board
	var column: int = 1
	var top: int = board.size(column) - 1
	var uids: PackedInt32Array = PackedInt32Array([Card.uid(board.card(column, top))])
	_view.show_hint(uids, _layout.card_rect(board, 5, board.size(5) - 1))
	var lifted: PackedInt32Array = PackedInt32Array([Card.uid(board.card(3, board.size(3) - 1)), Card.uid(board.card(3, board.size(3) - 2))])
	_view.lift(lifted)
	_view.drag_to(Vector2(130.0, 400.0))
	await _frames(4)
	_shot("render_cover_drag_hint.png")
	_view.put_back()
	_view.clear_hint()
	_view.set_reduced_motion(true)
	_view.shake(PackedInt32Array([Card.uid(board.card(7, board.size(7) - 1))]))
	await _frames(3)
	_shot("render_cover_cue.png")
	_view.set_reduced_motion(false)
	_view.flush()

	# The deal, sampled while it flies.
	for i: int in 4:
		_view.play_deal(_layout.placements(_game.board))
		await _frames(8 * (i + 1))
		_shot("render_cover_deal_%d.png" % i)
		_view.flush()
	await _frames(3)
	_shot("render_cover_dealt.png")

	# Frame times with no screenshots: a deal, a 12 card drag, and idle with a hint.
	probe.set_scene("deal")
	_view.play_deal(_layout.placements(_game.board))
	while _view.is_busy():
		await process_frame
	probe.set_scene("drag")
	var group: PackedInt32Array = PackedInt32Array()
	for k: int in 12:
		group.append(Card.uid(_game.board.card(2, k % _game.board.size(2))))
	_view.lift(group)
	for i: int in 120:
		_view.drag_to(Vector2(sin(float(i) * 0.1) * 300.0, float(i) * 6.0))
		await process_frame
	_view.put_back()
	probe.set_scene("idle")
	for i: int in 120:
		await process_frame
	probe.set_scene("end")
	quit(0)


func _build_layout() -> void:
	_layout = TableLayout.build(&"spider_4", VIEWPORT, SAFE, _look, false)
	_view.set_layout_rects(Rect2(Vector2.ZERO, VIEWPORT), _layout.pile_rects, _layout.card_size)
	_view.set_slots(_layout.slots(_game.board))
	_view.show_cards(_layout.placements(_game.board), false)


func _positions() -> Dictionary:
	var result: Dictionary = {}
	for pile: int in _game.board.pile_count():
		for k: int in _game.board.size(pile):
			var uid: int = Card.uid(_game.board.card(pile, k))
			result[uid] = _view.card_rect(uid)
	return result


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _shot(file: String) -> void:
	var image: Image = _sub.get_texture().get_image()
	var path: String = _out.path_join(file)
	print("%s %dx%d: %s" % [path, image.get_width(), image.get_height(), error_string(image.save_png(path))])
