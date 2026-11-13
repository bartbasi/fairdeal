# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## Shapes and rules shared by every style: the four suit marks, the
## traditional pips, the face rule and small drawing helpers. Internal to
## src/theme/. Every shape is built from simple math (curves and circles),
## not traced from any deck.
##
## The face rule, the same in every style and on every card size: below the
## index strip, when the room left is at least FULL_ART of the card's width
## tall, a face shows its full art (pips, the Ace, a court figure). With less
## room it shows a suit mark upside down in the bottom right corner, as on the
## lower half of a traditional card. That is Large on the cover's cards, where
## the big index is the face.
##
## Suits are numbered as in ARCH 2.2: 0 clubs, 1 diamonds, 2 hearts, 3 spades.

const CLUBS: int = 0
const DIAMONDS: int = 1
const HEARTS: int = 2
const SPADES: int = 3

## The least room below the index for the full face, as a share of the card's
## width, so the art keeps a traditional card's proportions.
const FULL_ART: float = 0.6
## The gap between the index strip and the face's art, in lpx at 100 wide.
const ART_GAP: float = 4.0


## The room below the index strip. strip is the strip's height on this card.
static func art_area(rect: Rect2, strip: float) -> Rect2:
	var w: float = rect.size.x
	var s: float = minf(1.0, w / 100.0)
	var top: float = rect.position.y + strip + ART_GAP * s
	var side: float = w * 0.10
	return Rect2(rect.position.x + side, top, w - side * 2.0, rect.end.y - w * 0.06 - top)


## True when the room below the index holds the full face.
static func has_full_art(rect: Rect2, strip: float) -> bool:
	return art_area(rect, strip).size.y >= rect.size.x * FULL_ART


## The suit mark upside down in the bottom right corner, mirroring the index.
static func draw_corner(canvas: CanvasItem, rect: Rect2, strip: float, suit: int, color: Color) -> void:
	var w: float = rect.size.x
	var s: float = minf(1.0, w / 100.0)
	var h: float = clampf(art_area(rect, strip).size.y * 0.9, 10.0 * s, w * 0.24)
	var wide: float = maxf(0.0, w - 100.0) * 0.1
	var half: Vector2 = Vector2(h * suit_aspect(suit), h) * 0.5
	draw_suit(canvas, suit, rect.end - Vector2(7.0 * s + wide, 6.0 * s + wide) - half, h, color, true)


## Traditional pips for ranks 2 to 10 in the art area of a card w wide.
static func draw_pips(canvas: CanvasItem, w: float, area: Rect2, suit: int, rank: int, color: Color) -> void:
	# Keep the pip field no wider than it is tall, so the layout stays traditional.
	var field_w: float = minf(area.size.x, area.size.y * 0.9)
	var field: Rect2 = Rect2(area.get_center().x - field_w * 0.5, area.position.y, field_w, area.size.y)
	var pip_h: float = minf(minf(field_w * 0.27, area.size.y * 0.23), w * 0.17)
	var inner: Rect2 = field.grow(-pip_h * 0.55)
	for pos: Vector3 in pip_layout(rank):
		var at: Vector2 = inner.position + Vector2(pos.x * inner.size.x, pos.y * inner.size.y)
		draw_suit(canvas, suit, at, pip_h, color, pos.z > 0.5)


## The polygons of a suit mark, scaled so its ink is exactly 1 tall and
## centered on (0, 0).
static func suit_polys(suit: int) -> Array[PackedVector2Array]:
	var raw: Array[PackedVector2Array] = []
	match suit:
		CLUBS:
			raw.append(_circle(Vector2(0.0, -0.235), 0.235, 40))
			raw.append(_circle(Vector2(-0.245, 0.09), 0.235, 40))
			raw.append(_circle(Vector2(0.245, 0.09), 0.235, 40))
			raw.append(_circle(Vector2(0.0, 0.02), 0.14, 24))
			raw.append(_stem())
		DIAMONDS:
			raw.append(_diamond())
		HEARTS:
			raw.append(_heart(false))
		SPADES:
			raw.append(_heart(true))
			raw.append(_stem())
	var lo: Vector2 = Vector2(INF, INF)
	var hi: Vector2 = Vector2(-INF, -INF)
	for poly: PackedVector2Array in raw:
		for v: Vector2 in poly:
			lo = lo.min(v)
			hi = hi.max(v)
	var mid: Vector2 = (lo + hi) * 0.5
	var scale: float = 1.0 / (hi.y - lo.y)
	var out: Array[PackedVector2Array] = []
	for poly: PackedVector2Array in raw:
		var pts: PackedVector2Array = PackedVector2Array()
		for v: Vector2 in poly:
			pts.append((v - mid) * scale)
		out.append(pts)
	return out


## Width over height of a suit mark's ink.
static func suit_aspect(suit: int) -> float:
	var lo: float = INF
	var hi: float = -INF
	for poly: PackedVector2Array in suit_polys(suit):
		for v: Vector2 in poly:
			lo = minf(lo, v.x)
			hi = maxf(hi, v.x)
	return hi - lo


## The ink rect of a suit mark fitted into box, as large as fits, centered.
static func fit_suit(suit: int, box: Rect2) -> Rect2:
	var aspect: float = suit_aspect(suit)
	var h: float = minf(box.size.y, box.size.x / aspect)
	var size: Vector2 = Vector2(h * aspect, h)
	return Rect2(box.get_center() - size * 0.5, size)


## Draws a suit mark with its ink centered at center, height tall. flipped
## turns it upside down, as the lower pips of a traditional card are.
static func draw_suit(canvas: CanvasItem, suit: int, center: Vector2, height: float, color: Color, flipped: bool = false) -> void:
	var xf: Transform2D = Transform2D(PI if flipped else 0.0, Vector2(height, height), 0.0, center)
	var edge: float = clampf(height * 0.025, 0.8, 2.0)
	for poly: PackedVector2Array in suit_polys(suit):
		var pts: PackedVector2Array = xf * poly
		canvas.draw_colored_polygon(pts, color)
		# A thin line along the edge smooths it.
		var ring: PackedVector2Array = pts.duplicate()
		ring.append(pts[0])
		canvas.draw_polyline(ring, color, edge, true)


## Traditional pip positions for ranks 2 to 10, in a unit box. z is 1 for a
## pip drawn upside down (the lower half of the card).
static func pip_layout(rank: int) -> Array[Vector3]:
	var l: Array[Vector3] = []
	match rank:
		2:
			l = [Vector3(0.5, 0, 0), Vector3(0.5, 1, 1)]
		3:
			l = [Vector3(0.5, 0, 0), Vector3(0.5, 0.5, 0), Vector3(0.5, 1, 1)]
		4:
			l = [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 1, 1), Vector3(1, 1, 1)]
		5:
			l = [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0.5, 0.5, 0), Vector3(0, 1, 1), Vector3(1, 1, 1)]
		6, 7, 8:
			l = [Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(0, 0.5, 0), Vector3(1, 0.5, 0), Vector3(0, 1, 1), Vector3(1, 1, 1)]
			if rank >= 7:
				l.append(Vector3(0.5, 0.25, 0))
			if rank == 8:
				l.append(Vector3(0.5, 0.75, 1))
		9, 10:
			for y: float in [0.0, 1.0 / 3.0, 2.0 / 3.0, 1.0]:
				var f: float = 1.0 if y > 0.5 else 0.0
				l.append(Vector3(0, y, f))
				l.append(Vector3(1, y, f))
			if rank == 9:
				l.append(Vector3(0.5, 0.5, 0))
			else:
				l.append(Vector3(0.5, 1.0 / 6.0, 0))
				l.append(Vector3(0.5, 5.0 / 6.0, 1))
	return l


## Draws a rounded rect: a fill, and a border when width is above 0.
static func draw_box(canvas: CanvasItem, rect: Rect2, radius: float, color: Color, border: Color = Color(0, 0, 0, 0), width: float = 0.0) -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = color
	box.draw_center = color.a > 0.0
	box.border_color = border
	box.set_border_width_all(int(roundf(width)))
	box.set_corner_radius_all(int(roundf(radius)))
	box.anti_aliasing = true
	canvas.draw_style_box(box, rect)


## An empty pile mark, the same shapes in every style: a rounded outline,
## and a mark of its own for most slots so they differ by shape. slot is a
## CardArt.Slot value. Stock and waste are under cards most of the time, so
## their outline is fainter. A cleared TriPeaks spot (SPOT) draws nothing.
static func draw_slot(canvas: CanvasItem, rect: Rect2, slot: int, radius: float, line: Color, fill_color: Color) -> void:
	if slot == CardArt.Slot.SPOT:
		return
	var w: float = rect.size.x
	var edge: float = maxf(2.0, w * 0.02)
	var c: Vector2 = rect.get_center()
	var stroke: float = maxf(2.5, w * 0.03)
	if slot == CardArt.Slot.STOCK or slot == CardArt.Slot.WASTE:
		var faint: Color = line
		faint.a *= 0.55
		draw_box(canvas, rect, radius, fill_color, faint, edge)
		return
	draw_box(canvas, rect, radius, fill_color, line, edge)
	match slot:
		CardArt.Slot.FOUNDATION:
			# A ring: build up here.
			canvas.draw_circle(c, w * 0.18, line, false, stroke, true)
		CardArt.Slot.CELL:
			# A smaller card inside: one card waits here.
			draw_box(canvas, rect.grow(-w * 0.2), radius * 0.6, Color(0, 0, 0, 0), line, stroke * 0.8)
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
		CardArt.Slot.RUNS:
			# Three stacked bars: finished runs gather here.
			for k: int in 3:
				var y: float = c.y + (float(k) - 1.0) * w * 0.12
				canvas.draw_line(Vector2(c.x - w * 0.2, y), Vector2(c.x + w * 0.2, y), line, stroke, true)


## A soft round glow: peak alpha at the center, fading smoothly to nothing
## at r. Two rings of vertex colors, so it shows no bands.
static func glow(canvas: CanvasItem, center: Vector2, r: float, color: Color, peak: float) -> void:
	var inner: Color = color
	inner.a = peak
	var mid: Color = color
	mid.a = peak * 0.4
	var clear: Color = color
	clear.a = 0.0
	var steps: int = 32
	for i: int in steps:
		var a0: float = TAU * float(i) / float(steps)
		var a1: float = TAU * float(i + 1) / float(steps)
		var d0: Vector2 = Vector2(cos(a0), sin(a0)) * r
		var d1: Vector2 = Vector2(cos(a1), sin(a1)) * r
		canvas.draw_polygon(PackedVector2Array([center, center + d0 * 0.5, center + d1 * 0.5]), PackedColorArray([inner, mid, mid]))
		canvas.draw_polygon(PackedVector2Array([center + d0 * 0.5, center + d0, center + d1, center + d1 * 0.5]), PackedColorArray([mid, clear, clear, mid]))


## Fills rect with colors that change smoothly across it: color_at(u, v)
## gives the color at each point of a cols x rows grid. No texture needed,
## and nothing leaves rect.
static func draw_shaded(canvas: CanvasItem, rect: Rect2, cols: int, rows: int, color_at: Callable) -> void:
	var colors: PackedColorArray = PackedColorArray()
	for j: int in rows + 1:
		for i: int in cols + 1:
			colors.append(color_at.call(float(i) / float(cols), float(j) / float(rows)))
	for j: int in rows:
		for i: int in cols:
			var a: Vector2 = rect.position + rect.size * Vector2(float(i) / cols, float(j) / rows)
			var b: Vector2 = rect.position + rect.size * Vector2(float(i + 1) / cols, float(j + 1) / rows)
			var k: int = j * (cols + 1) + i
			canvas.draw_polygon(
				PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]),
				PackedColorArray([colors[k], colors[k + 1], colors[k + cols + 2], colors[k + cols + 1]]))


## A point at (u, v) inside f, both 0 to 1.
static func at(f: Rect2, u: float, v: float) -> Vector2:
	return f.position + Vector2(u * f.size.x, v * f.size.y)


## Points of a polygon given as u, v pairs in f.
static func pts(f: Rect2, uv: Array[float]) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in range(0, uv.size(), 2):
		out.append(at(f, uv[i], uv[i + 1]))
	return out


static func ellipse(center: Vector2, radii: Vector2, steps: int) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in steps:
		var a: float = TAU * float(i) / float(steps)
		out.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	return out


## Fills a polygon, with an outline when width is above 0, else a thin edge in
## its own color to smooth it.
static func fill(canvas: CanvasItem, points: PackedVector2Array, color: Color, outline: Color = Color(0, 0, 0, 0), width: float = 0.0) -> void:
	canvas.draw_colored_polygon(points, color)
	var ring: PackedVector2Array = points.duplicate()
	ring.append(points[0])
	if width > 0.0:
		canvas.draw_polyline(ring, outline, width, true)
	else:
		canvas.draw_polyline(ring, color, 0.8, true)


## A fixed xorshift step, for patterns that never change. Not for deals.
static func step(s: int) -> int:
	s ^= (s << 13) & 0xFFFFFFFF
	s ^= s >> 17
	s ^= (s << 5) & 0xFFFFFFFF
	return s & 0xFFFFFFFF


static func _heart(spade: bool) -> PackedVector2Array:
	var raw: PackedVector2Array = PackedVector2Array()
	for i: int in 72:
		var t: float = TAU * float(i) / 72.0
		var x: float = 16.0 * pow(sin(t), 3.0)
		var y: float = -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
		raw.append(Vector2(x, y))
	var lo: Vector2 = raw[0]
	var hi: Vector2 = raw[0]
	for v: Vector2 in raw:
		lo = lo.min(v)
		hi = hi.max(v)
	var scale: float = 1.0 / (hi.y - lo.y)
	var mid: Vector2 = (lo + hi) * 0.5
	var out: PackedVector2Array = PackedVector2Array()
	for v: Vector2 in raw:
		var q: Vector2 = (v - mid) * scale
		if spade:
			# The spade's body: a heart turned over, a little smaller, sitting high.
			out.append(Vector2(q.x * 1.02, -q.y * 0.86 - 0.08))
		else:
			out.append(q * Vector2(1.04, 1.0))
	return out


static func _stem() -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	pts.append(Vector2(-0.035, 0.08))
	pts.append(Vector2(0.035, 0.08))
	for i: int in 7:
		var t: float = float(i) / 6.0
		pts.append(Vector2(0.035 + t * t * 0.15, 0.08 + t * 0.42))
	for i: int in 7:
		var t: float = 1.0 - float(i) / 6.0
		pts.append(Vector2(-0.035 - t * t * 0.15, 0.08 + t * 0.42))
	return pts


static func _diamond() -> PackedVector2Array:
	var corners: Array[Vector2] = [Vector2(0, -0.5), Vector2(0.38, 0), Vector2(0, 0.5), Vector2(-0.38, 0)]
	var pts: PackedVector2Array = PackedVector2Array()
	for c: int in 4:
		var a: Vector2 = corners[c]
		var b: Vector2 = corners[(c + 1) % 4]
		var ctrl: Vector2 = (a + b) * 0.5 * 0.82
		for i: int in 10:
			var t: float = float(i) / 10.0
			pts.append(a.lerp(ctrl, t).lerp(ctrl.lerp(b, t), t))
	return pts


static func _circle(center: Vector2, r: float, steps: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in steps:
		var a: float = TAU * float(i) / float(steps)
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts
