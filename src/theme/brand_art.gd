# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name BrandArt extends RefCounted
## The brand art, drawn in code (ARCH 10.1.1): the wordmark, the cup beside
## every "Buy me a coffee" label, and where the front door's cards lie as they
## fan. Main thread only. Every rect and size is in lpx, in the canvas's own
## units. The screens place these pieces and own every timer (docs/art/UI.md).
##
## The wordmark keeps one look in every card style, as every screen on paper
## does: its letters take UiTheme's ink. Its mark is a small picture of the
## launcher icon's foreground, option A "Build": a red Queen laid on a black
## King, in Lamplight's card colors whatever the style.

const Shapes := preload("res://src/theme/shapes.gd")
const OUTFIT: FontFile = preload("res://src/theme/fonts/Outfit[wght].ttf")

## The wordmark's two lines, the first over the second. Joined with one space
## they equal application/config/name (tests/theme/).
const LINES: PackedStringArray = ["Fair Deal", "Solitaire"]
## The front door's cards as Vector2i(suit, rank), bottom card first: a column
## building down in alternating colors, from a black King and a red Queen, with
## all four suits. Suits are numbered as in ARCH 2.2.
const ILLUSTRATION: Array[Vector2i] = [
	Vector2i(3, 13),  # King of spades
	Vector2i(2, 12),  # Queen of hearts
	Vector2i(0, 11),  # Jack of clubs
	Vector2i(1, 10),  # Ten of diamonds
	Vector2i(3, 9),  # Nine of spades
]
## How long the fan takes, in seconds.
const ILLUSTRATION_S: float = 0.8

# The wordmark's lockup. Sizes are shares of the first line's font size.
const _WEIGHT_TOP: int = 700  # "Fair Deal"
const _WEIGHT_UNDER: int = 500  # "Solitaire"; one step bolder with High contrast
const _WEIGHT_UNDER_HIGH: int = 600
const _UNDER_SIZE: float = 0.56  # the second line's font size
const _UNDER_TRACK: float = 0.12  # the second line's letter spacing, a share of its own size
const _LINE_GAP: float = 0.2  # from the first line's baseline to the second line's ink
const _MARK_GAP: float = 0.16  # between the mark and the text, a share of the wordmark's height
const _REF_SIZE: int = 200  # the size the wordmark's shape is measured at

# The mark, in the launcher icon's design units (tools/icon/icon_art.gd, option A).
const _MARK_CARD: Vector2 = Vector2(120.0, 168.0)
const _MARK_STRIP: float = 62.0  # the Queen lies this far below the King
const _MARK_CAP: float = 40.0  # the index letters' capital height
const _MARK_INSET: float = 13.0
const _MARK_SUIT: float = 38.0  # the index suit's height
const _MARK_HEART: float = 62.0  # the big heart on the Queen
const _MARK_WEIGHT: int = 650

## Outfit at a weight, one per weight, kept for the life of the app.
static var _fonts: Dictionary[int, Font] = {}
## The wordmark's width over its height at _REF_SIZE, without and with the mark.
static var _aspects: Dictionary[bool, float] = {}
## CardArt's Large index strip, read once, so the illustration allocates
## nothing per frame.
static var _large_strip: float = -1.0


## The wordmark's size at this height: y is height exactly, x the width that
## keeps its shape, so x grows in step with height.
static func wordmark_size(height: float, with_mark: bool) -> Vector2:
	if not _aspects.has(with_mark):
		var ref: Dictionary = _layout_at(_REF_SIZE, false, with_mark)
		var size: Vector2 = ref["size"]
		_aspects[with_mark] = size.x / size.y
	return Vector2(height * _aspects[with_mark], height)


## LINES in Outfit, in the ink of paper, with the mark beside them when
## with_mark is true: the largest that fits rect, centered. Nothing is drawn
## outside rect.
static func draw_wordmark(canvas: CanvasItem, rect: Rect2, high_contrast: bool, with_mark: bool) -> void:
	var layout: Dictionary = _wordmark_layout(rect, high_contrast, with_mark)
	if layout.is_empty():
		return
	var ink: Color = UiTheme.color(high_contrast, &"ink")
	for line: Dictionary in layout["lines"]:
		var font: Font = _font(line["weight"])
		var size: int = line["font_size"]
		for glyph: Array in line["glyphs"]:
			canvas.draw_char(font, glyph[1], glyph[0], size, ink)
	if with_mark:
		_draw_mark(canvas, layout["mark"], high_contrast)


## The cup, in color only (its alpha honored): the largest that fits rect,
## centered. Nothing is drawn outside rect.
static func draw_cup(canvas: CanvasItem, rect: Rect2, color: Color) -> void:
	for part: Array in _cup_parts(rect):
		var points: PackedVector2Array = part[0]
		var width: float = part[1]
		if width > 0.0:
			canvas.draw_polyline(points, color, width, true)
		else:
			canvas.draw_colored_polygon(points, color)
			# A thin line along the edge smooths it. Over a see through color
			# it would darken the edge, so then the edge stays plain.
			if color.a >= 1.0:
				var ring: PackedVector2Array = points.duplicate()
				ring.append(points[0])
				canvas.draw_polyline(ring, color, 1.0, true)


## Where card index of ILLUSTRATION lies at time t (0 to 1, linear in time;
## the easing is inside). Rect2() for an index out of range.
##
## Every card has the same size at every t. At t = 0 the cards lie stacked as
## one card where the King lies at the end. At t = 1 the column is fanned down,
## each card's top one step below the one before, and the whole column fits
## inside rect, centered. The step shows a Large index whole, so every index
## shows at either card size.
static func illustration_rect(rect: Rect2, index: int, t: float) -> Rect2:
	if index < 0 or index >= ILLUSTRATION.size():
		return Rect2()
	var count: float = float(ILLUSTRATION.size() - 1)
	var w: float = _illustration_width(rect)
	var size: Vector2 = Vector2(w, w * CardArt.ASPECT)
	var step: float = _fan_step(w)
	var top: Vector2 = Vector2(rect.get_center().x - w * 0.5, rect.get_center().y - (size.y + step * count) * 0.5)
	var u: float = 1.0 - clampf(t, 0.0, 1.0)
	var eased: float = 1.0 - u * u * u
	return Rect2(top + Vector2(0.0, step * float(index) * eased), size)


# The wordmark.


## Where every part of the wordmark goes in rect: {"lines": an Array of
## {"weight", "font_size", "glyphs" (Arrays of [String, Vector2 pen]), "ink"
## (Rect2)}, "mark" (Rect2, empty without the mark), "ink" (Rect2, the whole
## wordmark)}. Empty when nothing fits. Internal; tests/theme/ reads it.
static func _wordmark_layout(rect: Rect2, high: bool, with_mark: bool) -> Dictionary:
	if not rect.size.is_finite() or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return {}
	# The height the wordmark's shape allows in rect, then the first line's font
	# size for it, made one smaller until the measured lockup fits.
	var shape: Vector2 = wordmark_size(1.0, with_mark)
	var target: float = minf(rect.size.y, rect.size.x / shape.x)
	var ref_height: float = (_layout_at(_REF_SIZE, high, with_mark)["size"] as Vector2).y
	var font_size: int = int(floorf(float(_REF_SIZE) * target / ref_height)) + 1
	var layout: Dictionary = {}
	while font_size > 1 and layout.is_empty():
		font_size -= 1
		layout = _layout_at(font_size, high, with_mark)
		var size: Vector2 = layout["size"]
		if size.x > rect.size.x or size.y > rect.size.y:
			layout = {}
	if layout.is_empty():
		return {}
	# Move the lockup from its own origin to the middle of rect.
	var size_now: Vector2 = layout["size"]
	var shift: Vector2 = rect.get_center() - size_now * 0.5
	for line: Dictionary in layout["lines"]:
		var ink: Rect2 = line["ink"]
		line["ink"] = Rect2(ink.position + shift, ink.size)
		for glyph: Array in line["glyphs"]:
			glyph[1] = (glyph[1] as Vector2) + shift
	if with_mark:
		var mark: Rect2 = layout["mark"]
		layout["mark"] = Rect2(mark.position + shift, mark.size)
	layout["ink"] = Rect2(shift, size_now)
	return layout


## The lockup at a first line font size, its top left ink at (0, 0).
static func _layout_at(top_size: int, high: bool, with_mark: bool) -> Dictionary:
	var under_size: int = maxi(1, roundi(float(top_size) * _UNDER_SIZE))
	var top: Dictionary = _line(LINES[0], _WEIGHT_TOP, top_size, 0.0)
	var under: Dictionary = _line(LINES[1], _WEIGHT_UNDER_HIGH if high else _WEIGHT_UNDER, under_size, _UNDER_TRACK * float(under_size))
	var top_ink: Rect2 = top["ink"]
	var under_ink: Rect2 = under["ink"]
	var text_w: float = maxf(top_ink.size.x, under_ink.size.x)
	var top_base: float = -top_ink.position.y
	var under_base: float = top_base + _LINE_GAP * float(top_size) - under_ink.position.y
	var height: float = under_base + under_ink.end.y
	var left: float = 0.0
	var mark: Rect2 = Rect2()
	if with_mark:
		var mark_w: float = height * _MARK_CARD.x / (_MARK_CARD.y + _MARK_STRIP)
		mark = Rect2(0.0, 0.0, mark_w, height)
		left = mark_w + _MARK_GAP * height
	var lines: Array[Dictionary] = []
	for pair: Array in [[top, top_base, top_size, _WEIGHT_TOP], [under, under_base, under_size, _WEIGHT_UNDER_HIGH if high else _WEIGHT_UNDER]]:
		var line: Dictionary = pair[0]
		var ink: Rect2 = line["ink"]
		var pen: Vector2 = Vector2(left + (text_w - ink.size.x) * 0.5 - ink.position.x, pair[1])
		var glyphs: Array = []
		for glyph: Array in line["glyphs"]:
			glyphs.append([glyph[0], pen + Vector2(glyph[1], 0.0)])
		lines.append({"weight": pair[3], "font_size": pair[2], "glyphs": glyphs, "ink": Rect2(ink.position + pen, ink.size)})
	return {"lines": lines, "mark": mark, "size": Vector2(left + text_w, height)}


## One line of text drawn glyph by glyph, so what is measured is what is
## drawn: {"glyphs": Arrays of [String, float pen x], "ink": Rect2 relative to
## a pen at (0, 0) on the baseline}. track is added after every glyph but the
## last. No kerning.
static func _line(text: String, weight: int, size: int, track: float) -> Dictionary:
	var font: Font = _font(weight)
	var server: TextServer = TextServerManager.get_primary_interface()
	var rid: RID = font.get_rids()[0]
	var glyphs: Array = []
	var ink: Rect2 = Rect2()
	var x: float = 0.0
	for i: int in text.length():
		var ch: String = text.substr(i, 1)
		var index: int = server.font_get_glyph_index(rid, size, ch.unicode_at(0), 0)
		var glyph_ink: Rect2 = _glyph_ink(server, rid, size, index)
		if glyph_ink.has_area():
			glyph_ink.position.x += x
			ink = glyph_ink if not ink.has_area() else ink.merge(glyph_ink)
		glyphs.append([ch, x])
		x += server.font_get_glyph_advance(rid, size, index).x + track
	return {"glyphs": glyphs, "ink": ink}


## The ink of one glyph relative to its pen on the baseline (y up is
## negative), from the font's own outline. Empty for a space.
static func _glyph_ink(server: TextServer, rid: RID, size: int, index: int) -> Rect2:
	var points: PackedVector3Array = server.font_get_glyph_contours(rid, size, index).get("points", PackedVector3Array())
	if points.is_empty():
		return Rect2()
	var lo: Vector2 = Vector2(INF, INF)
	var hi: Vector2 = Vector2(-INF, -INF)
	for p: Vector3 in points:
		lo = lo.min(Vector2(p.x, p.y))
		hi = hi.max(Vector2(p.x, p.y))
	return Rect2(lo, hi - lo)


## The mark in rect: the launcher icon's two cards, the King's index showing
## above the Queen, and the Queen's big heart in the lamp's glow.
static func _draw_mark(canvas: CanvasItem, rect: Rect2, high: bool) -> void:
	for part: Dictionary in _mark_parts(rect):
		var card: Rect2 = part["card"]
		var w: float = card.size.x
		Shapes.draw_box(canvas, card, w * 0.085, _lamp(high, &"face"), _lamp(high, &"face_edge"), maxf(1.0, w * 0.03))
		var color: Color = _lamp(high, part["ink"])
		var font: Font = _font(_MARK_WEIGHT)
		var size: int = part["font_size"]
		canvas.draw_char(font, part["pen"], part["rank"], size, color)
		var suit: Rect2 = part["suit"]
		Shapes.draw_suit(canvas, part["suit_id"], suit.get_center(), suit.size.y, color)
		if part.has("heart"):
			var heart: Rect2 = part["heart"]
			Shapes.glow(canvas, heart.get_center(), heart.size.y * 54.0 / _MARK_HEART, _lamp(high, &"ace_glow"), 0.45 if high else 0.75)
			Shapes.draw_suit(canvas, Shapes.HEARTS, heart.get_center(), heart.size.y, color)


## The mark's two cards, bottom first: {"card", "rank", "ink" (a Palette
## token), "font_size", "pen", "rank_ink", "suit_id", "suit" (the suit's ink
## rect)}, and on the Queen "heart" (the big heart's ink rect). Internal;
## tests/theme/ reads it.
static func _mark_parts(rect: Rect2) -> Array[Dictionary]:
	var k: float = rect.size.y / (_MARK_CARD.y + _MARK_STRIP)
	var size: Vector2 = _MARK_CARD * k
	var out: Array[Dictionary] = []
	var font: Font = _font(_MARK_WEIGHT)
	var server: TextServer = TextServerManager.get_primary_interface()
	var rid: RID = font.get_rids()[0]
	for i: int in 2:
		var card: Rect2 = Rect2(rect.position + Vector2(0.0, _MARK_STRIP * k * float(i)), size)
		var rank: String = ["K", "Q"][i]
		# The index: the rank's capitals _MARK_CAP tall at the left of the strip,
		# the suit at the right, both centered in the strip as on the icon.
		var cap_index: int = server.font_get_glyph_index(rid, 100, "H".unicode_at(0), 0)
		var cap_100: float = -_glyph_ink(server, rid, 100, cap_index).position.y
		var font_size: int = maxi(1, roundi(100.0 * _MARK_CAP * k / cap_100))
		var glyph: int = server.font_get_glyph_index(rid, font_size, rank.unicode_at(0), 0)
		var ink: Rect2 = _glyph_ink(server, rid, font_size, glyph)
		var cap: float = -_glyph_ink(server, rid, font_size, server.font_get_glyph_index(rid, font_size, "H".unicode_at(0), 0)).position.y
		var top_left: Vector2 = card.position + Vector2(_MARK_INSET, (_MARK_STRIP - _MARK_CAP) * 0.5 + 1.0) * k
		var pen: Vector2 = Vector2(top_left.x - ink.position.x, top_left.y + cap)
		var suit_id: int = Shapes.SPADES if i == 0 else Shapes.HEARTS
		var suit_h: float = _MARK_SUIT * k
		var suit_center: Vector2 = Vector2(card.end.x - (_MARK_INSET + 19.0) * k, top_left.y + _MARK_CAP * k * 0.5)
		var suit_w: float = suit_h * Shapes.suit_aspect(suit_id)
		var part: Dictionary = {
			"card": card, "rank": rank, "ink": &"black" if i == 0 else &"red", "font_size": font_size, "pen": pen,
			"rank_ink": Rect2(ink.position + pen, ink.size), "suit_id": suit_id,
			"suit": Rect2(suit_center - Vector2(suit_w, suit_h) * 0.5, Vector2(suit_w, suit_h)),
		}
		if i == 1:
			var heart_h: float = _MARK_HEART * k
			var heart_w: float = heart_h * Shapes.suit_aspect(Shapes.HEARTS)
			var center: Vector2 = Vector2(card.get_center().x, card.position.y + (_MARK_STRIP + (_MARK_CARD.y - _MARK_STRIP) * 0.45) * k)
			part["heart"] = Rect2(center - Vector2(heart_w, heart_h) * 0.5, Vector2(heart_w, heart_h))
		out.append(part)
	return out


static func _lamp(high: bool, token: StringName) -> Color:
	return Palette.color(&"lamplight", high, token)


# The cup.


## The cup's shape fitted into rect: an Array of [PackedVector2Array points,
## float width]. A width of 0 is a filled polygon; above 0 an open stroke that
## wide. Every point, with half its stroke, lies inside rect. Internal;
## tests/theme/ reads it.
static func _cup_parts(rect: Rect2) -> Array[Array]:
	var out: Array[Array] = []
	if not rect.size.is_finite() or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return out
	var unit: Array[Array] = _cup_unit()
	# The cup's own bounds in its unit square, strokes included.
	var lo: Vector2 = Vector2(INF, INF)
	var hi: Vector2 = Vector2(-INF, -INF)
	for part: Array in unit:
		var half: float = (part[1] as float) * 0.5
		for p: Vector2 in part[0] as PackedVector2Array:
			lo = lo.min(p - Vector2(half, half))
			hi = hi.max(p + Vector2(half, half))
	var span: Vector2 = hi - lo
	# Keep room for the 1 lpx smoothing line and the antialiased edge.
	var room: Vector2 = (rect.size - Vector2(1.0, 1.0)) * 0.98
	if room.x <= 0.0 or room.y <= 0.0:
		return out
	var scale: float = minf(room.x / span.x, room.y / span.y)
	var origin: Vector2 = rect.get_center() - span * scale * 0.5 - lo * scale
	for part: Array in unit:
		var points: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in part[0] as PackedVector2Array:
			points.append(origin + p * scale)
		out.append([points, (part[1] as float) * scale])
	return out


## The cup in a unit square, y down: two wisps of steam, the cup's body and
## its handle, as [points, width] (width 0 means filled). No saucer: at the
## size of a label's capitals the body needs all the height it can get.
static func _cup_unit() -> Array[Array]:
	var out: Array[Array] = []
	# Steam: two short bowed wisps rising from the cup, apart from it. A bow,
	# not an S, so they never read as a letter or a sign at small sizes.
	for cx: float in [0.28, 0.48]:
		var wisp: PackedVector2Array = PackedVector2Array()
		for i: int in 9:
			var v: float = float(i) / 8.0
			wisp.append(Vector2(cx + 0.04 * sin(PI * v) - 0.02, 0.19 - 0.16 * v))
		out.append([wisp, 0.09])
	# The body: wide at the rim, narrowing to a rounded foot.
	var body: PackedVector2Array = PackedVector2Array()
	var rim_l: Vector2 = Vector2(0.06, 0.27)
	var rim_r: Vector2 = Vector2(0.72, 0.27)
	var foot_l: Vector2 = Vector2(0.17, 0.98)
	var foot_r: Vector2 = Vector2(0.61, 0.98)
	var r: float = 0.15
	body.append(rim_l)
	body.append(rim_r)
	# Down the right side to where the foot's curve starts.
	var right_dir: Vector2 = (foot_r - rim_r).normalized()
	var right_end: Vector2 = foot_r - right_dir * r
	body.append(right_end)
	for i: int in range(1, 9):
		var s: float = float(i) / 8.0
		body.append(right_end.lerp(foot_r, s).lerp(foot_r.lerp(foot_r + Vector2(-r, 0.0), s), s))
	var left_dir: Vector2 = (foot_l - rim_l).normalized()
	var left_start: Vector2 = foot_l + Vector2(r, 0.0)
	body.append(left_start)
	for i: int in range(1, 9):
		var s: float = float(i) / 8.0
		body.append(left_start.lerp(foot_l, s).lerp(foot_l.lerp(foot_l - left_dir * r, s), s))
	out.append([body, 0.0])
	# The handle: an open loop on the right, its ends in the body's side.
	var handle: PackedVector2Array = PackedVector2Array()
	for i: int in 17:
		var a: float = deg_to_rad(-70.0 + 150.0 * float(i) / 16.0)
		handle.append(Vector2(0.66, 0.52) + Vector2(cos(a), sin(a)) * 0.16)
	out.append([handle, 0.085])
	return out


# The illustration.


## The card width that fits the fanned column inside rect.
static func _illustration_width(rect: Rect2) -> float:
	var count: float = float(ILLUSTRATION.size() - 1)
	if not rect.size.is_finite() or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return 0.0
	# The column is ASPECT + count * step tall per lpx of width while the card
	# is under MIN_WIDTH (the step shrinks with it), and ASPECT * w + count *
	# the full step above.
	var full_step: float = _fan_step(CardArt.MIN_WIDTH)
	var w: float = rect.size.y / (CardArt.ASPECT + count * full_step / CardArt.MIN_WIDTH)
	if w > CardArt.MIN_WIDTH:
		w = (rect.size.y - count * full_step) / CardArt.ASPECT
	return minf(rect.size.x, w)


## The fan's step on a card w wide: the Large index strip on that card, so the
## whole index shows at either card size.
static func _fan_step(w: float) -> float:
	if _large_strip < 0.0:
		var large: CardLook = CardLook.new()
		large.size = CardLook.LARGE
		_large_strip = CardArt.strip_height(large)
	return _large_strip * minf(1.0, w / CardArt.MIN_WIDTH)


## Outfit at a weight.
static func _font(weight: int) -> Font:
	if not _fonts.has(weight):
		var font: FontVariation = FontVariation.new()
		font.base_font = OUTFIT
		font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[weight] = font
	return _fonts[weight]
