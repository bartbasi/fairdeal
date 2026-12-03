# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## The compact cells of the Large atlas and the "compact" key of show_cards() (ARCH 9.3, 10.2).

const Helper := preload("res://tests/render/helper.gd")

var _views: Array[TableView] = []


func after_each() -> void:
	for view: TableView in _views:
		view.free()
	_views.clear()


func _view(size: int) -> TableView:
	var view: TableView = Helper.make_view()
	var look: CardLook = CardLook.new()
	look.size = size
	view.set_look(look)
	Helper.setup(view)
	_views.append(view)
	return view


## Five face up cards of one column, fanned by `step`, with the compact marks given.
func _column(marks: Array[bool], step: float = 66.0, pile: int = 1, with_key: bool = true) -> Dictionary:
	var piles: Array[Rect2] = Helper.spider_piles()
	var result: Dictionary = {}
	for k: int in marks.size():
		var card: int = Card.make(k % 4, 13 - k, 0) | Card.UP
		var rect: Rect2 = piles[pile]
		rect.position.y += step * float(k)
		var entry: Dictionary = {"card": card, "rect": rect, "z": k + 1, "pile": pile}
		if with_key:
			entry["compact"] = marks[k]
		result[Card.uid(card)] = entry
	return result


## The cell a sprite shows, by looking its region up in the atlas. -1 when it is none of them.
func _cell(view: TableView, uid: int) -> int:
	var region: Rect2 = view.card_sprite(uid).region_rect
	var atlas: CardAtlas = view.atlas()
	for cell: int in atlas.columns * atlas.rows:
		if atlas.region(cell) == region:
			return cell
	return -1


func _uid(suit: int, rank: int) -> int:
	return Card.uid(Card.make(suit, rank, 0))


# The atlas -------------------------------------------------------------------------------


func test_normal_is_an_8_by_8_grid_with_no_compact_cells() -> void:
	var atlas: CardAtlas = CardAtlas.plan(Vector2(100.0, 140.0), 0.837)
	assert_eq(atlas.columns, 8)
	assert_eq(atlas.rows, 8)
	assert_false(atlas.has_compact)
	assert_eq(atlas.size_px, Vector2i(704, 976), "ARCH 12.1: 704 x 976 at the cover's Spider card")


func test_large_is_a_12_by_10_grid_with_a_compact_cell_for_every_face() -> void:
	var atlas: CardAtlas = CardAtlas.plan(Vector2(100.0, 140.0), 0.837, true)
	assert_eq(atlas.columns, 12)
	assert_eq(atlas.rows, 10)
	assert_true(atlas.has_compact)
	assert_eq(atlas.size_px, Vector2i(1056, 1220), "ARCH 12.1: 1056 x 1220 at the cover's Spider card")
	assert_eq(CardAtlas.compact_cell(0, 1), 64)
	assert_eq(CardAtlas.compact_cell(3, 13), 64 + 51)
	assert_eq(CardAtlas.compact_cell(2, 5), 64 + CardAtlas.face_cell(2, 5))
	var cells: Dictionary = {}
	for face: int in 52:
		cells[face] = true
		cells[64 + face] = true
	cells[CardAtlas.BACK] = true
	for slot: int in CardArt.Slot.size():
		cells[CardAtlas.slot_cell(slot)] = true
	assert_eq(cells.size(), 52 + 52 + 1 + 9, "114 cells used, none twice")
	for cell: int in cells:
		assert_true(cell < atlas.columns * atlas.rows)
		assert_true(Rect2(Vector2.ZERO, Vector2(atlas.size_px)).encloses(atlas.region(cell)), "cell %d inside the texture" % cell)


func test_no_two_cells_of_a_large_atlas_touch() -> void:
	var atlas: CardAtlas = CardAtlas.plan(Vector2(100.0, 140.0), 0.837, true)
	var used: Array[int] = []
	for cell: int in 116:
		if cell < CardAtlas.USED or cell >= CardAtlas.COMPACT_FIRST:
			used.append(cell)
	for a: int in used.size():
		for b: int in range(a + 1, used.size()):
			assert_false(atlas.region(used[a]).grow(1.0).intersects(atlas.region(used[b]).grow(1.0)), "cells %d and %d" % [used[a], used[b]])


func test_the_large_atlas_stays_inside_the_budget_at_every_card_size() -> void:
	# ARCH 12.1: 4.9 MB on the cover's Spider card, 11.8 MB on the inner screen's, 24.4 MB at 192 x 268 px.
	var cover: CardAtlas = CardAtlas.plan(Vector2(100.0, 140.0), 0.837, true)
	assert_true(cover.bytes() < 5 * 1024 * 1024)
	var inner: CardAtlas = CardAtlas.plan(Vector2(145.0, 203.0), 0.907, true)
	assert_eq(inner.size_px, Vector2i(1632, 1890))
	var largest: CardAtlas = CardAtlas.plan(Vector2(212.0, 297.0), 0.907, true)
	assert_eq(largest.card_px, Vector2i(193, 270))
	assert_true(largest.size_px.x <= 4096 and largest.size_px.y <= 4096)
	assert_true(largest.bytes() <= CardAtlas.MAX_BYTES, "%d bytes" % largest.bytes())
	var biggest_in_budget: CardAtlas = CardAtlas.plan(Vector2(192.0, 268.0), 1.0, true)
	assert_eq(biggest_in_budget.size_px, Vector2i(2352, 2720))
	assert_true(biggest_in_budget.bytes() <= CardAtlas.MAX_BYTES)
	# Any card up to 405 px tall keeps both sides within 4,096 px.
	var tall: CardAtlas = CardAtlas.plan(Vector2(289.0, 405.0), 1.0, true)
	assert_true(tall.size_px.x <= 4096 and tall.size_px.y <= 4096)


func test_a_view_bakes_the_grid_of_its_size() -> void:
	var normal: TableView = _view(CardLook.NORMAL)
	assert_false(normal.atlas().has_compact)
	var large: TableView = _view(CardLook.LARGE)
	assert_true(large.atlas().has_compact)
	assert_eq(large.atlas().columns, 12)


# Which cell a card shows ----------------------------------------------------------------------


func test_a_compact_card_shows_its_compact_cell_at_large() -> void:
	var view: TableView = _view(CardLook.LARGE)
	view.show_cards(_column([false, true, true, false]), false)
	var atlas: CardAtlas = view.atlas()
	var plain: Array[int] = [0, 3]
	for k: int in 4:
		var uid: int = _uid(k % 4, 13 - k)
		var face: int = Card.face(Card.make(k % 4, 13 - k, 0))
		var expected: int = face if plain.has(k) else 64 + face
		assert_eq(_cell(view, uid), expected, "card %d" % k)
		assert_true(view.card_shows_face(uid))
	assert_not_null(atlas)


func test_a_compact_card_shows_its_face_cell_at_normal() -> void:
	var view: TableView = _view(CardLook.NORMAL)
	view.show_cards(_column([true, true, false]), false)
	for k: int in 3:
		var face: int = Card.face(Card.make(k % 4, 13 - k, 0))
		assert_eq(_cell(view, _uid(k % 4, 13 - k)), face, "Normal has no compact cell")


func test_a_missing_compact_key_means_false() -> void:
	var view: TableView = _view(CardLook.LARGE)
	view.show_cards(_column([true, true, true], 66.0, 1, false), false)
	for k: int in 3:
		var face: int = Card.face(Card.make(k % 4, 13 - k, 0))
		assert_eq(_cell(view, _uid(k % 4, 13 - k)), face)


func test_a_face_down_card_never_shows_a_compact_cell() -> void:
	var view: TableView = _view(CardLook.LARGE)
	var placements: Dictionary = _column([true, true])
	for uid: int in placements:
		var entry: Dictionary = placements[uid]
		var card: int = entry["card"]
		entry["card"] = card & ~Card.UP
	view.show_cards(placements, false)
	for uid: int in placements:
		assert_eq(_cell(view, uid), CardAtlas.BACK)


func test_the_instant_path_and_flush_put_every_card_in_the_cell_of_the_end() -> void:
	var view: TableView = _view(CardLook.LARGE)
	view.show_cards(_column([false, false, false]), false)
	var after: Dictionary = _column([true, true, false])
	view.show_cards(after, true)
	view.flush()
	for k: int in 3:
		var face: int = Card.face(Card.make(k % 4, 13 - k, 0))
		assert_eq(_cell(view, _uid(k % 4, 13 - k)), face if k == 2 else 64 + face, "card %d after flush" % k)
	view.show_cards(_column([false, false, false]), false)
	for k: int in 3:
		assert_eq(_cell(view, _uid(k % 4, 13 - k)), Card.face(Card.make(k % 4, 13 - k, 0)))


# Cards covered or uncovered during a step -------------------------------------------------------


## Card 0 of a column is covered by a card that slides in from another column, and card 1 is
## uncovered by one that leaves.
func test_a_card_that_is_covered_shows_its_whole_face_until_the_step_ends() -> void:
	var view: TableView = _view(CardLook.LARGE)
	var piles: Array[Rect2] = Helper.spider_piles()
	var king: int = Card.make(3, 13, 0) | Card.UP
	var queen: int = Card.make(2, 12, 0) | Card.UP
	var base: Dictionary = {
		Card.uid(king): {"card": king, "rect": piles[1], "z": 1, "pile": 1, "compact": false},
		Card.uid(queen): {"card": queen, "rect": piles[2], "z": 1, "pile": 2, "compact": false},
	}
	view.show_cards(base, false)
	var moved: Dictionary = {
		Card.uid(king): {"card": king, "rect": piles[1], "z": 1, "pile": 1, "compact": true},
		Card.uid(queen): {"card": queen, "rect": Rect2(piles[1].position + Vector2(0.0, 66.0), Helper.CARD), "z": 2, "pile": 1, "compact": false},
	}
	view.show_cards(moved, true)
	assert_true(view.is_busy())
	var king_face: int = Card.face(king)
	view._process(0.05)
	assert_eq(_cell(view, Card.uid(king)), king_face, "covered mid step: the whole face")
	assert_eq(view.card_rect(Card.uid(king)), piles[1], "a mark change alone is not a move")
	view._process(0.05)
	assert_eq(_cell(view, Card.uid(king)), king_face, "still covered")
	assert_true(Helper.drain(view))
	assert_eq(_cell(view, Card.uid(king)), 64 + king_face, "ends in the compact cell")


func test_a_card_that_is_uncovered_shows_its_whole_face_from_the_start_of_the_step() -> void:
	var view: TableView = _view(CardLook.LARGE)
	var piles: Array[Rect2] = Helper.spider_piles()
	var king: int = Card.make(3, 13, 0) | Card.UP
	var queen: int = Card.make(2, 12, 0) | Card.UP
	var covered: Dictionary = {
		Card.uid(king): {"card": king, "rect": piles[1], "z": 1, "pile": 1, "compact": true},
		Card.uid(queen): {"card": queen, "rect": Rect2(piles[1].position + Vector2(0.0, 66.0), Helper.CARD), "z": 2, "pile": 1, "compact": false},
	}
	view.show_cards(covered, false)
	assert_eq(_cell(view, Card.uid(king)), 64 + Card.face(king))
	var after: Dictionary = {
		Card.uid(king): {"card": king, "rect": piles[1], "z": 1, "pile": 1, "compact": false},
		Card.uid(queen): {"card": queen, "rect": piles[2], "z": 1, "pile": 2, "compact": false},
	}
	view.show_cards(after, true)
	view._process(0.03)
	assert_eq(_cell(view, Card.uid(king)), Card.face(king), "never compact while uncovered")
	assert_true(Helper.drain(view))
	assert_eq(_cell(view, Card.uid(king)), Card.face(king))


func test_a_card_that_stays_compact_keeps_its_compact_cell_while_it_moves() -> void:
	var view: TableView = _view(CardLook.LARGE)
	var piles: Array[Rect2] = Helper.spider_piles()
	var ace: int = Card.make(0, 1, 0) | Card.UP
	var before: Dictionary = {Card.uid(ace): {"card": ace, "rect": piles[1], "z": 1, "pile": 1, "compact": true}}
	view.show_cards(before, false)
	var after: Dictionary = {Card.uid(ace): {"card": ace, "rect": piles[2], "z": 1, "pile": 2, "compact": true}}
	view.show_cards(after, true)
	view._process(0.05)
	assert_eq(_cell(view, Card.uid(ace)), 64 + Card.face(ace))
	assert_true(Helper.drain(view))
	assert_eq(_cell(view, Card.uid(ace)), 64 + Card.face(ace))


func test_a_change_of_the_mark_alone_takes_effect_at_once_and_is_not_busy() -> void:
	var view: TableView = _view(CardLook.LARGE)
	view.show_cards(_column([false, false]), false)
	var counter: Helper.Counter = Helper.Counter.new()
	view.settled.connect(counter.hit)
	view.show_cards(_column([true, false]), true)
	assert_false(view.is_busy(), "nothing moved, so nothing to wait for")
	assert_eq(counter.count, 1, "settled fired before the call returned")
	var face: int = Card.face(Card.make(0, 13, 0))
	assert_eq(_cell(view, _uid(0, 13)), 64 + face)


func test_reduced_motion_also_holds_the_whole_face_for_the_step() -> void:
	var view: TableView = _view(CardLook.LARGE)
	view.set_reduced_motion(true)
	var piles: Array[Rect2] = Helper.spider_piles()
	var king: int = Card.make(3, 13, 0) | Card.UP
	var queen: int = Card.make(2, 12, 0) | Card.UP
	view.show_cards({
		Card.uid(king): {"card": king, "rect": piles[1], "z": 1, "pile": 1, "compact": false},
		Card.uid(queen): {"card": queen, "rect": piles[2], "z": 1, "pile": 2, "compact": false},
	}, false)
	view.show_cards({
		Card.uid(king): {"card": king, "rect": piles[1], "z": 1, "pile": 1, "compact": true},
		Card.uid(queen): {"card": queen, "rect": Rect2(piles[1].position + Vector2(0.0, 66.0), Helper.CARD), "z": 2, "pile": 1, "compact": false},
	}, true)
	view._process(0.03)
	assert_eq(_cell(view, Card.uid(king)), Card.face(king))
	assert_true(Helper.drain(view))
	assert_eq(_cell(view, Card.uid(king)), 64 + Card.face(king))


# A size switch --------------------------------------------------------------------------------


func test_a_size_switch_puts_every_sprite_in_its_new_cell_in_one_call() -> void:
	var view: TableView = _view(CardLook.NORMAL)
	var marks: Array[bool] = [false, true, true, false, true]
	view.show_cards(_column(marks), false)
	var big: CardLook = CardLook.new()
	big.size = CardLook.LARGE
	view.set_look(big)
	var atlas: CardAtlas = view.atlas()
	assert_true(atlas.has_compact)
	for k: int in marks.size():
		var uid: int = _uid(k % 4, 13 - k)
		var face: int = Card.face(Card.make(k % 4, 13 - k, 0))
		assert_eq(view.card_sprite(uid).region_rect, atlas.region(64 + face if marks[k] else face), "card %d in the Large grid" % k)
		assert_eq(view.card_sprite(uid).texture, view.atlas_texture(), "the new texture")
	var small: CardLook = CardLook.new()
	view.set_look(small)
	for k: int in marks.size():
		var uid: int = _uid(k % 4, 13 - k)
		var face: int = Card.face(Card.make(k % 4, 13 - k, 0))
		assert_eq(view.card_sprite(uid).region_rect, view.atlas().region(face), "card %d back in the Normal grid" % k)
	assert_eq(view.atlas().columns, 8)


func test_a_size_switch_moves_no_card_and_makes_no_node() -> void:
	var view: TableView = _view(CardLook.NORMAL)
	var placements: Dictionary = _column([false, true, true])
	view.show_cards(placements, false)
	var before: Dictionary = Helper.snapshot(view, placements.keys())
	var count: int = view.sprite_count()
	var big: CardLook = CardLook.new()
	big.size = CardLook.LARGE
	view.set_look(big)
	var after: Dictionary = Helper.snapshot(view, placements.keys())
	for uid: int in placements:
		assert_eq(after[uid][0], before[uid][0], "place")
		assert_eq(after[uid][1], before[uid][1], "z")
	assert_eq(view.sprite_count(), count)
