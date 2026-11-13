# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## The theme's ids match the save area's lists, every id has a name, and
## CardLook, Palette and UiTheme behave as the contract says.


func test_style_ids_match_settings() -> void:
	assert_eq(CardLook.STYLES, Settings.STYLES)
	assert_eq(Settings.new().style, CardLook.new().style, "the default style")


func test_table_and_back_ids_match_unlocks() -> void:
	assert_eq(CardLook.TABLES, Unlocks.TABLES)
	assert_eq(CardLook.BACKS, Unlocks.BACKS)
	var settings: Settings = Settings.new()
	var look: CardLook = CardLook.new()
	assert_eq(look.table, settings.table, "the default table")
	assert_eq(look.back, settings.back, "the default back")


func test_every_id_has_a_name() -> void:
	var ids: Array[StringName] = []
	ids.append_array(CardLook.STYLES)
	ids.append_array(CardLook.TABLES)
	ids.append_array(CardLook.BACKS)
	for id: StringName in ids:
		assert_false(TableArt.name_of(id).is_empty(), "a name for %s" % id)
	assert_eq(TableArt.name_of(&"lamplight"), "Lamplight")
	assert_eq(TableArt.name_of(&"classic"), "Classic table")
	assert_eq(TableArt.name_of(&"modern"), "Modern clean")
	assert_eq(TableArt.name_of(&"table_1"), "Style's own")
	assert_eq(TableArt.name_of(&"back_1"), "Style's own")


func test_names_are_unique_within_tables_and_backs() -> void:
	for list: Array[StringName] in [CardLook.TABLES, CardLook.BACKS]:
		var seen: PackedStringArray = PackedStringArray()
		for id: StringName in list:
			var text: String = TableArt.name_of(id)
			assert_false(seen.has(text), "%s has a name of its own" % id)
			seen.append(text)


func test_look_defaults_copy_and_equals() -> void:
	var look: CardLook = CardLook.new()
	assert_eq(look.style, &"lamplight")
	assert_eq(look.size, CardLook.NORMAL)
	assert_false(look.four_color)
	assert_false(look.high_contrast)
	assert_eq(look.table, &"table_1")
	assert_eq(look.back, &"back_1")
	look.style = &"modern"
	look.size = CardLook.LARGE
	look.four_color = true
	look.high_contrast = true
	look.table = &"table_3"
	look.back = &"back_4"
	var other: CardLook = look.copy()
	assert_true(other.equals(look))
	assert_true(look.equals(other))
	assert_false(look.equals(null))
	for field: String in ["style", "size", "four_color", "high_contrast", "table", "back"]:
		var changed: CardLook = look.copy()
		match field:
			"style":
				changed.style = &"classic"
			"size":
				changed.size = CardLook.NORMAL
			"four_color":
				changed.four_color = false
			"high_contrast":
				changed.high_contrast = false
			"table":
				changed.table = &"table_1"
			"back":
				changed.back = &"back_1"
		assert_false(changed.equals(look), "equals sees %s" % field)
	other.style = &"classic"
	assert_eq(look.style, &"modern", "a copy is separate")


func test_palette_has_the_same_tokens_with_high_contrast_on_and_off() -> void:
	assert_eq(Palette.LAMPLIGHT.keys(), Palette.LAMPLIGHT_HIGH.keys())
	for style: StringName in CardLook.STYLES:
		for high: bool in [false, true]:
			for token: StringName in Palette.LAMPLIGHT.keys():
				assert_ne(Palette.color(style, high, token), Color.MAGENTA, "%s %s" % [style, token])


func test_ui_theme_uses_outfit() -> void:
	for high: bool in [false, true]:
		var theme: Theme = UiTheme.build(high)
		var font: FontVariation = theme.default_font as FontVariation
		assert_not_null(font, "a default font")
		if font != null:
			assert_eq(font.base_font, UiTheme.OUTFIT)
			assert_eq(UiTheme.OUTFIT.resource_path, "res://src/theme/fonts/Outfit[wght].ttf")
