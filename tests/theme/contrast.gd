# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## The contrast checks of ARCH 10.1 and RULES 15.3, with the WCAG 2 formula:
## text at 4.5:1, graphics at 3:1, each with High contrast off and on.
## Used by contrast_check.gd (the script, exit 1 on a failure) and by
## test_contrast.gd. Only Lamplight is drawn so far, so only Lamplight is
## checked; the other styles and the unlockable tables and backs join here
## when they are drawn.

const TEXT: float = 4.5
const GRAPHIC: float = 3.0
const STYLES: Array[StringName] = [&"lamplight"]


## Every check: {"name": String, "ratio": float, "need": float}.
static func checks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for style: StringName in STYLES:
		for high: bool in [false, true]:
			var tag: String = "%s, high contrast %s: " % [style, "on" if high else "off"]
			var c: Callable = func(token: StringName) -> Color: return Palette.color(style, high, token)
			var face: Color = c.call(&"face")
			# The table at its lightest (under the lamp) and its darkest (a dark
			# plank at the shaded edge).
			var light: Color = _over(c.call(&"lamp"), c.call(&"wood"))
			var dark: Color = _over(c.call(&"lamp_edge"), c.call(&"wood_dark"))
			# The index and the pips.
			for token: StringName in [&"red", &"black", &"club_four", &"diamond_four"]:
				out.append(_check(tag + "%s index on the face" % token, c.call(token), face, TEXT))
			# Cards on the table, and fanned cards apart.
			out.append(_check(tag + "face on the lit table", face, light, GRAPHIC))
			out.append(_check(tag + "face on the dark table", face, dark, GRAPHIC))
			out.append(_check(tag + "card edge on a face", c.call(&"face_edge"), face, GRAPHIC))
			out.append(_check(tag + "face on a card back", face, c.call(&"back"), GRAPHIC))
			# The back reads as a back on its table.
			out.append(_check(tag + "back's border on the lit table", c.call(&"back_edge"), light, GRAPHIC))
			out.append(_check(tag + "back's border on the dark table", c.call(&"back_edge"), dark, GRAPHIC))
			out.append(_check(tag + "back's field on its border", c.call(&"back"), c.call(&"back_edge"), GRAPHIC))
			out.append(_check(tag + "back's gold on its field", c.call(&"back_gold"), c.call(&"back"), GRAPHIC))
			# Empty pile marks on the table.
			var slot_light: Color = _over(c.call(&"slot"), _over(c.call(&"slot_fill"), light))
			var slot_dark: Color = _over(c.call(&"slot"), _over(c.call(&"slot_fill"), dark))
			out.append(_check(tag + "pile mark on the lit table", slot_light, _over(c.call(&"slot_fill"), light), GRAPHIC))
			out.append(_check(tag + "pile mark on the dark table", slot_dark, _over(c.call(&"slot_fill"), dark), GRAPHIC))
	return out


## The checks that fail.
static func failures() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for check: Dictionary in checks():
		if float(check["ratio"]) < float(check["need"]):
			out.append(check)
	return out


static func ratio(a: Color, b: Color) -> float:
	var la: float = _luminance(a)
	var lb: float = _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func _check(name: String, a: Color, b: Color, need: float) -> Dictionary:
	return {"name": name, "ratio": ratio(a, b), "need": need}


## top drawn over bottom with top's alpha, as the canvas blends.
static func _over(top: Color, bottom: Color) -> Color:
	return Color(lerpf(bottom.r, top.r, top.a), lerpf(bottom.g, top.g, top.a), lerpf(bottom.b, top.b, top.a), 1.0)


static func _luminance(c: Color) -> float:
	var lin: Color = c.srgb_to_linear()
	return 0.2126 * lin.r + 0.7152 * lin.g + 0.0722 * lin.b
