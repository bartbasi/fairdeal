# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## CardAtlas: a cell for every face, the back and every empty pile mark, at every card size
## the layouts use, inside the memory ceiling of ARCH 12.1.

const Helper := preload("res://tests/render/helper.gd")

## [card size in lpx, pixels per lpx]: the cover's Spider and TriPeaks card, FreeCell, Klondike,
## the inner screen's Spider and Klondike, and the largest card of ARCH 12.1 (200 x 280 px).
const CASES: Array[Array] = [
	[Vector2(100.0, 140.0), 0.837], [Vector2(100.0, 140.0), 1.0], [Vector2(126.0, 176.0), 0.837],
	[Vector2(143.0, 200.0), 0.837], [Vector2(145.0, 203.0), 0.907], [Vector2(145.0, 203.0), 1.0],
	[Vector2(212.0, 297.0), 0.907], [Vector2(200.0, 280.0), 1.0],
]


func test_every_card_the_back_and_every_mark_has_its_own_cell() -> void:
	for entry: Array in CASES:
		var atlas: CardAtlas = CardAtlas.plan(entry[0], entry[1])
		var cells: Array[int] = []
		for suit: int in 4:
			for rank: int in range(1, 14):
				cells.append(CardAtlas.face_cell(suit, rank))
		cells.append(CardAtlas.BACK)
		for slot: int in CardArt.Slot.size():
			cells.append(CardAtlas.slot_cell(slot))
		assert_eq(cells.size(), CardAtlas.USED, "52 faces, the back and 9 marks")
		var seen: Dictionary = {}
		for cell: int in cells:
			assert_false(seen.has(cell), "cell %d used twice at %s" % [cell, entry])
			seen[cell] = true
			assert_true(cell >= 0 and cell < CardAtlas.COLUMNS * CardAtlas.ROWS)
			var region: Rect2 = atlas.region(cell)
			assert_true(Rect2(Vector2.ZERO, Vector2(atlas.size_px)).encloses(region), "cell %d inside the texture at %s" % [cell, entry])
			assert_eq(region.size, Vector2(atlas.card_px))


func test_cells_never_touch_each_other() -> void:
	for entry: Array in CASES:
		var atlas: CardAtlas = CardAtlas.plan(entry[0], entry[1])
		for a: int in CardAtlas.USED:
			for b: int in range(a + 1, CardAtlas.USED):
				# The padding keeps at least 2 pixels clear between two cards.
				assert_false(atlas.region(a).grow(1.0).intersects(atlas.region(b).grow(1.0)), "cells %d and %d at %s" % [a, b, entry])


func test_a_cell_holds_the_card_at_device_pixels() -> void:
	for entry: Array in CASES:
		var size: Vector2 = entry[0]
		var scale: float = entry[1]
		var atlas: CardAtlas = CardAtlas.plan(size, scale)
		assert_true(float(atlas.card_px.x) >= size.x * scale - 0.01 and float(atlas.card_px.x) < size.x * scale + 1.0)
		assert_true(float(atlas.card_px.y) >= size.y * scale - 0.01 and float(atlas.card_px.y) < size.y * scale + 1.0)
		# A sprite scaled by unit() is exactly the card's rect (ARCH 10.1: nothing outside it).
		var shown: Vector2 = Vector2(atlas.card_px) * atlas.unit()
		assert_near(shown.x, size.x, 0.0001)
		assert_near(shown.y, size.y, 0.0001)


func test_the_atlas_stays_inside_the_memory_ceiling() -> void:
	for entry: Array in CASES:
		var atlas: CardAtlas = CardAtlas.plan(entry[0], entry[1])
		assert_true(atlas.bytes() <= CardAtlas.MAX_BYTES, "%s is %d bytes" % [entry, atlas.bytes()])
		assert_true(atlas.size_px.x <= 4096 and atlas.size_px.y <= 4096, "a texture size every phone has")
	var cover: CardAtlas = CardAtlas.plan(Vector2(100.0, 140.0), 0.837)
	assert_true(cover.bytes() < 3 * 1024 * 1024, "about 2.5 MB at the cover's Spider card (ARCH 12.1)")
	var largest: CardAtlas = CardAtlas.plan(Vector2(200.0, 280.0), 1.0)
	assert_true(largest.bytes() <= 15 * 1024 * 1024, "about 14 MB at the largest card")


func test_the_cell_layout_depends_on_the_card_size_only() -> void:
	var one: CardAtlas = CardAtlas.plan(Vector2(100.0, 140.0), 0.837)
	var two: CardAtlas = CardAtlas.plan(Vector2(100.0, 140.0), 0.837)
	for cell: int in CardAtlas.USED:
		assert_eq(one.region(cell), two.region(cell))


func test_a_view_bakes_one_atlas_for_its_card_size() -> void:
	var view: TableView = Helper.make_view()
	Helper.setup(view)
	var atlas: CardAtlas = view.atlas()
	assert_not_null(atlas)
	assert_eq(view.bake_count, 1)
	assert_eq(atlas.card_px, CardAtlas.plan(Helper.CARD, Helper.SCALE).card_px)
	assert_not_null(view.atlas_texture())
	assert_eq(atlas.viewport.size, atlas.size_px)
	view.free()
