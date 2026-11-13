# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Palette extends RefCounted
## The color tokens of play, per style, with High contrast off and on
## (ARCH 10.1). The tokens are listed in docs/art/LAMPLIGHT.md.
##
## Each style has its own tokens. The unlockable tables and backs are one
## design in every style, so their tokens (SHARED) answer under any style.

const LAMPLIGHT: Dictionary[StringName, Color] = {
	# Card faces and the index.
	&"face": Color("#fbf3e1"),
	&"face_edge": Color("#9a8159"),  # 3.4:1 on the face, so a fanned column reads without shadows
	&"red": Color("#a62b24"),  # hearts, and diamonds without four-color
	&"black": Color("#2b231e"),  # spades, and clubs without four-color
	&"club_four": Color("#2e6b34"),  # clubs with four-color suits
	&"diamond_four": Color("#2a5596"),  # diamonds with four-color suits
	&"ace_glow": Color("#f5c97a"),
	# Court cards.
	&"court_frame": Color("#f3e3bf"),
	&"court_line": Color("#3a2618"),
	&"gold": Color("#c9963b"),
	&"glow": Color("#ffd27a"),
	&"trim": Color("#f6ead0"),
	&"robe_k": Color("#8e2b22"),
	&"robe_q": Color("#2f5a6b"),
	&"robe_j": Color("#5d6b2e"),
	&"leaf": Color("#5e7a3a"),
	&"flame": Color("#f08a2c"),
	&"cheek": Color("#e0866a"),
	&"skin_0": Color("#7a4f33"),
	&"skin_1": Color("#a9714a"),
	&"skin_2": Color("#d09a6e"),
	&"skin_3": Color("#efc59c"),
	&"hair_0": Color("#2a211c"),
	&"hair_1": Color("#b99a62"),
	&"hair_2": Color("#7e3a1c"),
	&"hair_3": Color("#4a3020"),
	# The card back.
	&"back": Color("#2f4a3b"),
	&"back_gold": Color("#c9a35b"),
	&"back_edge": Color("#f6ecd6"),
	&"back_sun": Color("#f2c46d"),
	# The table: wood under a lamp.
	&"wood": Color("#6a4329"),
	&"wood_dark": Color("#5a3820"),
	&"grain": Color("#3a2213"),
	&"seam": Color("#2a160a"),
	&"lamp": Color("#ffd1853d"),
	&"lamp_edge": Color("#0d050080"),
	# Empty pile marks.
	&"slot": Color("#f9ebccd9"),
	&"slot_fill": Color("#1a0d0038"),
}

## High contrast: a brighter face, darker inks, a firm card edge, bolder
## court lines, a darker and flatter table and solid pile marks.
const LAMPLIGHT_HIGH: Dictionary[StringName, Color] = {
	&"face": Color("#fffdf7"),
	&"face_edge": Color("#4a3824"),
	&"red": Color("#8e1f19"),
	&"black": Color("#15100c"),
	&"club_four": Color("#1f5525"),
	&"diamond_four": Color("#1d4580"),
	&"ace_glow": Color("#f8d89c"),
	&"court_frame": Color("#f8ecd2"),
	&"court_line": Color("#1c120a"),
	&"gold": Color("#b07e25"),
	&"glow": Color("#ffd27a"),
	&"trim": Color("#fffaf0"),
	&"robe_k": Color("#7a1f18"),
	&"robe_q": Color("#1f4a5b"),
	&"robe_j": Color("#4a5821"),
	&"leaf": Color("#43602a"),
	&"flame": Color("#e0711a"),
	&"cheek": Color("#d47258"),
	&"skin_0": Color("#7a4f33"),
	&"skin_1": Color("#a9714a"),
	&"skin_2": Color("#d09a6e"),
	&"skin_3": Color("#efc59c"),
	&"hair_0": Color("#1c1612"),
	&"hair_1": Color("#a88a52"),
	&"hair_2": Color("#6e3014"),
	&"hair_3": Color("#3a2416"),
	&"back": Color("#22382c"),
	&"back_gold": Color("#e0bd72"),
	&"back_edge": Color("#fffaf0"),
	&"back_sun": Color("#ffd27a"),
	&"wood": Color("#4a2e1b"),
	&"wood_dark": Color("#3f2716"),
	&"grain": Color("#2a180c"),
	&"seam": Color("#140902"),
	&"lamp": Color("#ffd18521"),
	&"lamp_edge": Color("#0d050080"),
	&"slot": Color("#fff2d6"),
	&"slot_fill": Color("#0d06004d"),
}


const CLASSIC: Dictionary[StringName, Color] = {
	&"face": Color("#ffffff"),
	&"face_edge": Color("#80888f"),  # 3.6:1 on the face
	&"red": Color("#c0182b"),
	&"black": Color("#1b1b1f"),
	&"club_four": Color("#1e7a3c"),
	&"diamond_four": Color("#1f55b8"),
	&"ace_ring": Color("#c99a2e"),
	&"court_frame": Color("#f7f0e0"),
	&"court_line": Color("#1b1b1f"),
	&"gold": Color("#e2ae2f"),
	&"trim": Color("#f7f0e0"),
	&"robe_k": Color("#b3242f"),
	&"robe_q": Color("#2b4c9b"),
	&"robe_j": Color("#25774b"),
	&"leaf": Color("#3e7d3a"),
	&"petal": Color("#e05d6f"),
	&"skin_0": Color("#7d5236"),
	&"skin_1": Color("#ad744d"),
	&"skin_2": Color("#d39b72"),
	&"skin_3": Color("#f1c8a0"),
	&"hair_0": Color("#1d1c22"),
	&"hair_1": Color("#c7ad78"),
	&"hair_2": Color("#8b3f1f"),
	&"hair_3": Color("#3a2a20"),
	&"back": Color("#a51e2e"),
	&"back_line": Color("#c84a55"),
	&"back_edge": Color("#ffffff"),
	&"felt": Color("#227550"),
	&"felt_edge": Color("#0f422b"),
	&"fleck": Color("#ffffff0d"),
	&"slot": Color("#ffffffb3"),
	&"slot_fill": Color("#00000024"),
}

const CLASSIC_HIGH: Dictionary[StringName, Color] = {
	&"face": Color("#ffffff"),
	&"face_edge": Color("#474e55"),
	&"red": Color("#a3101f"),
	&"black": Color("#0a0a0c"),
	&"club_four": Color("#135e2d"),
	&"diamond_four": Color("#17459a"),
	&"ace_ring": Color("#9c7414"),
	&"court_frame": Color("#fbf6ea"),
	&"court_line": Color("#0a0a0c"),
	&"gold": Color("#d39a14"),
	&"trim": Color("#fbf6ea"),
	&"robe_k": Color("#9a1823"),
	&"robe_q": Color("#203f86"),
	&"robe_j": Color("#1b6640"),
	&"leaf": Color("#2f6a2c"),
	&"petal": Color("#d24a5d"),
	&"skin_0": Color("#7d5236"),
	&"skin_1": Color("#ad744d"),
	&"skin_2": Color("#d39b72"),
	&"skin_3": Color("#f1c8a0"),
	&"hair_0": Color("#121116"),
	&"hair_1": Color("#b69a62"),
	&"hair_2": Color("#7a3416"),
	&"hair_3": Color("#2a1d15"),
	&"back": Color("#8c1525"),
	&"back_line": Color("#c24050"),
	&"back_edge": Color("#ffffff"),
	&"felt": Color("#1b5f41"),
	&"felt_edge": Color("#0b3321"),
	&"fleck": Color("#ffffff00"),
	&"slot": Color("#ffffff"),
	&"slot_fill": Color("#00000038"),
}

const MODERN: Dictionary[StringName, Color] = {
	&"face": Color("#ffffff"),
	&"face_edge": Color("#7a8796"),  # 3.7:1 on the face
	&"red": Color("#cf2d38"),
	&"black": Color("#1e2a36"),
	&"club_four": Color("#1d7a44"),
	&"diamond_four": Color("#2357b5"),
	&"accent": Color("#ef7f5f"),
	&"crown": Color("#e8a33b"),
	&"back": Color("#d05a42"),
	&"back_pattern": Color("#b84a34"),
	&"back_edge": Color("#ffffff"),
	&"table": Color("#243242"),
	&"table_top": Color("#2f4258"),
	&"slot": Color("#ffffff9e"),
	&"slot_fill": Color("#ffffff0d"),
}

const MODERN_HIGH: Dictionary[StringName, Color] = {
	&"face": Color("#ffffff"),
	&"face_edge": Color("#3d4753"),
	&"red": Color("#a81b25"),
	&"black": Color("#0d141b"),
	&"club_four": Color("#135f33"),
	&"diamond_four": Color("#17449a"),
	&"accent": Color("#e0623f"),
	&"crown": Color("#d98c14"),
	&"back": Color("#b0432c"),
	&"back_pattern": Color("#8a321f"),
	&"back_edge": Color("#ffffff"),
	&"table": Color("#1a2532"),
	&"table_top": Color("#1f2c3b"),
	&"slot": Color("#ffffff"),
	&"slot_fill": Color("#ffffff14"),
}

## The unlockable tables (t2 to t5) and backs (b2 to b5), the same in every
## style. Each table has a light and a dark tone; the light one is where it is
## brightest, and stays dark enough for every style's faces at 4.5:1.
const SHARED: Dictionary[StringName, Color] = {
	&"t2_light": Color("#1d5e45"),  # Pine felt
	&"t2_dark": Color("#0c2e21"),
	&"t3_light": Color("#21426a"),  # Harbor blue
	&"t3_dark": Color("#0d1d31"),
	&"t3_line": Color("#ffffff0a"),
	&"t4_light": Color("#57284f"),  # Plum velvet
	&"t4_dark": Color("#240c21"),
	&"t5_light": Color("#3b3d40"),  # Charcoal
	&"t5_dark": Color("#1b1c1e"),
	&"t5_fleck": Color("#ffffff0f"),
	&"rim": Color("#f7f3ea"),  # every unlockable back's border
	&"rim_edge": Color("#7f786b"),
	&"b2_field": Color("#24432f"),  # Tartan
	&"b2_band": Color("#1c2e4d"),
	&"b2_line": Color("#d9b45a"),
	&"b3_field": Color("#1f4f7a"),  # Blue waves
	&"b3_wave": Color("#cfe0ee"),
	&"b4_field": Color("#5a1f26"),  # Golden leaves
	&"b4_leaf": Color("#d9a441"),
	&"b5_field": Color("#1a1f45"),  # Night sky
	&"b5_star": Color("#f3e6b0"),
}

const SHARED_HIGH: Dictionary[StringName, Color] = {
	&"t2_light": Color("#164d38"),
	&"t2_dark": Color("#0a271c"),
	&"t3_light": Color("#19355a"),
	&"t3_dark": Color("#0b192a"),
	&"t3_line": Color("#ffffff00"),
	&"t4_light": Color("#47203f"),
	&"t4_dark": Color("#1f0a1c"),
	&"t5_light": Color("#2e3033"),
	&"t5_dark": Color("#18191b"),
	&"t5_fleck": Color("#ffffff00"),
	&"rim": Color("#ffffff"),
	&"rim_edge": Color("#4a453c"),
	&"b2_field": Color("#1b3524"),
	&"b2_band": Color("#14223b"),
	&"b2_line": Color("#ecc76a"),
	&"b3_field": Color("#173f63"),
	&"b3_wave": Color("#e6f0f8"),
	&"b4_field": Color("#4a171d"),
	&"b4_leaf": Color("#ebb850"),
	&"b5_field": Color("#13173a"),
	&"b5_star": Color("#fff3c4"),
}


## A color token of a style, or of the unlockable tables and backs (any
## style). An unknown style or token is a programming error.
static func color(style: StringName, high_contrast: bool, token: StringName) -> Color:
	var table: Dictionary[StringName, Color] = _style_tokens(style, high_contrast)
	if table.has(token):
		return table[token]
	var shared: Dictionary[StringName, Color] = SHARED_HIGH if high_contrast else SHARED
	if shared.has(token):
		return shared[token]
	push_error("Palette: unknown token %s" % token)
	return Color.MAGENTA


## The tokens of one style. An unknown style is a programming error and gets
## Lamplight's.
static func _style_tokens(style: StringName, high_contrast: bool) -> Dictionary[StringName, Color]:
	match style:
		&"lamplight":
			return LAMPLIGHT_HIGH if high_contrast else LAMPLIGHT
		&"classic":
			return CLASSIC_HIGH if high_contrast else CLASSIC
		&"modern":
			return MODERN_HIGH if high_contrast else MODERN
	push_error("Palette: unknown style %s" % style)
	return LAMPLIGHT_HIGH if high_contrast else LAMPLIGHT
