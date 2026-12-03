# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name UiTheme extends RefCounted
## The one shared look of every screen and the HUD, in every card style
## (ARCH 10.1). The card style changes the table under the HUD, never the HUD
## or the screens. Everything is made in code: flat style boxes and Outfit, no
## image files and no icons.
##
## Two grounds:
## - Screens, panels and dialogs are warm paper with dark ink. Text there never
##   depends on the table.
## - The HUD sits on the table: light text, and buttons with a dark face, so
##   the text reads on every table of every style (tests/theme/contrast.gd
##   checks each one at its lightest and darkest tone).
##
## Sizes are in lpx (ARCH 8.3). Every button on paper is at least MIN_TOUCH
## tall from the theme alone, for one line of text. HUD buttons hold two lines
## in MIN_TOUCH, and the play screen gives them their size. Screens set theme_type_variation only
## from the constants below (docs/art/UI.md lists what each is for).
##
## Color is never the only signal. A disabled button loses its outline, a
## chosen choice button is filled and has a thicker outline, and a pressed
## button changes its face. Hover looks like rest, so a tap on a touch screen
## never leaves a button looking stuck.

const OUTFIT: FontFile = preload("res://src/theme/fonts/Outfit[wght].ttf")

## 48 dp on the Fold5: equal to Layout.MIN_TOUCH (tests/theme/ checks).
const MIN_TOUCH: float = 160.0

## Font sizes in lpx. On the cover 3.14 lpx is 1 dp, so the body is 15 dp.
const SIZE_BODY: int = 48
const SIZE_CAPTION: int = 40
const SIZE_BUTTON: int = 48
const SIZE_PRIMARY: int = 58
const SIZE_HEADING: int = 56
const SIZE_TITLE: int = 76
const SIZE_HUD: int = 38
const SIZE_HUD_BUTTON: int = 34

## Outfit weights.
const WEIGHT_BODY: int = 500
const WEIGHT_STRONG: int = 600
const WEIGHT_BOLD: int = 650
const WEIGHT_QUIET: int = 400

# Theme type variations. Each is a variation of the Godot type in its comment.
## Button: Undo, Hint, Can I still win?, the menu, on the table.
const HUD_BUTTON: StringName = &"HudButton"
## Button: Buy me a coffee in the play screen's spare room, on the table.
const HUD_QUIET_BUTTON: StringName = &"HudQuietButton"
## Label: deal number, score, runs, timer, on the table.
const HUD_LABEL: StringName = &"HudLabel"
## Label: a message line on the table (a refusal, "No moves left"), on a dark backing.
const HUD_MESSAGE: StringName = &"HudMessage"
## Button: the one main action of a screen or dialog (Play, a confirm).
const PRIMARY_BUTTON: StringName = &"PrimaryButton"
## Button: Buy me a coffee on paper (front door, About, the Pause row).
const QUIET_BUTTON: StringName = &"QuietButton"
## Button with toggle_mode: one choice of a Settings row (On, Off, Normal, Large, a style, a table, a back).
const CHOICE_BUTTON: StringName = &"ChoiceButton"
## PanelContainer: a card on a screen (Continue, Daily Deal, a game, an About section).
const CARD: StringName = &"Card"
## PanelContainer: a modal panel (Pause, a confirm, the deal number, the end screen).
const DIALOG: StringName = &"Dialog"
## Panel: the paper ground of a full screen.
const SCREEN: StringName = &"Screen"
## Panel: the dim layer behind a modal panel.
const SCRIM: StringName = &"Scrim"
## Label: a screen or dialog title.
const TITLE: StringName = &"Title"
## Label: a section heading.
const HEADING: StringName = &"Heading"
## Label: small secondary text on paper ("Not played yet", "3 more wins").
const CAPTION: StringName = &"Caption"

## Every variation, with its base type.
const VARIATIONS: Dictionary[StringName, StringName] = {
	HUD_BUTTON: &"Button", HUD_QUIET_BUTTON: &"Button", HUD_LABEL: &"Label", HUD_MESSAGE: &"Label",
	PRIMARY_BUTTON: &"Button", QUIET_BUTTON: &"Button", CHOICE_BUTTON: &"Button",
	CARD: &"PanelContainer", DIALOG: &"PanelContainer", SCREEN: &"Panel", SCRIM: &"Panel",
	TITLE: &"Label", HEADING: &"Label", CAPTION: &"Label",
}

## The UI's color tokens, High contrast off. Listed in docs/art/UI.md.
const COLORS: Dictionary[StringName, Color] = {
	# Paper: screens, cards, dialogs, fields.
	&"paper": Color("#f4ede0"),  # a screen's ground
	&"panel": Color("#fffaf1"),  # cards, dialogs, fields, secondary buttons
	&"panel_down": Color("#ece0cc"),  # a pressed secondary button
	&"ink": Color("#2b231e"),  # text
	&"ink_muted": Color("#5f5347"),  # captions, the quiet button
	&"line": Color("#8a7862"),  # outlines of buttons, cards and fields
	&"accent": Color("#9b3a22"),  # the primary button
	&"accent_down": Color("#7a2c18"),
	&"accent_text": Color("#fffaf1"),
	&"off_face": Color("#e6ddcd"),  # a disabled button
	&"off_text": Color("#63574b"),
	&"chosen": Color("#2b231e"),  # a chosen choice button
	&"chosen_text": Color("#fffaf1"),
	&"focus": Color("#9b3a22"),  # the keyboard focus ring
	&"quiet_down": Color("#2b231e14"),  # the light fill behind a pressed quiet button
	&"selection": Color("#9b3a2240"),
	&"scrim": Color("#1a120ca0"),
	# The HUD, on the table.
	&"hud_text": Color("#fffaf0"),
	&"hud_text_off": Color("#cbbca4"),
	&"hud_face": Color("#140d08b8"),
	&"hud_face_down": Color("#3b2a1de0"),
	&"hud_edge": Color("#fff3dc66"),
	&"hud_message": Color("#140d08e6"),
	&"hud_quiet_down": Color("#0000004d"),
	&"hud_shadow": Color("#00000080"),
}

## High contrast: brighter paper, darker ink and outlines, more solid HUD faces.
const COLORS_HIGH: Dictionary[StringName, Color] = {
	&"paper": Color("#fffdf8"),
	&"panel": Color("#ffffff"),
	&"panel_down": Color("#e8dece"),
	&"ink": Color("#120d09"),
	&"ink_muted": Color("#2e251e"),
	&"line": Color("#3b3128"),
	&"accent": Color("#7f2a14"),
	&"accent_down": Color("#5e1e0d"),
	&"accent_text": Color("#ffffff"),
	&"off_face": Color("#e4dccd"),
	&"off_text": Color("#3e342b"),
	&"chosen": Color("#120d09"),
	&"chosen_text": Color("#ffffff"),
	&"focus": Color("#7f2a14"),
	&"quiet_down": Color("#120d091f"),
	&"selection": Color("#7f2a1452"),
	&"scrim": Color("#000000b8"),
	&"hud_text": Color("#ffffff"),
	&"hud_text_off": Color("#e3d8c6"),
	&"hud_face": Color("#0d0805e6"),
	&"hud_face_down": Color("#2e2016f2"),
	&"hud_edge": Color("#ffffffd9"),
	&"hud_message": Color("#0d0805f2"),
	&"hud_quiet_down": Color("#00000066"),
	&"hud_shadow": Color("#000000b3"),
}

# Corner rounding and outlines, in lpx.
const _RADIUS_BUTTON: int = 24
const _RADIUS_CARD: int = 28
const _RADIUS_DIALOG: int = 36
const _PAD_BUTTON: float = 40.0  # side padding of a paper button
const _PAD_HUD: float = 10.0  # side padding of a HUD button: the HUD row is 160 lpx a button


## A UI color token. An unknown token is a programming error.
static func color(high_contrast: bool, token: StringName) -> Color:
	var tokens: Dictionary[StringName, Color] = COLORS_HIGH if high_contrast else COLORS
	if tokens.has(token):
		return tokens[token]
	push_error("UiTheme: unknown token %s" % token)
	return Color.MAGENTA


## Every screen's Theme, the HUD included: one shared look, Outfit throughout.
static func build(high_contrast: bool) -> Theme:
	var high: bool = high_contrast
	var c: Callable = func(token: StringName) -> Color: return color(high, token)
	var line: int = 4 if high else 3
	var body: FontVariation = _font(WEIGHT_STRONG if high else WEIGHT_BODY)
	var strong: FontVariation = _font(WEIGHT_BOLD if high else WEIGHT_STRONG)
	var bold: FontVariation = _font(700 if high else WEIGHT_BOLD)
	var quiet: FontVariation = _font(WEIGHT_STRONG if high else WEIGHT_QUIET)
	var theme: Theme = Theme.new()
	theme.default_font = body
	theme.default_font_size = SIZE_BODY
	for name: StringName in VARIATIONS:
		theme.set_type_variation(name, VARIATIONS[name])

	# Labels.
	_label(theme, &"Label", c.call(&"ink"), body, SIZE_BODY)
	theme.set_constant(&"line_spacing", &"Label", 6)
	_label(theme, TITLE, c.call(&"ink"), bold, SIZE_TITLE)
	_label(theme, HEADING, c.call(&"ink"), bold, SIZE_HEADING)
	_label(theme, CAPTION, c.call(&"ink_muted"), body, SIZE_CAPTION)
	_label(theme, HUD_LABEL, c.call(&"hud_text"), strong, SIZE_HUD)
	theme.set_color(&"font_shadow_color", HUD_LABEL, c.call(&"hud_shadow"))
	theme.set_constant(&"shadow_offset_x", HUD_LABEL, 0)
	theme.set_constant(&"shadow_offset_y", HUD_LABEL, 2)
	theme.set_constant(&"shadow_outline_size", HUD_LABEL, 4)
	_label(theme, HUD_MESSAGE, c.call(&"hud_text"), strong, SIZE_HUD)
	theme.set_stylebox(&"normal", HUD_MESSAGE, _box(c.call(&"hud_message"), Color(0, 0, 0, 0), 0, _RADIUS_BUTTON, Vector2(28.0, 16.0)))

	# Buttons on paper.
	var pad: float = _pad_for(body, SIZE_BUTTON)
	var rest: StyleBoxFlat = _box(c.call(&"panel"), c.call(&"line"), line, _RADIUS_BUTTON, Vector2(_PAD_BUTTON, pad))
	var down: StyleBoxFlat = _box(c.call(&"panel_down"), c.call(&"line"), line, _RADIUS_BUTTON, Vector2(_PAD_BUTTON, pad))
	var off: StyleBoxFlat = _box(c.call(&"off_face"), Color(0, 0, 0, 0), 0, _RADIUS_BUTTON, Vector2(_PAD_BUTTON, pad))
	_button(theme, &"Button", rest, down, off, c.call(&"ink"), c.call(&"ink"), c.call(&"off_text"), body, SIZE_BUTTON)
	_focus(theme, &"Button", c.call(&"focus"))

	pad = _pad_for(strong, SIZE_PRIMARY)
	rest = _box(c.call(&"accent"), c.call(&"accent_down"), line, _RADIUS_BUTTON, Vector2(_PAD_BUTTON * 1.5, pad))
	down = _box(c.call(&"accent_down"), c.call(&"accent_down"), line, _RADIUS_BUTTON, Vector2(_PAD_BUTTON * 1.5, pad))
	off = _box(c.call(&"off_face"), Color(0, 0, 0, 0), 0, _RADIUS_BUTTON, Vector2(_PAD_BUTTON * 1.5, pad))
	_button(theme, PRIMARY_BUTTON, rest, down, off, c.call(&"accent_text"), c.call(&"accent_text"), c.call(&"off_text"), strong, SIZE_PRIMARY)
	_focus(theme, PRIMARY_BUTTON, c.call(&"focus"))

	# A choice: an outline at rest, filled with a thicker outline when chosen.
	# Pressed is the chosen state of a toggle button.
	pad = _pad_for(body, SIZE_BUTTON)
	rest = _box(c.call(&"panel"), c.call(&"line"), line, _RADIUS_BUTTON, Vector2(_PAD_BUTTON * 0.75, pad))
	down = _box(c.call(&"chosen"), c.call(&"chosen"), line * 2, _RADIUS_BUTTON, Vector2(_PAD_BUTTON * 0.75, pad))
	off = _box(c.call(&"off_face"), Color(0, 0, 0, 0), 0, _RADIUS_BUTTON, Vector2(_PAD_BUTTON * 0.75, pad))
	_button(theme, CHOICE_BUTTON, rest, down, off, c.call(&"ink"), c.call(&"chosen_text"), c.call(&"off_text"), body, SIZE_BUTTON)
	_focus(theme, CHOICE_BUTTON, c.call(&"focus"))

	# The quiet button (Buy me a coffee): no face and no outline at rest, a
	# muted label, a light fill when pressed. Never disabled.
	pad = _pad_for(quiet, SIZE_BODY)
	rest = _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, _RADIUS_BUTTON, Vector2(_PAD_BUTTON * 0.5, pad))
	down = _box(c.call(&"quiet_down"), Color(0, 0, 0, 0), 0, _RADIUS_BUTTON, Vector2(_PAD_BUTTON * 0.5, pad))
	_button(theme, QUIET_BUTTON, rest, down, rest, c.call(&"ink_muted"), c.call(&"ink"), c.call(&"ink_muted"), quiet, SIZE_BODY)
	_focus(theme, QUIET_BUTTON, c.call(&"focus"))

	# HUD buttons, on the table: a dark face with a light outline. Padded so
	# two lines of label ("Can I still win?") fill MIN_TOUCH exactly: the play
	# screen sizes every HUD button from its HUD rect, at least MIN_TOUCH both
	# ways (custom_minimum_size), so one line is not taller than the row.
	pad = _pad_for(strong, SIZE_HUD_BUTTON, 2)
	rest = _box(c.call(&"hud_face"), c.call(&"hud_edge"), line - 1, _RADIUS_BUTTON, Vector2(_PAD_HUD, pad))
	down = _box(c.call(&"hud_face_down"), c.call(&"hud_edge"), line - 1, _RADIUS_BUTTON, Vector2(_PAD_HUD, pad))
	off = _box(c.call(&"hud_face"), Color(0, 0, 0, 0), 0, _RADIUS_BUTTON, Vector2(_PAD_HUD, pad))
	_button(theme, HUD_BUTTON, rest, down, off, c.call(&"hud_text"), c.call(&"hud_text"), c.call(&"hud_text_off"), strong, SIZE_HUD_BUTTON)
	_focus(theme, HUD_BUTTON, c.call(&"hud_text"))

	# The quiet button on the table. Its label stays light to read on every
	# table; it is quiet by weight, size and the missing face. Two lines fit
	# in MIN_TOUCH, for the stacked "Buy me / a coffee" in a narrow spare room.
	pad = _pad_for(quiet, SIZE_HUD_BUTTON, 2)
	rest = _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, _RADIUS_BUTTON, Vector2(_PAD_HUD * 2.0, pad))
	down = _box(c.call(&"hud_quiet_down"), Color(0, 0, 0, 0), 0, _RADIUS_BUTTON, Vector2(_PAD_HUD * 2.0, pad))
	_button(theme, HUD_QUIET_BUTTON, rest, down, rest, c.call(&"hud_text"), c.call(&"hud_text"), c.call(&"hud_text"), quiet, SIZE_HUD_BUTTON)
	_focus(theme, HUD_QUIET_BUTTON, c.call(&"hud_text"))

	# Panels.
	var empty: StyleBoxEmpty = StyleBoxEmpty.new()
	theme.set_stylebox(&"panel", &"Panel", empty)
	theme.set_stylebox(&"panel", &"PanelContainer", empty)
	theme.set_stylebox(&"panel", SCREEN, _box(c.call(&"paper"), Color(0, 0, 0, 0), 0, 0, Vector2.ZERO))
	theme.set_stylebox(&"panel", SCRIM, _box(c.call(&"scrim"), Color(0, 0, 0, 0), 0, 0, Vector2.ZERO))
	theme.set_stylebox(&"panel", CARD, _box(c.call(&"panel"), c.call(&"line"), line - 1, _RADIUS_CARD, Vector2(32.0, 28.0)))
	theme.set_stylebox(&"panel", DIALOG, _box(c.call(&"panel"), c.call(&"line"), line, _RADIUS_DIALOG, Vector2(48.0, 44.0)))

	# The deal number field.
	pad = _pad_for(body, SIZE_BODY)
	theme.set_stylebox(&"normal", &"LineEdit", _box(c.call(&"panel"), c.call(&"line"), line, _RADIUS_BUTTON, Vector2(28.0, pad)))
	theme.set_stylebox(&"focus", &"LineEdit", _ring(c.call(&"focus"), line + 1))
	theme.set_stylebox(&"read_only", &"LineEdit", _box(c.call(&"off_face"), Color(0, 0, 0, 0), 0, _RADIUS_BUTTON, Vector2(28.0, pad)))
	theme.set_color(&"font_color", &"LineEdit", c.call(&"ink"))
	theme.set_color(&"font_uneditable_color", &"LineEdit", c.call(&"off_text"))
	theme.set_color(&"font_placeholder_color", &"LineEdit", c.call(&"ink_muted"))
	theme.set_color(&"font_selected_color", &"LineEdit", c.call(&"ink"))
	theme.set_color(&"selection_color", &"LineEdit", c.call(&"selection"))
	theme.set_color(&"caret_color", &"LineEdit", c.call(&"ink"))
	theme.set_constant(&"caret_width", &"LineEdit", 4)
	theme.set_font(&"font", &"LineEdit", body)
	theme.set_font_size(&"font_size", &"LineEdit", SIZE_BODY)

	# Long text: Info and the licenses.
	theme.set_color(&"default_color", &"RichTextLabel", c.call(&"ink"))
	theme.set_font(&"normal_font", &"RichTextLabel", body)
	theme.set_font(&"bold_font", &"RichTextLabel", bold)
	theme.set_font_size(&"normal_font_size", &"RichTextLabel", SIZE_BODY)
	theme.set_font_size(&"bold_font_size", &"RichTextLabel", SIZE_BODY)
	theme.set_constant(&"line_separation", &"RichTextLabel", 6)
	theme.set_stylebox(&"normal", &"RichTextLabel", empty)
	theme.set_stylebox(&"focus", &"RichTextLabel", empty)

	# Scrolling and separators.
	theme.set_stylebox(&"panel", &"ScrollContainer", empty)
	for bar: StringName in [&"VScrollBar", &"HScrollBar"]:
		var track: StyleBoxFlat = _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 6, Vector2(6.0, 6.0))
		theme.set_stylebox(&"scroll", bar, track)
		theme.set_stylebox(&"scroll_focus", bar, track)
		var grab: StyleBoxFlat = _box(c.call(&"line"), Color(0, 0, 0, 0), 0, 6, Vector2(6.0, 6.0))
		theme.set_stylebox(&"grabber", bar, grab)
		theme.set_stylebox(&"grabber_highlight", bar, grab)
		theme.set_stylebox(&"grabber_pressed", bar, _box(c.call(&"ink_muted"), Color(0, 0, 0, 0), 0, 6, Vector2(6.0, 6.0)))
	var rule: StyleBoxLine = StyleBoxLine.new()
	rule.color = c.call(&"line")
	rule.thickness = line - 1
	theme.set_stylebox(&"separator", &"HSeparator", rule)
	theme.set_constant(&"separation", &"HSeparator", 24)
	return theme


## Outfit at a weight.
static func _font(weight: int) -> FontVariation:
	var font: FontVariation = FontVariation.new()
	font.base_font = OUTFIT
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return font


## The padding above and below lines of text that makes a button MIN_TOUCH tall.
static func _pad_for(font: Font, size: int, lines: int = 1) -> float:
	return ceilf((MIN_TOUCH - font.get_height(size) * float(lines)) * 0.5) + 1.0


static func _box(fill: Color, border: Color, width: int, radius: int, padding: Vector2) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = fill
	box.draw_center = fill.a > 0.0
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.anti_aliasing = true
	box.content_margin_left = padding.x
	box.content_margin_right = padding.x
	box.content_margin_top = padding.y
	box.content_margin_bottom = padding.y
	return box


## A focus ring drawn just outside the control.
static func _ring(color_now: Color, width: int) -> StyleBoxFlat:
	var box: StyleBoxFlat = _box(Color(0, 0, 0, 0), color_now, width, _RADIUS_BUTTON + width, Vector2.ZERO)
	box.set_expand_margin_all(float(width) + 2.0)
	return box


static func _focus(theme: Theme, type: StringName, ring: Color) -> void:
	theme.set_stylebox(&"focus", type, _ring(ring, 4))


static func _label(theme: Theme, type: StringName, ink: Color, font: Font, size: int) -> void:
	theme.set_color(&"font_color", type, ink)
	theme.set_font(&"font", type, font)
	theme.set_font_size(&"font_size", type, size)


## A button's boxes and label colors. Hover looks like rest, and a pressed or
## chosen button uses down.
static func _button(theme: Theme, type: StringName, rest: StyleBoxFlat, down: StyleBoxFlat, off: StyleBoxFlat,
		ink: Color, ink_down: Color, ink_off: Color, font: Font, size: int) -> void:
	theme.set_stylebox(&"normal", type, rest)
	theme.set_stylebox(&"hover", type, rest)
	theme.set_stylebox(&"pressed", type, down)
	theme.set_stylebox(&"hover_pressed", type, down)
	theme.set_stylebox(&"disabled", type, off)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_focus_color"]:
		theme.set_color(state, type, ink)
	for state: StringName in [&"font_pressed_color", &"font_hover_pressed_color"]:
		theme.set_color(state, type, ink_down)
	theme.set_color(&"font_disabled_color", type, ink_off)
	theme.set_font(&"font", type, font)
	theme.set_font_size(&"font_size", type, size)
