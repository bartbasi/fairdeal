# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## The four tables and four card backs players unlock by winning (RULES 15).
## Each is one design that looks the same in every style (RULES 15.3). Only a
## back's corner rounding follows the style, so it matches the faces. Internal
## to src/theme/; CardArt and TableArt call it. Every rect is in lpx.
##
## Tables: table_2 Pine felt, table_3 Harbor blue, table_4 Plum velvet,
## table_5 Charcoal. Backs: back_2 Tartan, back_3 Blue waves, back_4 Golden
## leaves, back_5 Night sky. Every table stays dark enough that every style's
## faces read on it at 4.5:1, and every back has a light rim, so a back on a
## back and a back on any table both show a clear edge.

const Shapes := preload("res://src/theme/shapes.gd")

const STYLE: StringName = &"lamplight"  # any style answers the shared tokens


static func _c(high: bool, token: StringName) -> Color:
	return Palette.color(STYLE, high, token)


static func draw_table(id: StringName, canvas: CanvasItem, rect: Rect2, high: bool) -> void:
	match id:
		&"table_2":
			_pine_felt(canvas, rect, high)
		&"table_3":
			_harbor_blue(canvas, rect, high)
		&"table_4":
			_plum_velvet(canvas, rect, high)
		&"table_5":
			_charcoal(canvas, rect, high)


## Pine felt: a deep, cool green cloth with a soft light and a fine twill.
static func _pine_felt(canvas: CanvasItem, rect: Rect2, high: bool) -> void:
	var light: Color = _c(high, &"t2_light")
	var dark: Color = _c(high, &"t2_dark")
	Shapes.draw_shaded(canvas, rect, 16, 32, func(u: float, v: float) -> Color:
		return light.lerp(dark, clampf(Vector2(u - 0.5, v - 0.4).length() / 0.85, 0.0, 1.0)))
	if not high:
		_diagonals(canvas, rect, 14.0, Color(1, 1, 1, 0.025), 2.0)


## Harbor blue: deep blue cloth, lighter at the top, with faint pinstripes.
static func _harbor_blue(canvas: CanvasItem, rect: Rect2, high: bool) -> void:
	var light: Color = _c(high, &"t3_light")
	var dark: Color = _c(high, &"t3_dark")
	Shapes.draw_shaded(canvas, rect, 8, 32, func(u: float, v: float) -> Color:
		var side: float = absf(u - 0.5) * 0.5
		return light.lerp(dark, clampf(v * 0.85 + side, 0.0, 1.0)))
	var line: Color = _c(high, &"t3_line")
	if line.a <= 0.0:
		return
	var x: float = rect.position.x + 36.0
	while x < rect.end.x:
		canvas.draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), line, 2.0)
		x += 72.0


## Plum velvet: soft sheens running down the cloth, darker at the edges.
static func _plum_velvet(canvas: CanvasItem, rect: Rect2, high: bool) -> void:
	var light: Color = _c(high, &"t4_light")
	var dark: Color = _c(high, &"t4_dark")
	Shapes.draw_shaded(canvas, rect, 32, 16, func(u: float, v: float) -> Color:
		var sheen: float = 0.5 + 0.5 * cos((u - 0.3) * TAU * 1.2)
		var edge: float = clampf(absf(v - 0.4) * 1.1, 0.0, 1.0)
		return light.lerp(dark, clampf(1.0 - sheen * (1.0 - edge) * (0.6 if high else 1.0), 0.0, 1.0)))


## Charcoal: dark stone with soft, faint mottling and a few light flecks.
static func _charcoal(canvas: CanvasItem, rect: Rect2, high: bool) -> void:
	var light: Color = _c(high, &"t5_light")
	var dark: Color = _c(high, &"t5_dark")
	Shapes.draw_shaded(canvas, rect, 16, 32, func(u: float, v: float) -> Color:
		return light.lerp(dark, clampf(Vector2(u - 0.5, v - 0.3).length() / 0.95, 0.0, 1.0)))
	if high:
		return
	var s: int = 0x2545F491
	for i: int in 40:
		s = Shapes.step(s)
		var p: Vector2 = rect.position + Vector2(float(s & 0xFFF) / 4095.0, float((s >> 12) & 0xFFF) / 4095.0) * rect.size
		s = Shapes.step(s)
		var r: float = 60.0 + float(s & 0x7F)
		Shapes.glow(canvas, p, r, Color(0, 0, 0) if (s >> 8) & 1 == 1 else light, 0.10)
	var fleck: Color = _c(high, &"t5_fleck")
	for i: int in int(rect.get_area() / 3000.0):
		s = Shapes.step(s)
		var p: Vector2 = rect.position + Vector2(float(s & 0xFFF) / 4095.0, float((s >> 12) & 0xFFF) / 4095.0) * rect.size
		canvas.draw_circle(p, 1.5, fleck, true, -1.0, true)


## Fine diagonal lines across rect, clipped to it.
static func _diagonals(canvas: CanvasItem, rect: Rect2, spacing: float, color: Color, width: float) -> void:
	var c: float = -rect.size.y
	while c < rect.size.x:
		# The line x - y = c, in rect's own coordinates, clipped to rect.
		var y0: float = maxf(0.0, -c)
		var y1: float = minf(rect.size.y, rect.size.x - c)
		if y1 > y0:
			canvas.draw_line(rect.position + Vector2(c + y0, y0), rect.position + Vector2(c + y1, y1), color, width)
		c += spacing


## An unlocked back. radius is the style's corner rounding for this card.
static func draw_back(id: StringName, canvas: CanvasItem, rect: Rect2, radius: float, high: bool) -> void:
	var w: float = rect.size.x
	Shapes.draw_box(canvas, rect, radius, _c(high, &"rim"), _c(high, &"rim_edge"), maxf(1.0, w * (0.022 if high else 0.014)))
	var field: Rect2 = rect.grow(-w * 0.07)
	var tokens: Dictionary = {&"back_2": &"b2_field", &"back_3": &"b3_field", &"back_4": &"b4_field", &"back_5": &"b5_field"}
	Shapes.draw_box(canvas, field, radius * 0.6, _c(high, tokens.get(id, &"b2_field")))
	# The pattern sits in a square panel inside the rounded field.
	var panel: Rect2 = field.grow(-w * 0.04)
	match id:
		&"back_2":
			_tartan(canvas, panel, w, high)
		&"back_3":
			_waves(canvas, panel, w, high)
		&"back_4":
			_leaves(canvas, panel, w, high)
		&"back_5":
			_night_sky(canvas, panel, w, high)


## Tartan: crossing bands of navy over green, with thin gold lines.
static func _tartan(canvas: CanvasItem, panel: Rect2, w: float, high: bool) -> void:
	var band: Color = _c(high, &"b2_band")
	band.a = 0.75
	var line: Color = _c(high, &"b2_line")
	var step: float = w * 0.26
	var bw: float = w * 0.11
	var n: int = int(ceil(panel.size.x / step)) + 1
	var m: int = int(ceil(panel.size.y / step)) + 1
	for i: int in n:
		var x: float = panel.position.x + step * (float(i) + 0.25)
		var r: Rect2 = Rect2(x - bw * 0.5, panel.position.y, bw, panel.size.y).intersection(panel)
		if r.has_area():
			canvas.draw_rect(r, band)
	for j: int in m:
		var y: float = panel.position.y + step * (float(j) + 0.25)
		var r: Rect2 = Rect2(panel.position.x, y - bw * 0.5, panel.size.x, bw).intersection(panel)
		if r.has_area():
			canvas.draw_rect(r, band)
	var lw: float = maxf(1.0, w * 0.012)
	for i: int in n:
		var x: float = panel.position.x + step * (float(i) + 0.75)
		if x > panel.position.x and x < panel.end.x:
			canvas.draw_line(Vector2(x, panel.position.y), Vector2(x, panel.end.y), line, lw)
	for j: int in m:
		var y: float = panel.position.y + step * (float(j) + 0.75)
		if y > panel.position.y and y < panel.end.y:
			canvas.draw_line(Vector2(panel.position.x, y), Vector2(panel.end.x, y), line, lw)
	Shapes.draw_box(canvas, panel, 0.0, Color(0, 0, 0, 0), line, lw)


## Blue waves: rows of light scallops.
static func _waves(canvas: CanvasItem, panel: Rect2, w: float, high: bool) -> void:
	var wave: Color = _c(high, &"b3_wave")
	wave.a = 0.75 if high else 0.6
	var r: float = w * 0.075
	var lw: float = maxf(1.0, w * 0.014)
	var cols: int = int(panel.size.x / (r * 2.0))
	var rows: int = int((panel.size.y - r) / (r * 1.3))
	var ox: float = panel.position.x + (panel.size.x - float(cols) * r * 2.0) * 0.5 + r
	var oy: float = panel.position.y + (panel.size.y - float(rows - 1) * r * 1.3) * 0.5 + r * 0.5
	for j: int in rows:
		var shift: float = r if j % 2 == 1 else 0.0
		for i: int in cols:
			var c: Vector2 = Vector2(ox + float(i) * r * 2.0 + shift, oy + float(j) * r * 1.3)
			if c.x + r <= panel.end.x + 0.5:
				canvas.draw_arc(c, r * 0.85, PI, TAU, 16, wave, lw, true)
	var rim: Color = wave
	rim.a = 0.8
	Shapes.draw_box(canvas, panel, 0.0, Color(0, 0, 0, 0), rim, maxf(1.0, w * 0.01))


## Golden leaves: small leaves in a half drop pattern, turned left and right.
static func _leaves(canvas: CanvasItem, panel: Rect2, w: float, high: bool) -> void:
	var leaf: Color = _c(high, &"b4_leaf")
	var step: float = w * 0.17
	var cols: int = int(panel.size.x / step)
	var rows: int = int(panel.size.y / (step * 0.8))
	var ox: float = panel.position.x + (panel.size.x - float(cols - 1) * step) * 0.5
	var oy: float = panel.position.y + (panel.size.y - float(rows - 1) * step * 0.8) * 0.5
	var size: float = step * 0.36
	for j: int in rows:
		for i: int in cols:
			var shift: float = step * 0.5 if j % 2 == 1 else 0.0
			var c: Vector2 = Vector2(ox + float(i) * step + shift, oy + float(j) * step * 0.8)
			if c.x + size > panel.end.x or c.x - size < panel.position.x:
				continue
			_leaf(canvas, c, size, (PI * 0.25) if (i + j) % 2 == 0 else (-PI * 0.25), leaf)
	Shapes.draw_box(canvas, panel, 0.0, Color(0, 0, 0, 0), leaf, maxf(1.0, w * 0.012))


## A leaf: two arcs meeting at points, with a vein.
static func _leaf(canvas: CanvasItem, c: Vector2, size: float, angle: float, color: Color) -> void:
	var xf: Transform2D = Transform2D(angle, c)
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in 9:
		var t: float = float(i) / 8.0
		out.append(Vector2(lerpf(-size, size, t), -sin(t * PI) * size * 0.45))
	for i: int in range(1, 8):
		var t: float = 1.0 - float(i) / 8.0
		out.append(Vector2(lerpf(-size, size, t), sin(t * PI) * size * 0.45))
	canvas.draw_colored_polygon(xf * out, color)


## Night sky: small stars and a crescent moon.
static func _night_sky(canvas: CanvasItem, panel: Rect2, w: float, high: bool) -> void:
	var star: Color = _c(high, &"b5_star")
	var field: Color = _c(high, &"b5_field")
	var center: Vector2 = panel.get_center()
	var moon: float = w * 0.15
	var s: int = 0x51ED270B
	for i: int in 26:
		s = Shapes.step(s)
		var p: Vector2 = panel.position + Vector2(float(s & 0xFFF) / 4095.0, float((s >> 12) & 0xFFF) / 4095.0) * panel.size
		if p.distance_to(center) < moon * 1.6:
			continue
		var r: float = w * (0.012 + float((s >> 24) & 0x3) * 0.006)
		if not panel.grow(-r * 3.2).has_point(p):
			continue
		if (s >> 26) & 3 == 0:
			# A four pointed star.
			var k: float = r * 2.6
			canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -k), p + Vector2(r * 0.5, 0), p + Vector2(0, k), p + Vector2(-r * 0.5, 0)]), star)
			canvas.draw_colored_polygon(PackedVector2Array([p + Vector2(-k, 0), p + Vector2(0, -r * 0.5), p + Vector2(k, 0), p + Vector2(0, r * 0.5)]), star)
		else:
			canvas.draw_circle(p, r, star, true, -1.0, true)
	canvas.draw_circle(center, moon, star, true, -1.0, true)
	canvas.draw_circle(center + Vector2(moon * 0.45, -moon * 0.2), moon * 0.85, field, true, -1.0, true)
	var rim: Color = star
	rim.a = 0.7
	Shapes.draw_box(canvas, panel, 0.0, Color(0, 0, 0, 0), rim, maxf(1.0, w * 0.01))
