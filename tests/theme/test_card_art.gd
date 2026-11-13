# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## CardArt: the fan constants, the strip and peek heights of ARCH 9.3, and the
## index fitting the card for every rank and suit at both sizes.

const Shapes := preload("res://src/theme/shapes.gd")
const Lamplight := preload("res://src/theme/lamplight_art.gd")

## Card widths the layouts use: the cover's Spider and TriPeaks, FreeCell,
## Klondike, the inner screen's Spider, and a wide one.
const WIDTHS: Array[float] = [100.0, 126.0, 143.0, 145.0, 212.0]
## Room for the outline's rounding and the font's hinting.
const EPS: float = 0.5


func _look(style: StringName, size: int) -> CardLook:
	var look: CardLook = CardLook.new()
	look.style = style
	look.size = size
	return look


func test_constants_match_the_contract() -> void:
	assert_eq(CardArt.ASPECT, 1.4)
	assert_eq(CardArt.MIN_WIDTH, 100.0)
	assert_eq(CardArt.DOWN, 24.0)
	assert_eq(CardArt.DOWN_MIN, 12.0)
	assert_eq(CardArt.TIGHT, 24.0)
	assert_eq(CardArt.Slot.size(), 9)


func test_strip_and_peek_heights_are_exact_in_every_style() -> void:
	for style: StringName in CardLook.STYLES:
		for four: bool in [false, true]:
			for high: bool in [false, true]:
				var look: CardLook = _look(style, CardLook.NORMAL)
				look.four_color = four
				look.high_contrast = high
				assert_eq(CardArt.strip_height(look), 60.0, "Normal strip in %s" % style)
				assert_eq(CardArt.peek_height(look), 60.0, "Normal peek in %s" % style)
				look.size = CardLook.LARGE
				assert_eq(CardArt.strip_height(look), 110.0, "Large strip in %s" % style)
				assert_eq(CardArt.peek_height(look), 66.0, "Large peek in %s" % style)


func test_index_fits_its_strip_for_every_rank_and_suit() -> void:
	for style: StringName in CardLook.STYLES:
		for size: int in [CardLook.NORMAL, CardLook.LARGE]:
			var look: CardLook = _look(style, size)
			var strip: float = CardArt.strip_height(look)
			var peek: float = CardArt.peek_height(look)
			for w: float in WIDTHS:
				var card: Rect2 = Rect2(Vector2(20.0, 30.0), Vector2(w, w * CardArt.ASPECT))
				# ARCH 9.3: a 3 lpx margin each side of the index.
				var room: Rect2 = Rect2(card.position.x + 3.0 - EPS, card.position.y - EPS, w - 6.0 + EPS * 2.0, strip + EPS * 2.0)
				for suit: int in 4:
					for rank: int in range(1, 14):
						var where: String = "%s size %d width %d suit %d rank %d" % [style, size, w, suit, rank]
						var layout: Dictionary = CardArt.index_layout(card, suit, rank, look)
						var rank_ink: Rect2 = layout["rank"]
						var suit_ink: Rect2 = layout["suit"]
						assert_true(room.encloses(rank_ink), "rank inside the strip, " + where)
						assert_true(room.encloses(suit_ink), "suit inside the strip, " + where)
						assert_false(rank_ink.intersects(suit_ink), "rank and suit apart, " + where)
						# The peek shows the whole rank.
						assert_true(rank_ink.end.y <= card.position.y + peek + EPS, "rank inside the peek, " + where)
						if size == CardLook.LARGE:
							assert_true(rank_ink.end.y <= suit_ink.position.y, "rank above suit, " + where)
						else:
							assert_true(rank_ink.end.x <= suit_ink.position.x, "rank left of suit, " + where)


func test_rank_capitals_meet_the_contract_minimum() -> void:
	var card: Rect2 = Rect2(Vector2.ZERO, Vector2(CardArt.MIN_WIDTH, CardArt.MIN_WIDTH * CardArt.ASPECT))
	for style: StringName in CardLook.STYLES:
		var normal: Dictionary = CardArt.index_layout(card, 3, 13, _look(style, CardLook.NORMAL))
		var large: Dictionary = CardArt.index_layout(card, 3, 13, _look(style, CardLook.LARGE))
		var normal_cap: float = normal["cap"]
		var large_cap: float = large["cap"]
		assert_true(normal_cap >= 43.0, "Normal capitals %.1f lpx in %s" % [normal_cap, style])
		assert_true(large_cap >= 53.0, "Large capitals %.1f lpx in %s" % [large_cap, style])


func test_suit_marks_fill_their_room() -> void:
	var card: Rect2 = Rect2(Vector2.ZERO, Vector2(CardArt.MIN_WIDTH, CardArt.MIN_WIDTH * CardArt.ASPECT))
	for suit: int in 4:
		var normal: Dictionary = CardArt.index_layout(card, suit, 10, _look(&"lamplight", CardLook.NORMAL))
		var ink: Rect2 = normal["suit"]
		var box: Rect2 = normal["suit_box"]
		assert_near(box.size.x, 34.0, 0.01, "Normal suit room is 34 lpx wide")
		assert_true(ink.size.x >= box.size.x - EPS or ink.size.y >= box.size.y - EPS, "Normal suit %d fills its room" % suit)
		var large: Dictionary = CardArt.index_layout(card, suit, 10, _look(&"lamplight", CardLook.LARGE))
		var large_ink: Rect2 = large["suit"]
		assert_true(large_ink.size.y >= 40.0 - EPS, "Large suit %d is at least 40 lpx tall" % suit)


func test_ten_is_tightened_to_fit() -> void:
	var card: Rect2 = Rect2(Vector2.ZERO, Vector2(CardArt.MIN_WIDTH, CardArt.MIN_WIDTH * CardArt.ASPECT))
	var layout: Dictionary = CardArt.index_layout(card, 0, 10, _look(&"lamplight", CardLook.NORMAL))
	var glyphs: Array = layout["glyphs"]
	assert_eq(glyphs.size(), 2, "the 10 is drawn as two glyphs")
	var ink: Rect2 = layout["rank"]
	assert_true(ink.size.x <= 57.0, "the 10 is %.1f lpx wide" % ink.size.x)


func test_suits_differ_by_shape_alone() -> void:
	# Each suit drawn in one color into a 32 x 32 grid; any two differ in at
	# least a tenth of the cells.
	var masks: Array[PackedByteArray] = []
	for suit: int in 4:
		masks.append(_mask(suit, 32))
	for a: int in 4:
		for b: int in range(a + 1, 4):
			var differ: int = 0
			for i: int in masks[a].size():
				if masks[a][i] != masks[b][i]:
					differ += 1
			assert_true(differ >= 32 * 32 / 10, "suits %d and %d differ in %d cells" % [a, b, differ])


func test_index_colors_meet_four_and_a_half_to_one_on_the_face() -> void:
	for style: StringName in CardLook.STYLES:
		for high: bool in [false, true]:
			for four: bool in [false, true]:
				var look: CardLook = _look(style, CardLook.NORMAL)
				look.high_contrast = high
				look.four_color = four
				var face: Color = Palette.color(style, high, &"face")
				for suit: int in 4:
					var ratio: float = _contrast(CardArt.suit_color(suit, look), face)
					assert_true(ratio >= 4.5, "%s high %s four %s suit %d: %.2f:1" % [style, high, four, suit, ratio])


func test_four_color_changes_only_clubs_and_diamonds() -> void:
	var plain: CardLook = _look(&"lamplight", CardLook.NORMAL)
	var four: CardLook = plain.copy()
	four.four_color = true
	assert_ne(CardArt.suit_color(Shapes.CLUBS, four), CardArt.suit_color(Shapes.CLUBS, plain))
	assert_ne(CardArt.suit_color(Shapes.DIAMONDS, four), CardArt.suit_color(Shapes.DIAMONDS, plain))
	assert_eq(CardArt.suit_color(Shapes.HEARTS, four), CardArt.suit_color(Shapes.HEARTS, plain))
	assert_eq(CardArt.suit_color(Shapes.SPADES, four), CardArt.suit_color(Shapes.SPADES, plain))
	assert_ne(CardArt.suit_color(Shapes.CLUBS, four), CardArt.suit_color(Shapes.DIAMONDS, four))


func test_face_art_stays_below_the_strip_and_inside_the_card() -> void:
	for size: int in [CardLook.NORMAL, CardLook.LARGE]:
		var look: CardLook = _look(&"lamplight", size)
		for w: float in WIDTHS:
			var card: Rect2 = Rect2(Vector2(20.0, 30.0), Vector2(w, w * CardArt.ASPECT))
			var area: Rect2 = Lamplight.art_area(card, CardArt.strip_height(look))
			assert_true(area.position.y >= card.position.y + CardArt.strip_height(look), "art below the strip, size %d width %d" % [size, w])
			assert_true(card.encloses(area), "art inside the card, size %d width %d" % [size, w])


func test_which_faces_show_full_art() -> void:
	# The rule in lamplight_art.gd: full art when the room below the strip is
	# at least 0.6 of the card's width tall, else the index and a corner suit.
	var expected: Dictionary = {
		Vector2(100.0, 140.0): [true, false],  # Spider and TriPeaks on the cover
		Vector2(126.0, 176.0): [true, false],  # FreeCell on the cover
		Vector2(143.0, 200.0): [true, false],  # Klondike on the cover
		Vector2(145.0, 203.0): [true, false],  # Spider on the inner screen
		Vector2(212.0, 297.0): [true, true],
	}
	for card_size: Vector2 in expected:
		var card: Rect2 = Rect2(Vector2.ZERO, card_size)
		var full: Array = expected[card_size]
		assert_eq(Lamplight.has_full_art(card, CardArt.strip_height(_look(&"lamplight", CardLook.NORMAL))), full[0], "Normal %s" % card_size)
		assert_eq(Lamplight.has_full_art(card, CardArt.strip_height(_look(&"lamplight", CardLook.LARGE))), full[1], "Large %s" % card_size)


func _mask(suit: int, n: int) -> PackedByteArray:
	var polys: Array[PackedVector2Array] = Shapes.suit_polys(suit)
	var out: PackedByteArray = PackedByteArray()
	out.resize(n * n)
	for y: int in n:
		for x: int in n:
			var p: Vector2 = Vector2((float(x) + 0.5) / float(n) - 0.5, (float(y) + 0.5) / float(n) - 0.5)
			var inside: int = 0
			for poly: PackedVector2Array in polys:
				if Geometry2D.is_point_in_polygon(p, poly):
					inside = 1
					break
			out[y * n + x] = inside
	return out


## The WCAG 2 contrast ratio of two opaque colors.
func _contrast(a: Color, b: Color) -> float:
	var la: float = _luminance(a)
	var lb: float = _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _luminance(c: Color) -> float:
	var lin: Color = c.srgb_to_linear()
	return 0.2126 * lin.r + 0.7152 * lin.g + 0.0722 * lin.b
