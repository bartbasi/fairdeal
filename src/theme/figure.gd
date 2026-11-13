# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## The original court figure that Lamplight and Classic table share: a single
## ended bust in flat shapes. Internal to src/theme/. Built from simple shapes
## in code, not traced from any deck or app.
##
## The King has a pointed crown and a beard, the Queen a tiara and long hair,
## the Jack a feathered cap. Each wears its suit on the chest, so the figure
## names its suit by shape. The style picks the colors (pal) and what each one
## holds (item).

const Shapes := preload("res://src/theme/shapes.gd")

## What a figure holds.
const LANTERN: StringName = &"lantern"
const CANDLE: StringName = &"candle"
const FLOWER: StringName = &"flower"
const SCEPTRE: StringName = &"sceptre"
const PENNANT: StringName = &"pennant"


## Draws the bust into f (about 0.86 as wide as tall). pal holds Colors:
## line, skin, hair, robe, gold, trim, collar, face (the chest disc), cheek
## (alpha 0 for none), leaf, petal, glow, flame, pennant.
static func draw(canvas: CanvasItem, f: Rect2, rank: int, suit: int, suit_color: Color, pal: Dictionary, item: StringName, lw: float) -> void:
	var w: float = f.size.x
	var h: float = f.size.y
	var line: Color = pal["line"]
	var skin: Color = pal["skin"]
	var hair: Color = pal["hair"]
	var gold: Color = pal["gold"]
	var trim: Color = pal["trim"]
	var collar: Color = pal["collar"]
	# The Queen's long hair sits behind the head and shoulders.
	if rank == 12:
		Shapes.fill(canvas, Shapes.pts(f, [0.33, 0.40, 0.36, 0.28, 0.5, 0.24, 0.64, 0.28, 0.67, 0.40, 0.71, 0.72, 0.29, 0.72]), hair, line, lw)
	# Robe and shoulders, with a collar and a band of trim.
	Shapes.fill(canvas, Shapes.pts(f, [0.06, 1.0, 0.10, 0.80, 0.20, 0.71, 0.38, 0.65, 0.62, 0.65, 0.80, 0.71, 0.90, 0.80, 0.94, 1.0]), pal["robe"], line, lw)
	Shapes.fill(canvas, Shapes.pts(f, [0.34, 0.655, 0.66, 0.655, 0.5, 0.81]), collar, line, lw)
	Shapes.fill(canvas, Shapes.pts(f, [0.455, 0.80, 0.545, 0.80, 0.545, 1.0, 0.455, 1.0]), collar)
	if rank == 13:
		# Small dark tufts on the King's collar.
		for uv: Vector2 in [Vector2(0.42, 0.68), Vector2(0.58, 0.68), Vector2(0.5, 0.74)]:
			canvas.draw_circle(Shapes.at(f, uv.x, uv.y), maxf(0.6, w * 0.012), line, true, -1.0, true)
	elif rank == 12:
		# The Queen's necklace.
		for i: int in 5:
			var a: float = PI * (0.2 + 0.6 * float(i) / 4.0)
			canvas.draw_circle(Shapes.at(f, 0.5 + cos(a) * 0.075, 0.62 + sin(a) * 0.06), maxf(0.6, w * 0.014), trim, true, -1.0, true)
	# Neck and head.
	Shapes.fill(canvas, Shapes.pts(f, [0.455, 0.54, 0.545, 0.54, 0.55, 0.665, 0.45, 0.665]), skin, line, lw)
	Shapes.fill(canvas, Shapes.ellipse(Shapes.at(f, 0.5, 0.44), Vector2(0.125 * w, 0.145 * h), 32), skin, line, lw)
	# Hair and beard.
	match rank:
		13:
			var beard: PackedVector2Array = PackedVector2Array()
			for i: int in 17:
				var a: float = PI * float(i) / 16.0
				beard.append(Shapes.at(f, 0.5 + cos(a) * 0.13, 0.47 + sin(a) * 0.17))
			Shapes.fill(canvas, beard, hair, line, lw)
			Shapes.fill(canvas, Shapes.pts(f, [0.44, 0.515, 0.5, 0.50, 0.56, 0.515, 0.5, 0.535]), skin)
			Shapes.fill(canvas, Shapes.ellipse(Shapes.at(f, 0.37, 0.40), Vector2(0.025 * w, 0.06 * h), 16), hair)
			Shapes.fill(canvas, Shapes.ellipse(Shapes.at(f, 0.63, 0.40), Vector2(0.025 * w, 0.06 * h), 16), hair)
		12:
			Shapes.fill(canvas, Shapes.pts(f, [0.375, 0.42, 0.38, 0.33, 0.5, 0.295, 0.62, 0.33, 0.625, 0.42, 0.58, 0.355, 0.5, 0.345, 0.42, 0.36]), hair)
		11:
			Shapes.fill(canvas, Shapes.pts(f, [0.375, 0.46, 0.37, 0.36, 0.5, 0.30, 0.63, 0.36, 0.625, 0.46, 0.60, 0.38, 0.5, 0.36, 0.40, 0.38]), hair)
	# Eyes, cheeks, and a small smile for the Queen and the Jack.
	var eye_r: float = maxf(0.014 * w, 0.7)
	canvas.draw_circle(Shapes.at(f, 0.452, 0.445), eye_r, line, true, -1.0, true)
	canvas.draw_circle(Shapes.at(f, 0.548, 0.445), eye_r, line, true, -1.0, true)
	var cheek: Color = pal["cheek"]
	var cheek_y: float = 0.47 if rank == 13 else 0.48
	var cheek_x: float = 0.075 if rank == 13 else 0.07
	if cheek.a > 0.0:
		canvas.draw_circle(Shapes.at(f, 0.5 - cheek_x, cheek_y), maxf(0.6, w * 0.02), cheek, true, -1.0, true)
		canvas.draw_circle(Shapes.at(f, 0.5 + cheek_x, cheek_y), maxf(0.6, w * 0.02), cheek, true, -1.0, true)
	if rank != 13:
		var smile: PackedVector2Array = PackedVector2Array()
		for i: int in 7:
			var a: float = PI * 0.2 + PI * 0.6 * float(i) / 6.0
			smile.append(Shapes.at(f, 0.5 + cos(a) * 0.04, 0.49 + sin(a) * 0.025))
		canvas.draw_polyline(smile, line, maxf(lw, 0.8), true)
	# Headwear.
	match rank:
		13:
			Shapes.fill(canvas, Shapes.pts(f, [0.36, 0.32, 0.36, 0.17, 0.43, 0.245, 0.5, 0.13, 0.57, 0.245, 0.64, 0.17, 0.64, 0.32]), gold, line, lw)
			for u: float in [0.36, 0.5, 0.64]:
				canvas.draw_circle(Shapes.at(f, u, 0.15 if u == 0.5 else 0.18), maxf(0.6, 0.022 * w), trim, true, -1.0, true)
			canvas.draw_circle(Shapes.at(f, 0.5, 0.29), maxf(0.6, 0.02 * w), pal["robe"], true, -1.0, true)
		12:
			Shapes.fill(canvas, Shapes.pts(f, [0.39, 0.315, 0.40, 0.27, 0.5, 0.25, 0.60, 0.27, 0.61, 0.315, 0.5, 0.30]), gold, line, lw)
			for u: float in [0.42, 0.5, 0.58]:
				canvas.draw_circle(Shapes.at(f, u, 0.225 if u == 0.5 else 0.245), maxf(0.6, 0.028 * w), gold, true, -1.0, true)
			canvas.draw_circle(Shapes.at(f, 0.5, 0.225), maxf(0.6, 0.014 * w), trim, true, -1.0, true)
		11:
			Shapes.fill(canvas, Shapes.ellipse(Shapes.at(f, 0.47, 0.315), Vector2(0.19 * w, 0.06 * h), 28), trim, line, lw)
			var feather: PackedVector2Array = PackedVector2Array()
			for i: int in 9:
				var t: float = float(i) / 8.0
				feather.append(Shapes.at(f, 0.60 + t * 0.20, 0.30 - t * 0.20 - sin(t * PI) * 0.02))
			for i: int in 9:
				var t: float = 1.0 - float(i) / 8.0
				feather.append(Shapes.at(f, 0.62 + t * 0.20, 0.31 - t * 0.20 + sin(t * PI) * 0.05))
			Shapes.fill(canvas, feather, gold, line, lw)
	_draw_item(canvas, f, item, pal, lw)
	# The suit on the chest.
	var disc_c: Vector2 = Shapes.at(f, 0.5, 0.895)
	var disc_r: float = 0.085 * w
	Shapes.fill(canvas, Shapes.ellipse(disc_c, Vector2(disc_r, disc_r), 28), pal["face"], line, lw)
	Shapes.draw_suit(canvas, suit, disc_c, disc_r * 1.15, suit_color)


static func _draw_item(canvas: CanvasItem, f: Rect2, item: StringName, pal: Dictionary, lw: float) -> void:
	var w: float = f.size.x
	var h: float = f.size.y
	var line: Color = pal["line"]
	var gold: Color = pal["gold"]
	match item:
		LANTERN:
			# A lantern on a staff, at the left hand.
			Shapes.fill(canvas, Shapes.pts(f, [0.805, 1.0, 0.835, 1.0, 0.835, 0.64, 0.805, 0.64]), gold, line, lw * 0.8)
			var center: Vector2 = Shapes.at(f, 0.82, 0.555)
			Shapes.glow(canvas, center, w * 0.12, pal["glow"], 0.6)
			var body: Rect2 = Rect2(center - Vector2(0.055 * w, 0.065 * h), Vector2(0.11 * w, 0.13 * h))
			Shapes.draw_box(canvas, body, w * 0.02, pal["glow"], line, maxf(1.0, lw))
			canvas.draw_line(Vector2(center.x, body.position.y), Vector2(center.x, body.end.y), gold, maxf(0.8, lw), true)
			Shapes.fill(canvas, PackedVector2Array([body.position + Vector2(-0.01 * w, 0.0), Vector2(body.end.x + 0.01 * w, body.position.y),
				Vector2(center.x, body.position.y - 0.05 * h)]), gold, line, lw)
			Shapes.fill(canvas, PackedVector2Array([Vector2(body.position.x - 0.01 * w, body.end.y), Vector2(body.end.x + 0.01 * w, body.end.y),
				Vector2(body.end.x, body.end.y + 0.02 * h), Vector2(body.position.x, body.end.y + 0.02 * h)]), gold, line, lw)
		CANDLE:
			# A candle in a dish, at the right hand.
			var flame_c: Vector2 = Shapes.at(f, 0.20, 0.555)
			Shapes.glow(canvas, flame_c, w * 0.11, pal["glow"], 0.6)
			Shapes.fill(canvas, Shapes.pts(f, [0.175, 0.60, 0.225, 0.60, 0.225, 0.72, 0.175, 0.72]), pal["trim"], line, lw)
			Shapes.fill(canvas, Shapes.ellipse(Shapes.at(f, 0.20, 0.725), Vector2(0.075 * w, 0.02 * h), 20), gold, line, lw)
			var flame: PackedVector2Array = PackedVector2Array()
			for i: int in 16:
				var a: float = TAU * float(i) / 16.0
				var y: float = sin(a)
				# A drop: round at the foot, pointed at the top.
				var x: float = cos(a) * (1.0 if y > 0.0 else 1.0 + y * 0.9)
				flame.append(flame_c + Vector2(x * 0.022 * w, y * 0.035 * h))
			Shapes.fill(canvas, flame, pal["flame"])
			canvas.draw_circle(flame_c + Vector2(0.0, 0.01 * h), 0.01 * w, pal["glow"], true, -1.0, true)
		FLOWER:
			canvas.draw_line(Shapes.at(f, 0.22, 1.0), Shapes.at(f, 0.24, 0.66), pal["leaf"], maxf(0.8, 0.02 * w), true)
			for i: int in 5:
				var a: float = TAU * float(i) / 5.0 - PI * 0.5
				canvas.draw_circle(Shapes.at(f, 0.24, 0.62) + Vector2(cos(a), sin(a)) * 0.04 * w, 0.032 * w, pal["petal"], true, -1.0, true)
			canvas.draw_circle(Shapes.at(f, 0.24, 0.62), 0.024 * w, gold, true, -1.0, true)
		SCEPTRE:
			# A sceptre topped with an orb, at the left hand.
			Shapes.fill(canvas, Shapes.pts(f, [0.79, 1.0, 0.81, 1.0, 0.81, 0.60, 0.79, 0.60]), gold, line, lw * 0.8)
			Shapes.fill(canvas, Shapes.ellipse(Shapes.at(f, 0.80, 0.57), Vector2(0.045 * w, 0.045 * w), 20), gold, line, lw)
			canvas.draw_line(Shapes.at(f, 0.80, 0.57) - Vector2(0.0, 0.045 * w), Shapes.at(f, 0.80, 0.57) - Vector2(0.0, 0.075 * w), line, maxf(0.8, lw), true)
		PENNANT:
			# A short staff with a small flag, at the right hand.
			Shapes.fill(canvas, Shapes.pts(f, [0.19, 1.0, 0.21, 1.0, 0.21, 0.52, 0.19, 0.52]), gold, line, lw * 0.8)
			Shapes.fill(canvas, Shapes.pts(f, [0.21, 0.53, 0.36, 0.575, 0.21, 0.62]), pal["pennant"], line, lw)
			canvas.draw_circle(Shapes.at(f, 0.20, 0.515), maxf(0.6, 0.018 * w), gold, true, -1.0, true)
