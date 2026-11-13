# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## Shapes shared by every style: the four suit marks and the traditional pip
## positions. Internal to src/theme/. Every shape is built from simple math
## (curves and circles), not traced from any deck.
##
## Suits are numbered as in ARCH 2.2: 0 clubs, 1 diamonds, 2 hearts, 3 spades.

const CLUBS: int = 0
const DIAMONDS: int = 1
const HEARTS: int = 2
const SPADES: int = 3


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
static func draw_box(canvas: CanvasItem, rect: Rect2, radius: float, fill: Color, border: Color = Color(0, 0, 0, 0), width: float = 0.0) -> void:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.draw_center = fill.a > 0.0
	box.border_color = border
	box.set_border_width_all(int(roundf(width)))
	box.set_corner_radius_all(int(roundf(radius)))
	box.anti_aliasing = true
	canvas.draw_style_box(box, rect)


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
