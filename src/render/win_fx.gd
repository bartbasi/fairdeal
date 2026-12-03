# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name WinFx extends Node2D
## The effect behind the cards in the win animation, one per style, drawn in code with no
## image (ARCH 10.2, 12.1). TableView sets `style`, `high_contrast`, `area` (the table rect),
## `focus` and `time`, then calls queue_redraw() each frame. Internal to src/render/.
##
##   Lamplight: a warm glow that brightens, and motes that drift up.
##   Classic table: suit shapes that drift down like confetti.
##   Modern clean: soft rings that ripple out from the middle.
##
## One canvas item, never more than WinPlan.MAX_PARTICLES shapes, no shadows, no shader.

var style: StringName = &"lamplight"
var high_contrast: bool = false
var area: Rect2 = Rect2()  ## the table rect, in lpx
var focus: Vector2 = Vector2.ZERO  ## the middle of the cards' area
var time: float = 0.0  ## seconds since the win began

var _parts: PackedFloat32Array = PackedFloat32Array()
var _glow: GradientTexture2D = null
var _heart: PackedVector2Array = PackedVector2Array()
var _spade: PackedVector2Array = PackedVector2Array()
var _club: PackedVector2Array = PackedVector2Array()
var _diamond: PackedVector2Array = PackedVector2Array()


func _init() -> void:
	z_index = -400  # above the table and the pile marks, below every card
	visible = false
	for k: int in 25:
		var t: float = TAU * float(k) / 25.0
		var x: float = pow(sin(t), 3.0) * 0.94
		var y: float = (-(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)) - 2.5) / 14.5
		_heart.append(Vector2(x, y))
		if k == 0:
			_spade.append(Vector2(x, -y))
	# A spade is the heart upside down with a stem, in one outline: the stem goes in at the cusp.
	for k: int in range(24, 0, -1):
		_spade.append(Vector2(_heart[k].x, -_heart[k].y))
	_spade.insert(1, Vector2(0.12, 0.62))
	_spade.insert(2, Vector2(0.28, 1.0))
	_spade.insert(3, Vector2(-0.28, 1.0))
	_spade.insert(4, Vector2(-0.12, 0.62))
	_diamond = PackedVector2Array([Vector2(0.0, -1.0), Vector2(0.7, 0.0), Vector2(0.0, 1.0), Vector2(-0.7, 0.0)])
	_club = _club_outline()


## The club as one outline: three round lobes and a stem, seen from the middle (every ray
## ends where the farthest of the lobes and the stem ends).
func _club_outline() -> PackedVector2Array:
	var lobes: Array[Vector2] = [Vector2(0.0, -0.4), Vector2(-0.4, 0.12), Vector2(0.4, 0.12)]
	var radius: float = 0.44
	var out: PackedVector2Array = PackedVector2Array()
	for k: int in 48:
		var dir: Vector2 = Vector2.from_angle(TAU * float(k) / 48.0)
		var reach: float = 0.0
		for lobe: Vector2 in lobes:
			# The far point where the ray from the origin leaves this circle.
			var b: float = dir.dot(lobe)
			var disc: float = b * b - (lobe.length_squared() - radius * radius)
			if disc > 0.0:
				reach = maxf(reach, b + sqrt(disc))
		if dir.y > 0.1:
			var t: float = 1.0 / dir.y
			if absf(dir.x * t) <= 0.26:
				reach = maxf(reach, t)
		out.append(dir * reach)
	return out


## Starts the effect for a style: its scatter is made once here.
func begin(for_style: StringName) -> void:
	style = for_style
	time = 0.0
	_parts = WinPlan.scatter(WinPlan.particle_count(for_style))
	visible = true
	queue_redraw()


func end() -> void:
	visible = false


## How many particles the style draws now.
@warning_ignore("integer_division")
func particle_count() -> int:
	return _parts.size() / 4


func _draw() -> void:
	var fade: float = WinPlan.fx_alpha(time)
	if fade <= 0.0:
		return
	match style:
		&"classic":
			_draw_confetti(fade)
		&"modern":
			_draw_rings(fade)
		_:
			_draw_lamp(fade)


func _color(token: StringName, alpha: float) -> Color:
	var c: Color = Palette.color(style, high_contrast, token)
	c.a *= alpha
	return c


# Lamplight ------------------------------------------------------------------------------


func _draw_lamp(fade: float) -> void:
	if _glow == null:
		_glow = GradientTexture2D.new()
		var gradient: Gradient = Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
		_glow.gradient = gradient
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 128
		_glow.height = 128
	var bright: float = clampf(time / 1.5, 0.0, 1.0) * (0.75 + 0.1 * sin(time * 2.0))
	var reach: Vector2 = Vector2(area.size.x, area.size.x) * 0.8
	draw_texture_rect(_glow, Rect2(focus - reach, reach * 2.0), false, _color(&"glow", bright * 0.45 * fade))
	for k: int in particle_count():
		var speed: float = 0.25 + _parts[k * 4 + 1] * 0.5
		var size: float = area.size.x * (0.006 + _parts[k * 4 + 2] * 0.012)
		var y: float = area.end.y - fmod(_parts[k * 4 + 3] * area.size.y + time * speed * area.size.y * 0.18, area.size.y + 40.0)
		var x: float = area.position.x + _parts[k * 4] * area.size.x + sin(time * 0.9 + float(k) * 1.3) * area.size.x * 0.02
		var flicker: float = 0.5 + 0.5 * sin(time * 3.0 + float(k))
		var halo: float = size * 6.0
		draw_texture_rect(_glow, Rect2(Vector2(x - halo, y - halo), Vector2(halo, halo) * 2.0), false, _color(&"flame", 0.45 * flicker * fade))
		var core: float = size * 1.6
		draw_texture_rect(_glow, Rect2(Vector2(x - core, y - core), Vector2(core, core) * 2.0), false, _color(&"glow", 0.95 * flicker * fade))


# Classic table --------------------------------------------------------------------------


func _draw_confetti(fade: float) -> void:
	var tokens: Array[StringName] = [&"red", &"trim", &"gold", &"red"]
	for k: int in particle_count():
		var speed: float = 0.5 + _parts[k * 4 + 1]
		var size: float = area.size.x * (0.012 + _parts[k * 4 + 2] * 0.016)
		var y: float = area.position.y + fmod(_parts[k * 4 + 3] * area.size.y + time * speed * area.size.y * 0.22, area.size.y + size * 4.0) - size * 2.0
		var x: float = area.position.x + _parts[k * 4] * area.size.x + sin(time * 1.7 + float(k)) * size
		var color: Color = _color(tokens[k % 4], 0.85 * fade)
		draw_set_transform(Vector2(x, y), sin(time * 1.3 + float(k)) * 0.6, Vector2(size, size))
		_draw_suit(k % 4, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## One suit mark in a box of -1 to 1, under the transform the caller set.
func _draw_suit(suit: int, color: Color) -> void:
	match suit:
		0:
			draw_colored_polygon(_club, color)
		1:
			draw_colored_polygon(_diamond, color)
		2:
			draw_colored_polygon(_heart, color)
		_:
			draw_colored_polygon(_spade, color)


# Modern clean ---------------------------------------------------------------------------


func _draw_rings(fade: float) -> void:
	var reach: float = area.size.length() * 0.55
	for k: int in 4:
		var phase: float = fmod(time * 0.35 + float(k) * 0.25, 1.0)
		var color: Color = _color(&"accent", 0.35 * (1.0 - phase) * fade) if k % 2 == 0 else Color(1, 1, 1, 0.35 * (1.0 - phase) * fade)
		draw_arc(focus, phase * reach, 0.0, TAU, 96, color, 10.0 + 30.0 * (1.0 - phase), true)
