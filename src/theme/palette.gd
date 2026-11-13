# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Palette extends RefCounted
## The color tokens of play, per style, with High contrast off and on
## (ARCH 10.1). The tokens are listed in docs/art/LAMPLIGHT.md.
##
## Only Lamplight has its own colors so far. Classic table and Modern clean
## use Lamplight's until their round.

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


## A color token of a style. An unknown style or token is a programming error.
static func color(style: StringName, high_contrast: bool, token: StringName) -> Color:
	if not CardLook.STYLES.has(style):
		push_error("Palette: unknown style %s" % style)
	var table: Dictionary[StringName, Color] = LAMPLIGHT_HIGH if high_contrast else LAMPLIGHT
	if not table.has(token):
		push_error("Palette: unknown token %s" % token)
		return Color.MAGENTA
	return table[token]
