# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## Seeded walks through real games: Game events go to TableView through
## TableLayout.placements(), and after every step the view equals the board. The walks mix
## instant steps, animated steps one at a time, queued chains of auto-moves, and undo.

const Helper := preload("res://tests/render/helper.gd")


## The view must show exactly `board`: every card at the place the layout gives it, in its
## z, face up or down as the board says, and nothing else.
func _check(view: TableView, layout: TableLayout, board: Board, label: String) -> void:
	var placements: Dictionary = layout.placements(board)
	assert_eq(view.card_count(), placements.size(), "%s: card count" % label)
	assert_false(view.is_busy(), "%s: idle" % label)
	for uid: int in placements:
		var p: Dictionary = placements[uid]
		var sprite: Sprite2D = view.card_sprite(uid)
		if sprite == null:
			fail("%s: card %d has no node" % [label, uid])
			return
		if view.card_rect(uid) != (p["rect"] as Rect2) or sprite.z_index != int(p["z"]) \
				or view.card_shows_face(uid) != Card.is_up(p["card"]) or sprite.modulate.a != 1.0 or not sprite.visible:
			fail("%s: card %s is not as the board says" % [label, Card.text(p["card"])])
			return
		# The cell: the back, the face, or at Large the compact face (ARCH 10.2).
		var atlas: CardAtlas = view.atlas()
		var face: int = Card.face(p["card"])
		var cell: int = CardAtlas.BACK
		if Card.is_up(p["card"]):
			cell = CardAtlas.COMPACT_FIRST + face if (p["compact"] as bool and atlas.has_compact) else face
		if sprite.region_rect != atlas.region(cell):
			fail("%s: card %s shows the wrong cell, wanted %d" % [label, Card.text(p["card"]), cell])
			return


func _show(view: TableView, layout: TableLayout, board: Board, mode: int) -> void:
	view.set_slots(layout.slots(board))
	view.show_cards(layout.placements(board), mode != 0)


## Plays moves chosen by `pick` (a seeded generator, or a stored line) and feeds the view.
func _walk(mode: StringName, deal: int, seed_value: int, steps: int, line: PackedInt32Array, reduced: bool, large: bool = false) -> Dictionary:
	var game: Game = Game.create(mode, deal)
	var look: CardLook = CardLook.new()
	look.size = CardLook.LARGE if large else CardLook.NORMAL
	# A Large walk uses a short window, so the columns squeeze and cards go compact and back.
	var viewport: Vector2 = Vector2(1080.0, 1050.0) if large else Helper.COVER_VIEWPORT
	var safe: Rect2 = Rect2(0.0, 102.0, 1080.0, 850.0) if large else Helper.COVER_SAFE
	var layout: TableLayout = TableLayout.build(mode, viewport, safe, look, false)
	var view: TableView = Helper.make_view()
	view.set_look(look)
	view.set_reduced_motion(reduced)
	view.set_layout_rects(Rect2(Vector2.ZERO, viewport), layout.pile_rects, layout.card_size)
	_show(view, layout, game.board, 0)
	_check(view, layout, game.board, "%s start" % mode)
	var rng: Pcg32 = Pcg32.new(seed_value, 11)
	var played: int = 0
	var seen: Dictionary = {"deal_row": 0, "runs": 0, "flipped": 0, "undo": 0, "events": 0, "compact": 0}
	for i: int in steps:
		if game.is_won():
			break
		var how: int = i % 3  # 0 instant, 1 animated and drained, 2 queued chain then drained
		var undone: bool = false
		var events: Array[Dictionary] = []
		if not line.is_empty():
			if played >= line.size():
				break
			events = game.play(line[played], true)
			played += 1
		elif rng.below(7) == 0 and game.can_undo():
			game.undo()
			undone = true
			seen["undo"] += 1
		else:
			var moves: PackedInt32Array = Rules.legal_moves(game.board)
			if moves.is_empty():
				break
			events = game.play(moves[rng.below(moves.size())], true)
		if undone:
			_show(view, layout, game.board, how)
		else:
			if events.is_empty():
				fail("a legal move gave no events")
				break
			for event: Dictionary in events:
				seen["events"] += 1
				seen["runs"] += int(event["runs"])
				seen["flipped"] += int(event["flipped"])
				seen["deal_row"] += 1 if event["kind"] == &"deal_row" else 0
				_show(view, layout, event["board"], how)
				if how == 1:
					assert_true(Helper.drain(view))
		assert_true(Helper.drain(view))
		_check(view, layout, game.board, "%s step %d" % [mode, i])
		for p: Dictionary in layout.placements(game.board).values():
			seen["compact"] += 1 if p["compact"] else 0
		if get_failures_count() > 0:
			break
	view.free()
	return seen


func get_failures_count() -> int:
	return failures.size()


func test_a_seeded_spider_walk_keeps_the_view_equal_to_the_board() -> void:
	_walk(&"spider_4", 1, 101, 150, PackedInt32Array(), false)


func test_a_seeded_one_suit_spider_walk_keeps_the_view_equal_to_the_board() -> void:
	_walk(&"spider_1", 3, 202, 150, PackedInt32Array(), false)


func test_a_seeded_klondike_walk_keeps_the_view_equal_to_the_board() -> void:
	_walk(&"klondike_3", 1, 303, 150, PackedInt32Array(), false)
	_walk(&"klondike_1", 2, 404, 150, PackedInt32Array(), false)


func test_a_seeded_walk_keeps_the_view_equal_to_the_board_under_reduced_motion() -> void:
	_walk(&"spider_1", 5, 505, 100, PackedInt32Array(), true)
	_walk(&"klondike_3", 4, 606, 100, PackedInt32Array(), true)


## At Large the columns squeeze, so cards go compact and back: every step ends in the right cell.
func test_a_seeded_walk_at_large_keeps_every_card_in_the_right_cell() -> void:
	var seen: Dictionary = _walk(&"spider_4", 1, 707, 150, PackedInt32Array(), false, true)
	assert_true(seen["compact"] > 0, "the walk really had compact cards: %s" % seen)
	_walk(&"spider_1", 3, 808, 150, PackedInt32Array(), true, true)
	_walk(&"klondike_3", 1, 909, 150, PackedInt32Array(), false, true)
	seen = _walk(&"freecell", 1, 111, 150, PackedInt32Array(), false, true)
	assert_true(seen["compact"] > 0, "FreeCell too: %s" % seen)


## A proven line to a win in one suit Spider: row deals, flips and every run leaving.
func test_a_proven_spider_win_line_keeps_the_view_equal_to_the_board() -> void:
	var library: DealLibrary = DealLibrary.load_from()
	var deal: int = library.deal_at(&"spider_1", 0)
	var line: PackedInt32Array = library.line(&"spider_1", deal)
	assert_false(line.is_empty(), "the library holds a line for its first deal")
	var seen: Dictionary = _walk(&"spider_1", deal, 7, line.size(), line, false)
	assert_true(seen["deal_row"] >= 1 and seen["runs"] >= 8 and seen["flipped"] >= 1, "the line covers row deals, flips and every run: %s" % seen)
	_walk(&"spider_1", deal, 8, line.size(), line, true)
	_walk(&"spider_1", deal, 9, line.size(), line, false, true)
