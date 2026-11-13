# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## Lamplight: warm wood under a soft lamp, cream cards. Internal to src/theme/;
## CardArt and TableArt call it. Every rect is in lpx.
##
## What a face shows below its index depends on the room left there, the same
## rule on every card size:
## - At least FULL_ART of the card's width tall: the full face. Traditional pips for 2 to 10,
##   one large suit in a warm glow for the Ace, and the court figure in its
##   lamp lit arch for the Jack, Queen and King.
## - Less: a suit mark in the bottom right corner, upside down, as on the
##   lower half of a traditional card. This is Large on the cover's cards,
##   where the big index is the face. Squeezing pips or a figure into a short
##   strip would make them too small to read and break the card's proportions.
##
## The court figures are original, built from simple shapes in code: a King
## with a crown and a lantern, a Queen with a tiara and a flower, a Jack with a
## feathered cap and a candle. Each wears its suit on the chest, so the figure
## names its suit by shape. Skin and hair change with the suit.

const Shapes := preload("res://src/theme/shapes.gd")

## The least room below the index for the full face, as a share of the card's
## width, so the art keeps a traditional card's proportions.
const FULL_ART: float = 0.6
## The gap between the index strip and the face's art, in lpx at MIN_WIDTH.
const ART_GAP: float = 4.0
## Size of the planks of the table, in lpx.
const PLANK: float = 300.0


static func radius(card_w: float) -> float:
	return card_w * 0.085


## The card's body: cream with an edge firm enough to part fanned cards.
static func draw_body(canvas: CanvasItem, rect: Rect2, style: StringName, high: bool) -> void:
	var w: float = rect.size.x
	Shapes.draw_box(canvas, rect, radius(w), Palette.color(style, high, &"face"),
		Palette.color(style, high, &"face_edge"), maxf(1.0, w * (0.022 if high else 0.015)))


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


## Everything below the index, by the rule at the top of this file.
static func draw_art(canvas: CanvasItem, rect: Rect2, strip: float, suit: int, rank: int, color: Color, style: StringName, high: bool) -> void:
	var area: Rect2 = art_area(rect, strip)
	if not has_full_art(rect, strip):
		_draw_corner(canvas, rect, area, suit, color)
	elif rank == 1:
		_draw_ace(canvas, area, suit, color, style, high)
	elif rank >= 11:
		draw_court(canvas, area, suit, rank, color, style, high)
	else:
		_draw_pips(canvas, rect, area, suit, rank, color)


## The small upside down suit in the bottom right corner, mirroring the index.
static func _draw_corner(canvas: CanvasItem, rect: Rect2, area: Rect2, suit: int, color: Color) -> void:
	var w: float = rect.size.x
	var s: float = minf(1.0, w / 100.0)
	var h: float = clampf(area.size.y * 0.9, 10.0 * s, w * 0.24)
	var inset: float = 7.0 * s + maxf(0.0, w - 100.0) * 0.1
	var half: Vector2 = Vector2(h * Shapes.suit_aspect(suit), h) * 0.5
	Shapes.draw_suit(canvas, suit, rect.end - Vector2(inset, 6.0 * s + maxf(0.0, w - 100.0) * 0.1) - half, h, color, true)


## Traditional pips for ranks 2 to 10.
static func _draw_pips(canvas: CanvasItem, rect: Rect2, area: Rect2, suit: int, rank: int, color: Color) -> void:
	# Keep the pip field no wider than it is tall, so the layout stays traditional.
	var field_w: float = minf(area.size.x, area.size.y * 0.9)
	var field: Rect2 = Rect2(area.get_center().x - field_w * 0.5, area.position.y, field_w, area.size.y)
	var pip_h: float = minf(minf(field_w * 0.27, area.size.y * 0.23), rect.size.x * 0.17)
	var inner: Rect2 = field.grow(-pip_h * 0.55)
	for pos: Vector3 in Shapes.pip_layout(rank):
		var at: Vector2 = inner.position + Vector2(pos.x * inner.size.x, pos.y * inner.size.y)
		Shapes.draw_suit(canvas, suit, at, pip_h, color, pos.z > 0.5)


## One large suit, sitting in a soft warm glow.
static func _draw_ace(canvas: CanvasItem, area: Rect2, suit: int, color: Color, style: StringName, high: bool) -> void:
	var size: float = minf(area.size.x, area.size.y)
	_glow(canvas, area.get_center(), size * 0.62, Palette.color(style, high, &"ace_glow"), 0.45 if high else 0.7)
	Shapes.draw_suit(canvas, suit, area.get_center(), size * 0.66, color)


## A court figure in its arch, as large as fits the area, standing on its foot.
static func draw_court(canvas: CanvasItem, area: Rect2, suit: int, rank: int, suit_color: Color, style: StringName, high: bool) -> void:
	var fw: float = minf(area.size.x, area.size.y * 0.86)
	var f: Rect2 = Rect2(area.get_center().x - fw * 0.5, area.position.y, fw, area.size.y)
	var w: float = f.size.x
	var line: Color = Palette.color(style, high, &"court_line")
	var gold: Color = Palette.color(style, high, &"gold")
	var trim: Color = Palette.color(style, high, &"trim")
	var lw: float = maxf(0.8, w * (0.018 if high else 0.012))
	var skin: Color = Palette.color(style, high, StringName("skin_%d" % suit))
	var hair: Color = Palette.color(style, high, StringName("hair_%d" % suit))
	var robe: Color = Palette.color(style, high, [&"robe_j", &"robe_q", &"robe_k"][rank - 11])
	# The arch, and the lamp's glow behind the head.
	var arch: PackedVector2Array = PackedVector2Array()
	for i: int in 25:
		var a: float = PI + PI * float(i) / 24.0
		arch.append(_p(f, 0.5 + cos(a) * 0.48, 0.47 + sin(a) * 0.45))
	arch.append(_p(f, 0.98, 1.0))
	arch.append(_p(f, 0.02, 1.0))
	_fill(canvas, arch, Palette.color(style, high, &"court_frame"), gold, maxf(1.0, w * 0.02))
	_glow(canvas, _p(f, 0.5, 0.42), w * 0.40, Palette.color(style, high, &"glow"), 0.4)
	# The Queen's long hair sits behind the head and shoulders.
	if rank == 12:
		_fill(canvas, _pts(f, [0.33, 0.40, 0.36, 0.28, 0.5, 0.24, 0.64, 0.28, 0.67, 0.40, 0.71, 0.72, 0.29, 0.72]), hair, line, lw)
	# Robe and shoulders, with a collar and a band of trim.
	_fill(canvas, _pts(f, [0.06, 1.0, 0.10, 0.80, 0.20, 0.71, 0.38, 0.65, 0.62, 0.65, 0.80, 0.71, 0.90, 0.80, 0.94, 1.0]), robe, line, lw)
	var collar_color: Color = trim if rank == 13 else gold
	_fill(canvas, _pts(f, [0.34, 0.655, 0.66, 0.655, 0.5, 0.81]), collar_color, line, lw)
	_fill(canvas, _pts(f, [0.455, 0.80, 0.545, 0.80, 0.545, 1.0, 0.455, 1.0]), collar_color)
	if rank == 13:
		# Small dark tufts on the King's pale collar.
		for uv: Vector2 in [Vector2(0.42, 0.68), Vector2(0.58, 0.68), Vector2(0.5, 0.74)]:
			canvas.draw_circle(_p(f, uv.x, uv.y), maxf(0.6, w * 0.012), line, true, -1.0, true)
	elif rank == 12:
		# The Queen's necklace.
		for i: int in 5:
			var a: float = PI * (0.2 + 0.6 * float(i) / 4.0)
			canvas.draw_circle(_p(f, 0.5 + cos(a) * 0.075, 0.62 + sin(a) * 0.06), maxf(0.6, w * 0.014), trim, true, -1.0, true)
	# Neck and head.
	_fill(canvas, _pts(f, [0.455, 0.54, 0.545, 0.54, 0.55, 0.665, 0.45, 0.665]), skin, line, lw)
	_fill(canvas, _ellipse(_p(f, 0.5, 0.44), Vector2(0.125 * w, 0.145 * f.size.y), 32), skin, line, lw)
	# Hair and beard.
	match rank:
		13:
			var beard: PackedVector2Array = PackedVector2Array()
			for i: int in 17:
				var a: float = PI * float(i) / 16.0
				beard.append(_p(f, 0.5 + cos(a) * 0.13, 0.47 + sin(a) * 0.17))
			_fill(canvas, beard, hair, line, lw)
			_fill(canvas, _pts(f, [0.44, 0.515, 0.5, 0.50, 0.56, 0.515, 0.5, 0.535]), skin)
			_fill(canvas, _ellipse(_p(f, 0.37, 0.40), Vector2(0.025 * w, 0.06 * f.size.y), 16), hair)
			_fill(canvas, _ellipse(_p(f, 0.63, 0.40), Vector2(0.025 * w, 0.06 * f.size.y), 16), hair)
		12:
			_fill(canvas, _pts(f, [0.375, 0.42, 0.38, 0.33, 0.5, 0.295, 0.62, 0.33, 0.625, 0.42, 0.58, 0.355, 0.5, 0.345, 0.42, 0.36]), hair)
		11:
			_fill(canvas, _pts(f, [0.375, 0.46, 0.37, 0.36, 0.5, 0.30, 0.63, 0.36, 0.625, 0.46, 0.60, 0.38, 0.5, 0.36, 0.40, 0.38]), hair)
	# Eyes, warm cheeks, and a small smile for the Queen and the Jack.
	var eye_r: float = maxf(0.014 * w, 0.7)
	canvas.draw_circle(_p(f, 0.452, 0.445), eye_r, line, true, -1.0, true)
	canvas.draw_circle(_p(f, 0.548, 0.445), eye_r, line, true, -1.0, true)
	var cheek: Color = Palette.color(style, high, &"cheek")
	cheek.a = 0.55
	if rank != 13:
		canvas.draw_circle(_p(f, 0.43, 0.48), maxf(0.6, w * 0.022), cheek, true, -1.0, true)
		canvas.draw_circle(_p(f, 0.57, 0.48), maxf(0.6, w * 0.022), cheek, true, -1.0, true)
		var smile: PackedVector2Array = PackedVector2Array()
		for i: int in 7:
			var a: float = PI * 0.2 + PI * 0.6 * float(i) / 6.0
			smile.append(_p(f, 0.5 + cos(a) * 0.04, 0.49 + sin(a) * 0.025))
		canvas.draw_polyline(smile, line, maxf(lw, 0.8), true)
	else:
		canvas.draw_circle(_p(f, 0.425, 0.47), maxf(0.6, w * 0.018), cheek, true, -1.0, true)
		canvas.draw_circle(_p(f, 0.575, 0.47), maxf(0.6, w * 0.018), cheek, true, -1.0, true)
	# Headwear.
	match rank:
		13:
			_fill(canvas, _pts(f, [0.36, 0.32, 0.36, 0.17, 0.43, 0.245, 0.5, 0.13, 0.57, 0.245, 0.64, 0.17, 0.64, 0.32]), gold, line, lw)
			for u: float in [0.36, 0.5, 0.64]:
				canvas.draw_circle(_p(f, u, 0.15 if u == 0.5 else 0.18), maxf(0.6, 0.022 * w), trim, true, -1.0, true)
			canvas.draw_circle(_p(f, 0.5, 0.29), maxf(0.6, 0.02 * w), robe, true, -1.0, true)
		12:
			_fill(canvas, _pts(f, [0.39, 0.315, 0.40, 0.27, 0.5, 0.25, 0.60, 0.27, 0.61, 0.315, 0.5, 0.30]), gold, line, lw)
			for u: float in [0.42, 0.5, 0.58]:
				canvas.draw_circle(_p(f, u, 0.225 if u == 0.5 else 0.245), maxf(0.6, 0.028 * w), gold, true, -1.0, true)
			canvas.draw_circle(_p(f, 0.5, 0.225), maxf(0.6, 0.014 * w), trim, true, -1.0, true)
		11:
			_fill(canvas, _ellipse(_p(f, 0.47, 0.315), Vector2(0.19 * w, 0.06 * f.size.y), 28), trim, line, lw)
			var feather: PackedVector2Array = PackedVector2Array()
			for i: int in 9:
				var t: float = float(i) / 8.0
				feather.append(_p(f, 0.60 + t * 0.20, 0.30 - t * 0.20 - sin(t * PI) * 0.02))
			for i: int in 9:
				var t: float = 1.0 - float(i) / 8.0
				feather.append(_p(f, 0.62 + t * 0.20, 0.31 - t * 0.20 + sin(t * PI) * 0.05))
			_fill(canvas, feather, gold, line, lw)
	# What each one holds, each a little light of its own.
	match rank:
		13:
			_draw_lantern(canvas, f, gold, line, lw, style, high)
		12:
			canvas.draw_line(_p(f, 0.22, 1.0), _p(f, 0.24, 0.66), Palette.color(style, high, &"leaf"), maxf(0.8, 0.02 * w), true)
			var petal: Color = Palette.color(style, high, &"cheek")
			for i: int in 5:
				var a: float = TAU * float(i) / 5.0 - PI * 0.5
				canvas.draw_circle(_p(f, 0.24, 0.62) + Vector2(cos(a), sin(a)) * 0.04 * w, 0.032 * w, petal, true, -1.0, true)
			canvas.draw_circle(_p(f, 0.24, 0.62), 0.024 * w, gold, true, -1.0, true)
		11:
			_draw_candle(canvas, f, gold, trim, line, lw, style, high)
	# The suit on the chest.
	var disc_c: Vector2 = _p(f, 0.5, 0.895)
	var disc_r: float = 0.085 * w
	_fill(canvas, _ellipse(disc_c, Vector2(disc_r, disc_r), 28), Palette.color(style, high, &"face"), line, lw)
	Shapes.draw_suit(canvas, suit, disc_c, disc_r * 1.15, suit_color)


## The King's lantern on a staff, at his left hand.
static func _draw_lantern(canvas: CanvasItem, f: Rect2, gold: Color, line: Color, lw: float, style: StringName, high: bool) -> void:
	var w: float = f.size.x
	_fill(canvas, _pts(f, [0.805, 1.0, 0.835, 1.0, 0.835, 0.64, 0.805, 0.64]), gold, line, lw * 0.8)
	var center: Vector2 = _p(f, 0.82, 0.555)
	_glow(canvas, center, w * 0.12, Palette.color(style, high, &"glow"), 0.6)
	var body: Rect2 = Rect2(center - Vector2(0.055 * w, 0.065 * f.size.y), Vector2(0.11 * w, 0.13 * f.size.y))
	Shapes.draw_box(canvas, body, w * 0.02, Palette.color(style, high, &"glow"), line, maxf(1.0, lw))
	canvas.draw_line(Vector2(center.x, body.position.y), Vector2(center.x, body.end.y), gold, maxf(0.8, lw), true)
	_fill(canvas, PackedVector2Array([body.position + Vector2(-0.01 * w, 0.0), Vector2(body.end.x + 0.01 * w, body.position.y),
		Vector2(center.x, body.position.y - 0.05 * f.size.y)]), gold, line, lw)
	_fill(canvas, PackedVector2Array([Vector2(body.position.x - 0.01 * w, body.end.y), Vector2(body.end.x + 0.01 * w, body.end.y),
		Vector2(body.end.x, body.end.y + 0.02 * f.size.y), Vector2(body.position.x, body.end.y + 0.02 * f.size.y)]), gold, line, lw)


## The Jack's candle in a dish, at his right hand.
static func _draw_candle(canvas: CanvasItem, f: Rect2, gold: Color, trim: Color, line: Color, lw: float, style: StringName, high: bool) -> void:
	var w: float = f.size.x
	var h: float = f.size.y
	var flame_c: Vector2 = _p(f, 0.20, 0.555)
	_glow(canvas, flame_c, w * 0.11, Palette.color(style, high, &"glow"), 0.6)
	_fill(canvas, _pts(f, [0.175, 0.60, 0.225, 0.60, 0.225, 0.72, 0.175, 0.72]), trim, line, lw)
	_fill(canvas, _ellipse(_p(f, 0.20, 0.725), Vector2(0.075 * w, 0.02 * h), 20), gold, line, lw)
	var flame: PackedVector2Array = PackedVector2Array()
	for i: int in 16:
		var a: float = TAU * float(i) / 16.0
		var y: float = sin(a)
		# A drop: round at the foot, pointed at the top.
		var x: float = cos(a) * (1.0 if y > 0.0 else 1.0 + y * 0.9)
		flame.append(flame_c + Vector2(x * 0.022 * w, y * 0.035 * h))
	_fill(canvas, flame, Palette.color(style, high, &"flame"))
	canvas.draw_circle(flame_c + Vector2(0.0, 0.01 * h), 0.01 * w, Palette.color(style, high, &"glow"), true, -1.0, true)


static func draw_back(canvas: CanvasItem, rect: Rect2, style: StringName, high: bool) -> void:
	var w: float = rect.size.x
	var back: Color = Palette.color(style, high, &"back")
	var gold: Color = Palette.color(style, high, &"back_gold")
	Shapes.draw_box(canvas, rect, radius(w), Palette.color(style, high, &"back_edge"),
		Palette.color(style, high, &"face_edge"), maxf(1.0, w * (0.022 if high else 0.015)))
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
			var at: Vector2 = origin + Vector2(float(i), float(j)) * step
			if at.distance_to(center) < r * 2.0:
				continue
			canvas.draw_circle(at, maxf(0.6, w * 0.011), dot, true, -1.0, true)
	# The lamp in the middle: a sun of soft rays.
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


## An empty pile: a soft outline, and a mark of its own for most slots, so the
## marks differ by shape.
static func draw_slot(canvas: CanvasItem, rect: Rect2, slot: int, style: StringName, high: bool) -> void:
	if slot == CardArt.Slot.SPOT:
		# A cleared TriPeaks spot stays plain wood.
		return
	var w: float = rect.size.x
	var line: Color = Palette.color(style, high, &"slot")
	var faint: Color = line
	faint.a *= 0.55
	var edge: float = maxf(2.0, w * 0.02)
	var c: Vector2 = rect.get_center()
	var stroke: float = maxf(2.5, w * 0.03)
	match slot:
		CardArt.Slot.STOCK, CardArt.Slot.WASTE:
			# Under cards most of the time; quiet when empty.
			Shapes.draw_box(canvas, rect, radius(w), Palette.color(style, high, &"slot_fill"), faint, edge)
			return
	Shapes.draw_box(canvas, rect, radius(w), Palette.color(style, high, &"slot_fill"), line, edge)
	match slot:
		CardArt.Slot.FOUNDATION:
			# A ring: build up here.
			canvas.draw_circle(c, w * 0.18, line, false, stroke, true)
		CardArt.Slot.CELL:
			# A smaller card inside: one card waits here.
			Shapes.draw_box(canvas, rect.grow(-w * 0.2), radius(w) * 0.6, Color(0, 0, 0, 0), line, stroke * 0.8)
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


## Wood planks under a lamp. Kept quiet: low grain, gentle shade changes.
static func draw_table(canvas: CanvasItem, rect: Rect2, style: StringName, high: bool) -> void:
	var wood: Color = Palette.color(style, high, &"wood")
	var wood_dark: Color = Palette.color(style, high, &"wood_dark")
	var grain: Color = Palette.color(style, high, &"grain")
	var seam: Color = Palette.color(style, high, &"seam")
	canvas.draw_rect(rect, wood)
	# Planks run top to bottom, each a slightly different brown, with fine
	# grain. A fixed xorshift sequence picks them, so the table never changes.
	var n: int = int(ceil(rect.size.x / PLANK)) + 1
	var s: int = 0x3C6EF372
	for k: int in n:
		s = _step(s)
		var x: float = rect.position.x + float(k) * PLANK - 70.0
		var shade: float = float(s & 0xFF) / 255.0
		var plank: Rect2 = Rect2(x, rect.position.y, PLANK, rect.size.y).intersection(rect)
		if plank.has_area():
			canvas.draw_rect(plank, wood.lerp(wood_dark, shade))
		if not high:
			for g: int in 7:
				s = _step(s)
				var gx: float = x + 24.0 + float(g) * (PLANK - 48.0) / 6.0 + float(s & 0x1F) - 16.0
				var phase: float = float((s >> 5) & 0xFF) / 40.0
				var amp: float = 4.0 + float((s >> 13) & 0xF)
				var pts: PackedVector2Array = PackedVector2Array()
				var steps: int = 48
				for i: int in steps + 1:
					var y: float = rect.position.y + rect.size.y * float(i) / float(steps)
					var px: float = gx + sin(y / 210.0 + phase) * amp + sin(y / 57.0 + phase * 2.0) * 1.5
					pts.append(Vector2(clampf(px, rect.position.x, rect.end.x), y))
				var gc: Color = grain
				gc.a = 0.07 + float((s >> 17) & 0x7) * 0.01
				canvas.draw_polyline(pts, gc, 1.5 + float((s >> 20) & 0x3) * 0.5, true)
		if x > rect.position.x and x < rect.end.x:
			var sc: Color = seam
			sc.a = 0.35
			canvas.draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), sc, 3.0)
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


## A soft round glow: peak alpha at the center, fading smoothly to nothing
## at r. Two rings of vertex colors, so it shows no bands.
static func _glow(canvas: CanvasItem, center: Vector2, r: float, color: Color, peak: float) -> void:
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


static func _p(f: Rect2, u: float, v: float) -> Vector2:
	return f.position + Vector2(u * f.size.x, v * f.size.y)


## Points of a polygon given as u, v pairs in the rect f.
static func _pts(f: Rect2, uv: Array[float]) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in range(0, uv.size(), 2):
		out.append(_p(f, uv[i], uv[i + 1]))
	return out


static func _ellipse(center: Vector2, radii: Vector2, steps: int) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in steps:
		var a: float = TAU * float(i) / float(steps)
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	return pts


## Fills a polygon, with an outline when width is above 0, else a thin edge in
## its own color to smooth it.
static func _fill(canvas: CanvasItem, pts: PackedVector2Array, color: Color, outline: Color = Color(0, 0, 0, 0), width: float = 0.0) -> void:
	canvas.draw_colored_polygon(pts, color)
	var ring: PackedVector2Array = pts.duplicate()
	ring.append(pts[0])
	if width > 0.0:
		canvas.draw_polyline(ring, outline, width, true)
	else:
		canvas.draw_polyline(ring, color, 0.8, true)


static func _step(s: int) -> int:
	s ^= (s << 13) & 0xFFFFFFFF
	s ^= s >> 17
	s ^= (s << 5) & 0xFFFFFFFF
	return s & 0xFFFFFFFF
