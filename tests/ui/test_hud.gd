# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/ui/play_base.gd"
## The HUD buttons hold their label in their slot in every mode, layout and hand: at most two
## lines, never taller than the slot (docs/art/UI.md: HUD buttons hold two lines in 160 lpx).
## The label is measured with the theme's own font, size and padding, because a Control that is
## not in the tree does not wrap its text.

const MODES: Array[StringName] = [&"klondike_1", &"klondike_3", &"spider_1", &"spider_2", &"spider_4", &"freecell", &"tripeaks"]


## The lines a label takes in a button this wide, and the widest line's width. A button that does
## not wrap takes the lines it was given. One that wraps is measured with a trailing space on each
## line, as the engine counts it, so a line that only just fits is counted as broken.
func _measure(text: String, width: float, high_contrast: bool, wraps: bool) -> Vector2:
	var theme: Theme = UiTheme.build(high_contrast)
	var font: Font = theme.get_font(&"font", UiTheme.HUD_BUTTON)
	var size: int = theme.get_font_size(&"font_size", UiTheme.HUD_BUTTON)
	var box: StyleBox = theme.get_stylebox(&"normal", UiTheme.HUD_BUTTON)
	var inner: float = width - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT)
	var lines: int = 0
	var widest: float = 0.0
	for line: String in text.split("\n"):
		var paragraph: TextParagraph = TextParagraph.new()
		paragraph.add_string(line + " " if wraps else line, font, size)
		if wraps:
			paragraph.width = inner
			paragraph.break_flags = TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		lines += paragraph.get_line_count()
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x)
	return Vector2(float(lines), widest)


## The room a label has across the button (the padding left out). A word may be up to 3 lpx wider:
## the side bearings of its first and last letter lie in the padding.
func inner_width(button: Button) -> float:
	return button.size.x - 2.0 * 10.0   # UiTheme's side padding of a HUD button


func _height_of(lines: int, high_contrast: bool) -> float:
	var theme: Theme = UiTheme.build(high_contrast)
	var font: Font = theme.get_font(&"font", UiTheme.HUD_BUTTON)
	var size: int = theme.get_font_size(&"font_size", UiTheme.HUD_BUTTON)
	var box: StyleBox = theme.get_stylebox(&"normal", UiTheme.HUD_BUTTON)
	return font.get_height(size) * float(lines) + box.get_margin(SIDE_TOP) + box.get_margin(SIDE_BOTTOM)


func test_no_hud_button_is_taller_than_its_slot_in_any_mode_layout_or_hand() -> void:
	for mode: StringName in MODES:
		for inner: bool in [false, true]:
			for left: bool in [false, true]:
				clean()
				var app: App = make_app(Helper.INNER_VIEWPORT if inner else Helper.COVER_VIEWPORT, Helper.INNER_SAFE if inner else Helper.COVER_SAFE)
				var changed: Settings = app.settings.copy()
				changed.left_handed = left
				app.apply_settings(changed)
				var screen: PlayScreen = start(mode, app)
				var where: String = "%s inner=%s left=%s" % [mode, inner, left]
				for button: TapButton in screen.hud.touch_targets():
					assert_true(button.get_combined_minimum_size().x <= button.size.x + 0.01, "%s: %s does not widen its slot" % [where, button.text])
					assert_true(button.size.x >= Layout.MIN_TOUCH - 0.01 and button.size.y >= Layout.MIN_TOUCH - 0.01, "%s: %s is a touch target" % [where, button.text])
				for high: bool in [false, true]:
					for button: TapButton in [screen.hud.undo_button, screen.hud.hint_button, screen.hud.check_button, screen.hud.menu_button, screen.hud.finish_button]:
						var texts: PackedStringArray = [button.text]
						if button == screen.hud.hint_button:
							texts.append(Texts.LOOKING)
						if button == screen.hud.check_button:
							texts.append(Texts.CHECKING)
						for text: String in texts:
							var measured: Vector2 = _measure(text, button.size.x, high, button.autowrap_mode != TextServer.AUTOWRAP_OFF)
							assert_true(measured.x <= 2.0, "%s hc=%s: '%s' takes %d lines" % [where, high, text.replace("\n", "|"), int(measured.x)])
							assert_true(_height_of(int(measured.x), high) <= button.size.y + 2.0, "%s hc=%s: '%s' is taller than its %d lpx slot" % [where, high, text.replace("\n", "|"), int(button.size.y)])
							assert_true(measured.y <= inner_width(button) + 3.0, "%s hc=%s: '%s' is wider than its slot" % [where, high, text.replace("\n", "|")])
