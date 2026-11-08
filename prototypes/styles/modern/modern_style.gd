# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://prototypes/styles/shared/card_style.gd"
## Style 3, Modern clean: flat cards with large indices and one big suit, a
## calm slate table, and a warm coral accent as its own touch (card back,
## court crowns, highlights). Throwaway prototype.

static var _sheen: GradientTexture2D


func _init() -> void:
	title = "Modern clean"
	blurb = "Flat cards, big indices, calm slate table."
	band = 0.58
	rank_size = 0.60
	index_weight = 680
	ui_weight = 550


func tokens() -> Dictionary:
	return {
		"table": Color("#243242"), "table_top": Color("#2c3d50"),
		"bar": Color("#1a2430"), "hud_text": Color("#f3f6f9"), "hud_muted": Color("#aebbc9"),
		"button": Color("#2f3f52"), "button_down": Color("#3d5168"), "button_text": Color("#f3f6f9"),
		"panel": Color("#ffffff"), "panel_text": Color("#1e2a36"),
		"face": Color("#ffffff"), "face_edge": Color("#d3dae2"),
		"red": Color("#cf2d38"), "black": Color("#1e2a36"),
		"accent": Color("#ef7f5f"), "accent_deep": Color("#d9644a"), "crown": Color("#e8a33b"),
		"slot": Color(1, 1, 1, 0.20), "slot_fill": Color(1, 1, 1, 0.05),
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
	return card_w * 0.09


func draw_table(ci: CanvasItem, rect: Rect2) -> void:
	ci.draw_rect(rect, c("table"))
	if _sheen == null:
		_sheen = GradientTexture2D.new()
		_sheen.fill_from = Vector2(0.5, 0.0)
		_sheen.fill_to = Vector2(0.5, 1.0)
		var g: Gradient = Gradient.new()
		g.set_color(0, c("table_top"))
		g.set_color(1, Color(c("table"), 0.0))
		_sheen.gradient = g
	ci.draw_texture_rect(_sheen, rect, false)


func draw_slot(ci: CanvasItem, rect: Rect2, kind: int) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = c("slot_fill")
	sb.border_color = c("slot")
	sb.set_border_width_all(maxi(2, int(rect.size.x * 0.022)))
	sb.set_corner_radius_all(int(radius(rect.size.x)))
	sb.anti_aliasing = true
	ci.draw_style_box(sb, rect)
	var mark: Color = Color(1, 1, 1, 0.22)
	if kind == Slot.STOCK:
		var r: float = rect.size.x * 0.2
		var w: float = maxf(3.0, rect.size.x * 0.035)
		ci.draw_arc(rect.get_center(), r, -PI * 0.35, PI * 1.45, 32, mark, w, true)
		var tip: Vector2 = rect.get_center() + Vector2(cos(-PI * 0.35), sin(-PI * 0.35)) * r
		ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-w * 2.2, -w * 1.6), tip + Vector2(w * 2.4, 0), tip + Vector2(-w * 1.2, w * 2.4)]), mark)
	elif kind == Slot.FOUNDATION:
		var w2: float = maxf(3.0, rect.size.x * 0.03)
		var cc: Vector2 = rect.get_center()
		var arm: float = rect.size.x * 0.12
		ci.draw_line(cc - Vector2(arm, 0), cc + Vector2(arm, 0), mark, w2, true)
		ci.draw_line(cc - Vector2(0, arm), cc + Vector2(0, arm), mark, w2, true)


func draw_body(ci: CanvasItem, rect: Rect2) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = c("face")
	sb.border_color = c("face_edge")
	sb.set_border_width_all(maxi(1, int(rect.size.x * 0.008)))
	sb.set_corner_radius_all(int(radius(rect.size.x)))
	sb.anti_aliasing = true
	ci.draw_style_box(sb, rect)


## Minimal pips: one big suit. The index already says the rank.
func draw_pips(ci: CanvasItem, area: Rect2, card: int) -> void:
	var h: float = minf(area.size.x, area.size.y) * 0.62
	Kit.draw_suit(ci, Kit.suit_of(card), area.get_center() + Vector2(0, area.size.y * 0.02), h, suit_color(card))


func draw_ace(ci: CanvasItem, area: Rect2, card: int) -> void:
	var r: float = minf(area.size.x, area.size.y) * 0.46
	var ring: Color = suit_color(card)
	ring.a = 0.10
	ci.draw_circle(area.get_center(), r, ring, true, -1.0, true)
	Kit.draw_suit(ci, Kit.suit_of(card), area.get_center(), r * 1.25, suit_color(card))


## Court cards: a simple geometric figure in the suit color with a coral or
## amber headpiece, and the suit on the chest.
func draw_court_art(ci: CanvasItem, area: Rect2, card: int) -> void:
	var rank: int = Kit.rank_of(card)
	var col: Color = suit_color(card)
	var tint: Color = col
	tint.a = 0.07
	var panel: StyleBoxFlat = StyleBoxFlat.new()
	panel.bg_color = tint
	panel.set_corner_radius_all(int(area.size.x * 0.10))
	panel.anti_aliasing = true
	ci.draw_style_box(panel, area)
	var w: float = area.size.x
	var h: float = area.size.y
	var o: Vector2 = area.position
	var p: Callable = func(u: float, v: float) -> Vector2: return o + Vector2(u * w, v * h)
	# Shoulders: a half disc resting on the bottom edge.
	var body: PackedVector2Array = PackedVector2Array()
	for i: int in 33:
		var a: float = PI + PI * float(i) / 32.0
		body.append(p.call(0.5 + cos(a) * 0.36, 1.0 + sin(a) * 0.34))
	Kit.fill_poly(ci, body, col)
	Kit.fill_poly(ci, Kit.ellipse(p.call(0.5, 0.47), Vector2(0.15 * w, 0.15 * w), 36), col)
	Kit.draw_suit(ci, Kit.suit_of(card), p.call(0.5, 0.84), w * 0.17, c("face"))
	var crown: Color = c("crown")
	var lw: float = maxf(1.0, w * 0.01)
	match rank:
		13:
			Kit.fill_poly(ci, PackedVector2Array([
				p.call(0.33, 0.33), p.call(0.33, 0.13), p.call(0.415, 0.22), p.call(0.5, 0.08),
				p.call(0.585, 0.22), p.call(0.67, 0.13), p.call(0.67, 0.33)]), crown, crown, lw)
		12:
			Kit.fill_poly(ci, PackedVector2Array([
				p.call(0.35, 0.33), p.call(0.37, 0.24), p.call(0.63, 0.24), p.call(0.65, 0.33)]), crown, crown, lw)
			for u: float in [0.39, 0.5, 0.61]:
				ci.draw_circle(p.call(u, 0.19 if u == 0.5 else 0.215), w * 0.045, crown, true, -1.0, true)
		11:
			Kit.fill_poly(ci, Kit.ellipse(p.call(0.47, 0.31), Vector2(0.21 * w, 0.065 * h), 30), c("accent"))
			Kit.fill_poly(ci, PackedVector2Array([
				p.call(0.60, 0.29), p.call(0.80, 0.09), p.call(0.83, 0.12), p.call(0.66, 0.31)]), crown, crown, lw)


func draw_back(ci: CanvasItem, rect: Rect2) -> void:
	var w: float = rect.size.x
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = c("face")
	sb.set_corner_radius_all(int(radius(w)))
	sb.anti_aliasing = true
	ci.draw_style_box(sb, rect)
	var inner: Rect2 = rect.grow(-w * 0.06)
	var ib: StyleBoxFlat = StyleBoxFlat.new()
	ib.bg_color = c("accent")
	ib.set_corner_radius_all(int(radius(w) * 0.7))
	ib.anti_aliasing = true
	ci.draw_style_box(ib, inner)
	# Rows of the four suits, offset like brickwork, in a deeper coral.
	var step: float = w * 0.21
	var cols: int = int(inner.size.x / step)
	var rows: int = int(inner.size.y / (step * 0.9))
	var ox: float = inner.position.x + (inner.size.x - float(cols - 1) * step) * 0.5
	var oy: float = inner.position.y + (inner.size.y - float(rows - 1) * step * 0.9) * 0.5
	for gy: int in rows:
		for gx: int in cols:
			var shift: float = step * 0.25 if gy % 2 == 1 else -step * 0.25
			var at: Vector2 = Vector2(ox + float(gx) * step + shift, oy + float(gy) * step * 0.9)
			if inner.grow(-step * 0.32).has_point(at):
				Kit.draw_suit(ci, (gx + gy * 2) % 4, at, step * 0.5, c("accent_deep"))


## The deck lays itself out sorted: four rows of thirteen, one row per suit.
func win_target(i: int, board: Rect2, card_size: Vector2) -> Dictionary:
	var suit: int = i / 13
	var rank: int = i % 13
	var cell_w: float = board.size.x / 13.0
	var scale: float = minf(cell_w * 0.92 / card_size.x, board.size.y * 0.18 / card_size.y)
	var row_h: float = card_size.y * scale * 1.12
	var top: float = board.get_center().y - row_h * 1.5
	var pos: Vector2 = Vector2(board.position.x + cell_w * (float(rank) + 0.5), top + row_h * float(suit))
	return {"pos": pos, "rot": 0.0, "scale": scale, "delay": float(rank + suit) * 0.05}


## Soft rings ripple out from the middle.
func draw_win_fx(ci: CanvasItem, rect: Rect2, t: float, _parts: PackedFloat32Array) -> void:
	var center: Vector2 = rect.get_center()
	var reach: float = rect.size.length() * 0.55
	for k: int in 4:
		var phase: float = fmod(t * 0.35 + float(k) * 0.25, 1.0)
		var col: Color = c("accent") if k % 2 == 0 else Color(1, 1, 1)
		col.a = (1.0 - phase) * 0.35 * clampf(t * 2.0, 0.0, 1.0)
		ci.draw_arc(center, phase * reach, 0.0, TAU, 96, col, 10.0 + 30.0 * (1.0 - phase), true)


func sound_settings() -> Dictionary:
	return {"swish_cut": 3200.0, "flip_tone": 2100.0, "place_tone": 210.0, "bright": 0.8,
		"chime": [587.33, 739.99, 880.0, 1174.66]}
