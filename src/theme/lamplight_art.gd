# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## Lamplight: warm wood under a soft lamp, cream cards. Internal to src/theme/;
## CardArt and TableArt call it. Ported from the hard stop A slice.
##
## Round 1 of phase 5: the card body, the pips, Lamplight's own back, its
## table and the slot marks. The court cards are a plain framed suit until
## round 2 ports the court figures.

const Shapes := preload("res://src/theme/shapes.gd")

## Size of the planks of the table, in lpx.
const PLANK: float = 270.0


static func radius(card_w: float) -> float:
	return card_w * 0.085


static func draw_body(canvas: CanvasItem, rect: Rect2, style: StringName, high: bool) -> void:
	var w: float = rect.size.x
	Shapes.draw_box(canvas, rect, radius(w), Palette.color(style, high, &"face"),
		Palette.color(style, high, &"face_edge"), maxf(1.0, w * (0.02 if high else 0.012)))


## Traditional pips for ranks 2 to 10 inside area.
static func draw_pips(canvas: CanvasItem, area: Rect2, suit: int, rank: int, color: Color) -> void:
	# Small enough that four rows (the 9 and 10) never touch.
	var pip_h: float = minf(area.size.x * 0.28, area.size.y * 0.205)
	var inner: Rect2 = area.grow(-pip_h * 0.55)
	for pos: Vector3 in Shapes.pip_layout(rank):
		var at: Vector2 = inner.position + Vector2(pos.x * inner.size.x, pos.y * inner.size.y)
		Shapes.draw_suit(canvas, suit, at, pip_h, color, pos.z > 0.5)


static func draw_ace(canvas: CanvasItem, area: Rect2, suit: int, color: Color) -> void:
	Shapes.draw_suit(canvas, suit, area.get_center(), minf(area.size.x, area.size.y) * 0.72, color)


## Round 1 stand-in for the court figures: a gold framed panel with the suit.
static func draw_court(canvas: CanvasItem, area: Rect2, suit: int, color: Color, style: StringName, high: bool) -> void:
	var w: float = area.size.x
	Shapes.draw_box(canvas, area, w * 0.08, Palette.color(style, high, &"court_frame"),
		Palette.color(style, high, &"gold"), maxf(1.0, w * 0.025))
	Shapes.draw_suit(canvas, suit, area.get_center(), minf(area.size.x, area.size.y) * 0.5, color)


static func draw_back(canvas: CanvasItem, rect: Rect2, style: StringName, high: bool) -> void:
	var w: float = rect.size.x
	var back: Color = Palette.color(style, high, &"back")
	var gold: Color = Palette.color(style, high, &"back_gold")
	Shapes.draw_box(canvas, rect, radius(w), Palette.color(style, high, &"back_edge"),
		Palette.color(style, high, &"face_edge"), maxf(1.0, w * (0.02 if high else 0.012)))
	var inner: Rect2 = rect.grow(-w * 0.07)
	Shapes.draw_box(canvas, inner, radius(w) * 0.6, back, gold, maxf(1.0, w * 0.014))
	var line: Color = gold
	line.a = 0.6
	Shapes.draw_box(canvas, inner.grow(-w * 0.05), radius(w) * 0.4, Color(0, 0, 0, 0), line, maxf(1.0, w * 0.008))
	# A small lamp in the middle: a sun of soft rays.
	var center: Vector2 = inner.get_center()
	var r: float = w * 0.17
	for k: int in 16:
		var a: float = TAU * float(k) / 16.0
		var dir: Vector2 = Vector2(cos(a), sin(a))
		var side: Vector2 = Vector2(-dir.y, dir.x) * r * 0.10
		var ray: float = r * (1.7 if k % 2 == 0 else 1.4)
		canvas.draw_colored_polygon(PackedVector2Array([center + dir * r * 1.05 + side, center + dir * ray, center + dir * r * 1.05 - side]), gold)
	canvas.draw_circle(center, r, gold, true, -1.0, true)
	canvas.draw_circle(center, r * 0.62, back, true, -1.0, true)
	canvas.draw_circle(center, r * 0.36, Palette.color(style, high, &"back_sun"), true, -1.0, true)
	var spots: Array[Vector2] = [
		Vector2(0, -inner.size.y * 0.36), Vector2(inner.size.x * 0.37, 0),
		Vector2(0, inner.size.y * 0.36), Vector2(-inner.size.x * 0.37, 0)]
	var mark: Color = gold
	mark.a = 0.85
	for k: int in 4:
		Shapes.draw_suit(canvas, k, center + spots[k], w * 0.10, mark)


## An empty pile: a soft outline, with a mark of its own for some slots.
static func draw_slot(canvas: CanvasItem, rect: Rect2, slot: int, style: StringName, high: bool) -> void:
	if slot == CardArt.Slot.SPOT:
		# A cleared TriPeaks spot stays empty wood.
		return
	var w: float = rect.size.x
	var line: Color = Palette.color(style, high, &"slot")
	Shapes.draw_box(canvas, rect, radius(w), Palette.color(style, high, &"slot_fill"), line, maxf(2.0, w * 0.018))
	var c: Vector2 = rect.get_center()
	var stroke: float = maxf(3.0, w * 0.03)
	match slot:
		CardArt.Slot.FOUNDATION:
			canvas.draw_circle(c, w * 0.16, line, false, stroke * 0.7, true)
		CardArt.Slot.STOCK_RECYCLE:
			# A circular arrow: tap to turn the waste over.
			var r: float = w * 0.2
			canvas.draw_arc(c, r, -PI * 0.35, PI * 1.45, 32, line, stroke, true)
			var tip: Vector2 = c + Vector2(cos(-PI * 0.35), sin(-PI * 0.35)) * r
			canvas.draw_colored_polygon(PackedVector2Array([tip + Vector2(-stroke * 2.2, -stroke * 1.6), tip + Vector2(stroke * 2.4, 0), tip + Vector2(-stroke * 1.2, stroke * 2.4)]), line)
		CardArt.Slot.STOCK_EMPTY:
			# A plain cross: nothing left to draw.
			var d: float = w * 0.14
			canvas.draw_line(c + Vector2(-d, -d), c + Vector2(d, d), line, stroke, true)
			canvas.draw_line(c + Vector2(-d, d), c + Vector2(d, -d), line, stroke, true)


static func draw_table(canvas: CanvasItem, rect: Rect2, style: StringName, high: bool) -> void:
	var wood: Color = Palette.color(style, high, &"wood")
	var wood_dark: Color = Palette.color(style, high, &"wood_dark")
	var grain: Color = Palette.color(style, high, &"grain")
	var seam: Color = Palette.color(style, high, &"seam")
	canvas.draw_rect(rect, wood)
	# Planks run top to bottom, each a slightly different brown, with grain.
	# A fixed xorshift sequence picks the shades, so the table never changes.
	var n: int = int(ceil(rect.size.x / PLANK)) + 1
	var s: int = 0x3C6EF372
	for k: int in n:
		s = _step(s)
		var x: float = rect.position.x + float(k) * PLANK - 60.0
		var shade: float = float(s & 0xFF) / 255.0
		var plank: Rect2 = Rect2(x, rect.position.y, PLANK, rect.size.y).intersection(rect)
		canvas.draw_rect(plank, wood.lerp(wood_dark, shade * 0.45))
		for g: int in 9:
			s = _step(s)
			var gx: float = x + 18.0 + float(g) * (PLANK - 36.0) / 8.0 + float(s & 0x1F) - 16.0
			var phase: float = float((s >> 5) & 0xFF) / 40.0
			var amp: float = 4.0 + float((s >> 13) & 0xF)
			var pts: PackedVector2Array = PackedVector2Array()
			var steps: int = 48
			for i: int in steps + 1:
				var y: float = rect.position.y + rect.size.y * float(i) / float(steps)
				var px: float = gx + sin(y / 210.0 + phase) * amp + sin(y / 57.0 + phase * 2.0) * 1.5
				pts.append(Vector2(clampf(px, rect.position.x, rect.end.x), y))
			var gc: Color = grain
			gc.a = (0.16 + float((s >> 17) & 0x7) * 0.02) * (0.6 if high else 1.0)
			canvas.draw_polyline(pts, gc, 2.0 + float((s >> 20) & 0x3), true)
		if x > rect.position.x and x < rect.end.x:
			canvas.draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), seam, 4.0)
	_draw_lamp(canvas, rect, Palette.color(style, high, &"lamp"), Palette.color(style, high, &"lamp_edge"))


## The lamp: a warm pool of light near the top that fades out, then darker
## edges. Drawn as a grid of quads with colors at the corners, so it needs
## no texture and stays inside rect.
static func _draw_lamp(canvas: CanvasItem, rect: Rect2, warm: Color, edge: Color) -> void:
	var cols: int = 16
	var rows: int = 32
	var clear: Color = warm
	clear.a = 0.0
	var colors: PackedColorArray = PackedColorArray()
	for j: int in rows + 1:
		for i: int in cols + 1:
			var u: float = float(i) / float(cols)
			var v: float = float(j) / float(rows)
			# Distance from the lamp's spot, in the rect's own unit square.
			var t: float = clampf(Vector2(u - 0.5, v - 0.28).length() / 1.04, 0.0, 1.0)
			if t < 0.45:
				colors.append(warm.lerp(clear, t / 0.45))
			else:
				var k: float = (t - 0.45) / 0.55
				colors.append(Color(edge.r, edge.g, edge.b, edge.a * k))
	for j: int in rows:
		for i: int in cols:
			var a: Vector2 = rect.position + rect.size * Vector2(float(i) / cols, float(j) / rows)
			var b: Vector2 = rect.position + rect.size * Vector2(float(i + 1) / cols, float(j + 1) / rows)
			var k: int = j * (cols + 1) + i
			canvas.draw_polygon(
				PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]),
				PackedColorArray([colors[k], colors[k + 1], colors[k + cols + 2], colors[k + cols + 1]]))


static func _step(s: int) -> int:
	s ^= (s << 13) & 0xFFFFFFFF
	s ^= s >> 17
	s ^= (s << 5) & 0xFFFFFFFF
	return s & 0xFFFFFFFF
