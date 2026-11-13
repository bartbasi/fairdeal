# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## Lamplight, the default style: warm wood under a soft lamp, cream cards.
## Internal to src/theme/; CardArt and TableArt call it. Every rect is in lpx.
##
## Faces follow the face rule in shapes.gd: traditional pips, one large suit in
## a warm glow for the Ace, and the shared court figure in a lamp lit arch,
## each holding a small light of its own (the King a lantern, the Queen a
## flower, the Jack a candle).

const Shapes := preload("res://src/theme/shapes.gd")
const Figure := preload("res://src/theme/figure.gd")

const STYLE: StringName = &"lamplight"
const INDEX_WEIGHT: int = 600
## Width of the planks of the table, in lpx.
const PLANK: float = 300.0


static func radius(card_w: float) -> float:
	return card_w * 0.085


static func _c(high: bool, token: StringName) -> Color:
	return Palette.color(STYLE, high, token)


## The card's body: cream with an edge firm enough to part fanned cards.
static func draw_body(canvas: CanvasItem, rect: Rect2, high: bool) -> void:
	var w: float = rect.size.x
	Shapes.draw_box(canvas, rect, radius(w), _c(high, &"face"), _c(high, &"face_edge"), maxf(1.0, w * (0.022 if high else 0.015)))


## Everything below the index, by the face rule.
static func draw_art(canvas: CanvasItem, rect: Rect2, strip: float, suit: int, rank: int, color: Color, high: bool) -> void:
	var area: Rect2 = Shapes.art_area(rect, strip)
	if not Shapes.has_full_art(rect, strip):
		Shapes.draw_corner(canvas, rect, strip, suit, color)
	elif rank == 1:
		var size: float = minf(area.size.x, area.size.y)
		Shapes.glow(canvas, area.get_center(), size * 0.62, _c(high, &"ace_glow"), 0.45 if high else 0.7)
		Shapes.draw_suit(canvas, suit, area.get_center(), size * 0.66, color)
	elif rank >= 11:
		_draw_court(canvas, area, suit, rank, color, high)
	else:
		Shapes.draw_pips(canvas, rect.size.x, area, suit, rank, color)


## The court figure in a gold edged arch, with the lamp's glow behind the head.
static func _draw_court(canvas: CanvasItem, area: Rect2, suit: int, rank: int, suit_color: Color, high: bool) -> void:
	var fw: float = minf(area.size.x, area.size.y * 0.86)
	var f: Rect2 = Rect2(area.get_center().x - fw * 0.5, area.position.y, fw, area.size.y)
	var w: float = f.size.x
	var gold: Color = _c(high, &"gold")
	var arch: PackedVector2Array = PackedVector2Array()
	for i: int in 25:
		var a: float = PI + PI * float(i) / 24.0
		arch.append(Shapes.at(f, 0.5 + cos(a) * 0.48, 0.47 + sin(a) * 0.45))
	arch.append(Shapes.at(f, 0.98, 1.0))
	arch.append(Shapes.at(f, 0.02, 1.0))
	Shapes.fill(canvas, arch, _c(high, &"court_frame"), gold, maxf(1.0, w * 0.02))
	Shapes.glow(canvas, Shapes.at(f, 0.5, 0.42), w * 0.40, _c(high, &"glow"), 0.4)
	var cheek: Color = _c(high, &"cheek")
	cheek.a = 0.55
	var pal: Dictionary = {
		"line": _c(high, &"court_line"), "skin": _c(high, StringName("skin_%d" % suit)),
		"hair": _c(high, StringName("hair_%d" % suit)), "robe": _c(high, [&"robe_j", &"robe_q", &"robe_k"][rank - 11]),
		"gold": gold, "trim": _c(high, &"trim"), "collar": _c(high, &"trim") if rank == 13 else gold,
		"face": _c(high, &"face"), "cheek": cheek, "leaf": _c(high, &"leaf"), "petal": _c(high, &"cheek"),
		"glow": _c(high, &"glow"), "flame": _c(high, &"flame"), "pennant": gold,
	}
	var item: StringName = [Figure.CANDLE, Figure.FLOWER, Figure.LANTERN][rank - 11]
	Figure.draw(canvas, f, rank, suit, suit_color, pal, item, maxf(0.8, w * (0.018 if high else 0.012)))


static func draw_back(canvas: CanvasItem, rect: Rect2, high: bool) -> void:
	var w: float = rect.size.x
	var back: Color = _c(high, &"back")
	var gold: Color = _c(high, &"back_gold")
	Shapes.draw_box(canvas, rect, radius(w), _c(high, &"back_edge"), _c(high, &"face_edge"), maxf(1.0, w * (0.022 if high else 0.015)))
	var inner: Rect2 = rect.grow(-w * 0.07)
	Shapes.draw_box(canvas, inner, radius(w) * 0.6, back, gold, maxf(1.0, w * 0.016))
	var line: Color = gold
	line.a = 0.6
	var field: Rect2 = inner.grow(-w * 0.05)
	Shapes.draw_box(canvas, field, radius(w) * 0.4, Color(0, 0, 0, 0), line, maxf(1.0, w * 0.008))
	var center: Vector2 = inner.get_center()
	var r: float = w * 0.17
	# Small warm lights across the field, like windows at dusk, clear of the lamp.
	var dot: Color = gold
	dot.a = 0.32
	var step: float = w * 0.1
	var cols: int = int(field.size.x / step)
	var rows: int = int(field.size.y / step)
	var origin: Vector2 = field.get_center() - Vector2(float(cols - 1), float(rows - 1)) * step * 0.5
	for j: int in rows:
		for i: int in cols:
			if (i + j) % 2 == 1:
				continue
			var spot: Vector2 = origin + Vector2(float(i), float(j)) * step
			if spot.distance_to(center) < r * 2.0:
				continue
			canvas.draw_circle(spot, maxf(0.6, w * 0.011), dot, true, -1.0, true)
	# The lamp in the middle: a sun of soft rays.
	for k: int in 16:
		var a: float = TAU * float(k) / 16.0
		var dir: Vector2 = Vector2(cos(a), sin(a))
		var side: Vector2 = Vector2(-dir.y, dir.x) * r * 0.10
		var ray: float = r * (1.7 if k % 2 == 0 else 1.4)
		canvas.draw_colored_polygon(PackedVector2Array([center + dir * r * 1.05 + side, center + dir * ray, center + dir * r * 1.05 - side]), gold)
	canvas.draw_circle(center, r, gold, true, -1.0, true)
	canvas.draw_circle(center, r * 0.62, back, true, -1.0, true)
	canvas.draw_circle(center, r * 0.36, _c(high, &"back_sun"), true, -1.0, true)
	var spots: Array[Vector2] = [
		Vector2(0, -inner.size.y * 0.36), Vector2(inner.size.x * 0.37, 0),
		Vector2(0, inner.size.y * 0.36), Vector2(-inner.size.x * 0.37, 0)]
	var mark: Color = gold
	mark.a = 0.85
	for k: int in 4:
		Shapes.draw_suit(canvas, k, center + spots[k], w * 0.10, mark)


static func draw_slot(canvas: CanvasItem, rect: Rect2, slot: int, high: bool) -> void:
	Shapes.draw_slot(canvas, rect, slot, radius(rect.size.x), _c(high, &"slot"), _c(high, &"slot_fill"))


## Wood planks under a lamp. Kept quiet: faint grain, gentle shade changes.
## With High contrast, darker and flat, with no grain.
static func draw_table(canvas: CanvasItem, rect: Rect2, high: bool) -> void:
	var wood: Color = _c(high, &"wood")
	var wood_dark: Color = _c(high, &"wood_dark")
	var grain: Color = _c(high, &"grain")
	var seam: Color = _c(high, &"seam")
	canvas.draw_rect(rect, wood)
	# Planks run top to bottom, each a slightly different brown, with fine
	# grain. A fixed xorshift sequence picks them, so the table never changes.
	var n: int = int(ceil(rect.size.x / PLANK)) + 1
	var s: int = 0x3C6EF372
	for k: int in n:
		s = Shapes.step(s)
		var x: float = rect.position.x + float(k) * PLANK - 70.0
		var shade: float = float(s & 0xFF) / 255.0
		var plank: Rect2 = Rect2(x, rect.position.y, PLANK, rect.size.y).intersection(rect)
		if plank.has_area():
			canvas.draw_rect(plank, wood.lerp(wood_dark, shade))
		if not high:
			for g: int in 7:
				s = Shapes.step(s)
				var gx: float = x + 24.0 + float(g) * (PLANK - 48.0) / 6.0 + float(s & 0x1F) - 16.0
				var phase: float = float((s >> 5) & 0xFF) / 40.0
				var amp: float = 4.0 + float((s >> 13) & 0xF)
				var points: PackedVector2Array = PackedVector2Array()
				var steps: int = 48
				for i: int in steps + 1:
					var y: float = rect.position.y + rect.size.y * float(i) / float(steps)
					var px: float = gx + sin(y / 210.0 + phase) * amp + sin(y / 57.0 + phase * 2.0) * 1.5
					points.append(Vector2(clampf(px, rect.position.x, rect.end.x), y))
				var gc: Color = grain
				gc.a = 0.07 + float((s >> 17) & 0x7) * 0.01
				canvas.draw_polyline(points, gc, 1.5 + float((s >> 20) & 0x3) * 0.5, true)
		if x > rect.position.x and x < rect.end.x:
			var sc: Color = seam
			sc.a = 0.35
			canvas.draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), sc, 3.0)
	# The lamp: a warm pool of light near the top that fades out, then darker edges.
	var warm: Color = _c(high, &"lamp")
	var edge: Color = _c(high, &"lamp_edge")
	var clear: Color = warm
	clear.a = 0.0
	Shapes.draw_shaded(canvas, rect, 16, 32, func(u: float, v: float) -> Color:
		var t: float = clampf(Vector2(u - 0.5, v - 0.28).length() / 1.04, 0.0, 1.0)
		if t < 0.45:
			return warm.lerp(clear, t / 0.45)
		return Color(edge.r, edge.g, edge.b, edge.a * (t - 0.45) / 0.55))
