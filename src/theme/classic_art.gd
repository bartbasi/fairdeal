# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## Classic table: green felt, crisp white cards, traditional pips. Internal to
## src/theme/; CardArt and TableArt call it. Every rect is in lpx.
##
## Faces follow the face rule in shapes.gd: traditional pips, one large suit
## inside a fine gold ring for the Ace, and the shared court figure in a flat
## frame whose line takes the suit's color. The King holds a sceptre, the
## Queen a flower, the Jack a small pennant in the suit's color.

const Shapes := preload("res://src/theme/shapes.gd")
const Figure := preload("res://src/theme/figure.gd")

const STYLE: StringName = &"classic"
const INDEX_WEIGHT: int = 600


static func radius(card_w: float) -> float:
	return card_w * 0.075


static func _c(high: bool, token: StringName) -> Color:
	return Palette.color(STYLE, high, token)


static func draw_body(canvas: CanvasItem, rect: Rect2, high: bool) -> void:
	var w: float = rect.size.x
	Shapes.draw_box(canvas, rect, radius(w), _c(high, &"face"), _c(high, &"face_edge"), maxf(1.0, w * (0.022 if high else 0.014)))


static func draw_art(canvas: CanvasItem, rect: Rect2, strip: float, suit: int, rank: int, color: Color, high: bool) -> void:
	var area: Rect2 = Shapes.art_area(rect, strip)
	if not Shapes.has_full_art(rect, strip):
		Shapes.draw_corner(canvas, rect, strip, suit, color)
	elif rank == 1:
		var size: float = minf(area.size.x, area.size.y)
		var ring: Color = _c(high, &"ace_ring")
		canvas.draw_arc(area.get_center(), size * 0.47, 0.0, TAU, 64, ring, maxf(1.0, size * 0.018), true)
		canvas.draw_arc(area.get_center(), size * 0.43, 0.0, TAU, 64, ring, maxf(0.8, size * 0.008), true)
		Shapes.draw_suit(canvas, suit, area.get_center(), size * 0.56, color)
	elif rank >= 11:
		_draw_court(canvas, area, suit, rank, color, high)
	else:
		Shapes.draw_pips(canvas, rect.size.x, area, suit, rank, color)


## The court figure in a flat frame, the frame line in the suit's color.
static func _draw_court(canvas: CanvasItem, area: Rect2, suit: int, rank: int, suit_color: Color, high: bool) -> void:
	var fw: float = minf(area.size.x, area.size.y * 0.86)
	var frame: Rect2 = Rect2(area.get_center().x - fw * 0.5, area.position.y, fw, area.size.y)
	var w: float = frame.size.x
	Shapes.draw_box(canvas, frame, w * 0.05, _c(high, &"court_frame"), suit_color, maxf(1.0, w * 0.02))
	var f: Rect2 = frame.grow(-w * 0.04)
	var pal: Dictionary = {
		"line": _c(high, &"court_line"), "skin": _c(high, StringName("skin_%d" % suit)),
		"hair": _c(high, StringName("hair_%d" % suit)), "robe": _c(high, [&"robe_j", &"robe_q", &"robe_k"][rank - 11]),
		"gold": _c(high, &"gold"), "trim": _c(high, &"trim"), "collar": _c(high, &"gold") if rank != 11 else _c(high, &"trim"),
		"face": _c(high, &"face"), "cheek": Color(0, 0, 0, 0), "leaf": _c(high, &"leaf"), "petal": _c(high, &"petal"),
		"glow": _c(high, &"gold"), "flame": _c(high, &"gold"), "pennant": suit_color,
	}
	var item: StringName = [Figure.PENNANT, Figure.FLOWER, Figure.SCEPTRE][rank - 11]
	Figure.draw(canvas, f, rank, suit, suit_color, pal, item, maxf(0.8, f.size.x * (0.018 if high else 0.012)))


## Deep red with a lattice of small diamonds, a white border and a white line.
static func draw_back(canvas: CanvasItem, rect: Rect2, high: bool) -> void:
	var w: float = rect.size.x
	Shapes.draw_box(canvas, rect, radius(w), _c(high, &"back_edge"), _c(high, &"face_edge"), maxf(1.0, w * (0.022 if high else 0.014)))
	var inner: Rect2 = rect.grow(-w * 0.07)
	Shapes.draw_box(canvas, inner, radius(w) * 0.6, _c(high, &"back"))
	var step: float = w * 0.115
	var d: float = step * 0.36
	var cols: int = int(inner.size.x / step)
	var rows: int = int(inner.size.y / step)
	var ox: float = inner.position.x + (inner.size.x - float(cols - 1) * step) * 0.5
	var oy: float = inner.position.y + (inner.size.y - float(rows - 1) * step) * 0.5
	var line: Color = _c(high, &"back_line")
	for gy: int in rows:
		for gx: int in cols:
			var p: Vector2 = Vector2(ox + float(gx) * step, oy + float(gy) * step)
			canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -d), p + Vector2(d, 0), p + Vector2(0, d), p + Vector2(-d, 0)]), line)
	var white: Color = _c(high, &"back_edge")
	white.a = 0.8
	Shapes.draw_box(canvas, inner.grow(-w * 0.04), radius(w) * 0.4, Color(0, 0, 0, 0), white, maxf(1.0, w * 0.012))


static func draw_slot(canvas: CanvasItem, rect: Rect2, slot: int, high: bool) -> void:
	Shapes.draw_slot(canvas, rect, slot, radius(rect.size.x), _c(high, &"slot"), _c(high, &"slot_fill"))


## Green felt, lighter in the middle and darker at the edges, with a sparse,
## very faint fleck so it reads as cloth. With High contrast, flat with no fleck.
static func draw_table(canvas: CanvasItem, rect: Rect2, high: bool) -> void:
	var felt: Color = _c(high, &"felt")
	var edge: Color = _c(high, &"felt_edge")
	Shapes.draw_shaded(canvas, rect, 16, 32, func(u: float, v: float) -> Color:
		var t: float = clampf(Vector2(u - 0.5, v - 0.35).length() / 0.92, 0.0, 1.0)
		return felt.lerp(edge, t))
	var fleck: Color = _c(high, &"fleck")
	if fleck.a <= 0.0:
		return
	var dark: Color = Color(0, 0, 0, fleck.a * 1.2)
	var s: int = 0x6D2B79F5
	var count: int = int(rect.get_area() / 1200.0)
	for i: int in count:
		s = Shapes.step(s)
		var x: float = rect.position.x + float(s & 0xFFFF) / 65535.0 * rect.size.x
		s = Shapes.step(s)
		var y: float = rect.position.y + float(s & 0xFFFF) / 65535.0 * rect.size.y
		canvas.draw_circle(Vector2(x, y), 1.2, fleck if (s >> 16) & 1 == 1 else dark, true, -1.0, true)
