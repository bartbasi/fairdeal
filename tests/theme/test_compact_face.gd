# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## The compact face of ARCH 9.3 (CardArt.draw_face() and index_layout() with
## compact true): the one line Normal index, which fits the card and the Large
## peek, in every style, and never full art. The default faces are unchanged.

const Shapes := preload("res://src/theme/shapes.gd")

## Card widths from MIN_WIDTH up: the cover's Spider and TriPeaks, FreeCell,
## Klondike, the inner screen's Spider, and the inner screen's Klondike.
const WIDTHS: Array[float] = [100.0, 126.0, 143.0, 145.0, 211.0, 212.0]
## Room for the font's hinting.
const EPS: float = 0.5
## The side margin of the index (ARCH 9.3).
const MARGIN: float = 3.0


func _look(style: StringName, size: int, high: bool = false, four: bool = false) -> CardLook:
	var look: CardLook = CardLook.new()
	look.style = style
	look.size = size
	look.high_contrast = high
	look.four_color = four
	return look


func _card(w: float) -> Rect2:
	return Rect2(Vector2(20.0, 30.0), Vector2(w, roundf(w * CardArt.ASPECT)))


func test_compact_index_fits_the_card_and_the_large_peek() -> void:
	var peek: float = CardArt.peek_height(_look(&"lamplight", CardLook.LARGE))
	assert_eq(peek, 66.0, "the Large peek")
	for style: StringName in CardLook.STYLES:
		var look: CardLook = _look(style, CardLook.LARGE)
		for w: float in WIDTHS:
			var card: Rect2 = _card(w)
			var room: Rect2 = Rect2(card.position.x + MARGIN - EPS, card.position.y - EPS, w - MARGIN * 2.0 + EPS * 2.0, 60.0 + EPS * 2.0)
			for suit: int in 4:
				for rank: int in range(1, 14):
					var where: String = "%s width %d suit %d rank %d" % [style, w, suit, rank]
					var layout: Dictionary = CardArt.index_layout(card, suit, rank, look, true)
					var rank_ink: Rect2 = layout["rank"]
					var suit_ink: Rect2 = layout["suit"]
					assert_true(room.encloses(rank_ink), "rank inside the card and the top 60 lpx, " + where)
					assert_true(room.encloses(suit_ink), "suit inside the card and the top 60 lpx, " + where)
					assert_true(rank_ink.end.y <= card.position.y + peek + EPS, "rank inside the Large peek, " + where)
					assert_true(suit_ink.end.y <= card.position.y + peek + EPS, "suit inside the Large peek, " + where)
					assert_true(rank_ink.end.x <= suit_ink.position.x, "rank left of the suit, one line, " + where)


func test_compact_index_is_the_normal_index_at_the_same_width() -> void:
	for style: StringName in CardLook.STYLES:
		for size: int in [CardLook.NORMAL, CardLook.LARGE]:
			for high: bool in [false, true]:
				var look: CardLook = _look(style, size, high)
				var normal: CardLook = _look(style, CardLook.NORMAL, high)
				for w: float in WIDTHS:
					var card: Rect2 = _card(w)
					for suit: int in 4:
						for rank: int in range(1, 14):
							var compact: Dictionary = CardArt.index_layout(card, suit, rank, look, true)
							var plain: Dictionary = CardArt.index_layout(card, suit, rank, normal)
							assert_true(compact == plain, "%s size %d high %s width %d suit %d rank %d" % [style, size, high, w, suit, rank])


func test_compact_rank_is_the_normal_size() -> void:
	var card: Rect2 = _card(CardArt.MIN_WIDTH)
	for style: StringName in CardLook.STYLES:
		var layout: Dictionary = CardArt.index_layout(card, 3, 13, _look(style, CardLook.LARGE), true)
		var cap: float = layout["cap"]
		assert_true(cap >= 43.0, "compact capitals %.1f lpx in %s" % [cap, style])
		assert_true(cap < 53.0, "compact capitals are Normal's, not Large's, in %s" % style)


func test_compact_face_never_shows_full_art() -> void:
	for style: StringName in CardLook.STYLES:
		for size: int in [CardLook.NORMAL, CardLook.LARGE]:
			for w: float in WIDTHS:
				var card: Rect2 = _card(w)
				assert_false(CardArt._shows_full_art(card, _look(style, size), true), "%s size %d width %d" % [style, size, w])
	# Even on the widest card, where a whole Large card shows full art.
	var wide: Rect2 = _card(212.0)
	assert_true(CardArt._shows_full_art(wide, _look(&"lamplight", CardLook.LARGE), false), "a whole Large card at 212 is full")
	assert_false(CardArt._shows_full_art(wide, _look(&"lamplight", CardLook.LARGE), true), "a compact card at 212 is not")


func test_compact_face_keeps_the_lower_part_of_a_narrow_large_card() -> void:
	# The corner suit sits under Large's strip, as on a narrow Large card.
	for size: int in [CardLook.NORMAL, CardLook.LARGE]:
		for w: float in WIDTHS:
			var card: Rect2 = _card(w)
			var look: CardLook = _look(&"modern", size)
			assert_eq(CardArt._art_strip(card, look, true), 110.0, "size %d width %d" % [size, w])
	var narrow: Rect2 = _card(CardArt.MIN_WIDTH)
	var large: CardLook = _look(&"lamplight", CardLook.LARGE)
	assert_eq(CardArt._art_strip(narrow, large, true), CardArt._art_strip(narrow, large, false))
	assert_false(CardArt._shows_full_art(narrow, large, false), "a narrow Large card shows the corner too")
	# The corner mark stays below the compact index and inside the card.
	for w: float in WIDTHS:
		var card: Rect2 = _card(w)
		var area: Rect2 = Shapes.art_area(card, CardArt._art_strip(card, large, true))
		assert_true(area.position.y >= card.position.y + 66.0, "corner room below the peek, width %d" % w)
		assert_true(card.encloses(area), "corner room inside the card, width %d" % w)


func test_default_faces_are_unchanged() -> void:
	# With no compact argument, the index and the art follow the look's size
	# exactly as before compact existed: the look's strip, scaled below
	# MIN_WIDTH, and the face rule of shapes.gd on it.
	for style: StringName in CardLook.STYLES:
		for size: int in [CardLook.NORMAL, CardLook.LARGE]:
			var look: CardLook = _look(style, size)
			for w: float in WIDTHS + [80.0]:
				var card: Rect2 = _card(w)
				var strip: float = CardArt.strip_height(look) * minf(1.0, w / CardArt.MIN_WIDTH)
				assert_eq(CardArt._art_strip(card, look, false), strip, "%s size %d width %d strip" % [style, size, w])
				assert_eq(CardArt._shows_full_art(card, look, false), Shapes.has_full_art(card, strip), "%s size %d width %d art" % [style, size, w])
				for rank: int in [1, 10, 12]:
					var by_default: Dictionary = CardArt.index_layout(card, 2, rank, look)
					var not_compact: Dictionary = CardArt.index_layout(card, 2, rank, look, false)
					assert_true(by_default == not_compact, "%s size %d width %d rank %d" % [style, size, w, rank])
			# Large keeps its stacked index: rank above suit.
			if size == CardLook.LARGE:
				var stacked: Dictionary = CardArt.index_layout(_card(100.0), 1, 10, look)
				var rank_ink: Rect2 = stacked["rank"]
				var suit_ink: Rect2 = stacked["suit"]
				assert_true(rank_ink.end.y <= suit_ink.position.y, "Large stays stacked in %s" % style)
				assert_eq(int(stacked["font_size"]), 76, "Large rank size in %s" % style)
