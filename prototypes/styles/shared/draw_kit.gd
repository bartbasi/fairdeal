# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## Shared drawing helpers for the style slices: suit shapes, traditional pip
## positions, rounded shapes and the original court figure. Throwaway prototype
## code. Every shape here is built from simple math, not traced from any deck.

const SPADES: int = 0
const HEARTS: int = 1
const DIAMONDS: int = 2
const CLUBS: int = 3

static var _cache: Dictionary = {}


## Card id helpers. A card id is suit * 13 + rank - 1.
static func suit_of(card: int) -> int:
	return card / 13


static func rank_of(card: int) -> int:
	return card % 13 + 1


static func is_red(card: int) -> bool:
	var s: int = suit_of(card)
	return s == HEARTS or s == DIAMONDS


static func rank_text(rank: int) -> String:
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


## The polygons of a suit, in a unit box: about 1 tall, centered on 0.
static func suit_polys(suit: int) -> Array[PackedVector2Array]:
	if _cache.has(suit):
		return _cache[suit]
	var polys: Array[PackedVector2Array] = []
	match suit:
		HEARTS:
			polys.append(_heart(false))
		SPADES:
			polys.append(_heart(true))
			polys.append(_stem())
		DIAMONDS:
			polys.append(_diamond())
		CLUBS:
			polys.append(_circle(Vector2(0.0, -0.235), 0.235, 40))
			polys.append(_circle(Vector2(-0.245, 0.09), 0.235, 40))
			polys.append(_circle(Vector2(0.245, 0.09), 0.235, 40))
			polys.append(_circle(Vector2(0.0, 0.02), 0.14, 24))
			polys.append(_stem())
	_cache[suit] = polys
	return polys


## Draws a suit shape centered at `center`, `height` tall. `flipped` turns it
## upside down, as the lower pips of a traditional card are.
static func draw_suit(ci: CanvasItem, suit: int, center: Vector2, height: float, color: Color, flipped: bool = false) -> void:
	var xf: Transform2D = Transform2D(PI if flipped else 0.0, Vector2(height, height), 0.0, center)
	var edge: float = clampf(height * 0.025, 0.8, 2.0)
	for poly: PackedVector2Array in suit_polys(suit):
		var pts: PackedVector2Array = xf * poly
		ci.draw_colored_polygon(pts, color)
		var ring: PackedVector2Array = pts.duplicate()
		ring.append(pts[0])
		ci.draw_polyline(ring, color, edge, true)


## Fills a polygon and smooths its edge with a thin antialiased outline.
static func fill_poly(ci: CanvasItem, pts: PackedVector2Array, color: Color, outline: Color = Color(0, 0, 0, 0), width: float = 1.0) -> void:
	ci.draw_colored_polygon(pts, color)
	var ring: PackedVector2Array = pts.duplicate()
	ring.append(pts[0])
	if outline.a > 0.0:
		ci.draw_polyline(ring, outline, width, true)
	else:
		ci.draw_polyline(ring, color, 1.0, true)


static func ellipse(center: Vector2, radii: Vector2, steps: int = 40) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in steps:
		var a: float = TAU * float(i) / float(steps)
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	return pts


static func rounded_rect(rect: Rect2, radius: float, steps: int = 6) -> PackedVector2Array:
	var r: float = minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	var pts: PackedVector2Array = PackedVector2Array()
	var corners: Array[Vector2] = [
		Vector2(rect.end.x - r, rect.position.y + r), Vector2(rect.end.x - r, rect.end.y - r),
		Vector2(rect.position.x + r, rect.end.y - r), Vector2(rect.position.x + r, rect.position.y + r),
	]
	var start_angles: Array[float] = [-PI * 0.5, 0.0, PI * 0.5, PI]
	for c: int in 4:
		for i: int in steps + 1:
			var a: float = start_angles[c] + PI * 0.5 * float(i) / float(steps)
			pts.append(corners[c] + Vector2(cos(a), sin(a)) * r)
	return pts


## Traditional pip positions for ranks 2 to 10, in a unit box. z is 1 for a
## pip drawn upside down (the lower half of the card).
static func pip_layout(rank: int) -> Array[Vector3]:
	var l: Array[Vector3] = []
	var side: Array[Vector3] = []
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
				side.append(Vector3(0, y, f))
				side.append(Vector3(1, y, f))
			l = side
			if rank == 9:
				l.append(Vector3(0.5, 0.5, 0))
			else:
				l.append(Vector3(0.5, 1.0 / 6.0, 0))
				l.append(Vector3(0.5, 5.0 / 6.0, 1))
	return l


## The original court figure: a single ended bust in flat shapes, drawn into
## `area`. `pal` holds the colors: bg, backdrop, line, skin, hair, robe, trim,
## gold, emblem_bg, suit_color, leaf. Rank 11 is the Jack, 12 the Queen, 13 the King.
static func draw_court(ci: CanvasItem, area: Rect2, rank: int, suit: int, pal: Dictionary, line_w: float) -> void:
	var w: float = area.size.x
	var h: float = area.size.y
	var o: Vector2 = area.position
	var p: Callable = func(u: float, v: float) -> Vector2: return o + Vector2(u * w, v * h)
	var line: Color = pal["line"]
	# Backdrop arch behind the head.
	var arch: PackedVector2Array = PackedVector2Array()
	for i: int in 25:
		var a: float = PI + PI * float(i) / 24.0
		arch.append(p.call(0.5 + cos(a) * 0.36, 0.5 + sin(a) * 0.40))
	arch.append(p.call(0.86, 1.0))
	arch.append(p.call(0.14, 1.0))
	fill_poly(ci, arch, pal["backdrop"])
	# Queen's long hair sits behind the head and shoulders.
	if rank == 12:
		var back_hair: PackedVector2Array = PackedVector2Array([
			p.call(0.33, 0.40), p.call(0.36, 0.28), p.call(0.5, 0.24), p.call(0.64, 0.28),
			p.call(0.67, 0.40), p.call(0.70, 0.70), p.call(0.30, 0.70)])
		fill_poly(ci, back_hair, pal["hair"], line, line_w)
	# Robe and shoulders.
	var robe: PackedVector2Array = PackedVector2Array([
		p.call(0.06, 1.0), p.call(0.10, 0.80), p.call(0.20, 0.71), p.call(0.38, 0.65),
		p.call(0.62, 0.65), p.call(0.80, 0.71), p.call(0.90, 0.80), p.call(0.94, 1.0)])
	fill_poly(ci, robe, pal["robe"], line, line_w)
	# Trim: a collar and a center band.
	var collar: PackedVector2Array = PackedVector2Array([
		p.call(0.36, 0.655), p.call(0.64, 0.655), p.call(0.5, 0.80)])
	fill_poly(ci, collar, pal["trim"], line, line_w)
	var band: PackedVector2Array = PackedVector2Array([
		p.call(0.455, 0.79), p.call(0.545, 0.79), p.call(0.545, 1.0), p.call(0.455, 1.0)])
	fill_poly(ci, band, pal["trim"])
	# Neck and head.
	var neck: PackedVector2Array = PackedVector2Array([
		p.call(0.455, 0.54), p.call(0.545, 0.54), p.call(0.55, 0.665), p.call(0.45, 0.665)])
	fill_poly(ci, neck, pal["skin"], line, line_w)
	fill_poly(ci, ellipse(p.call(0.5, 0.44), Vector2(0.125 * w, 0.145 * h)), pal["skin"], line, line_w)
	# Hair and beard by rank.
	match rank:
		13:
			var beard: PackedVector2Array = PackedVector2Array()
			for i: int in 17:
				var a: float = PI * float(i) / 16.0
				beard.append(p.call(0.5 + cos(a) * 0.13, 0.47 + sin(a) * 0.17))
			fill_poly(ci, beard, pal["hair"], line, line_w)
			var lip: PackedVector2Array = PackedVector2Array([
				p.call(0.44, 0.515), p.call(0.5, 0.50), p.call(0.56, 0.515), p.call(0.5, 0.535)])
			fill_poly(ci, lip, pal["skin"])
			fill_poly(ci, ellipse(p.call(0.37, 0.40), Vector2(0.025 * w, 0.06 * h), 16), pal["hair"])
			fill_poly(ci, ellipse(p.call(0.63, 0.40), Vector2(0.025 * w, 0.06 * h), 16), pal["hair"])
		12:
			var fringe: PackedVector2Array = PackedVector2Array([
				p.call(0.375, 0.42), p.call(0.38, 0.33), p.call(0.5, 0.295), p.call(0.62, 0.33),
				p.call(0.625, 0.42), p.call(0.58, 0.355), p.call(0.5, 0.345), p.call(0.42, 0.36)])
			fill_poly(ci, fringe, pal["hair"])
		11:
			var cap_hair: PackedVector2Array = PackedVector2Array([
				p.call(0.375, 0.46), p.call(0.37, 0.36), p.call(0.5, 0.30), p.call(0.63, 0.36),
				p.call(0.625, 0.46), p.call(0.60, 0.38), p.call(0.5, 0.36), p.call(0.40, 0.38)])
			fill_poly(ci, cap_hair, pal["hair"])
	# Face: eyes, and a small smile for the Queen and the Jack.
	var eye_r: float = maxf(0.014 * w, 1.0)
	ci.draw_circle(p.call(0.452, 0.445), eye_r, line, true, -1.0, true)
	ci.draw_circle(p.call(0.548, 0.445), eye_r, line, true, -1.0, true)
	if rank != 13:
		var smile: PackedVector2Array = PackedVector2Array()
		for i: int in 7:
			var a: float = PI * 0.2 + PI * 0.6 * float(i) / 6.0
			smile.append(p.call(0.5 + cos(a) * 0.04, 0.49 + sin(a) * 0.025))
		ci.draw_polyline(smile, line, maxf(line_w, 1.0), true)
	# Headwear by rank.
	var gold: Color = pal["gold"]
	match rank:
		13:
			var crown: PackedVector2Array = PackedVector2Array([
				p.call(0.36, 0.32), p.call(0.36, 0.17), p.call(0.43, 0.245), p.call(0.5, 0.13),
				p.call(0.57, 0.245), p.call(0.64, 0.17), p.call(0.64, 0.32)])
			fill_poly(ci, crown, gold, line, line_w)
			for u: float in [0.36, 0.5, 0.64]:
				ci.draw_circle(p.call(u, 0.15 if u == 0.5 else 0.18), maxf(0.022 * w, 1.0), pal["trim"], true, -1.0, true)
		12:
			var tiara: PackedVector2Array = PackedVector2Array([
				p.call(0.39, 0.315), p.call(0.40, 0.27), p.call(0.5, 0.25), p.call(0.60, 0.27),
				p.call(0.61, 0.315), p.call(0.5, 0.30)])
			fill_poly(ci, tiara, gold, line, line_w)
			for u: float in [0.42, 0.5, 0.58]:
				var v: float = 0.225 if u == 0.5 else 0.245
				ci.draw_circle(p.call(u, v), maxf(0.028 * w, 1.0), gold, true, -1.0, true)
			ci.draw_circle(p.call(0.5, 0.225), maxf(0.014 * w, 1.0), pal["trim"], true, -1.0, true)
		11:
			var cap: PackedVector2Array = ellipse(p.call(0.47, 0.315), Vector2(0.19 * w, 0.06 * h), 28)
			fill_poly(ci, cap, pal["trim"], line, line_w)
			var feather: PackedVector2Array = PackedVector2Array()
			for i: int in 9:
				var t: float = float(i) / 8.0
				feather.append(p.call(0.60 + t * 0.20, 0.30 - t * 0.20 - sin(t * PI) * 0.02))
			for i: int in 9:
				var t: float = 1.0 - float(i) / 8.0
				feather.append(p.call(0.62 + t * 0.20, 0.31 - t * 0.20 + sin(t * PI) * 0.05))
			fill_poly(ci, feather, gold, line, line_w)
	# What each one holds: the King a sceptre, the Queen a flower.
	if rank == 13:
		var rod: PackedVector2Array = PackedVector2Array([
			p.call(0.79, 1.0), p.call(0.81, 1.0), p.call(0.81, 0.60), p.call(0.79, 0.60)])
		fill_poly(ci, rod, gold, line, line_w * 0.8)
		fill_poly(ci, ellipse(p.call(0.80, 0.57), Vector2(0.045 * w, 0.045 * w), 20), gold, line, line_w)
	elif rank == 12:
		ci.draw_line(p.call(0.22, 1.0), p.call(0.24, 0.66), pal["leaf"], maxf(0.02 * w, 1.0), true)
		for i: int in 5:
			var a: float = TAU * float(i) / 5.0 - PI * 0.5
			var c: Vector2 = p.call(0.24, 0.62) + Vector2(cos(a), sin(a)) * 0.04 * w
			ci.draw_circle(c, 0.032 * w, pal["trim"], true, -1.0, true)
		ci.draw_circle(p.call(0.24, 0.62), 0.024 * w, gold, true, -1.0, true)
	# The suit on the chest, so the figure itself names its suit by shape.
	var disc_c: Vector2 = p.call(0.5, 0.895)
	var disc_r: float = 0.085 * w
	fill_poly(ci, ellipse(disc_c, Vector2(disc_r, disc_r), 28), pal["emblem_bg"], line, line_w)
	draw_suit(ci, suit, disc_c, disc_r * 1.15, pal["suit_color"])


static func _heart(flipped: bool) -> PackedVector2Array:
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
		if flipped:
			# Spade body: a heart turned over, a little smaller, sitting high.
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
	return ellipse(center, Vector2(r, r), steps)
