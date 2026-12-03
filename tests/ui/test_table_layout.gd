# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## TableLayout: where every pile and card goes, in all four games and both layouts, with
## the Fold5 cover (1080 x 2767 lpx) and inner (1998 x 2400 lpx) screens (ARCH 9, 10.3).

const Helper: GDScript = preload("res://tests/ui/helper.gd")

const DEAL_NUMBERS: Array[int] = [1, 2, 4417, 999999]
const WALK_STEPS: int = 120


func _first_problem(layout: TableLayout, board: Board, label: String) -> void:
	var found: PackedStringArray = Helper.problems(layout, board)
	if found.size() > 0:
		fail("%s: %s (and %d more)" % [label, found[0], found.size() - 1])


## A column of `down` face down cards then `up` face up cards, every card distinct.
func _column(down: int, up: int) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	for i: int in down + up:
		var card: int = Card.make((i / 13) % 4, i % 13 + 1, i / 52)
		result.append(card if i < down else (card | Card.UP))
	return result


func _steps(ys: PackedFloat32Array) -> PackedFloat32Array:
	var result: PackedFloat32Array = PackedFloat32Array()
	for i: int in ys.size() - 1:
		result.append(ys[i + 1] - ys[i])
	return result


func _bottom(layout: TableLayout, ys: PackedFloat32Array) -> float:
	return ys[ys.size() - 1] + layout.card_size.y


func _count_of(steps: PackedFloat32Array, value: float, from: int = 0, to: int = -1) -> int:
	var end_index: int = steps.size() if to < 0 else to
	var total: int = 0
	for i: int in range(from, end_index):
		if absf(steps[i] - value) < 0.001:
			total += 1
	return total


# The invariants on real deals -------------------------------------------------------------


func test_every_mode_at_every_size_holds_the_invariants_on_real_deals() -> void:
	for mode: StringName in Modes.ALL:
		for number: int in DEAL_NUMBERS:
			var board: Board = Deal.layout(mode, number)
			var n: int = 0
			for layout: TableLayout in Helper.all_layouts(mode):
				n += 1
				var label: String = "%s deal %d layout %d (landscape %s, large %s, left %s)" % [mode, number, n, layout.landscape, layout.strip > 60.0, layout.left_handed]
				_first_problem(layout, board, label)
				assert_eq(layout.pile_rects.size(), board.pile_count(), label)


func test_pile_total_matches_the_board() -> void:
	for mode: StringName in Modes.ALL:
		assert_eq(TableLayout.pile_total(mode), Deal.layout(mode, 1).pile_count(), String(mode))


func test_an_unknown_mode_gives_null() -> void:
	assert_null(TableLayout.build_sized(&"pyramid", Helper.COVER_VIEWPORT, Helper.COVER_SAFE, 60.0, 60.0, false))


func test_the_screens_pick_their_layout_by_size() -> void:
	for mode: StringName in Modes.ALL:
		assert_false(Helper.cover(mode).landscape, String(mode))
		assert_true(Helper.inner(mode).landscape, String(mode))


func test_every_card_of_a_won_looking_full_board_is_placed() -> void:
	# Foundations and stacks hold many cards at one rect: every one still gets a placement.
	var board: Board = Deal.layout(&"klondike_1", 1)
	var all: PackedInt32Array = PackedInt32Array()
	for pile: int in board.pile_count():
		all.append_array(board.cards(pile))
		board.set_pile(pile, PackedInt32Array())
	for i: int in 13:
		board.put(2, all[i] | Card.UP)
	for i: int in range(13, 52):
		board.put(6 + (i % 7), all[i] | Card.UP)
	for layout: TableLayout in Helper.all_layouts(&"klondike_1"):
		_first_problem(layout, board, "stacked foundation")


# The Spider cover numbers of ARCH 9.2 to 9.4 ---------------------------------------------------


func test_spider_cover_width_and_pitch() -> void:
	var layout: TableLayout = Helper.cover(&"spider_4")
	assert_false(layout.landscape)
	assert_eq(layout.card_size, Vector2(100, 140), "card 100 x 140 lpx")
	assert_eq(layout.pitch, 106.0, "pitch 106 lpx")
	for i: int in 10:
		var rect: Rect2 = layout.pile_rects[1 + i]
		assert_near(rect.position.x, 13.0 + 106.0 * float(i), 0.001, "column %d" % i)
	assert_near(layout.pile_rects[10].end.x, 1067.0, 0.001, "13 lpx outer margin")


func test_spider_cover_tableau_is_at_least_2240_tall() -> void:
	var layout: TableLayout = Helper.cover(&"spider_4")
	assert_true(layout.columns.size.y >= 2240.0, "tableau %s" % layout.columns.size.y)
	assert_eq(layout.columns.size.x, 1080.0)
	assert_eq(layout.columns.position.y, 102.0 + 160.0 + 12.0, "12 lpx below the top bar")
	assert_eq(layout.columns.end.y, 2703.0 - 176.0 - 12.0, "12 lpx above the bottom band")


func test_spider_cover_normal_design_column_needs_no_compression() -> void:
	var layout: TableLayout = Helper.cover(&"spider_4", false)
	var cards: PackedInt32Array = _column(5, 25)
	var ys: PackedFloat32Array = layout.fan_offsets(cards, layout.columns.size.y)
	var steps: PackedFloat32Array = _steps(ys)
	assert_eq(_count_of(steps, 24.0, 0, 5), 5, "five face down at 24")
	assert_eq(_count_of(steps, 60.0, 5), 24, "every face up at the full index, 60")
	assert_near(_bottom(layout, ys), 1700.0, 0.001, "5 x 24 + 24 x 60 + 140")


func test_spider_cover_normal_reads_forty_cards_at_full_index() -> void:
	var layout: TableLayout = Helper.cover(&"spider_4", false)
	var ys: PackedFloat32Array = layout.fan_offsets(_column(5, 35), layout.columns.size.y)
	var steps: PackedFloat32Array = _steps(ys)
	assert_eq(_count_of(steps, 12.0, 0, 5), 5, "face down close up to 12")
	assert_eq(_count_of(steps, 60.0, 5), 34, "all 35 face up cards keep the full index")
	assert_near(_bottom(layout, ys), 2240.0, 0.001)
	assert_true(_bottom(layout, ys) <= layout.columns.size.y)


func test_spider_cover_large_design_column_shows_every_rank() -> void:
	var layout: TableLayout = Helper.cover(&"spider_4", true)
	var ys: PackedFloat32Array = layout.fan_offsets(_column(5, 25), layout.columns.size.y)
	var steps: PackedFloat32Array = _steps(ys)
	assert_eq(_count_of(steps, 12.0, 0, 5), 5, "face down at 12")
	assert_eq(_count_of(steps, 66.0, 5, 19), 14, "the 14 deepest face up cards show the rank, 66")
	assert_eq(_count_of(steps, 110.0, 19), 10, "the top 11 cards keep the full index: 10 strips of 110")
	assert_near(_bottom(layout, ys), 2224.0, 0.001, "60 + 1,100 + 924 + 140")
	assert_true(_bottom(layout, ys) <= layout.columns.size.y)


func test_spider_cover_large_reads_24_cards_at_full_index() -> void:
	var layout: TableLayout = Helper.cover(&"spider_4", true)
	var ys: PackedFloat32Array = layout.fan_offsets(_column(5, 19), layout.columns.size.y)
	var steps: PackedFloat32Array = _steps(ys)
	assert_eq(_count_of(steps, 110.0, 5), 18, "19 face up cards at the full index")
	assert_near(_bottom(layout, ys), 2240.0, 0.001, "5 x 24 + 18 x 110 + 140: fits with the face down at full offset")


func test_spider_cover_longest_columns_always_fit() -> void:
	for large: bool in [false, true]:
		var layout: TableLayout = Helper.cover(&"spider_4", large)
		for up: int in [1, 10, 25, 35, 60, 85, 99]:
			var cards: PackedInt32Array = _column(mini(5, 104 - up), up)
			var ys: PackedFloat32Array = layout.fan_offsets(cards, layout.columns.size.y)
			assert_true(_bottom(layout, ys) <= layout.columns.size.y + 0.001, "large %s, %d face up: %s" % [large, up, _bottom(layout, ys)])
			assert_eq(ys[0], 0.0)


func test_the_edge_only_floor_holds_85_face_up_offsets() -> void:
	var layout: TableLayout = Helper.cover(&"spider_4", true)
	var ys: PackedFloat32Array = layout.fan_offsets(_column(5, 86), layout.columns.size.y)
	var steps: PackedFloat32Array = _steps(ys)
	for i: int in range(5, steps.size()):
		assert_true(steps[i] >= 24.0 - 0.001, "no face up offset below the edge only 24")
	assert_true(_bottom(layout, ys) <= layout.columns.size.y + 0.001)


func test_the_last_step_spreads_every_offset_to_end_at_the_bottom() -> void:
	var layout: TableLayout = Helper.cover(&"spider_4", true)
	var ys: PackedFloat32Array = layout.fan_offsets(_column(4, 100), layout.columns.size.y)
	var steps: PackedFloat32Array = _steps(ys)
	assert_near(_bottom(layout, ys), layout.columns.size.y, 0.01, "ends exactly at the bottom")
	for i: int in range(5, steps.size()):
		assert_near(steps[i], steps[4], 0.001, "one offset for every face up card")


func test_the_compression_order_of_arch_9_5() -> void:
	var layout: TableLayout = Helper.cover(&"spider_4", true)
	var cards: PackedInt32Array = _column(5, 10)
	var steps: PackedFloat32Array = _steps(layout.fan_offsets(cards, 1250.0))
	assert_eq(_count_of(steps, 24.0, 0, 5), 5, "fits as it is: face down 24")
	assert_eq(_count_of(steps, 110.0, 5), 9, "fits as it is: full index 110")
	# 1: too tall, so only the face down cards close up.
	steps = _steps(layout.fan_offsets(cards, 1200.0))
	assert_eq(_count_of(steps, 12.0, 0, 5), 5, "face down close up first")
	assert_eq(_count_of(steps, 110.0, 5), 9, "face up cards untouched")
	# 2: still too tall, so face up cards drop to the rank only, deepest first.
	steps = _steps(layout.fan_offsets(cards, 1000.0))
	assert_eq(_count_of(steps, 12.0, 0, 5), 5)
	assert_eq(_count_of(steps, 66.0, 5, 10), 5, "the five deepest face up cards at the rank only")
	assert_eq(_count_of(steps, 110.0, 10), 4, "the rest keep the full index")
	# 3: still too tall, so the deepest cards drop to the edge only.
	steps = _steps(layout.fan_offsets(cards, 600.0))
	assert_eq(_count_of(steps, 24.0, 5, 10), 5, "the five deepest at the edge only")
	assert_eq(_count_of(steps, 66.0, 10), 4, "the rest at the rank only")
	# 4: last, every face up offset is the same and the column ends at the bottom.
	var ys: PackedFloat32Array = layout.fan_offsets(cards, 300.0)
	steps = _steps(ys)
	assert_near(_bottom(layout, ys), 300.0, 0.01)
	assert_near(steps[5], steps[13], 0.001)
	assert_near(steps[0], 12.0, 0.001, "face down stay at 12")


func test_the_top_card_is_always_whole() -> void:
	var layout: TableLayout = Helper.cover(&"spider_4", true)
	for up: int in [3, 12, 30, 60]:
		var ys: PackedFloat32Array = layout.fan_offsets(_column(5, up), layout.columns.size.y)
		assert_true(_bottom(layout, ys) <= layout.columns.size.y + 0.001)
		assert_true(ys[ys.size() - 1] + layout.card_size.y <= layout.columns.size.y + 0.001, "the whole top card is on the table")


# The compact marks of ARCH 9.3 and 9.5 step 6 --------------------------------------------------


## A Spider board with one column holding `cards` in C0, as the slice's Long columns view does.
func _board_with_column(cards: PackedInt32Array) -> Board:
	var board: Board = Board.new(&"spider_4")
	board.set_pile(1, cards)
	return board


## The uids of the compact cards in C0 of a layout, in column order.
func _compact_indexes(layout: TableLayout, board: Board, pile: int) -> Array[int]:
	var placements: Dictionary = layout.placements(board)
	var result: Array[int] = []
	for k: int in board.size(pile):
		var entry: Dictionary = placements[Card.uid(board.card(pile, k))]
		if entry["compact"]:
			result.append(k)
	return result


func test_every_placement_has_a_bool_compact_mark() -> void:
	for mode: StringName in Modes.ALL:
		var board: Board = Deal.layout(mode, 4417)
		for layout: TableLayout in Helper.all_layouts(mode):
			var placements: Dictionary = layout.placements(board)
			for key: Variant in placements:
				var entry: Dictionary = placements[key]
				assert_true(entry.has("compact"), "%s: a compact key on every placement" % mode)
				assert_eq(typeof(entry["compact"]), TYPE_BOOL, "%s: compact is a bool" % mode)


func test_the_long_columns_design_column_at_large_marks_the_14_cards_below_full_index() -> void:
	var layout: TableLayout = Helper.cover(&"spider_4", true)
	var board: Board = _board_with_column(_column(5, 25))
	var marked: Array[int] = _compact_indexes(layout, board, 1)
	var expected: Array[int] = []
	for k: int in range(5, 19):
		expected.append(k)
	assert_eq(marked, expected, "the 14 face up cards at 66 lpx, 5 face down and the top 11 face up cards are not compact")
	var placements: Dictionary = layout.placements(board)
	var top: Dictionary = placements[Card.uid(board.card(1, 29))]
	assert_false(top["compact"], "the top card is never compact")


func test_the_design_column_at_normal_marks_nothing() -> void:
	var layout: TableLayout = Helper.cover(&"spider_4", false)
	for up: int in [1, 2, 25, 35, 60, 99]:
		var board: Board = _board_with_column(_column(5, up))
		assert_eq(_compact_indexes(layout, board, 1).size(), 0, "Normal, %d face up: never compact, even when squeezed" % up)


func test_a_column_that_fits_at_large_marks_nothing() -> void:
	var layout: TableLayout = Helper.cover(&"spider_4", true)
	for up: int in [1, 2, 10, 19]:
		var board: Board = _board_with_column(_column(5, up))
		assert_eq(_compact_indexes(layout, board, 1).size(), 0, "Large, %d face up fits at full index" % up)


func test_edge_only_cards_are_compact_too() -> void:
	# ARCH 9.3: compact means an offset below strip_height, TIGHT and the last step included.
	var layout: TableLayout = Helper.cover(&"spider_4", true)
	var board: Board = _board_with_column(_column(5, 36))
	var marked: Array[int] = _compact_indexes(layout, board, 1)
	var steps: PackedFloat32Array = _steps(layout.fan_offsets(board.cards(1), layout.columns.size.y))
	assert_true(_count_of(steps, 24.0, 5) > 0, "this column reaches the edge only step")
	for k: int in board.size(1):
		var is_marked: bool = marked.has(k)
		if k < 5 or k == board.size(1) - 1:
			assert_false(is_marked, "face down cards and the top card are never compact: %d" % k)
		else:
			assert_true(is_marked, "every face up card above 110 lpx of offset is compact: %d" % k)
	var spread: TableLayout = Helper.cover(&"spider_4", true)
	var long_board: Board = _board_with_column(_column(4, 100))
	var long_marked: Array[int] = _compact_indexes(spread, long_board, 1)
	assert_eq(long_marked.size(), 99, "the last step's offsets are below 110, so all 99 below the top are compact")


func test_compact_is_exactly_an_offset_below_strip_on_a_face_up_card() -> void:
	for large: bool in [false, true]:
		var layout: TableLayout = Helper.cover(&"spider_4", large)
		for up: int in [3, 12, 19, 20, 25, 31, 32, 40, 80, 99]:
			var cards: PackedInt32Array = _column(mini(5, 104 - up), up)
			var board: Board = _board_with_column(cards)
			var placements: Dictionary = layout.placements(board)
			for k: int in cards.size():
				var entry: Dictionary = placements[Card.uid(cards[k])]
				var expect: bool = false
				if large and k < cards.size() - 1 and Card.is_up(cards[k]):
					var next: Dictionary = placements[Card.uid(cards[k + 1])]
					var step: float = (next["rect"] as Rect2).position.y - (entry["rect"] as Rect2).position.y
					expect = step < layout.strip - 0.001
				assert_eq(entry["compact"], expect, "large %s, %d face up, card %d" % [large, up, k])


func test_the_marks_change_no_offset() -> void:
	# The compact rule must not move a card or change how many fit: same rects as fan_offsets.
	for large: bool in [false, true]:
		var layout: TableLayout = Helper.cover(&"spider_4", large)
		var cards: PackedInt32Array = _column(5, 28)
		var board: Board = _board_with_column(cards)
		var ys: PackedFloat32Array = layout.fan_offsets(cards, layout.columns.size.y)
		var placements: Dictionary = layout.placements(board)
		for k: int in cards.size():
			var rect: Rect2 = placements[Card.uid(cards[k])]["rect"]
			assert_near(rect.position.y, layout.pile_rects[1].position.y + ys[k], 0.001)
			assert_eq(rect, layout.card_rect(board, 1, k))


func test_only_column_piles_have_compact_cards() -> void:
	for mode: StringName in Modes.ALL:
		for number: int in DEAL_NUMBERS:
			var board: Board = Deal.layout(mode, number)
			for layout: TableLayout in Helper.all_layouts(mode):
				var placements: Dictionary = layout.placements(board)
				for key: Variant in placements:
					var entry: Dictionary = placements[key]
					var pile: int = entry["pile"]
					if board.kind(pile) != Board.Kind.COLUMN:
						assert_false(entry["compact"], "%s: pile %d is not a column" % [mode, pile])
					elif not Card.is_up(entry["card"]):
						assert_false(entry["compact"], "%s: a face down card is never compact" % mode)
					elif board.card(pile, board.size(pile) - 1) == entry["card"]:
						assert_false(entry["compact"], "%s: the top card is never compact" % mode)


func test_large_klondike_and_freecell_columns_mark_the_squeezed_cards() -> void:
	# The rule is the same in every game: Klondike 6 down and 13 up fits at Large on the cover?
	# 6 x 24 + 12 x 110 + 200 = 1,664, in 1,990 or so: it fits, so nothing is compact.
	var layout: TableLayout = Helper.cover(&"klondike_1", true)
	var board: Board = Board.new(&"klondike_1")
	board.set_pile(6, _column(6, 13))
	assert_eq(_compact_indexes(layout, board, 6).size(), 0, "a column that fits has no compact card")
	board.set_pile(6, _column(6, 24))
	var marked: Array[int] = _compact_indexes(layout, board, 6)
	assert_true(marked.size() > 0, "a long Large column squeezes and marks")
	for k: int in marked:
		assert_true(k >= 6 and k < 29, "only face up cards that are not the top: %d" % k)


func test_an_empty_and_a_one_card_column() -> void:
	var layout: TableLayout = Helper.cover(&"spider_4")
	assert_eq(layout.fan_offsets(PackedInt32Array(), 1000.0).size(), 0)
	var one: PackedFloat32Array = layout.fan_offsets(_column(0, 1), 1000.0)
	assert_eq(one.size(), 1)
	assert_eq(one[0], 0.0)


func test_inner_screen_spider_numbers_of_arch_9_8() -> void:
	var layout: TableLayout = Helper.inner(&"spider_4")
	assert_true(layout.landscape)
	assert_eq(layout.card_size, Vector2(145, 203), "145 x 203 lpx")
	assert_eq(layout.pitch, 153.0, "153 lpx, 53 dp: every column meets 48 dp")
	assert_true(layout.pitch / 2.90 >= 48.0)
	assert_near(layout.columns.size.y, 2229.0, 0.001, "about 2,229 tall")
	var ys: PackedFloat32Array = layout.fan_offsets(_column(5, 25), layout.columns.size.y)
	assert_near(_bottom(layout, ys), 1763.0, 0.001, "Normal needs no compression")
	var large: TableLayout = Helper.inner(&"spider_4", true)
	var steps: PackedFloat32Array = _steps(large.fan_offsets(_column(5, 25), large.columns.size.y))
	assert_eq(_count_of(steps, 110.0, 5), 8, "Large: the top 9 cards at the full index")
	assert_eq(_count_of(steps, 66.0, 5), 16, "and every rank below")


func test_the_other_games_on_the_cover_arch_9_7() -> void:
	var klondike: TableLayout = Helper.cover(&"klondike_1")
	assert_eq(klondike.card_size, Vector2(143, 200))
	assert_eq(klondike.pitch, 151.0)
	var freecell: TableLayout = Helper.cover(&"freecell")
	assert_eq(freecell.card_size, Vector2(126, 176))
	assert_eq(freecell.pitch, 132.0)
	var tripeaks: TableLayout = Helper.cover(&"tripeaks")
	assert_eq(tripeaks.card_size, Vector2(100, 140))
	assert_eq(tripeaks.pitch, 106.0)
	# The longest realistic Klondike column, 6 down and 13 up, fits under the top row.
	var ys: PackedFloat32Array = klondike.fan_offsets(_column(6, 13), klondike.columns.size.y)
	assert_true(_bottom(klondike, ys) <= klondike.columns.size.y)
	var ys_free: PackedFloat32Array = freecell.fan_offsets(_column(0, 19), freecell.columns.size.y)
	assert_true(_bottom(freecell, ys_free) <= freecell.columns.size.y)


func test_large_changes_the_index_and_not_the_card_width_in_portrait() -> void:
	for mode: StringName in Modes.ALL:
		var normal: TableLayout = Helper.cover(mode, false)
		var large: TableLayout = Helper.cover(mode, true)
		assert_eq(large.card_size, normal.card_size, "%s: same card width and height" % mode)
		assert_eq(large.pitch, normal.pitch)
		assert_eq(large.columns, normal.columns)
		assert_eq(large.pile_rects, normal.pile_rects, "%s: every pile in the same place" % mode)
	var normal_spider: TableLayout = Helper.cover(&"spider_4", false)
	var large_spider: TableLayout = Helper.cover(&"spider_4", true)
	var cards: PackedInt32Array = _column(5, 25)
	assert_ne(normal_spider.fan_offsets(cards, normal_spider.columns.size.y), large_spider.fan_offsets(cards, large_spider.columns.size.y), "the index offsets differ")


func test_a_short_column_looks_the_same_in_normal_and_large_when_nothing_is_tight() -> void:
	var normal: TableLayout = Helper.cover(&"spider_4", false)
	var large: TableLayout = Helper.cover(&"spider_4", true)
	var cards: PackedInt32Array = _column(2, 1)
	assert_eq(normal.fan_offsets(cards, 2000.0), large.fan_offsets(cards, 2000.0), "face down offsets and a top card only")


# Touch areas -----------------------------------------------------------------------------------


func test_column_touch_areas_tile_the_row() -> void:
	for mode: StringName in [&"klondike_1", &"klondike_3", &"spider_1", &"spider_4", &"freecell"]:
		var board: Board = Deal.layout(mode, 4417)
		for layout: TableLayout in Helper.all_layouts(mode):
			var rects: Array[Rect2] = []
			for pile: int in board.pile_count():
				if board.kind(pile) == Board.Kind.COLUMN:
					rects.append(layout.touch_rect(pile))
			rects.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
			assert_eq(rects.size(), board.count(Board.Kind.COLUMN))
			assert_eq(rects[0].position.x, layout.columns.position.x, "%s: the first reaches the edge" % mode)
			assert_near(rects[rects.size() - 1].end.x, layout.columns.end.x, 0.001, "%s: the last reaches the edge" % mode)
			for i: int in rects.size():
				assert_eq(rects[i].position.y, rects[0].position.y, "%s: same top" % mode)
				assert_eq(rects[i].end.y, layout.columns.end.y, "%s: down to the bottom of the table" % mode)
				if i > 0:
					assert_near(rects[i].position.x, rects[i - 1].end.x, 0.001, "%s: no gap and no overlap between columns %d and %d" % [mode, i - 1, i])
				assert_true(rects[i].size.x >= layout.pitch - 0.001, "%s: at least a whole pitch wide" % mode)


func test_the_top_row_touch_areas_tile_the_row() -> void:
	for mode: StringName in [&"klondike_1", &"klondike_3", &"freecell"]:
		var board: Board = Deal.layout(mode, 1)
		for layout: TableLayout in Helper.all_layouts(mode):
			var rects: Array[Rect2] = []
			var first_column: Rect2 = Rect2()
			for pile: int in board.pile_count():
				if board.kind(pile) == Board.Kind.COLUMN:
					first_column = layout.touch_rect(pile)
				else:
					rects.append(layout.touch_rect(pile))
			rects.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
			assert_eq(rects[0].position.x, layout.columns.position.x)
			assert_near(rects[rects.size() - 1].end.x, layout.columns.end.x, 0.001)
			for i: int in rects.size():
				assert_near(rects[i].end.y, first_column.position.y, 0.001, "%s: the row ends where the columns start" % mode)
				if i > 0:
					assert_near(rects[i].position.x, rects[i - 1].end.x, 0.001, "%s: no gap and no overlap in the top row" % mode)


func test_no_two_touch_areas_overlap_apart_from_tripeaks_spots() -> void:
	for mode: StringName in Modes.ALL:
		var board: Board = Deal.layout(mode, 2)
		for layout: TableLayout in Helper.all_layouts(mode):
			for a: int in board.pile_count():
				for b: int in range(a + 1, board.pile_count()):
					if board.kind(a) == Board.Kind.SPOT and board.kind(b) == Board.Kind.SPOT:
						continue
					assert_false(Helper.overlaps(layout.touch_rect(a), layout.touch_rect(b)), "%s: touch areas of piles %d and %d overlap" % [mode, a, b])


func test_sampling_the_columns_leaves_no_gap_and_no_overlap() -> void:
	for mode: StringName in [&"klondike_3", &"spider_2", &"freecell"]:
		var board: Board = Deal.layout(mode, 1)
		for layout: TableLayout in Helper.all_layouts(mode):
			var y: float = layout.columns.position.y + layout.columns.size.y * 0.75
			var last_pile: int = -1
			var changes: int = 0
			var x: float = layout.columns.position.x
			while x < layout.columns.end.x:
				var found: Vector2i = layout.hit(board, Vector2(x, y))
				assert_true(found.x >= 0 and board.kind(found.x) == Board.Kind.COLUMN, "%s: x %s hits no column" % [mode, x])
				if found.x != last_pile:
					changes += 1
					last_pile = found.x
				x += 1.0
			assert_eq(changes, board.count(Board.Kind.COLUMN), "%s: each column is one unbroken run" % mode)


func test_sampling_down_a_column_gives_each_card_once_in_order() -> void:
	var board: Board = Deal.layout(&"spider_1", 1)
	board.set_pile(1, _column(5, 25))
	for layout: TableLayout in [Helper.cover(&"spider_1"), Helper.cover(&"spider_1", true), Helper.inner(&"spider_1")]:
		var touch: Rect2 = layout.touch_rect(1)
		var x: float = touch.position.x + touch.size.x / 2.0
		var last_index: int = -1
		var y: float = touch.position.y
		while y < touch.end.y:
			var found: Vector2i = layout.hit(board, Vector2(x, y))
			assert_eq(found.x, 1)
			assert_true(found.y >= last_index, "indexes only go up as the finger goes down")
			assert_true(found.y <= last_index + 1, "no card is skipped")
			last_index = found.y
			y += 1.0
		assert_eq(last_index, 29, "the top card has the space below it")


func test_the_top_card_has_its_face_and_the_space_below() -> void:
	var layout: TableLayout = Helper.cover(&"spider_4")
	var board: Board = Deal.layout(&"spider_4", 1)
	var pile: int = 1
	var top: int = board.size(pile) - 1
	var rect: Rect2 = layout.card_rect(board, pile, top)
	var touch: Rect2 = layout.touch_rect(pile)
	assert_eq(layout.hit(board, Vector2(rect.get_center().x, rect.end.y + 10.0)), Vector2i(pile, top), "below the top card")
	assert_eq(layout.hit(board, Vector2(rect.get_center().x, touch.end.y - 1.0)), Vector2i(pile, top), "down to the bottom of the table")
	assert_true(touch.end.y - rect.position.y >= 48.0 * 3.14, "at least 48 dp tall from the top of the top card")
	assert_true(touch.size.x >= 34.0 * 3.14 - 0.5, "34 dp wide on the cover")


func test_hit_returns_the_card_the_pile_or_nothing() -> void:
	var layout: TableLayout = Helper.cover(&"klondike_1")
	var board: Board = Deal.layout(&"klondike_1", 1)
	# Column C6 (pile 12) holds 7 cards.
	var strip_rect: Rect2 = layout.card_rect(board, 12, 3)
	assert_eq(layout.hit(board, strip_rect.position + Vector2(20, 5)), Vector2i(12, 3), "a covered card, on its strip")
	var top_rect: Rect2 = layout.card_rect(board, 12, 6)
	assert_eq(layout.hit(board, top_rect.get_center()), Vector2i(12, 6))
	assert_eq(layout.hit(board, layout.pile_rects[0].get_center()), Vector2i(0, -1), "the stock gives -1")
	assert_eq(layout.hit(board, layout.pile_rects[1].get_center()), Vector2i(1, -1), "an empty waste")
	assert_eq(layout.hit(board, layout.pile_rects[2].get_center()), Vector2i(2, -1), "an empty foundation")
	board.set_pile(6, PackedInt32Array())
	assert_eq(layout.hit(board, layout.pile_rects[6].get_center()), Vector2i(6, -1), "an empty column")
	assert_eq(layout.hit(board, Vector2(-5, -5)), Vector2i(-1, -1))
	assert_eq(layout.hit(board, Vector2(500, 50)), Vector2i(-1, -1), "the top bar is no pile")
	assert_eq(layout.hit(board, Vector2(500, 2650)), Vector2i(-1, -1), "the bottom band is no pile")


func test_the_spider_stock_and_runs_have_160_lpx_targets() -> void:
	for layout: TableLayout in Helper.all_layouts(&"spider_4"):
		for pile: int in [0, 11]:
			var touch: Rect2 = layout.touch_rect(pile)
			assert_true(touch.size.x >= Layout.MIN_TOUCH and touch.size.y >= Layout.MIN_TOUCH, "pile %d touch %s" % [pile, touch.size])
			assert_true(touch.encloses(layout.pile_rects[pile]), "the card sits inside its target")
	var board: Board = Deal.layout(&"spider_4", 1)
	var cover: TableLayout = Helper.cover(&"spider_4")
	assert_eq(cover.hit(board, cover.touch_rect(0).get_center()), Vector2i(0, -1))


func test_tripeaks_hit_takes_the_card_on_top() -> void:
	var layout: TableLayout = Helper.cover(&"tripeaks")
	var board: Board = Deal.layout(&"tripeaks", 1)
	var row4: Rect2 = layout.pile_rects[2 + 20]
	assert_eq(layout.hit(board, row4.get_center()), Vector2i(22, 0), "a bottom row card")
	var row3: Rect2 = layout.pile_rects[2 + 12]
	assert_eq(layout.hit(board, row3.position + Vector2(row3.size.x / 2.0, 10.0)), Vector2i(14, 0), "the top of a row 3 card, which only the row below covers")
	var covered_middle: Vector2 = row3.get_center()
	assert_true(layout.hit(board, covered_middle).x >= 2 + 18, "the lower half of row 3 is covered by row 4")
	board.set_pile(2 + 21, PackedInt32Array())
	board.set_pile(2 + 22, PackedInt32Array())
	assert_eq(layout.hit(board, covered_middle), Vector2i(14, 0), "with row 4 gone the card is whole")
	assert_eq(layout.hit(board, layout.touch_rect(0).get_center()), Vector2i(0, -1), "the stock")
	assert_eq(layout.hit(board, layout.touch_rect(1).get_center()), Vector2i(1, 0), "the waste top card")
	for pile: int in [0, 1]:
		assert_true(layout.touch_rect(pile).size.x >= Layout.MIN_TOUCH and layout.touch_rect(pile).size.y >= Layout.MIN_TOUCH, "stock and waste meet 160 lpx")


func test_tripeaks_rows_follow_rules_3_6_4() -> void:
	var layout: TableLayout = Helper.cover(&"tripeaks")
	var pitch: float = layout.pitch
	var x0: float = layout.pile_rects[2 + 18].position.x
	for k: int in 10:
		assert_near(layout.pile_rects[2 + 18 + k].position.x, x0 + float(k) * pitch, 0.001, "row 4")
	for k: int in 9:
		assert_near(layout.pile_rects[2 + 9 + k].position.x, x0 + (float(k) + 0.5) * pitch, 0.001, "row 3")
	for p: int in 3:
		assert_near(layout.pile_rects[2 + 3 + 2 * p].position.x, x0 + float(3 * p + 1) * pitch, 0.001, "row 2 left")
		assert_near(layout.pile_rects[2 + 4 + 2 * p].position.x, x0 + float(3 * p + 2) * pitch, 0.001, "row 2 right")
		assert_near(layout.pile_rects[2 + p].position.x, x0 + (float(3 * p) + 1.5) * pitch, 0.001, "row 1")
	var y1: float = layout.pile_rects[2].position.y
	var y4: float = layout.pile_rects[2 + 18].position.y
	assert_near(y4 - y1, 3.0 * 70.0, 0.001, "rows overlap by half a card")
	var board: Board = Deal.layout(&"tripeaks", 1)
	var placements: Dictionary = layout.placements(board)
	var z_row4: int = -1
	var z_row3: int = -1
	for key: Variant in placements:
		var entry: Dictionary = placements[key]
		if entry["pile"] == 2 + 18:
			z_row4 = entry["z"]
		if entry["pile"] == 2 + 9:
			z_row3 = entry["z"]
	assert_true(z_row4 > z_row3, "a lower row lies on top")


# Drops ----------------------------------------------------------------------------------------


func test_a_drop_over_the_groups_own_pile_returns_that_pile() -> void:
	for mode: StringName in Modes.ALL:
		var board: Board = Deal.layout(mode, 1)
		for layout: TableLayout in Helper.all_layouts(mode):
			for pile: int in board.pile_count():
				if board.size(pile) == 0 or board.kind(pile) == Board.Kind.STOCK:
					continue
				var rect: Rect2 = layout.card_rect(board, pile, board.size(pile) - 1)
				var found: Vector2i = layout.hit(board, rect.get_center())
				if found.x != pile:
					continue   # a covered TriPeaks card: its own point lies under another
				# Even with a legal pile right beside it, the group does not snap away.
				var neighbour: int = pile + 1 if pile + 1 < board.pile_count() else pile - 1
				var legal: PackedInt32Array = PackedInt32Array([neighbour])
				assert_eq(layout.drop_target(board, rect.get_center(), pile, legal), pile, "%s pile %d" % [mode, pile])


func test_a_drop_over_a_legal_column_lands_there() -> void:
	var layout: TableLayout = Helper.cover(&"spider_4")
	var board: Board = Deal.layout(&"spider_4", 1)
	var legal: PackedInt32Array = PackedInt32Array([5])
	var point: Vector2 = layout.touch_rect(5).get_center()
	assert_eq(layout.drop_target(board, point, 2, legal), 5)


func test_a_near_miss_lands_on_the_nearest_legal_column() -> void:
	var layout: TableLayout = Helper.cover(&"spider_4")
	var board: Board = Deal.layout(&"spider_4", 1)
	var over_four: Vector2 = layout.touch_rect(4).get_center()
	# Over column 4, which is not legal; columns 5 and 7 are. 5 is nearer.
	assert_eq(layout.drop_target(board, over_four, 2, PackedInt32Array([7, 5])), 5)
	# Columns 3 and 5 are equally near: the lower pile wins.
	assert_eq(layout.drop_target(board, over_four, 2, PackedInt32Array([5, 3])), 3)
	# Only a column more than one pitch away: nothing lands, and the column under the point comes back.
	assert_eq(layout.drop_target(board, over_four, 2, PackedInt32Array([9])), 4)
	# No legal piles at all: the pile under the point, for the rules to refuse.
	assert_eq(layout.drop_target(board, over_four, 2, PackedInt32Array()), 4)


func test_a_drop_on_nothing_is_minus_one() -> void:
	var layout: TableLayout = Helper.cover(&"spider_4")
	var board: Board = Deal.layout(&"spider_4", 1)
	assert_eq(layout.drop_target(board, Vector2(500, 110), 2, PackedInt32Array([3])), -1, "in the top bar, far from any column")
	assert_eq(layout.drop_target(board, Vector2(-300, 1000), 2, PackedInt32Array([1])), -1, "off the screen")
	assert_eq(layout.drop_target(board, Vector2(500, 110), 2, PackedInt32Array()), -1)


func test_a_drop_on_a_foundation_or_cell_row_target() -> void:
	var klondike: TableLayout = Helper.cover(&"klondike_1")
	var board: Board = Deal.layout(&"klondike_1", 1)
	var point: Vector2 = klondike.touch_rect(3).get_center()
	assert_eq(klondike.drop_target(board, point, 7, PackedInt32Array([2, 3])), 3, "over foundation 1, which is legal")
	assert_eq(klondike.drop_target(board, point, 7, PackedInt32Array([2])), 2, "a near miss to the next foundation")
	var freecell: TableLayout = Helper.cover(&"freecell")
	var free_board: Board = Deal.layout(&"freecell", 1)
	assert_eq(freecell.drop_target(free_board, freecell.touch_rect(2).get_center(), 9, PackedInt32Array([2])), 2, "a free cell")


# The left handed mirror --------------------------------------------------------------------------


func _mirror(rect: Rect2, safe: Rect2) -> Rect2:
	return Rect2(safe.position.x + safe.end.x - rect.end.x, rect.position.y, rect.size.x, rect.size.y)


func _same(a: Rect2, b: Rect2) -> bool:
	return a.position.is_equal_approx(b.position) and a.size.is_equal_approx(b.size)


func test_the_left_handed_layout_is_the_mirror_image() -> void:
	for mode: StringName in Modes.ALL:
		var board: Board = Deal.layout(mode, 1)
		for on_cover: bool in [true, false]:
			for large: bool in [false, true]:
				var right: TableLayout = Helper.cover(mode, large, false) if on_cover else Helper.inner(mode, large, false)
				var left: TableLayout = Helper.cover(mode, large, true) if on_cover else Helper.inner(mode, large, true)
				var safe: Rect2 = Helper.safe_of(right)
				var label: String = "%s on %s" % [mode, "cover" if on_cover else "inner"]
				assert_eq(left.card_size, right.card_size, label)
				assert_eq(left.landscape, right.landscape)
				assert_eq(left.hud_rects.size(), right.hud_rects.size())
				for i: int in right.hud_rects.size():
					assert_true(_same(left.hud_rects[i], _mirror(right.hud_rects[i], safe)), "%s: HUD rect %d" % [label, i])
				assert_eq(left.spare.size, right.spare.size, label)
				if right.spare.size != Vector2.ZERO:
					assert_true(_same(left.spare, _mirror(right.spare, safe)), "%s: spare" % label)
				assert_true(_same(left.columns, _mirror(right.columns, safe)), "%s: columns zone" % label)
				for pile: int in board.pile_count():
					var kind: Board.Kind = board.kind(pile)
					match kind:
						Board.Kind.COLUMN:
							# Columns keep their order: same place inside the mirrored zone.
							var dx: float = left.columns.position.x - right.columns.position.x
							var expected: Rect2 = right.pile_rects[pile]
							expected.position.x += dx
							assert_true(_same(left.pile_rects[pile], expected), "%s: column pile %d keeps its order" % [label, pile])
						Board.Kind.FOUNDATION, Board.Kind.CELL:
							# The block mirrors; inside it the order stays.
							var count: int = board.count(kind)
							var other: int = board.first(kind) + (count - 1 - board.kind_index(pile))
							assert_true(_same(left.pile_rects[pile], _mirror(right.pile_rects[other], safe)), "%s: pile %d is the mirror of pile %d" % [label, pile, other])
							assert_true(_same(left.touch_rect(pile), _mirror(right.touch_rect(other), safe)), "%s: touch of pile %d" % [label, pile])
						Board.Kind.SPOT:
							var dx: float = left.columns.position.x - right.columns.position.x
							var expected: Rect2 = right.pile_rects[pile]
							expected.position.x += dx
							assert_true(_same(left.pile_rects[pile], expected), "%s: spot %d" % [label, pile])
						_:
							assert_true(_same(left.pile_rects[pile], _mirror(right.pile_rects[pile], safe)), "%s: pile %d (%d)" % [label, pile, kind])
							assert_true(_same(left.touch_rect(pile), _mirror(right.touch_rect(pile), safe)), "%s: touch of pile %d" % [label, pile])


func test_left_handed_foundations_and_cells_keep_their_left_to_right_order() -> void:
	for mode: StringName in [&"klondike_1", &"freecell"]:
		var board: Board = Deal.layout(mode, 1)
		for layout: TableLayout in [Helper.cover(mode, false, true), Helper.inner(mode, false, true)]:
			for kind: Board.Kind in [Board.Kind.FOUNDATION, Board.Kind.CELL]:
				if board.count(kind) == 0:
					continue
				var first: int = board.first(kind)
				for k: int in board.count(kind) - 1:
					assert_true(layout.pile_rects[first + k].position.x < layout.pile_rects[first + k + 1].position.x, "%s: pile %d is left of pile %d" % [mode, first + k, first + k + 1])
			var columns_first: int = board.first(Board.Kind.COLUMN)
			for k: int in 6:
				assert_true(layout.pile_rects[columns_first + k].position.x < layout.pile_rects[columns_first + k + 1].position.x)


func test_left_handed_moves_the_stock_to_the_other_side() -> void:
	for mode: StringName in [&"klondike_1", &"spider_1", &"tripeaks"]:
		var right: TableLayout = Helper.cover(mode, false, false)
		var left: TableLayout = Helper.cover(mode, false, true)
		var middle: float = Helper.COVER_SAFE.get_center().x
		assert_true(right.pile_rects[0].get_center().x < middle, "%s: the stock is on the left" % mode)
		assert_true(left.pile_rects[0].get_center().x > middle, "%s: and on the right when left handed" % mode)
	var inner_right: TableLayout = Helper.inner(&"spider_1", false, false)
	var inner_left: TableLayout = Helper.inner(&"spider_1", false, true)
	assert_true(inner_right.pile_rects[0].position.x < inner_right.columns.position.x, "side column on the left")
	assert_true(inner_left.pile_rects[0].position.x > inner_left.columns.end.x, "side column on the right when left handed")


func test_the_draw_3_waste_fans_away_from_the_stock() -> void:
	for left: bool in [false, true]:
		var layout: TableLayout = Helper.cover(&"klondike_3", false, left)
		var board: Board = Board.new(&"klondike_3")
		board.set_pile(1, PackedInt32Array([Card.make(0, 1) | Card.UP, Card.make(0, 2) | Card.UP, Card.make(0, 3) | Card.UP, Card.make(0, 4) | Card.UP]))
		var placements: Dictionary = layout.placements(board)
		var xs: Array[float] = []
		for rank: int in [1, 2, 3, 4]:
			xs.append((placements[Card.uid(Card.make(0, rank))]["rect"] as Rect2).position.x)
		var direction: float = -1.0 if left else 1.0
		assert_eq(xs[0], xs[1], "only the top three fan")
		assert_true((xs[2] - xs[1]) * direction > 0.0, "left handed %s: the second card is away from the stock" % left)
		assert_true((xs[3] - xs[2]) * direction > 0.0)
		_first_problem(layout, board, "fanned waste")
	var draw1: TableLayout = Helper.cover(&"klondike_1")
	var board1: Board = Board.new(&"klondike_1")
	board1.set_pile(1, PackedInt32Array([Card.make(0, 1) | Card.UP, Card.make(0, 2) | Card.UP]))
	var rects: Dictionary = draw1.placements(board1)
	assert_eq((rects[Card.uid(Card.make(0, 1))]["rect"] as Rect2).position.x, (rects[Card.uid(Card.make(0, 2))]["rect"] as Rect2).position.x, "Draw 1 does not fan")


# The HUD and the spare room -------------------------------------------------------------------------


func test_every_layout_leaves_the_hud_and_a_spare_room() -> void:
	for mode: StringName in Modes.ALL:
		for layout: TableLayout in Helper.all_layouts(mode):
			assert_eq(layout.hud_rects.size(), 2, String(mode))
			for hud: Rect2 in layout.hud_rects:
				assert_true(Helper.inside(Helper.safe_of(layout), hud), "%s: the HUD is inside the safe area" % mode)
				assert_true(hud.size.x >= Layout.MIN_TOUCH and hud.size.y >= Layout.MIN_TOUCH)
			assert_false(Helper.overlaps(layout.hud_rects[0], layout.hud_rects[1]))
			assert_true(layout.spare.size.x >= Layout.MIN_TOUCH and layout.spare.size.y >= Layout.MIN_TOUCH, "%s: spare room %s" % [mode, layout.spare])
			assert_true(Helper.inside(Helper.safe_of(layout), layout.spare))
			for hud: Rect2 in layout.hud_rects:
				assert_false(Helper.overlaps(hud, layout.spare), "%s: the spare room is nothing's" % mode)


func test_the_cover_spider_bottom_band_holds_stock_runs_buttons_and_spare() -> void:
	var layout: TableLayout = Helper.cover(&"spider_4")
	var band_y: float = 2703.0 - 176.0
	var buttons: Rect2 = layout.hud_rects[1]
	assert_eq(buttons.position.y, band_y)
	assert_true(buttons.size.x >= 3.0 * 160.0 + 2.0 * 12.0, "three buttons of at least 160 lpx")
	assert_true(layout.spare.position.x >= buttons.end.x and layout.spare.size.x >= 160.0, "the spare room is beside the buttons")
	assert_true(layout.touch_rect(0).end.x <= layout.touch_rect(11).position.x)
	assert_true(layout.touch_rect(11).end.x <= buttons.position.x)
	assert_true(layout.hud_rects[0].end.y <= layout.columns.position.y, "the top bar is above the table")


func test_the_spare_room_moves_with_the_hand() -> void:
	var right: TableLayout = Helper.cover(&"klondike_1", false, false)
	var left: TableLayout = Helper.cover(&"klondike_1", false, true)
	assert_true(right.spare.position.x > right.hud_rects[1].position.x)
	assert_true(left.spare.position.x < left.hud_rects[1].position.x)


# Seeded walks through real games ---------------------------------------------------------------------


func test_a_seeded_walk_through_every_mode_keeps_every_invariant() -> void:
	var seed_value: int = 20261112
	for mode: StringName in Modes.ALL:
		var game: Game = Game.create(mode, 1 + (seed_value % 997))
		assert_not_null(game, String(mode))
		var rng: Pcg32 = Pcg32.new(seed_value, 1000)
		var layouts: Array[TableLayout] = [Helper.cover(mode, false, false), Helper.cover(mode, true, true), Helper.inner(mode, false, true), Helper.inner(mode, true, false)]
		for step: int in WALK_STEPS:
			for i: int in layouts.size():
				var found: PackedStringArray = Helper.problems(layouts[i], game.board)
				if found.size() > 0:
					fail("%s step %d layout %d: %s" % [mode, step, i, found[0]])
					return
			var moves: PackedInt32Array = Rules.legal_moves(game.board)
			if moves.is_empty():
				break
			var move: int = moves[rng.below(moves.size())]
			if game.play(move, true).is_empty():
				break
			if step % 17 == 16 and game.can_undo():
				game.undo()


func test_the_layouts_agree_with_placements_after_every_move_of_a_long_spider_game() -> void:
	# Deep columns: play Spider 1 suit at random for a long time, checking the 9.5 rule on every column.
	var game: Game = Game.create(&"spider_1", 7)
	var rng: Pcg32 = Pcg32.new(7, 1000)
	var layout: TableLayout = Helper.cover(&"spider_1", true)
	for step: int in 300:
		for pile: int in range(1, 11):
			var cards: PackedInt32Array = game.board.cards(pile)
			var ys: PackedFloat32Array = layout.fan_offsets(cards, layout.columns.size.y)
			if ys.size() > 0 and ys[ys.size() - 1] + layout.card_size.y > layout.columns.size.y + 0.001:
				fail("step %d: column %d runs off the table" % [step, pile])
				return
		var moves: PackedInt32Array = Rules.legal_moves(game.board)
		if moves.is_empty() or game.play(moves[rng.below(moves.size())], false).is_empty():
			break


# Slot marks (ARCH 10.3 slots) ---------------------------------------------------------------------------


func test_slots_gives_one_mark_per_pile_and_the_stock_follows_the_board() -> void:
	for mode: StringName in Modes.ALL:
		var board: Board = Deal.layout(mode, 1)
		var layout: TableLayout = Helper.cover(mode)
		var marks: PackedInt32Array = layout.slots(board)
		assert_eq(marks.size(), board.pile_count(), String(mode))
		for pile: int in board.pile_count():
			match board.kind(pile):
				Board.Kind.STOCK:
					assert_eq(marks[pile], int(CardArt.Slot.STOCK), "%s: a stock with cards" % mode)
				Board.Kind.COLUMN:
					assert_eq(marks[pile], int(CardArt.Slot.COLUMN))
				Board.Kind.FOUNDATION:
					assert_eq(marks[pile], int(CardArt.Slot.FOUNDATION))
				Board.Kind.CELL:
					assert_eq(marks[pile], int(CardArt.Slot.CELL))
				Board.Kind.WASTE:
					assert_eq(marks[pile], int(CardArt.Slot.WASTE))
				Board.Kind.SPOT:
					assert_eq(marks[pile], int(CardArt.Slot.SPOT))
				Board.Kind.RUNS:
					assert_eq(marks[pile], int(CardArt.Slot.RUNS))


func test_an_empty_stock_shows_recycle_only_when_klondike_can_recycle() -> void:
	var layout: TableLayout = Helper.cover(&"klondike_1")
	var board: Board = Deal.layout(&"klondike_1", 1)
	board.set_pile(0, PackedInt32Array())
	assert_eq(layout.slots(board)[0], int(CardArt.Slot.STOCK_EMPTY), "nothing to recycle")
	board.set_pile(1, PackedInt32Array([Card.make(0, 1) | Card.UP, Card.make(1, 5) | Card.UP]))
	assert_eq(layout.slots(board)[0], int(CardArt.Slot.STOCK_RECYCLE), "a waste to turn back")
	for mode: StringName in [&"spider_1", &"spider_4", &"tripeaks"]:
		var other: Board = Deal.layout(mode, 1)
		other.set_pile(0, PackedInt32Array())
		assert_eq(Helper.cover(mode).slots(other)[0], int(CardArt.Slot.STOCK_EMPTY), "%s: an empty stock is just empty" % mode)


# build() with a CardLook, and the CardArt numbers -----------------------------------------------------------


func _look(size: int, style: StringName = &"lamplight") -> CardLook:
	var look: CardLook = CardLook.new()
	look.size = size
	look.style = style
	return look


func test_build_with_a_look_equals_build_sized() -> void:
	for mode: StringName in Modes.ALL:
		for left: bool in [false, true]:
			for large: bool in [false, true]:
				var look: CardLook = _look(CardLook.LARGE if large else CardLook.NORMAL)
				for screen: int in 2:
					var viewport: Vector2 = Helper.COVER_VIEWPORT if screen == 0 else Helper.INNER_VIEWPORT
					var safe: Rect2 = Helper.COVER_SAFE if screen == 0 else Helper.INNER_SAFE
					var built: TableLayout = TableLayout.build(mode, viewport, safe, look, left)
					var sized: TableLayout = TableLayout.build_sized(mode, viewport, safe, Helper.LARGE_STRIP if large else Helper.NORMAL_STRIP, Helper.LARGE_PEEK if large else Helper.NORMAL_PEEK, left)
					assert_eq(built.pile_rects, sized.pile_rects, String(mode))
					assert_eq(built.strip, sized.strip)
					assert_eq(built.peek, sized.peek)
					assert_eq(built.card_size, sized.card_size)
					assert_eq(built.spare, sized.spare)


func test_build_reads_the_index_heights_from_the_card_size() -> void:
	var normal: TableLayout = TableLayout.build(&"spider_4", Helper.COVER_VIEWPORT, Helper.COVER_SAFE, _look(CardLook.NORMAL), false)
	var large: TableLayout = TableLayout.build(&"spider_4", Helper.COVER_VIEWPORT, Helper.COVER_SAFE, _look(CardLook.LARGE), false)
	assert_eq(normal.strip, 60.0)
	assert_eq(normal.peek, 60.0)
	assert_eq(large.strip, 110.0)
	assert_eq(large.peek, 66.0)
	assert_eq(normal.card_size, large.card_size, "Large is a bigger index, not wider cards")
	# The cover Spider design column, through build() with a real look.
	var ys: PackedFloat32Array = large.fan_offsets(_column(5, 25), large.columns.size.y)
	assert_near(_bottom(large, ys), 2224.0, 0.001)
	var ys_normal: PackedFloat32Array = normal.fan_offsets(_column(5, 25), normal.columns.size.y)
	assert_near(_bottom(normal, ys_normal), 1700.0, 0.001)


func test_the_style_never_changes_the_layout() -> void:
	for mode: StringName in Modes.ALL:
		var base: TableLayout = TableLayout.build(mode, Helper.COVER_VIEWPORT, Helper.COVER_SAFE, _look(CardLook.NORMAL, &"lamplight"), false)
		for style: StringName in CardLook.STYLES:
			var other: TableLayout = TableLayout.build(mode, Helper.COVER_VIEWPORT, Helper.COVER_SAFE, _look(CardLook.NORMAL, style), false)
			assert_eq(other.pile_rects, base.pile_rects, "%s in %s" % [mode, style])
			assert_eq(other.card_size, base.card_size)


func test_the_card_art_numbers_the_layout_depends_on() -> void:
	assert_eq(CardArt.ASPECT, 1.4)
	assert_eq(CardArt.DOWN, 24.0)
	assert_eq(CardArt.DOWN_MIN, 12.0)
	assert_eq(CardArt.TIGHT, 24.0)
	assert_eq(CardArt.MIN_WIDTH, 100.0)
	assert_eq(CardArt.strip_height(_look(CardLook.NORMAL)), Helper.NORMAL_STRIP)
	assert_eq(CardArt.peek_height(_look(CardLook.NORMAL)), Helper.NORMAL_PEEK)
	assert_eq(CardArt.strip_height(_look(CardLook.LARGE)), Helper.LARGE_STRIP)
	assert_eq(CardArt.peek_height(_look(CardLook.LARGE)), Helper.LARGE_PEEK)
	# The narrowest card any layout uses is the Spider and TriPeaks cover card.
	for mode: StringName in Modes.ALL:
		for layout: TableLayout in Helper.all_layouts(mode):
			assert_true(layout.card_size.x >= CardArt.MIN_WIDTH, "%s: card %s" % [mode, layout.card_size])
			assert_eq(layout.card_size.y, roundf(layout.card_size.x * CardArt.ASPECT))
