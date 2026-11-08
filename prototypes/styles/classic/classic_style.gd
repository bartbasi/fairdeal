# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://prototypes/styles/shared/card_style.gd"
## Style 1, Classic table: green felt, crisp white cards, traditional pip
## layouts and original flat court figures. Throwaway prototype.

static var _felt_grain: ImageTexture
static var _felt_light: GradientTexture2D


func _init() -> void:
	title = "Classic table"
	blurb = "Green felt, crisp white cards, traditional pips."
	index_weight = 600
	ui_weight = 500


func tokens() -> Dictionary:
	return {
		"felt": Color("#227550"), "felt_edge": Color("#0f422b"),
		"bar": Color("#0d3522"), "hud_text": Color("#f6f3ea"), "hud_muted": Color("#b9d2c2"),
		"button": Color("#1b5a3b"), "button_down": Color("#28734e"), "button_text": Color("#ffffff"),
		"panel": Color("#ffffff"), "panel_text": Color("#123f29"),
		"face": Color("#ffffff"), "face_edge": Color("#b7bec6"),
		"red": Color("#c0182b"), "black": Color("#1b1b1f"),
		"back": Color("#a51e2e"), "back_line": Color("#c84a55"), "back_edge": Color("#ffffff"),
		"slot": Color(1, 1, 1, 0.30), "slot_fill": Color(0, 0, 0, 0.14),
		"court_line": Color("#1b1b1f"), "court_backdrop": Color("#f4ecd9"), "gold": Color("#e2ae2f"),
		"robe_k": Color("#b3242f"), "robe_q": Color("#2b4c9b"), "robe_j": Color("#25774b"),
		"leaf": Color("#3e7d3a"),
	}


func contrast_pairs() -> Array:
	return [
		["Red index on card", "red", "face"], ["Black index on card", "black", "face"],
		["HUD value on bar", "hud_text", "bar"], ["HUD caption on bar", "hud_muted", "bar"],
		["Button label", "button_text", "button"], ["Button label, pressed", "button_text", "button_down"],
		["Button label, disabled", "hud_muted", "button"],
		["Win title on panel", "panel_text", "panel"],
	]


func draw_table(ci: CanvasItem, rect: Rect2) -> void:
	if _felt_light == null:
		_felt_light = GradientTexture2D.new()
		_felt_light.fill = GradientTexture2D.FILL_RADIAL
		_felt_light.fill_from = Vector2(0.5, 0.35)
		_felt_light.fill_to = Vector2(1.15, 1.0)
		var g: Gradient = Gradient.new()
		g.set_color(0, c("felt"))
		g.set_color(1, c("felt_edge"))
		_felt_light.gradient = g
		_felt_grain = _grain()
	ci.draw_texture_rect(_felt_light, rect, false)
	ci.draw_texture_rect(_felt_grain, rect, true)


## A fine stipple so the felt does not look like flat paint.
func _grain() -> ImageTexture:
	var img: Image = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var s: int = 0x6D2B79F5
	for y: int in 128:
		for x: int in 128:
			s ^= (s << 13) & 0xFFFFFFFF
			s ^= s >> 17
			s ^= (s << 5) & 0xFFFFFFFF
			s &= 0xFFFFFFFF
			var v: float = float(s & 0xFF) / 255.0
			var light: bool = ((s >> 8) & 1) == 1
			img.set_pixel(x, y, Color(1, 1, 1, v * 0.05) if light else Color(0, 0, 0, v * 0.07))
	return ImageTexture.create_from_image(img)


func draw_slot(ci: CanvasItem, rect: Rect2, kind: int) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = c("slot_fill")
	sb.border_color = c("slot")
	sb.set_border_width_all(maxi(2, int(rect.size.x * 0.02)))
	sb.set_corner_radius_all(int(radius(rect.size.x)))
	sb.anti_aliasing = true
	ci.draw_style_box(sb, rect)
	if kind == Slot.STOCK:
		_recycle_mark(ci, rect, c("slot"))
	elif kind == Slot.FOUNDATION:
		ci.draw_circle(rect.get_center(), rect.size.x * 0.17, c("slot"), false, maxf(2.0, rect.size.x * 0.02), true)


func _recycle_mark(ci: CanvasItem, rect: Rect2, col: Color) -> void:
	var r: float = rect.size.x * 0.22
	var w: float = maxf(3.0, rect.size.x * 0.035)
	ci.draw_arc(rect.get_center(), r, -PI * 0.35, PI * 1.45, 32, col, w, true)
	var tip: Vector2 = rect.get_center() + Vector2(cos(-PI * 0.35), sin(-PI * 0.35)) * r
	ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(-w * 2.2, -w * 1.6), tip + Vector2(w * 2.4, 0), tip + Vector2(-w * 1.2, w * 2.4)]), col)


func draw_court_art(ci: CanvasItem, area: Rect2, card: int) -> void:
	var rank: int = Kit.rank_of(card)
	var suit: int = Kit.suit_of(card)
	var frame: Rect2 = area.grow(-area.size.x * 0.02)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color("#ffffff")
	sb.border_color = suit_color(card)
	sb.set_border_width_all(maxi(1, int(area.size.x * 0.018)))
	sb.set_corner_radius_all(int(area.size.x * 0.04))
	sb.anti_aliasing = true
	ci.draw_style_box(sb, frame)
	var skins: Array[Color] = [Color("#f1c8a0"), Color("#d39b72"), Color("#ad744d"), Color("#7d5236")]
	var hairs: Array[Color] = [Color("#3a2a20"), Color("#8b3f1f"), Color("#c7ad78"), Color("#1d1c22")]
	var robes: Dictionary = {11: c("robe_j"), 12: c("robe_q"), 13: c("robe_k")}
	var pal: Dictionary = {
		"backdrop": c("court_backdrop"), "line": c("court_line"), "skin": skins[suit],
		"hair": hairs[suit], "robe": robes[rank], "trim": c("gold") if rank != 11 else Color("#f4ecd9"),
		"gold": c("gold"), "emblem_bg": Color("#ffffff"), "suit_color": suit_color(card), "leaf": c("leaf"),
	}
	Kit.draw_court(ci, frame.grow(-frame.size.x * 0.03), rank, suit, pal, maxf(1.0, area.size.x * 0.012))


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
	ib.set_corner_radius_all(int(radius(w) * 0.6))
	ib.anti_aliasing = true
	ci.draw_style_box(ib, inner)
	# A lattice of small diamonds, kept inside the panel.
	var step: float = w * 0.115
	var d: float = step * 0.36
	var cols: int = int(inner.size.x / step)
	var rows: int = int(inner.size.y / step)
	var ox: float = inner.position.x + (inner.size.x - float(cols - 1) * step) * 0.5
	var oy: float = inner.position.y + (inner.size.y - float(rows - 1) * step) * 0.5
	for gy: int in rows:
		for gx: int in cols:
			var at: Vector2 = Vector2(ox + float(gx) * step, oy + float(gy) * step)
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -d), at + Vector2(d, 0), at + Vector2(0, d), at + Vector2(-d, 0)]), c("back_line"))
	var line: StyleBoxFlat = StyleBoxFlat.new()
	line.draw_center = false
	line.border_color = Color(1, 1, 1, 0.75)
	line.set_border_width_all(maxi(1, int(w * 0.012)))
	line.set_corner_radius_all(int(radius(w) * 0.4))
	line.anti_aliasing = true
	ci.draw_style_box(line, inner.grow(-w * 0.04))


## The cards fan out in an arc across the middle of the table.
func win_target(i: int, board: Rect2, card_size: Vector2) -> Dictionary:
	var a: float = deg_to_rad(-72.0 + 144.0 * float(i) / 51.0)
	var r: float = minf(board.size.x * 0.36, board.size.y * 0.24)
	var pivot: Vector2 = board.get_center() + Vector2(0, r * 0.55 + card_size.y * 0.3)
	return {"pos": pivot + Vector2(sin(a), -cos(a)) * r, "rot": a, "scale": 1.0, "delay": float(i) * 0.03}


## Suit shapes drift down like confetti.
func draw_win_fx(ci: CanvasItem, rect: Rect2, t: float, parts: PackedFloat32Array) -> void:
	var cols: Array[Color] = [c("red"), Color("#ffffff"), c("gold"), c("black")]
	for k: int in 56:
		var px: float = parts[k * 4]
		var speed: float = 0.5 + parts[k * 4 + 1]
		var sz: float = rect.size.x * (0.025 + parts[k * 4 + 2] * 0.03)
		var y: float = fmod(parts[k * 4 + 3] * rect.size.y + t * speed * rect.size.y * 0.22, rect.size.y + sz * 4.0) - sz * 2.0
		var x: float = px * rect.size.x + sin(t * 1.7 + float(k)) * sz
		var fade: float = clampf(t * 1.5, 0.0, 1.0)
		var col: Color = cols[k % 4]
		col.a = 0.85 * fade
		Kit.draw_suit(ci, k % 4, Vector2(x, y), sz, col, k % 3 == 0)


func sound_settings() -> Dictionary:
	return {"swish_cut": 2400.0, "flip_tone": 1500.0, "place_tone": 175.0, "bright": 0.55,
		"chime": [523.25, 659.25, 783.99, 1046.5]}
