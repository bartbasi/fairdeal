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
##
## Round B adds: render_cover_large_compact.png (a squeezed Large column with compact cards),
## render_win_<style>_mid.png and _end.png (a frame of each style's win animation), and printed
## bake numbers for the cover's Spider card and the largest card, at Normal and Large.
##
## Round C adds: render_win_landscape_<style>.png, the finished win of each style on the inner screen
## (1998 x 2400 lpx, 1812 x 2176 px) with the area of ARCH 10.2: the columns' width and the whole
## height. A translucent red band marks the HUD's side column, where no card may land.

const VIEWPORT: Vector2 = Vector2(1080.0, 2767.0)
const SAFE: Rect2 = Rect2(0.0, 102.0, 1080.0, 2601.0)
const INNER: Vector2 = Vector2(1998.0, 2400.0)
const INNER_PX: Vector2i = Vector2i(1812, 2176)
const INNER_SIDE: float = 420.0  ## the HUD's side column (ARCH 10.3.1)

var _out: String = ""
var _view: TableView = null
var _sub: SubViewport = null
var _layout: TableLayout = null
var _game: Game = null
var _mode: StringName = &"spider_4"
var _settled_at: int = -1
var _look: CardLook = CardLook.new()
var _viewport: Vector2 = VIEWPORT
var _safe: Rect2 = SAFE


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

	await _compact_shot()
	await _win_shots(probe)
	await _landscape_win_shots()
	await _bake_numbers()
	probe.set_scene("end")
	quit(0)


func _build_layout() -> void:
	_layout = TableLayout.build(_mode, _viewport, _safe, _look, false)
	_view.set_layout_rects(Rect2(Vector2.ZERO, _viewport), _layout.pile_rects, _layout.card_size)
	_view.set_slots(_layout.slots(_game.board))
	_view.show_cards(_layout.placements(_game.board), false)


## Spider 4 suits at Large with one long column (5 face down, 25 face up), so the cards below the
## top eleven are squeezed and show the compact face (ARCH 9.3, 9.4).
func _compact_shot() -> void:
	var large: CardLook = CardLook.new()
	large.size = CardLook.LARGE
	_look = large
	_view.set_look(large)
	_mode = &"spider_4"
	_build_layout()
	var board: Board = Board.new(_mode)
	var deck: PackedInt32Array = Deal.deck(_mode)
	var column: PackedInt32Array = PackedInt32Array()
	for i: int in 5:
		column.append(deck[i])
	for i: int in 25:
		column.append(deck[(i % 4) * 13 + (12 - i % 13)] | Card.UP)
	board.set_pile(1, column)
	var taken: Dictionary = {}
	for card: int in column:
		taken[Card.uid(card)] = true
	var rest: int = 0
	for card: int in deck:
		if taken.has(Card.uid(card)):
			continue
		if rest < 9:
			board.put(0, card)  # the stock
		elif rest < 33:
			board.put(2 + (rest - 9) % 9, card | Card.UP)
		else:
			break
		rest += 1
	var placements: Dictionary = _layout.placements(board)
	var compact: int = 0
	for entry: Dictionary in placements.values():
		compact += 1 if entry["compact"] else 0
	print("compact cards in the long column: %d" % compact)
	_view.set_slots(_layout.slots(board))
	_view.show_cards(placements, false)
	await _frames(4)
	_shot("render_cover_large_compact.png")
	_look = CardLook.new()
	_view.set_look(_look)
	_build_layout()
	await _frames(2)


## One mid flight frame and one finished frame of each style's win, on a Klondike deal (52
## cards), with the frame times and draw calls of the win.
func _win_shots(probe: PerfProbe) -> void:
	_game = Game.create(&"klondike_1", 1)
	_mode = &"klondike_1"
	for style: StringName in CardLook.STYLES:
		var look: CardLook = CardLook.new()
		look.style = style
		_look = look
		_view.set_look(look)
		_build_layout()
		await _frames(4)
		probe.set_scene("win")
		_settled_at = -1
		var started: int = Time.get_ticks_msec()
		_view.settled.connect(func() -> void: _settled_at = Time.get_ticks_msec() - started, CONNECT_ONE_SHOT)
		_view.play_win()
		await create_timer(1.0).timeout
		_shot("render_win_%s_mid.png" % style)
		await create_timer(2.2).timeout
		_shot("render_win_%s_end.png" % style)
		var calls: int = int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		print("win %s: settled after %d ms, %d draw calls in the frame, %d particles" % [style, _settled_at, calls, WinPlan.particle_count(style)])
		await create_timer(2.0).timeout
		_view.stop_win()
		await _frames(2)
	_game = Game.create(&"spider_4", 4417)
	_mode = &"spider_4"
	_look = CardLook.new()
	_view.set_look(_look)
	_build_layout()
	await _frames(2)


## The finished win of each style on the inner screen's landscape size, with the area the play
## screen passes (the columns' width, the whole height). The HUD's side column is marked in red.
func _landscape_win_shots() -> void:
	_viewport = INNER
	_safe = Rect2(0.0, 0.0, INNER.x, INNER.y - 64.0)
	_sub.size = INNER_PX
	_sub.size_2d_override = Vector2i(INNER)
	_game = Game.create(&"klondike_1", 1)
	_mode = &"klondike_1"
	var band: ColorRect = ColorRect.new()
	band.color = Color(1.0, 0.0, 0.0, 0.3)
	band.z_index = 4000
	_sub.add_child(band)
	for style: StringName in CardLook.STYLES:
		var look: CardLook = CardLook.new()
		look.style = style
		_look = look
		_view.set_look(look)
		_build_layout()
		await _frames(4)
		var area: Rect2 = Rect2(_layout.columns.position.x, 0.0, _layout.columns.size.x, INNER.y)
		var side_x: float = 0.0 if _layout.columns.position.x > INNER_SIDE * 0.5 else area.end.x
		band.position = Vector2(side_x, 0.0)
		band.size = Vector2(INNER.x - area.size.x, INNER.y)
		print("landscape win %s: area %s" % [style, area])
		_view.play_win(area)
		await create_timer(3.2).timeout
		_shot("render_win_landscape_%s.png" % style)
		_view.stop_win()
		await _frames(2)
	band.queue_free()
	_viewport = VIEWPORT
	_safe = SAFE
	_sub.size = Vector2i(904, 2316)
	_sub.size_2d_override = Vector2i(VIEWPORT)
	_game = Game.create(&"spider_4", 4417)
	_mode = &"spider_4"
	_look = CardLook.new()
	_view.set_look(_look)
	_build_layout()
	await _frames(2)


## Atlas size and bake time at Normal and Large, for the cover's Spider card and for the largest
## card of ARCH 12.1 (Klondike on the inner screen, 212 x 297 lpx at 0.907, 192 x 268 px). The bake
## time is the draw commands; the frame time is the whole frame that bakes, the GPU included.
func _bake_numbers() -> void:
	var cases: Array[Array] = [
		["cover Spider card", Vector2(100.0, 140.0), 0.837, Rect2(0.0, 0.0, 1080.0, 2767.0)],
		["largest card", Vector2(212.0, 297.0), 0.907, Rect2(0.0, 0.0, 1998.0, 2400.0)],
	]
	for entry: Array in cases:
		var sub: SubViewport = SubViewport.new()
		var table: Rect2 = entry[3]
		sub.size = Vector2i(table.size * float(entry[2]))
		sub.size_2d_override = Vector2i(table.size)
		sub.size_2d_override_stretch = true
		sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(sub)
		var view: TableView = TableView.new()
		sub.add_child(view)
		view.pixel_scale_override = entry[2]
		var piles: Array[Rect2] = [Rect2(Vector2(20.0, 200.0), entry[1])]
		for size: int in [CardLook.NORMAL, CardLook.LARGE, CardLook.NORMAL, CardLook.LARGE]:
			var look: CardLook = CardLook.new()
			look.size = size
			var t0: int = Time.get_ticks_usec()
			view.set_look(look)
			view.set_layout_rects(table, piles, entry[1])
			await process_frame
			var frame_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
			var atlas: CardAtlas = view.atlas()
			print("%s, size %d: atlas %dx%d px (%.1f MB), card %dx%d px, draw commands %.1f ms, frame %.1f ms, table %.1f ms" % [
				entry[0], size, atlas.size_px.x, atlas.size_px.y, float(atlas.bytes()) / 1048576.0,
				atlas.card_px.x, atlas.card_px.y, float(atlas.bake_usec) / 1000.0, frame_ms, float(view.table_bake_usec) / 1000.0])
		sub.queue_free()
		await process_frame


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
