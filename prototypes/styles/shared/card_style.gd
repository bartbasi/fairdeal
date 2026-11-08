# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## The base of a slice style. A style draws the table, the slots, card faces,
## the card back, HUD bars and the win effect, and names its palette tokens
## and sound settings. The three slice styles extend this. Throwaway prototype.
##
## Card layout, shared by all three styles so they compare fairly: one index
## band across the top (rank on the left, suit on the right, both large),
## then the pips or court art below it. The band is what shows on a covered
## tableau card, so its height sets the face up overlap.

const Kit := preload("res://prototypes/styles/shared/draw_kit.gd")
const OUTFIT: FontFile = preload("res://src/theme/fonts/Outfit[wght].ttf")

enum Slot { STOCK, WASTE, FOUNDATION, TABLEAU }

## Outfit capitals are about this share of the font size tall.
const CAP: float = 0.70

var title: String = ""
var blurb: String = ""
## Index band height as a share of card width. A covered card shows this much.
var band: float = 0.54
## Rank font size as a share of card width.
var rank_size: float = 0.56
var index_weight: int = 600
var ui_weight: int = 500
var _fonts: Dictionary = {}


## Palette tokens, name to color. Each style fills these.
func tokens() -> Dictionary:
	return {}


func c(token: String) -> Color:
	return tokens()[token]


## Text and index pairs for the contrast script: [label, text token, background token].
func contrast_pairs() -> Array:
	return []


## Outfit at a given weight, cached.
func font(weight: int) -> Font:
	if not _fonts.has(weight):
		var f: FontVariation = FontVariation.new()
		f.base_font = OUTFIT
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[weight] = f
	return _fonts[weight]


func index_font() -> Font:
	return font(index_weight)


func ui_font() -> Font:
	return font(ui_weight)


# Table, bars and slots. Styles override these.

func draw_table(_ci: CanvasItem, _rect: Rect2) -> void:
	pass


func draw_bar(ci: CanvasItem, rect: Rect2) -> void:
	ci.draw_rect(rect, c("bar"))


func draw_slot(_ci: CanvasItem, _rect: Rect2, _kind: int) -> void:
	pass


## A soft shadow under a card. Lifted cards cast a larger one.
func draw_shadow(ci: CanvasItem, rect: Rect2, lifted: bool) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.set_corner_radius_all(int(radius(rect.size.x)))
	sb.shadow_color = Color(0, 0, 0, 0.30 if lifted else 0.20)
	sb.shadow_size = int(rect.size.x * (0.10 if lifted else 0.035))
	sb.shadow_offset = Vector2(0, rect.size.x * (0.05 if lifted else 0.015))
	ci.draw_style_box(sb, rect)


func radius(card_w: float) -> float:
	return card_w * 0.075


# Card faces.

func draw_face(ci: CanvasItem, rect: Rect2, card: int) -> void:
	draw_body(ci, rect)
	draw_index(ci, rect, card)
	var rank: int = Kit.rank_of(card)
	if rank >= 11:
		draw_court_art(ci, art_rect(rect), card)
	elif rank == 1:
		draw_ace(ci, art_rect(rect), card)
	else:
		draw_pips(ci, art_rect(rect), card)


func draw_body(ci: CanvasItem, rect: Rect2) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = c("face")
	sb.border_color = c("face_edge")
	sb.set_border_width_all(maxi(1, int(rect.size.x * 0.012)))
	sb.set_corner_radius_all(int(radius(rect.size.x)))
	sb.anti_aliasing = true
	ci.draw_style_box(sb, rect)


func suit_color(card: int) -> Color:
	return c("red") if Kit.is_red(card) else c("black")


## The rank and suit across the top of the card.
func draw_index(ci: CanvasItem, rect: Rect2, card: int) -> void:
	var w: float = rect.size.x
	var col: Color = suit_color(card)
	var f: Font = index_font()
	var fs: int = int(w * rank_size)
	var text: String = Kit.rank_text(Kit.rank_of(card))
	var cap_h: float = fs * CAP
	var top: float = rect.position.y + (w * band - cap_h) * 0.5
	var x: float = rect.position.x + w * 0.07
	var base: Vector2 = Vector2(x, top + cap_h)
	var rank_w: float = 0.0
	if text == "10":
		# Outfit's 1 is wide set, so the 10 is drawn as two tighter glyphs.
		var one_w: float = f.get_string_size("1", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		ci.draw_string(f, base - Vector2(w * 0.02, 0), "1", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		var zero_x: float = one_w - fs * 0.12
		ci.draw_string(f, base + Vector2(zero_x, 0), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		rank_w = zero_x + f.get_string_size("0", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	else:
		ci.draw_string(f, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		rank_w = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	# The suit sits at the top right, as large as the room beside the rank allows.
	var right: float = rect.end.x - w * 0.06
	var room: float = right - (x + rank_w + w * 0.03)
	var suit_h: float = clampf(room / 1.1, w * 0.20, w * 0.27)
	Kit.draw_suit(ci, Kit.suit_of(card), Vector2(right - suit_h * 0.55, top + cap_h * 0.5), suit_h, col)


## The area below the index band for pips and court art.
func art_rect(rect: Rect2) -> Rect2:
	var w: float = rect.size.x
	# A small gap below the band keeps pips out of the strip a covered card shows.
	var top: float = rect.position.y + w * (band + 0.07)
	return Rect2(rect.position.x + w * 0.10, top, w * 0.80, rect.end.y - top - w * 0.07)


func draw_pips(ci: CanvasItem, area: Rect2, card: int) -> void:
	var rank: int = Kit.rank_of(card)
	# Small enough that four rows (the 9 and 10) never touch.
	var pip_h: float = minf(area.size.x * 0.28, area.size.y * 0.205)
	var inner: Rect2 = area.grow_individual(-pip_h * 0.55, -pip_h * 0.55, -pip_h * 0.55, -pip_h * 0.55)
	for pos: Vector3 in Kit.pip_layout(rank):
		var at: Vector2 = inner.position + Vector2(pos.x * inner.size.x, pos.y * inner.size.y)
		Kit.draw_suit(ci, Kit.suit_of(card), at, pip_h, suit_color(card), pos.z > 0.5)


func draw_ace(ci: CanvasItem, area: Rect2, card: int) -> void:
	var h: float = minf(area.size.x, area.size.y) * 0.72
	Kit.draw_suit(ci, Kit.suit_of(card), area.get_center(), h, suit_color(card))


func draw_court_art(_ci: CanvasItem, _area: Rect2, _card: int) -> void:
	pass


func draw_back(_ci: CanvasItem, _rect: Rect2) -> void:
	pass


# HUD buttons.

func button_box(pressed: bool) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = c("button_down") if pressed else c("button")
	sb.set_corner_radius_all(28)
	sb.anti_aliasing = true
	return sb


# Win effect.

## Where card number `i` (0 to 51, in suit and rank order) ends in the win
## animation: position (center), rotation, scale and start delay.
func win_target(i: int, board: Rect2, _card_size: Vector2) -> Dictionary:
	return {"pos": board.get_center(), "rot": 0.0, "scale": 1.0, "delay": float(i) * 0.02}


## Draws the win effect at time `t` seconds. `parts` holds per particle
## seeds made once by the table's own seeded generator.
func draw_win_fx(_ci: CanvasItem, _rect: Rect2, _t: float, _parts: PackedFloat32Array) -> void:
	pass


# Sounds.

## Settings for the synthesized sounds. See synth.gd.
func sound_settings() -> Dictionary:
	return {"swish_cut": 2200.0, "flip_tone": 1500.0, "place_tone": 170.0, "bright": 0.5,
		"chime": [523.25, 659.25, 783.99, 1046.5]}
