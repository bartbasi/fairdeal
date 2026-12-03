# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## The contrast checks of ARCH 10.1 and RULES 15.3, with the WCAG 2 formula,
## each with High contrast off and on:
## - every style's index colors on its face, at 4.5:1;
## - every style's card edge on its face (a face on a face), its faces and pile
##   marks on its own table, and its own back on its own table, at 3:1;
## - a back on a back: every back's rim against its own field, at 3:1;
## - a face lying on a back: every style's face on every back's field, at 3:1;
## - each unlocked table against every style's faces at 4.5:1, and every
##   style's pile marks on it at 3:1;
## - each style's own back on every unlocked table, and each unlocked back on
##   every style's own table and every unlocked table, at 3:1.
## - the UI's text on every table (each style's own and the four unlocked):
##   the HUD's text, its button labels at rest, pressed and disabled, a
##   message on its backing and the quiet button, at 4.5:1;
## - the shared UI theme's own pairs on paper: text, captions, every button
##   state, the chosen choice and the quiet button at 4.5:1, and outlines and
##   the focus ring at 3:1;
## - the brand art on paper (ARCH 10.1.1): the wordmark at 4.5:1, the edge of
##   the mark's cards and every style's card edge at 3:1.
## A table is checked at its lightest and its darkest tone. Every color comes
## from Palette and UiTheme.
## Used by contrast_check.gd (the script, exit 1 on a failure) and by
## test_contrast.gd.

const TEXT: float = 4.5
const GRAPHIC: float = 3.0
const STYLES: Array[StringName] = [&"lamplight", &"classic", &"modern"]
const UNLOCKED_TABLES: Array[StringName] = [&"table_2", &"table_3", &"table_4", &"table_5"]
const UNLOCKED_BACKS: Array[StringName] = [&"back_2", &"back_3", &"back_4", &"back_5"]


## Every check: {"name": String, "ratio": float, "need": float}.
static func checks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for high: bool in [false, true]:
		var hc: String = "high contrast %s" % ("on" if high else "off")
		# Every table that can be on screen, as [name, lightest, darkest].
		var tables: Array = []
		for style: StringName in STYLES:
			tables.append(["%s's own table" % style] + _own_table(style, high))
		for id: StringName in UNLOCKED_TABLES:
			tables.append([String(id)] + _unlocked_table(id, high))
		for style: StringName in STYLES:
			var tag: String = "%s, %s: " % [style, hc]
			var face: Color = Palette.color(style, high, &"face")
			for token: StringName in [&"red", &"black", &"club_four", &"diamond_four"]:
				out.append(_check(tag + "%s index on the face" % token, Palette.color(style, high, token), face, TEXT))
			out.append(_check(tag + "card edge on a face", Palette.color(style, high, &"face_edge"), face, GRAPHIC))
			var own: Array = _own_table(style, high)
			var slot: Color = Palette.color(style, high, &"slot")
			var slot_fill: Color = Palette.color(style, high, &"slot_fill")
			for k: int in 2:
				var tone: String = ["lightest", "darkest"][k]
				var ground: Color = own[k]
				out.append(_check(tag + "face on its own table, %s" % tone, face, ground, GRAPHIC))
				out.append(_check(tag + "pile mark on its own table, %s" % tone, _over(slot, _over(slot_fill, ground)), _over(slot_fill, ground), GRAPHIC))
				out.append(_check(tag + "own back's rim on its own table, %s" % tone, Palette.color(style, high, &"back_edge"), ground, GRAPHIC))
			for id: StringName in UNLOCKED_TABLES:
				var t: Array = _unlocked_table(id, high)
				for k: int in 2:
					var tone: String = ["lightest", "darkest"][k]
					var ground: Color = t[k]
					out.append(_check(tag + "face on %s, %s" % [id, tone], face, ground, TEXT))
					out.append(_check(tag + "pile mark on %s, %s" % [id, tone], _over(slot, _over(slot_fill, ground)), _over(slot_fill, ground), GRAPHIC))
					out.append(_check(tag + "own back's rim on %s, %s" % [id, tone], Palette.color(style, high, &"back_edge"), ground, GRAPHIC))
			# A back on a back, and a face lying on a back.
			out.append(_check(tag + "own back on a back: rim on field", Palette.color(style, high, &"back_edge"), Palette.color(style, high, &"back"), GRAPHIC))
			for back_style: StringName in STYLES:
				out.append(_check(tag + "face on %s's own back" % back_style, face, Palette.color(back_style, high, &"back"), GRAPHIC))
			for id: StringName in UNLOCKED_BACKS:
				out.append(_check(tag + "face on %s" % id, face, _back_field(id, high), GRAPHIC))
		for id: StringName in UNLOCKED_BACKS:
			var tag: String = "%s, %s: " % [id, hc]
			var rim: Color = Palette.color(&"lamplight", high, &"rim")
			out.append(_check(tag + "back on a back: rim on field", rim, _back_field(id, high), GRAPHIC))
			for t: Array in tables:
				for k: int in 2:
					out.append(_check(tag + "rim on %s, %s" % [t[0], ["lightest", "darkest"][k]], rim, t[k + 1], GRAPHIC))
		out.append_array(_ui_checks(high, tables))
		out.append_array(_brand_checks(high))
	return out


## The brand art's pairs (ARCH 10.1.1), for one High contrast setting: the
## wordmark's letters on paper and on a panel at 4.5:1; the edge of the mark's
## cards (Lamplight's, in every style) on paper and on a panel at 3:1; and
## every style's card edge on paper at 3:1, for the front door's illustration
## and the Settings previews. 7 checks.
static func _brand_checks(high: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var tag: String = "Brand, high contrast %s: " % ("on" if high else "off")
	var paper: Color = UiTheme.color(high, &"paper")
	var panel: Color = UiTheme.color(high, &"panel")
	var ink: Color = UiTheme.color(high, &"ink")
	out.append(_check(tag + "wordmark on paper", ink, paper, TEXT))
	out.append(_check(tag + "wordmark on a panel", ink, panel, TEXT))
	var mark_edge: Color = Palette.color(&"lamplight", high, &"face_edge")
	out.append(_check(tag + "the mark's card edge on paper", mark_edge, paper, GRAPHIC))
	out.append(_check(tag + "the mark's card edge on a panel", mark_edge, panel, GRAPHIC))
	for style: StringName in STYLES:
		out.append(_check(tag + "%s card edge on paper" % style, Palette.color(style, high, &"face_edge"), paper, GRAPHIC))
	return out


## The UI's text on every table, and the UI theme's own pairs, for one High
## contrast setting. tables is [name, lightest, darkest] per table.
static func _ui_checks(high: bool, tables: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var u: Callable = func(token: StringName) -> Color: return UiTheme.color(high, token)
	var tag: String = "UI, high contrast %s: " % ("on" if high else "off")
	var hud: Color = u.call(&"hud_text")
	for t: Array in tables:
		for k: int in 2:
			var on: String = " on %s, %s" % [t[0], ["lightest", "darkest"][k]]
			var ground: Color = t[k + 1]
			out.append(_check(tag + "HUD text" + on, hud, ground, TEXT))
			out.append(_check(tag + "HUD button label" + on, hud, _over(u.call(&"hud_face"), ground), TEXT))
			out.append(_check(tag + "HUD button label, pressed" + on, hud, _over(u.call(&"hud_face_down"), ground), TEXT))
			out.append(_check(tag + "HUD button label, disabled" + on, u.call(&"hud_text_off"), _over(u.call(&"hud_face"), ground), TEXT))
			out.append(_check(tag + "HUD message on its backing" + on, hud, _over(u.call(&"hud_message"), ground), TEXT))
			out.append(_check(tag + "HUD quiet button, pressed" + on, hud, _over(u.call(&"hud_quiet_down"), ground), TEXT))
	var paper: Color = u.call(&"paper")
	var panel: Color = u.call(&"panel")
	var ink: Color = u.call(&"ink")
	var muted: Color = u.call(&"ink_muted")
	out.append(_check(tag + "text on paper", ink, paper, TEXT))
	out.append(_check(tag + "text on a panel", ink, panel, TEXT))
	out.append(_check(tag + "caption on paper", muted, paper, TEXT))
	out.append(_check(tag + "caption on a panel", muted, panel, TEXT))
	out.append(_check(tag + "button label, pressed", ink, u.call(&"panel_down"), TEXT))
	out.append(_check(tag + "button label, disabled", u.call(&"off_text"), u.call(&"off_face"), TEXT))
	out.append(_check(tag + "primary button label", u.call(&"accent_text"), u.call(&"accent"), TEXT))
	out.append(_check(tag + "primary button label, pressed", u.call(&"accent_text"), u.call(&"accent_down"), TEXT))
	out.append(_check(tag + "chosen choice label", u.call(&"chosen_text"), u.call(&"chosen"), TEXT))
	out.append(_check(tag + "quiet button, pressed, on paper", ink, _over(u.call(&"quiet_down"), paper), TEXT))
	out.append(_check(tag + "quiet button, pressed, on a panel", ink, _over(u.call(&"quiet_down"), panel), TEXT))
	out.append(_check(tag + "selected text in the field", ink, _over(u.call(&"selection"), panel), TEXT))
	out.append(_check(tag + "outline on paper", u.call(&"line"), paper, GRAPHIC))
	out.append(_check(tag + "outline on a panel", u.call(&"line"), panel, GRAPHIC))
	out.append(_check(tag + "focus ring on paper", u.call(&"focus"), paper, GRAPHIC))
	out.append(_check(tag + "focus ring on a panel", u.call(&"focus"), panel, GRAPHIC))
	out.append(_check(tag + "chosen choice face on a panel", u.call(&"chosen"), panel, GRAPHIC))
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


## A style's own table at its lightest and darkest, as drawn.
static func _own_table(style: StringName, high: bool) -> Array:
	var c: Callable = func(token: StringName) -> Color: return Palette.color(style, high, token)
	match style:
		&"classic":
			return [_over(c.call(&"fleck"), c.call(&"felt")), c.call(&"felt_edge")]
		&"modern":
			return [c.call(&"table_top"), c.call(&"table")]
	# Lamplight: a light plank under the lamp, a dark plank in the shaded edge.
	return [_over(c.call(&"lamp"), c.call(&"wood")), _over(c.call(&"lamp_edge"), c.call(&"wood_dark"))]


## An unlocked table at its lightest and darkest, as drawn.
static func _unlocked_table(id: StringName, high: bool) -> Array:
	var c: Callable = func(token: StringName) -> Color: return Palette.color(&"lamplight", high, token)
	var key: String = "t%s" % String(id).trim_prefix("table_")
	var light: Color = c.call(StringName(key + "_light"))
	match id:
		&"table_2":
			light = _over(Color(1, 1, 1, 0.025), light)
		&"table_3":
			light = _over(c.call(&"t3_line"), light)
		&"table_5":
			light = _over(c.call(&"t5_fleck"), _over(Color(light, 0.1), light))
	return [light, c.call(StringName(key + "_dark"))]


static func _back_field(id: StringName, high: bool) -> Color:
	return Palette.color(&"lamplight", high, StringName("b%s_field" % String(id).trim_prefix("back_")))


static func _check(name: String, a: Color, b: Color, need: float) -> Dictionary:
	return {"name": name, "ratio": ratio(a, b), "need": need}


## top drawn over bottom with top's alpha, as the canvas blends.
static func _over(top: Color, bottom: Color) -> Color:
	return Color(lerpf(bottom.r, top.r, top.a), lerpf(bottom.g, top.g, top.a), lerpf(bottom.b, top.b, top.a), 1.0)


static func _luminance(c: Color) -> float:
	var lin: Color = c.srgb_to_linear()
	return 0.2126 * lin.r + 0.7152 * lin.g + 0.0722 * lin.b
