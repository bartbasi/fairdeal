# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## Modern clean: flat white cards, a bolder index, one big suit on number
## cards, a calm slate table, and a warm coral accent as its own touch.
## Internal to src/theme/; CardArt and TableArt call it. Every rect is in lpx.
##
## Faces follow the face rule in shapes.gd. Number cards show one big suit (the
## index already says the rank). The Ace's suit sits in a soft tinted circle.
## Court cards are simple geometric figures in the suit's color: head and
## shoulders, the suit in white on the chest, an amber crown for the King, a
## band of three pearls for the Queen, a coral cap with an amber feather for
## the Jack. Original, drawn in code.

const Shapes := preload("res://src/theme/shapes.gd")

const STYLE: StringName = &"modern"
const INDEX_WEIGHT: int = 680


static func radius(card_w: float) -> float:
	return card_w * 0.09


static func _c(high: bool, token: StringName) -> Color:
	return Palette.color(STYLE, high, token)


static func draw_body(canvas: CanvasItem, rect: Rect2, high: bool) -> void:
	var w: float = rect.size.x
	Shapes.draw_box(canvas, rect, radius(w), _c(high, &"face"), _c(high, &"face_edge"), maxf(1.0, w * (0.02 if high else 0.013)))


static func draw_art(canvas: CanvasItem, rect: Rect2, strip: float, suit: int, rank: int, color: Color, high: bool) -> void:
	var area: Rect2 = Shapes.art_area(rect, strip)
	if not Shapes.has_full_art(rect, strip):
		Shapes.draw_corner(canvas, rect, strip, suit, color)
		return
	var size: float = minf(area.size.x, area.size.y)
	if rank == 1:
		var tint: Color = color
		tint.a = 0.16 if high else 0.10
		canvas.draw_circle(area.get_center(), size * 0.46, tint, true, -1.0, true)
		Shapes.draw_suit(canvas, suit, area.get_center(), size * 0.56, color)
	elif rank >= 11:
		_draw_court(canvas, area, suit, rank, color, high)
	else:
		Shapes.draw_suit(canvas, suit, area.get_center(), size * 0.6, color)


static func _draw_court(canvas: CanvasItem, area: Rect2, suit: int, rank: int, color: Color, high: bool) -> void:
	var fw: float = minf(area.size.x, area.size.y * 0.86)
	var f: Rect2 = Rect2(area.get_center().x - fw * 0.5, area.position.y, fw, area.size.y)
	var w: float = f.size.x
	var white: Color = _c(high, &"face")
	var crown: Color = _c(high, &"crown")
	var tint: Color = color
	tint.a = 0.12 if high else 0.07
	Shapes.draw_box(canvas, f, w * 0.10, tint)
	var head: Vector2 = Shapes.at(f, 0.5, 0.47)
	var hr: float = w * 0.155
	var top: float = head.y - hr
	# The Queen's hair falls behind the head to the shoulders.
	if rank == 12:
		Shapes.draw_box(canvas, Rect2(head.x - w * 0.205, head.y - hr * 0.5, w * 0.41, hr * 2.3), w * 0.09, color)
	# Shoulders: a half disc resting on the foot of the panel.
	var body: PackedVector2Array = PackedVector2Array()
	for i: int in 33:
		var a: float = PI + PI * float(i) / 32.0
		body.append(Shapes.at(f, 0.5 + cos(a) * 0.4, 1.0 + sin(a) * 0.34))
	Shapes.fill(canvas, body, color)
	# A gap of the face's white parts the head from the shoulders. The Queen's
	# hair joins them instead, as one silhouette.
	if rank != 12:
		canvas.draw_circle(head, hr + w * 0.025, white, true, -1.0, true)
	canvas.draw_circle(head, hr, color, true, -1.0, true)
	Shapes.draw_suit(canvas, suit, Shapes.at(f, 0.5, 0.85), w * 0.17, white)
	# Headwear sits on the head, and each rank has one more mark of its own.
	match rank:
		13:
			var b: float = top + w * 0.04
			var t: float = top - w * 0.15
			Shapes.fill(canvas, PackedVector2Array([
				Vector2(head.x - w * 0.17, b), Vector2(head.x - w * 0.17, t), Vector2(head.x - w * 0.085, t + w * 0.08),
				Vector2(head.x, t - w * 0.04), Vector2(head.x + w * 0.085, t + w * 0.08), Vector2(head.x + w * 0.17, t),
				Vector2(head.x + w * 0.17, b)]), crown)
			# A chain across the chest.
			for i: int in 7:
				var a: float = PI * (0.25 + 0.5 * float(i) / 6.0)
				canvas.draw_circle(Shapes.at(f, 0.5, 0.62) + Vector2(cos(a) * w * 0.2, sin(a) * w * 0.12), w * 0.022, crown, true, -1.0, true)
		12:
			Shapes.draw_box(canvas, Rect2(head.x - w * 0.15, top - w * 0.03, w * 0.30, w * 0.07), w * 0.02, crown)
			for u: float in [-0.1, 0.0, 0.1]:
				canvas.draw_circle(Vector2(head.x + u * w, top - w * (0.075 if u == 0.0 else 0.055)), w * 0.04, crown, true, -1.0, true)
		11:
			Shapes.fill(canvas, Shapes.ellipse(Vector2(head.x - w * 0.03, top + w * 0.02), Vector2(0.22 * w, 0.07 * w), 30), _c(high, &"accent"))
			Shapes.fill(canvas, PackedVector2Array([
				Vector2(head.x + w * 0.10, top), Vector2(head.x + w * 0.30, top - w * 0.22),
				Vector2(head.x + w * 0.33, top - w * 0.19), Vector2(head.x + w * 0.16, top + w * 0.02)]), crown)


## Coral, with rows of the four suits in a deeper coral, offset like
## brickwork, a white border and a thin white line.
static func draw_back(canvas: CanvasItem, rect: Rect2, high: bool) -> void:
	var w: float = rect.size.x
	Shapes.draw_box(canvas, rect, radius(w), _c(high, &"back_edge"), _c(high, &"face_edge"), maxf(1.0, w * (0.02 if high else 0.013)))
	var inner: Rect2 = rect.grow(-w * 0.07)
	Shapes.draw_box(canvas, inner, radius(w) * 0.7, _c(high, &"back"))
	var step: float = w * 0.21
	var cols: int = int(inner.size.x / step)
	var rows: int = int(inner.size.y / (step * 0.9))
	var ox: float = inner.position.x + (inner.size.x - float(cols - 1) * step) * 0.5
	var oy: float = inner.position.y + (inner.size.y - float(rows - 1) * step * 0.9) * 0.5
	var keep: Rect2 = inner.grow(-step * 0.32)
	var pattern: Color = _c(high, &"back_pattern")
	for gy: int in rows:
		for gx: int in cols + 1:
			var shift: float = step * 0.25 if gy % 2 == 1 else -step * 0.25
			var p: Vector2 = Vector2(ox + float(gx) * step + shift, oy + float(gy) * step * 0.9)
			if keep.has_point(p):
				Shapes.draw_suit(canvas, (gx + gy * 2) % 4, p, step * 0.5, pattern)
	var white: Color = _c(high, &"back_edge")
	white.a = 0.7
	Shapes.draw_box(canvas, inner.grow(-w * 0.035), radius(w) * 0.5, Color(0, 0, 0, 0), white, maxf(1.0, w * 0.01))


static func draw_slot(canvas: CanvasItem, rect: Rect2, slot: int, high: bool) -> void:
	Shapes.draw_slot(canvas, rect, slot, radius(rect.size.x), _c(high, &"slot"), _c(high, &"slot_fill"))


## Solid slate with a faint lighter band at the top.
static func draw_table(canvas: CanvasItem, rect: Rect2, high: bool) -> void:
	var table: Color = _c(high, &"table")
	var top: Color = _c(high, &"table_top")
	canvas.draw_rect(rect, table)
	Shapes.draw_shaded(canvas, rect, 1, 16, func(_u: float, v: float) -> Color:
		var t: float = clampf(v / 0.45, 0.0, 1.0)
		return top.lerp(table, t * (2.0 - t)))
