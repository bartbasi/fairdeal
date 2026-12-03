# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name CardArt extends RefCounted
## Draws card faces, card backs and empty pile marks in the look's style
## (ARCH 10.1). Main thread only.
##
## Units: every rect is in lpx, the layout's units (ARCH 8.3). The index is
## sized in lpx so that it fits strip_height() and peek_height() exactly. To
## bake at device pixels, draw in lpx under a scaling transform.
##
## The index (ARCH 9.3), in Outfit: Normal has the rank and the suit side by
## side on one line, Large has the rank above the suit. Its size is the same
## on every card width from MIN_WIDTH up, and shrinks with the card below it.
## The compact face (a Large card squeezed below its strip, ARCH 9.3) draws the
## Normal index, so its rank and suit both show at peek_height.
##
## Each style's art is in its own script: lamplight_art.gd, classic_art.gd and
## modern_art.gd. The unlockable backs are in unlockables.gd. There are no card
## shadows: every card's own edge parts it from the card below (ARCH 10.1).

const Lamplight := preload("res://src/theme/lamplight_art.gd")
const Classic := preload("res://src/theme/classic_art.gd")
const Modern := preload("res://src/theme/modern_art.gd")
const Unlockables := preload("res://src/theme/unlockables.gd")
const Shapes := preload("res://src/theme/shapes.gd")
const OUTFIT: FontFile = preload("res://src/theme/fonts/Outfit[wght].ttf")

enum Slot { COLUMN, FOUNDATION, CELL, STOCK, STOCK_RECYCLE, STOCK_EMPTY, WASTE, SPOT, RUNS }  ## empty pile marks

const ASPECT: float = 1.4  ## card height / width, every style
const MIN_WIDTH: float = 100.0  ## the narrowest card any layout uses (ARCH 9.2)
const DOWN: float = 24.0  ## face down fan offsets (ARCH 9.4)
const DOWN_MIN: float = 12.0
const TIGHT: float = 24.0

# The index, in lpx on a card MIN_WIDTH wide (ARCH 9.3).
const _STRIP_NORMAL: float = 60.0
const _STRIP_LARGE: float = 110.0
const _PEEK_NORMAL: float = 60.0
const _PEEK_LARGE: float = 66.0
const _RANK_SIZE_NORMAL: int = 62  # Outfit capitals are about 0.705 of the size: 43.7 lpx
const _RANK_SIZE_LARGE: int = 76  # 53.6 lpx capitals
const _INSET: float = 3.0  # side margin; grows by a tenth of the width above MIN_WIDTH
const _SUIT_BOX_NORMAL: Vector2 = Vector2(34.0, 40.0)  # each suit as large as fits, centered on the rank
const _SUIT_HEIGHT_LARGE: float = 40.0
const _LARGE_TOP: float = 5.0  # from the card's top to the rank's capitals
const _LARGE_BOTTOM: float = 4.0  # from the suit's foot to the end of the strip
const _TEN_GAP: float = 0.04  # the gap between the 1 and the 0 of the 10, a share of the size

static var _fonts: Dictionary[int, Font] = {}


## The face up fan offset that shows the whole index: exactly 60 (Normal) or
## 110 (Large). Depends on look.size only.
static func strip_height(look: CardLook) -> float:
	return _STRIP_LARGE if look.size == CardLook.LARGE else _STRIP_NORMAL


## The face up fan offset that shows the rank: exactly 60 (Normal) or 66
## (Large). Depends on look.size only.
static func peek_height(look: CardLook) -> float:
	return _PEEK_LARGE if look.size == CardLook.LARGE else _PEEK_NORMAL


## A card face in look.style. suit 0 to 3 (clubs, diamonds, hearts, spades),
## rank 1 (Ace) to 13 (King).
##
## compact true draws the compact face of ARCH 9.3, whatever look.size is: the
## one line Normal index, and below it only the corner suit mark of a narrow
## Large card, never pips, an Ace's art or a court portrait, on any width.
## With compact false the face is drawn exactly as before compact existed.
static func draw_face(canvas: CanvasItem, rect: Rect2, suit: int, rank: int, look: CardLook, compact: bool = false) -> void:
	if suit < 0 or suit > 3 or rank < 1 or rank > 13:
		push_error("CardArt.draw_face: no card with suit %d and rank %d" % [suit, rank])
		return
	var style: StringName = _style(look)
	var high: bool = look.high_contrast
	var color: Color = suit_color(suit, look)
	var strip: float = _art_strip(rect, look, compact)
	match style:
		&"classic":
			Classic.draw_body(canvas, rect, high)
		&"modern":
			Modern.draw_body(canvas, rect, high)
		_:
			Lamplight.draw_body(canvas, rect, high)
	_draw_index(canvas, rect, suit, rank, look, color, compact)
	if not _shows_full_art(rect, look, compact):
		Shapes.draw_corner(canvas, rect, strip, suit, color)
		return
	match style:
		&"classic":
			Classic.draw_art(canvas, rect, strip, suit, rank, color, high)
		&"modern":
			Modern.draw_art(canvas, rect, strip, suit, rank, color, high)
		_:
			Lamplight.draw_art(canvas, rect, strip, suit, rank, color, high)


## The card back of look.back: back_1 is look.style's own back.
static func draw_back(canvas: CanvasItem, rect: Rect2, look: CardLook) -> void:
	var style: StringName = _style(look)
	var high: bool = look.high_contrast
	if look.back != &"back_1" and CardLook.BACKS.has(look.back):
		Unlockables.draw_back(look.back, canvas, rect, _radius(style, rect.size.x), high)
		return
	if look.back != &"back_1":
		push_error("CardArt.draw_back: unknown back %s" % look.back)
	match style:
		&"classic":
			Classic.draw_back(canvas, rect, high)
		&"modern":
			Modern.draw_back(canvas, rect, high)
		_:
			Lamplight.draw_back(canvas, rect, high)


## An empty pile mark in look.style.
static func draw_slot(canvas: CanvasItem, rect: Rect2, slot: Slot, look: CardLook) -> void:
	match _style(look):
		&"classic":
			Classic.draw_slot(canvas, rect, slot, look.high_contrast)
		&"modern":
			Modern.draw_slot(canvas, rect, slot, look.high_contrast)
		_:
			Lamplight.draw_slot(canvas, rect, slot, look.high_contrast)


## The ink color of a suit: red or black, or with four-color suits green
## clubs and blue diamonds.
static func suit_color(suit: int, look: CardLook) -> Color:
	var style: StringName = _style(look)
	var token: StringName = &"black"
	match suit:
		Shapes.CLUBS:
			token = &"club_four" if look.four_color else &"black"
		Shapes.DIAMONDS:
			token = &"diamond_four" if look.four_color else &"red"
		Shapes.HEARTS:
			token = &"red"
	return Palette.color(style, look.high_contrast, token)


## Where the index sits on a card at rect, for draw_face, tests and tools:
## "font_size" (int), "glyphs" (an Array of [String, Vector2 pen position]),
## "rank" (the rank's ink, a Rect2), "cap" (the capital height),
## "suit_box" (the room the suit mark gets) and "suit" (the suit mark's ink).
## With compact true, the compact face's index: the Normal index at this
## width, whatever look.size is (ARCH 9.3).
static func index_layout(rect: Rect2, suit: int, rank: int, look: CardLook, compact: bool = false) -> Dictionary:
	var w: float = rect.size.x
	var s: float = minf(1.0, w / MIN_WIDTH)
	var large: bool = look.size == CardLook.LARGE and not compact
	var size: int = maxi(1, int(roundf(float(_RANK_SIZE_LARGE if large else _RANK_SIZE_NORMAL) * s)))
	var font: Font = _font(_index_weight(look.style))
	var inset: float = _INSET * s + maxf(0.0, w - MIN_WIDTH) * 0.1
	var cap: float = -_ink(font, size, "K").position.y
	# The rank's glyphs, left to right, with their ink relative to the pen.
	var chars: PackedStringArray = PackedStringArray(["1", "0"]) if rank == 10 else PackedStringArray([_rank_text(rank)])
	var inks: Array[Rect2] = []
	var width: float = 0.0
	for ch: String in chars:
		var ink: Rect2 = _ink(font, size, ch)
		inks.append(ink)
		width += ink.size.x
	width += float(chars.size() - 1) * _TEN_GAP * float(size)
	var left: float = 0.0
	var top: float = 0.0
	var suit_box: Rect2 = Rect2()
	if large:
		# Rank above suit, both centered on a column as wide as the 10.
		var column: float = _ink(font, size, "1").size.x + _TEN_GAP * float(size) + _ink(font, size, "0").size.x
		var center_x: float = rect.position.x + inset + column * 0.5
		left = center_x - width * 0.5
		top = rect.position.y + _LARGE_TOP * s
		var suit_h: float = _SUIT_HEIGHT_LARGE * s
		var suit_y: float = rect.position.y + (_STRIP_LARGE - _LARGE_BOTTOM) * s - suit_h
		suit_box = Rect2(center_x - column * 0.5, suit_y, column, suit_h)
	else:
		# Rank at the left, suit at the right, on one line.
		var strip: float = _STRIP_NORMAL * s
		left = rect.position.x + inset
		top = rect.position.y + (strip - cap) * 0.5
		var box: Vector2 = _SUIT_BOX_NORMAL * s
		suit_box = Rect2(Vector2(rect.end.x - inset - box.x, top + cap * 0.5 - box.y * 0.5), box)
	var baseline: float = top + cap
	var glyphs: Array = []
	var rank_ink: Rect2 = Rect2()
	var x: float = left
	for i: int in chars.size():
		var ink: Rect2 = inks[i]
		glyphs.append([chars[i], Vector2(x - ink.position.x, baseline)])
		var placed: Rect2 = Rect2(Vector2(x, baseline + ink.position.y), ink.size)
		rank_ink = placed if i == 0 else rank_ink.merge(placed)
		x += ink.size.x + _TEN_GAP * float(size)
	return {
		"font_size": size, "glyphs": glyphs, "rank": rank_ink, "cap": cap,
		"suit_box": suit_box, "suit": Shapes.fit_suit(suit, suit_box),
	}


static func _draw_index(canvas: CanvasItem, rect: Rect2, suit: int, rank: int, look: CardLook, color: Color, compact: bool) -> void:
	var layout: Dictionary = index_layout(rect, suit, rank, look, compact)
	var font: Font = _font(_index_weight(look.style))
	var size: int = layout["font_size"]
	for glyph: Array in layout["glyphs"]:
		var text: String = glyph[0]
		var pen: Vector2 = glyph[1]
		canvas.draw_string(font, pen, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)
	var ink: Rect2 = layout["suit"]
	Shapes.draw_suit(canvas, suit, ink.get_center(), ink.size.y, color)


## The strip height the face's art is placed under, on this card: the look's
## strip, scaled below MIN_WIDTH. A compact face keeps the lower part of a
## narrow Large card, so it uses Large's strip whatever look.size is.
## Internal; tests/theme/ reads it.
static func _art_strip(rect: Rect2, look: CardLook, compact: bool) -> float:
	var full: float = _STRIP_LARGE if compact else strip_height(look)
	return full * minf(1.0, rect.size.x / MIN_WIDTH)


## True when the face shows its full art (pips, the Ace, a court portrait):
## the face rule in shapes.gd, as every style's draw_art() applies it. A
## compact face never does. Internal; tests/theme/ reads it.
static func _shows_full_art(rect: Rect2, look: CardLook, compact: bool) -> bool:
	return not compact and Shapes.has_full_art(rect, _art_strip(rect, look, false))


## The index weight of a style: Modern clean's is bolder.
static func _index_weight(style: StringName) -> int:
	match style:
		&"classic":
			return Classic.INDEX_WEIGHT
		&"modern":
			return Modern.INDEX_WEIGHT
	return Lamplight.INDEX_WEIGHT


## The corner rounding of a style's cards, w wide.
static func _radius(style: StringName, w: float) -> float:
	match style:
		&"classic":
			return Classic.radius(w)
		&"modern":
			return Modern.radius(w)
	return Lamplight.radius(w)


## A known style id; an unknown one is a programming error and draws Lamplight.
static func _style(look: CardLook) -> StringName:
	if CardLook.STYLES.has(look.style):
		return look.style
	push_error("CardArt: unknown style %s" % look.style)
	return &"lamplight"


static func _rank_text(rank: int) -> String:
	match rank:
		1:
			return "A"
		11:
			return "J"
		12:
			return "Q"
		13:
			return "K"
	return str(rank)


## Outfit at a weight. Kept for the life of the app, one per weight.
static func _font(weight: int) -> Font:
	if not _fonts.has(weight):
		var font: FontVariation = FontVariation.new()
		font.base_font = OUTFIT
		font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[weight] = font
	return _fonts[weight]


## The ink of one glyph at a size, relative to the pen on the baseline (y up
## is negative), from the font's own outline.
static func _ink(font: Font, size: int, ch: String) -> Rect2:
	var server: TextServer = TextServerManager.get_primary_interface()
	var rid: RID = font.get_rids()[0]
	var index: int = server.font_get_glyph_index(rid, size, ch.unicode_at(0), 0)
	var contours: Dictionary = server.font_get_glyph_contours(rid, size, index)
	var points: PackedVector3Array = contours.get("points", PackedVector3Array())
	if points.is_empty():
		var advance: Vector2 = font.get_char_size(ch.unicode_at(0), size)
		return Rect2(0.0, -font.get_ascent(size), advance.x, font.get_ascent(size))
	var lo: Vector2 = Vector2(INF, INF)
	var hi: Vector2 = Vector2(-INF, -INF)
	for p: Vector3 in points:
		lo = lo.min(Vector2(p.x, p.y))
		hi = hi.max(Vector2(p.x, p.y))
	return Rect2(lo, hi - lo)
