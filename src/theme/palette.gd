# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Palette extends RefCounted
## The color tokens of play, per style, with High contrast off and on
## (ARCH 10.1). The tokens are listed in docs/art/.
##
## Round 1 of phase 5: only Lamplight has its own colors. Classic table and
## Modern clean use Lamplight's until their rounds.

const LAMPLIGHT: Dictionary[StringName, Color] = {
	# Card faces and the index.
	&"face": Color("#fbf3e1"),
	&"face_edge": Color("#c9b48b"),
	&"red": Color("#a62b24"),  # hearts, and diamonds without four-color
	&"black": Color("#2b231e"),  # spades, and clubs without four-color
	&"club_four": Color("#2e6b34"),  # clubs with four-color suits
	&"diamond_four": Color("#2a5596"),  # diamonds with four-color suits
	&"court_frame": Color("#f1e1bd"),
	&"gold": Color("#c9a35b"),
	# The card back.
	&"back": Color("#2f4a3b"),
	&"back_gold": Color("#c9a35b"),
	&"back_edge": Color("#f6ecd6"),
	&"back_sun": Color("#f2c46d"),
	# The table: wood under a lamp.
	&"wood": Color("#6a4329"),
	&"wood_dark": Color("#4b2d1a"),
	&"grain": Color("#3a2213"),
	&"seam": Color("#1f0f058c"),
	&"lamp": Color("#ffd1854d"),
	&"lamp_edge": Color("#0d05008c"),
	# Empty pile marks.
	&"slot": Color("#f9ebcc59"),
	&"slot_fill": Color("#1a0d0038"),
}

## High contrast: a brighter face, darker inks, a firm card edge, a darker and
## flatter table and firmer pile marks.
const LAMPLIGHT_HIGH: Dictionary[StringName, Color] = {
	&"face": Color("#fffdf7"),
	&"face_edge": Color("#4a3824"),
	&"red": Color("#8e1f19"),
	&"black": Color("#15100c"),
	&"club_four": Color("#1f5525"),
	&"diamond_four": Color("#1d4580"),
	&"court_frame": Color("#f6e8c8"),
	&"gold": Color("#9c7a35"),
	&"back": Color("#22382c"),
	&"back_gold": Color("#e0bd72"),
	&"back_edge": Color("#fffaf0"),
	&"back_sun": Color("#ffd27a"),
	&"wood": Color("#4a2e1b"),
	&"wood_dark": Color("#3b2414"),
	&"grain": Color("#2a180c"),
	&"seam": Color("#140902a6"),
	&"lamp": Color("#ffd18526"),
	&"lamp_edge": Color("#0d0500a6"),
	&"slot": Color("#fff2d6b3"),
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
