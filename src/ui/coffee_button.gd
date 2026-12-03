# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name CoffeeButton extends TapButton
## Buy me a coffee (playbook section 5, CLAUDE.md 2026-11-08): the one button class used in all four
## places, the front door, About and the Pause row (on paper, QUIET_BUTTON) and the play screen's
## spare room (on the table, HUD_QUIET_BUTTON). Small and quiet: no face at rest, no outline, a
## muted label, only as wide as its content, a light fill while pressed, never disabled. Its touch
## area is still at least Layout.MIN_TOUCH. A clean tap (TapButton) hands the one fixed address to
## Links once. Opening the browser sends the app to the background, so a second tap is ignored
## until the app is back. If nothing can open it, nothing happens and no message shows. Tapping it
## never changes or pauses the game.
##
## The button draws its own label and the small cup of BrandArt (ARCH 10.1.1), the cup left of the
## label in the label's own color for the button's current state, so it follows pressed states and
## High contrast. The text is kept in `label` and left out of the Button's own text, so the room the
## cup needs is reserved and the label never covers it.

## Taps are ignored for this long after a hand-off, when no resume reaches the button first.
const LOCK_MS: int = 2000
## The cup is as tall as the label's capitals: 0.70 of the font size (docs/art/UI.md).
const CAP_HEIGHT: float = 0.70
## The gap between the cup and the label, as a share of the cup's size.
const CUP_GAP: float = 0.45
## The button has no face at rest, so it asks for half of the box's side padding: the Fold5 cover's
## narrow spare room (194 lpx wide) holds the stacked form only so.
const SIDE_SHARE: float = 0.5

## What the button says: "Buy me a coffee", or "Buy me" over "a coffee" when stacked.
var label: String = Texts.COFFEE
var stacked: bool = false

var _locked_until: int = 0


func _init() -> void:
	super()
	theme_type_variation = UiTheme.QUIET_BUTTON
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tapped.connect(_open)


## The button for the play screen's spare room: light label on the table, two lines when stacked.
static func on_table() -> CoffeeButton:
	var button: CoffeeButton = CoffeeButton.new()
	button.theme_type_variation = UiTheme.HUD_QUIET_BUTTON
	return button


## Stacked: "Buy me" over "a coffee", for a narrow spare room.
func set_stacked(on: bool) -> void:
	stacked = on
	label = "Buy me\na coffee" if on else Texts.COFFEE
	update_minimum_size()
	queue_redraw()


func _open() -> void:
	if Time.get_ticks_msec() < _locked_until:
		return
	_locked_until = Time.get_ticks_msec() + LOCK_MS
	Links.open_coffee()


func _notification(what: int) -> void:
	super(what)
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_locked_until = 0
	elif what == NOTIFICATION_THEME_CHANGED:
		update_minimum_size()
		queue_redraw()
	elif what == NOTIFICATION_RESIZED:
		queue_redraw()


## The room the content needs: the cup, its gap, the widest line, and the padding of the box.
func _get_minimum_size() -> Vector2:
	var font: Font = get_theme_font(&"font")
	var font_size: int = get_theme_font_size(&"font_size")
	var box: StyleBox = get_theme_stylebox(&"normal")
	var lines: PackedStringArray = label.split("\n")
	var widest: float = 0.0
	for line: String in lines:
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x)
	var cup: float = CAP_HEIGHT * float(font_size)
	return Vector2(widest + cup * (1.0 + CUP_GAP) + SIDE_SHARE * (box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT)),
			font.get_height(font_size) * float(lines.size()) + box.get_margin(SIDE_TOP) + box.get_margin(SIDE_BOTTOM))


## The size the button needs: its content, and at least a touch target both ways. What
## get_combined_minimum_size() gives once the control is in the tree and has laid itself out.
func needed_size() -> Vector2:
	return _get_minimum_size().max(custom_minimum_size)


## The color of the label now, by the button's draw mode (ARCH 10.1.1): the cup takes it too.
func label_color() -> Color:
	var mode: int = get_draw_mode()
	match mode:
		DRAW_PRESSED:
			return get_theme_color(&"font_pressed_color")
		DRAW_HOVER_PRESSED:
			return get_theme_color(&"font_hover_pressed_color")
		DRAW_HOVER:
			return get_theme_color(&"font_hover_color")
		DRAW_DISABLED:
			return get_theme_color(&"font_disabled_color")
	if has_focus():
		return get_theme_color(&"font_focus_color")
	return get_theme_color(&"font_color")


## Where everything lies now, in the button's own coordinates: {"cup": Rect2, "color": Color,
## "font_size": int, "lines": Array of [String, Vector2 pen position]}. The group of cup and
## label is centered in the button. Tests read it; _draw() draws it.
func parts() -> Dictionary:
	var font: Font = get_theme_font(&"font")
	var font_size: int = get_theme_font_size(&"font_size")
	var lines: PackedStringArray = label.split("\n")
	var cup: float = CAP_HEIGHT * float(font_size)
	var gap: float = cup * CUP_GAP
	var widest: float = 0.0
	for line: String in lines:
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x)
	var height: float = font.get_height(font_size)
	var block: float = height * float(lines.size())
	var left: float = (size.x - (cup + gap + widest)) / 2.0
	var top: float = (size.y - block) / 2.0
	var pens: Array = []
	for i: int in lines.size():
		pens.append([lines[i], Vector2(left + cup + gap, top + float(i) * height + font.get_ascent(font_size))])
	# The cup lies on the capitals of the label: from the top of the first line's capitals to the
	# baseline of the last line, centered between them.
	var first_cap_top: float = top + font.get_ascent(font_size) - cup
	var last_baseline: float = top + float(lines.size() - 1) * height + font.get_ascent(font_size)
	var middle: float = (first_cap_top + last_baseline) / 2.0
	return {"cup": Rect2(Vector2(left, middle - cup / 2.0), Vector2(cup, cup)), "color": label_color(), "font_size": font_size, "lines": pens}


func _draw() -> void:
	var font: Font = get_theme_font(&"font")
	var drawn: Dictionary = parts()
	var color: Color = drawn["color"]
	for pen: Array in drawn["lines"]:
		draw_string(font, pen[1], pen[0], HORIZONTAL_ALIGNMENT_LEFT, -1.0, drawn["font_size"], color)
	BrandArt.draw_cup(self, drawn["cup"], color)
