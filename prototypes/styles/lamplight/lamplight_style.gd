# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://prototypes/styles/shared/card_style.gd"
## Style 2, Lamplight: a warm wooden table under a soft lamp, cream cards
## with gentle shadows, a cozy evening feel. Throwaway prototype.

static var _lamp: GradientTexture2D
static var _glow: GradientTexture2D


func _init() -> void:
	title = "Lamplight"
	blurb = "Warm wood under a soft lamp, cream cards."
	index_weight = 600
	ui_weight = 500


func tokens() -> Dictionary:
	return {
		"wood": Color("#6a4329"), "wood_dark": Color("#4b2d1a"), "grain": Color("#3a2213"),
		"bar": Color("#2a1a10"), "hud_text": Color("#f7e9cc"), "hud_muted": Color("#d4ba8f"),
		"button": Color("#4a2f1f"), "button_down": Color("#64412c"), "button_text": Color("#f7e9cc"),
		"panel": Color("#fbf3e2"), "panel_text": Color("#4a2414"),
		"face": Color("#fbf3e1"), "face_edge": Color("#d6c29b"),
		"red": Color("#a62b24"), "black": Color("#2b231e"),
		"back": Color("#2f4a3b"), "back_gold": Color("#c9a35b"), "back_edge": Color("#f6ecd6"),
		"slot": Color(0.98, 0.92, 0.8, 0.22), "slot_fill": Color(0.1, 0.05, 0.0, 0.22),
		"court_line": Color("#3a2618"), "court_backdrop": Color("#f1e1bd"), "gold": Color("#d9a441"),
		"robe_k": Color("#8e2b22"), "robe_q": Color("#2f5a6b"), "robe_j": Color("#5d6b2e"),
		"leaf": Color("#5e7a3a"),
	}


func contrast_pairs() -> Array:
	return [
		["Red index on card", "red", "face"], ["Black index on card", "black", "face"],
		["HUD value on bar", "hud_text", "bar"], ["HUD caption on bar", "hud_muted", "bar"],
		["Button label", "button_text", "button"], ["Button label, pressed", "button_text", "button_down"],
		["Button label, disabled", "hud_muted", "button"],
		["Win title on panel", "panel_text", "panel"],
	]


func radius(card_w: float) -> float:
	return card_w * 0.085


## Warm, soft shadows, a little longer than the other styles.
func draw_shadow(ci: CanvasItem, rect: Rect2, lifted: bool) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.set_corner_radius_all(int(radius(rect.size.x)))
	sb.shadow_color = Color(0.12, 0.05, 0.0, 0.42 if lifted else 0.30)
	sb.shadow_size = int(rect.size.x * (0.13 if lifted else 0.06))
	sb.shadow_offset = Vector2(rect.size.x * 0.01, rect.size.x * (0.07 if lifted else 0.03))
	ci.draw_style_box(sb, rect)


func draw_table(ci: CanvasItem, rect: Rect2) -> void:
	ci.draw_rect(rect, c("wood"))
	# Planks run top to bottom, each a slightly different brown, with grain.
	var plank_w: float = 270.0
	var n: int = int(ceil(rect.size.x / plank_w)) + 1
	var s: int = 0x3C6EF372
	for k: int in n:
		s = _step(s)
		var x: float = rect.position.x + float(k) * plank_w - 60.0
		var shade: float = float(s & 0xFF) / 255.0
		var col: Color = c("wood").lerp(c("wood_dark"), shade * 0.45)
		ci.draw_rect(Rect2(x, rect.position.y, plank_w, rect.size.y), col)
		for g: int in 9:
			s = _step(s)
			var gx: float = x + 18.0 + float(g) * (plank_w - 36.0) / 8.0 + float(s & 0x1F) - 16.0
			var phase: float = float((s >> 5) & 0xFF) / 40.0
			var amp: float = 4.0 + float((s >> 13) & 0xF)
			var pts: PackedVector2Array = PackedVector2Array()
			var steps: int = 48
			for i: int in steps + 1:
				var y: float = rect.position.y + rect.size.y * float(i) / float(steps)
				pts.append(Vector2(gx + sin(y / 210.0 + phase) * amp + sin(y / 57.0 + phase * 2.0) * 1.5, y))
			var gc: Color = c("grain")
			gc.a = 0.16 + float((s >> 17) & 0x7) * 0.02
			ci.draw_polyline(pts, gc, 2.0 + float((s >> 20) & 0x3), true)
		ci.draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), Color(0.12, 0.06, 0.02, 0.55), 4.0)
	if _lamp == null:
		_lamp = GradientTexture2D.new()
		_lamp.fill = GradientTexture2D.FILL_RADIAL
		_lamp.fill_from = Vector2(0.5, 0.28)
		_lamp.fill_to = Vector2(1.2, 1.05)
		var g: Gradient = Gradient.new()
		g.set_color(0, Color(1.0, 0.82, 0.52, 0.30))
		g.set_color(1, Color(0.05, 0.02, 0.0, 0.55))
		g.add_point(0.45, Color(1.0, 0.75, 0.45, 0.0))
		_lamp.gradient = g
	ci.draw_texture_rect(_lamp, rect, false)


## A round warm glow that fades to nothing at its edge.
func _glow_tex() -> GradientTexture2D:
	if _glow == null:
		_glow = GradientTexture2D.new()
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		var g: Gradient = Gradient.new()
		g.set_color(0, Color(1.0, 0.85, 0.45, 0.65))
		g.set_color(1, Color(1.0, 0.85, 0.45, 0.0))
		_glow.gradient = g
	return _glow


func _step(s: int) -> int:
	s ^= (s << 13) & 0xFFFFFFFF
	s ^= s >> 17
	s ^= (s << 5) & 0xFFFFFFFF
	return s & 0xFFFFFFFF


func draw_bar(ci: CanvasItem, rect: Rect2) -> void:
	ci.draw_rect(rect, c("bar"))
	if rect.position.y > 0.0:
		ci.draw_line(rect.position, Vector2(rect.end.x, rect.position.y), Color(0.85, 0.65, 0.4, 0.25), 3.0)
	elif rect.size.y > rect.size.x:
		ci.draw_line(Vector2(rect.end.x, 0), rect.end, Color(0.85, 0.65, 0.4, 0.25), 3.0)
	else:
		ci.draw_line(Vector2(0, rect.end.y), rect.end, Color(0.85, 0.65, 0.4, 0.25), 3.0)


func draw_slot(ci: CanvasItem, rect: Rect2, kind: int) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = c("slot_fill")
	sb.border_color = c("slot")
	sb.set_border_width_all(maxi(2, int(rect.size.x * 0.018)))
	sb.set_corner_radius_all(int(radius(rect.size.x)))
	sb.anti_aliasing = true
	ci.draw_style_box(sb, rect)
	if kind == Slot.STOCK:
		var r: float = rect.size.x * 0.2
		var w: float = maxf(3.0, rect.size.x * 0.03)
		ci.draw_arc(rect.get_center(), r, -PI * 0.35, PI * 1.45, 32, c("slot"), w, true)
		var tip: Vector2 = rect.get_center() + Vector2(cos(-PI * 0.35), sin(-PI * 0.35)) * r
		ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-w * 2.2, -w * 1.6), tip + Vector2(w * 2.4, 0), tip + Vector2(-w * 1.2, w * 2.4)]), c("slot"))
	elif kind == Slot.FOUNDATION:
		ci.draw_circle(rect.get_center(), rect.size.x * 0.16, c("slot"), false, maxf(2.0, rect.size.x * 0.02), true)


func draw_body(ci: CanvasItem, rect: Rect2) -> void:
	super.draw_body(ci, rect)
	# A thin inner line, like the printed edge of an old card.
	var line: StyleBoxFlat = StyleBoxFlat.new()
	line.draw_center = false
	line.border_color = Color(0.72, 0.6, 0.4, 0.45)
	line.set_border_width_all(maxi(1, int(rect.size.x * 0.008)))
	line.set_corner_radius_all(int(radius(rect.size.x) * 0.6))
	line.anti_aliasing = true
	ci.draw_style_box(line, rect.grow(-rect.size.x * 0.035))


func draw_court_art(ci: CanvasItem, area: Rect2, card: int) -> void:
	var rank: int = Kit.rank_of(card)
	var suit: int = Kit.suit_of(card)
	# An arched window with a warm glow behind the figure.
	var arch: PackedVector2Array = PackedVector2Array()
	var cx: float = area.get_center().x
	var hw: float = area.size.x * 0.46
	var top: float = area.position.y + hw * 0.95
	for i: int in 25:
		var a: float = PI + PI * float(i) / 24.0
		arch.append(Vector2(cx + cos(a) * hw, top + sin(a) * hw * 0.95))
	arch.append(Vector2(cx + hw, area.end.y))
	arch.append(Vector2(cx - hw, area.end.y))
	Kit.fill_poly(ci, arch, Color("#f3e3bf"), c("back_gold"), maxf(1.5, area.size.x * 0.018))
	var gr: float = area.size.x * 0.40
	ci.draw_texture_rect(_glow_tex(), Rect2(Vector2(cx - gr, area.position.y + area.size.y * 0.42 - gr), Vector2(gr, gr) * 2.0), false)
	var skins: Array[Color] = [Color("#efc59c"), Color("#d09a6e"), Color("#a9714a"), Color("#7a4f33")]
	var hairs: Array[Color] = [Color("#4a3020"), Color("#7e3a1c"), Color("#b99a62"), Color("#2a211c")]
	var robes: Dictionary = {11: c("robe_j"), 12: c("robe_q"), 13: c("robe_k")}
	var pal: Dictionary = {
		"backdrop": Color(1, 1, 1, 0), "line": c("court_line"), "skin": skins[suit],
		"hair": hairs[suit], "robe": robes[rank], "trim": c("gold") if rank != 11 else Color("#efdcb3"),
		"gold": c("gold"), "emblem_bg": c("face"), "suit_color": suit_color(card), "leaf": c("leaf"),
	}
	var fig: Rect2 = Rect2(Vector2(cx - hw * 0.98, area.position.y + area.size.y * 0.04), Vector2(hw * 1.96, area.size.y * 0.96))
	Kit.draw_court(ci, fig, rank, suit, pal, maxf(1.0, area.size.x * 0.011))


func draw_back(ci: CanvasItem, rect: Rect2) -> void:
	var w: float = rect.size.x
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = c("back_edge")
	sb.border_color = c("face_edge")
	sb.set_border_width_all(maxi(1, int(w * 0.012)))
	sb.set_corner_radius_all(int(radius(w)))
	sb.anti_aliasing = true
	ci.draw_style_box(sb, rect)
	var inner: Rect2 = rect.grow(-w * 0.07)
	var ib: StyleBoxFlat = StyleBoxFlat.new()
	ib.bg_color = c("back")
	ib.border_color = c("back_gold")
	ib.set_border_width_all(maxi(1, int(w * 0.014)))
	ib.set_corner_radius_all(int(radius(w) * 0.6))
	ib.anti_aliasing = true
	ci.draw_style_box(ib, inner)
	var line: StyleBoxFlat = StyleBoxFlat.new()
	line.draw_center = false
	line.border_color = Color(0.79, 0.64, 0.36, 0.6)
	line.set_border_width_all(maxi(1, int(w * 0.008)))
	line.set_corner_radius_all(int(radius(w) * 0.4))
	line.anti_aliasing = true
	ci.draw_style_box(line, inner.grow(-w * 0.05))
	# A small lamp: a glowing sun of soft rays in the middle.
	var center: Vector2 = inner.get_center()
	var r: float = w * 0.17
	for k: int in 16:
		var a: float = TAU * float(k) / 16.0
		var dir: Vector2 = Vector2(cos(a), sin(a))
		var side: Vector2 = Vector2(-dir.y, dir.x) * r * 0.10
		var ray: float = r * (1.7 if k % 2 == 0 else 1.4)
		ci.draw_colored_polygon(PackedVector2Array([center + dir * r * 1.05 + side, center + dir * ray, center + dir * r * 1.05 - side]), c("back_gold"))
	ci.draw_circle(center, r, c("back_gold"), true, -1.0, true)
	ci.draw_circle(center, r * 0.62, c("back"), true, -1.0, true)
	ci.draw_circle(center, r * 0.36, Color("#f2c46d"), true, -1.0, true)
	var spots: Array[Vector2] = [
		Vector2(0, -inner.size.y * 0.36), Vector2(inner.size.x * 0.37, 0),
		Vector2(0, inner.size.y * 0.36), Vector2(-inner.size.x * 0.37, 0)]
	for k: int in 4:
		Kit.draw_suit(ci, k, center + spots[k], w * 0.10, Color(0.79, 0.64, 0.36, 0.85))


## The cards gather into four neat piles, one per suit, under the lamp.
func win_target(i: int, board: Rect2, card_size: Vector2) -> Dictionary:
	var suit: int = i / 13
	var rank: int = i % 13
	var gap: float = card_size.x * 0.25
	var total: float = card_size.x * 4.0 + gap * 3.0
	var scale: float = minf(1.0, board.size.x * 0.9 / total)
	var x: float = board.get_center().x - total * scale * 0.5 + (card_size.x * 0.5 + float(suit) * (card_size.x + gap)) * scale
	var y: float = board.get_center().y + card_size.y * 0.4 - float(rank) * card_size.y * 0.035 * scale
	return {"pos": Vector2(x, y), "rot": 0.0, "scale": scale, "delay": float(rank) * 0.12 + float(suit) * 0.03}


## The lamp brightens and warm motes drift up.
func draw_win_fx(ci: CanvasItem, rect: Rect2, t: float, parts: PackedFloat32Array) -> void:
	var bright: float = clampf(t / 1.5, 0.0, 1.0) * (0.75 + 0.1 * sin(t * 2.0))
	ci.draw_texture_rect(_glow_tex(), Rect2(rect.get_center() - Vector2(rect.size.x, rect.size.x) * 0.8, Vector2(rect.size.x, rect.size.x) * 1.6), false, Color(1, 1, 1, bright * 0.55))
	for k: int in 50:
		var px: float = parts[k * 4]
		var speed: float = 0.25 + parts[k * 4 + 1] * 0.5
		var sz: float = rect.size.x * (0.006 + parts[k * 4 + 2] * 0.012)
		var y: float = rect.size.y - fmod(parts[k * 4 + 3] * rect.size.y + t * speed * rect.size.y * 0.18, rect.size.y + 40.0)
		var x: float = px * rect.size.x + sin(t * 0.9 + float(k) * 1.3) * rect.size.x * 0.02
		var a: float = clampf(t, 0.0, 1.0) * (0.5 + 0.5 * sin(t * 3.0 + float(k)))
		ci.draw_circle(Vector2(x, y), sz * 2.6, Color(1.0, 0.75, 0.35, 0.18 * a), true, -1.0, true)
		ci.draw_circle(Vector2(x, y), sz, Color(1.0, 0.9, 0.6, 0.9 * a), true, -1.0, true)


func sound_settings() -> Dictionary:
	return {"swish_cut": 1500.0, "flip_tone": 1100.0, "place_tone": 140.0, "bright": 0.25,
		"chime": [392.0, 493.88, 587.33, 783.99]}
