# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## UiTheme (ARCH 10.1): every type variation constant exists in build() with
## High contrast off and on, buttons are at least MIN_TOUCH tall, Outfit is the
## only font, nothing uses an image, and color is never the only signal.

const UiThemeScript: Script = preload("res://src/theme/ui_theme.gd")
const Contrast := preload("res://tests/theme/contrast.gd")


const HUD_BUTTONS: Array[StringName] = [UiTheme.HUD_BUTTON, UiTheme.HUD_QUIET_BUTTON]


func _buttons() -> Array[StringName]:
	var out: Array[StringName] = [&"Button"]
	for name: StringName in UiTheme.VARIATIONS:
		if UiTheme.VARIATIONS[name] == &"Button":
			out.append(name)
	return out


## A button in the tree with the theme applied, so its minimum size is real.
func _sized(theme: Theme, name: StringName, text: String, state: int) -> Button:
	var button: Button = Button.new()
	button.theme = theme
	if name != &"Button":
		button.theme_type_variation = name
	button.text = text
	button.toggle_mode = true
	button.button_pressed = state == 1
	button.disabled = state == 2
	(Engine.get_main_loop() as SceneTree).root.add_child(button)
	button.notification(Control.NOTIFICATION_THEME_CHANGED)
	return button


func test_min_touch_matches_the_layout() -> void:
	assert_eq(UiTheme.MIN_TOUCH, Layout.MIN_TOUCH)


func test_every_variation_constant_is_listed() -> void:
	var constants: Dictionary = UiThemeScript.get_script_constant_map()
	var found: int = 0
	for key: String in constants:
		var value: Variant = constants[key]
		if typeof(value) == TYPE_STRING_NAME:
			found += 1
			assert_true(UiTheme.VARIATIONS.has(value), "%s is in VARIATIONS" % key)
	assert_eq(found, UiTheme.VARIATIONS.size(), "one constant per variation")


func test_every_variation_is_defined_with_high_contrast_off_and_on() -> void:
	for high: bool in [false, true]:
		var theme: Theme = UiTheme.build(high)
		for name: StringName in UiTheme.VARIATIONS:
			var base: StringName = UiTheme.VARIATIONS[name]
			var where: String = "%s, high contrast %s" % [name, high]
			assert_eq(theme.get_type_variation_base(name), base, where)
			match base:
				&"Button":
					for box: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
						assert_true(theme.has_stylebox(box, name), "%s box, %s" % [box, where])
					for ink: StringName in [&"font_color", &"font_pressed_color", &"font_disabled_color"]:
						assert_true(theme.has_color(ink, name), "%s, %s" % [ink, where])
					assert_true(theme.has_font(&"font", name), "font, " + where)
					assert_true(theme.has_font_size(&"font_size", name), "font size, " + where)
				&"Label":
					assert_true(theme.has_color(&"font_color", name), "font color, " + where)
					assert_true(theme.has_font(&"font", name), "font, " + where)
					assert_true(theme.has_font_size(&"font_size", name), "font size, " + where)
				_:
					assert_true(theme.has_stylebox(&"panel", name), "panel, " + where)


func test_buttons_and_fields_are_at_least_min_touch_tall() -> void:
	for high: bool in [false, true]:
		var theme: Theme = UiTheme.build(high)
		for name: StringName in _buttons():
			if HUD_BUTTONS.has(name):
				continue
			for state: int in 3:
				var button: Button = _sized(theme, name, "Undo", state)
				var size: Vector2 = button.get_combined_minimum_size()
				assert_true(size.y >= UiTheme.MIN_TOUCH, "%s state %d high %s: %.1f tall" % [name, state, high, size.y])
				assert_true(size.y <= UiTheme.MIN_TOUCH + 8.0, "%s state %d high %s: no taller than needed, %.1f" % [name, state, high, size.y])
				button.free()
		var field: LineEdit = LineEdit.new()
		field.theme = theme
		(Engine.get_main_loop() as SceneTree).root.add_child(field)
		field.notification(Control.NOTIFICATION_THEME_CHANGED)
		var field_size: Vector2 = field.get_combined_minimum_size()
		assert_true(field_size.y >= UiTheme.MIN_TOUCH, "the field, high %s: %.1f tall" % [high, field_size.y])
		field.free()


func test_hud_buttons_hold_two_lines_in_min_touch() -> void:
	# The HUD row gives each button 160 x 160 lpx (ARCH 10.3.1). Two lines of
	# label fill it, so the button never grows past its HUD rect.
	for high: bool in [false, true]:
		var theme: Theme = UiTheme.build(high)
		for name: StringName in HUD_BUTTONS:
			for state: int in 3:
				var text: String = "Can I still win?" if name == UiTheme.HUD_BUTTON else "Buy me a coffee"
				var button: Button = _sized(theme, name, text, state)
				button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				button.size = Vector2(UiTheme.MIN_TOUCH, UiTheme.MIN_TOUCH)
				button.custom_minimum_size = Vector2(UiTheme.MIN_TOUCH, UiTheme.MIN_TOUCH)
				var size: Vector2 = button.get_combined_minimum_size()
				assert_true(size.y <= UiTheme.MIN_TOUCH + 0.5, "%s state %d high %s: two lines in %.1f" % [name, state, high, size.y])
				button.free()


func test_outfit_is_the_only_font() -> void:
	for high: bool in [false, true]:
		var theme: Theme = UiTheme.build(high)
		var fonts: Array[Font] = [theme.default_font]
		for type: StringName in theme.get_font_type_list():
			for item: StringName in theme.get_font_list(type):
				fonts.append(theme.get_font(item, type))
		assert_true(fonts.size() > 5, "the theme sets fonts")
		for font: Font in fonts:
			var variation: FontVariation = font as FontVariation
			assert_not_null(variation, "every font is a weight of Outfit")
			if variation != null:
				assert_eq(variation.base_font, UiTheme.OUTFIT)


func test_nothing_uses_an_image() -> void:
	for high: bool in [false, true]:
		var theme: Theme = UiTheme.build(high)
		assert_true(theme.get_icon_type_list().is_empty(), "no icons")
		for type: StringName in theme.get_stylebox_type_list():
			for item: StringName in theme.get_stylebox_list(type):
				var box: StyleBox = theme.get_stylebox(item, type)
				assert_true(box is StyleBoxFlat or box is StyleBoxEmpty or box is StyleBoxLine, "%s %s is drawn in code" % [type, item])


func test_color_is_never_the_only_signal() -> void:
	for high: bool in [false, true]:
		var theme: Theme = UiTheme.build(high)
		# A disabled button loses its outline.
		for name: StringName in [&"Button", UiTheme.PRIMARY_BUTTON, UiTheme.CHOICE_BUTTON, UiTheme.HUD_BUTTON]:
			var rest: StyleBoxFlat = theme.get_stylebox(&"normal", name) as StyleBoxFlat
			var off: StyleBoxFlat = theme.get_stylebox(&"disabled", name) as StyleBoxFlat
			assert_true(rest.border_width_top > 0, "%s has an outline at rest" % name)
			assert_eq(off.border_width_top, 0, "%s has none when disabled" % name)
		# A chosen choice is filled dark with a thicker outline.
		var choice: StyleBoxFlat = theme.get_stylebox(&"normal", UiTheme.CHOICE_BUTTON) as StyleBoxFlat
		var chosen: StyleBoxFlat = theme.get_stylebox(&"pressed", UiTheme.CHOICE_BUTTON) as StyleBoxFlat
		assert_true(chosen.border_width_top > choice.border_width_top, "a chosen choice has a thicker outline")
		assert_true(Contrast.ratio(chosen.bg_color, choice.bg_color) >= 3.0, "a chosen choice is filled")
		# The quiet buttons have no face and no outline at rest, and a fill when pressed.
		for name: StringName in [UiTheme.QUIET_BUTTON, UiTheme.HUD_QUIET_BUTTON]:
			var rest: StyleBoxFlat = theme.get_stylebox(&"normal", name) as StyleBoxFlat
			var down: StyleBoxFlat = theme.get_stylebox(&"pressed", name) as StyleBoxFlat
			assert_false(rest.draw_center, "%s has no face at rest" % name)
			assert_eq(rest.border_width_top, 0, "%s has no outline" % name)
			assert_true(down.draw_center, "%s has a fill when pressed" % name)


func test_hover_looks_like_rest() -> void:
	# On a touch screen a tapped button may stay hovered; it must not look stuck.
	var theme: Theme = UiTheme.build(false)
	for name: StringName in _buttons():
		assert_eq(theme.get_stylebox(&"hover", name), theme.get_stylebox(&"normal", name), name)
		assert_eq(theme.get_color(&"font_hover_color", name), theme.get_color(&"font_color", name), name)


func test_ui_tokens_match_with_high_contrast_off_and_on() -> void:
	assert_eq(UiTheme.COLORS.keys(), UiTheme.COLORS_HIGH.keys())
	for token: StringName in UiTheme.COLORS:
		assert_ne(UiTheme.color(false, token), Color.MAGENTA, String(token))
		assert_ne(UiTheme.color(true, token), Color.MAGENTA, String(token))


func test_hud_text_is_checked_on_every_table() -> void:
	# Seven tables (three styles' own, four unlocked), two tones, two settings.
	var on_tables: int = 0
	for check: Dictionary in Contrast.checks():
		var name: String = check["name"]
		if name.begins_with("UI, ") and name.contains(": HUD text on "):
			on_tables += 1
	assert_eq(on_tables, 2 * 7 * 2)
