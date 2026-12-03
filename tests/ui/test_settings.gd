# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/ui/play_base.gd"
## Settings (RULES 19, ARCH 10.5): the rows and their order, ChoiceButtons in ButtonGroups, a
## change taking effect at once through App.apply_settings(), locked tables and backs, and no
## change to the game in progress.

const ROW_ORDER: Array[StringName] = [&"style", &"table", &"back", &"card_size", &"four_color", &"high_contrast",
		&"reduce_motion", &"auto_move", &"left_handed", &"show_timer", &"sound", &"ambient"]


func _settings(app: App) -> SettingsScreen:
	app.open_settings()
	return app.top_page() as SettingsScreen


func _tap(screen: SettingsScreen, name: String) -> void:
	var button: TapButton = screen.choices[name]
	button.tapped.emit()


func test_every_row_of_rules_19_1_is_there_in_order_as_choice_buttons_in_groups() -> void:
	var app: App = make_app()
	var screen: SettingsScreen = _settings(app)
	for key: StringName in ROW_ORDER:
		var count: int = 0
		for name: String in screen.choices:
			if name.begins_with(String(key) + ":"):
				var button: TapButton = screen.choices[name]
				assert_eq(button.theme_type_variation, UiTheme.CHOICE_BUTTON, name)
				assert_true(button.toggle_mode and button.button_group != null, "%s is a toggle in a group" % name)
				count += 1
		assert_true(count >= 2, "%s has choices" % key)
	for node: Node in screen.find_children("*", "OptionButton", true, false):
		fail("OptionButton found: %s" % node.name)
	# The cards of the rows follow RULES 19.1 top to bottom: the headings in order.
	var headings: Array[String] = []
	for label: Node in screen.find_children("*", "Label", true, false):
		if (label as Label).theme_type_variation == UiTheme.HEADING:
			headings.append((label as Label).text)
	var expected: Array[String] = []
	for key: StringName in ROW_ORDER:
		expected.append(SettingsScreen.ROW_TITLES[key])
	assert_eq(headings, expected)
	assert_not_null(screen.preview, "the card preview")
	assert_true(screen.preview.custom_minimum_size.y >= Layout.MIN_TOUCH)


func test_the_chosen_buttons_show_the_current_settings_and_the_defaults() -> void:
	var app: App = make_app()
	var screen: SettingsScreen = _settings(app)
	var defaults: Array[String] = ["style:lamplight", "table:table_1", "back:back_1", "card_size:normal", "four_color:off",
			"high_contrast:off", "reduce_motion:off", "auto_move:on", "left_handed:off", "show_timer:off", "sound:on", "ambient:off"]
	# make_app sets reduce_motion and auto_move for its own sake: read what is really set.
	var s: Settings = app.settings
	for name: String in defaults:
		var key: String = name.split(":")[0]
		var value: Variant = s.get(key)
		var expected_id: String = String(value) if value is StringName or value is String else ("on" if value else "off")
		var button: TapButton = screen.choices["%s:%s" % [key, expected_id]]
		assert_true(button.button_pressed, "%s is chosen" % name)


func test_a_tap_changes_the_setting_at_once_saves_it_and_tells_the_app() -> void:
	var app: App = make_app()
	var screen: SettingsScreen = _settings(app)
	var heard: Array[bool] = [false]
	app.settings_changed.connect(func(_old: Settings) -> void: heard[0] = true)
	var before: Settings = app.settings
	_tap(screen, "style:classic")
	assert_eq(app.settings.style, &"classic")
	assert_ne(app.settings, before, "a copy goes to apply_settings, not the same object")
	assert_true(heard[0])
	assert_eq(app.look().style, &"classic")
	assert_eq(store().load_settings().style, &"classic", "saved")
	assert_true((screen.choices["style:classic"] as TapButton).button_pressed)
	assert_eq(screen.preview.look.style, &"classic", "the preview follows")
	for pair: Array in [["card_size", &"large"], ["four_color", &"on"], ["high_contrast", &"on"], ["reduce_motion", &"on"],
			["auto_move", &"off"], ["left_handed", &"on"], ["show_timer", &"on"], ["sound", &"off"], ["ambient", &"on"]]:
		_tap(screen, "%s:%s" % [pair[0], pair[1]])
	var s: Settings = app.settings
	assert_eq(s.card_size, &"large")
	assert_true(s.four_color and s.high_contrast and s.reduce_motion and s.left_handed and s.show_timer and s.ambient)
	assert_false(s.auto_move or s.sound)
	assert_eq(app.look().size, CardLook.LARGE)
	assert_true(app.look().four_color and app.look().high_contrast)
	var saved: Settings = store().load_settings()
	assert_true(saved.left_handed and saved.high_contrast and not saved.sound)


func test_locked_tables_and_backs_say_what_opens_them_and_cannot_be_chosen() -> void:
	var app: App = make_app()
	var screen: SettingsScreen = _settings(app)
	var table_2: TapButton = screen.choices["table:table_2"]
	assert_true(table_2.disabled)
	assert_true(table_2.text.contains("Win 3 more games"), table_2.text)
	var back_2: TapButton = screen.choices["back:back_2"]
	assert_true(back_2.disabled)
	assert_true(back_2.text.contains("Win 1 more game") and not back_2.text.contains("games"), back_2.text)
	assert_false((screen.choices["table:table_1"] as TapButton).disabled, "Style's own is always open")
	assert_eq((screen.choices["table:table_1"] as TapButton).text, "Style's own")
	screen.pick(&"table", &"table_2")
	assert_eq(app.settings.table, &"table_1", "a locked table cannot be chosen")
	screen.pick(&"back", &"back_5")
	assert_eq(app.settings.back, &"back_1")
	assert_eq(SettingsScreen.wins_needed_text(1), "Win 1 more game")
	assert_eq(SettingsScreen.wins_needed_text(4), "Win 4 more games")


func test_an_unlocked_back_can_be_chosen_and_stays_when_the_style_changes() -> void:
	var app: App = make_app()
	app.progress.record_game(_won_game(app), true)
	var screen: SettingsScreen = _settings(app)
	var back_2: TapButton = screen.choices["back:back_2"]
	assert_false(back_2.disabled, "one win opens the first card back")
	_tap(screen, "back:back_2")
	assert_eq(app.settings.back, &"back_2")
	_tap(screen, "style:modern")
	assert_eq(app.settings.back, &"back_2", "RULES 19.4.3: a style change never changes the back")
	assert_eq(app.look().back, &"back_2")


func _won_game(app: App) -> Game:
	var game: Game = Game.create(&"klondike_1", Helper.library().deal_at(&"klondike_1", 0), "", app.progress.take_serial())
	for move: int in Helper.library().line(&"klondike_1", game.deal):
		game.play(move, false)
	assert_true(game.is_won())
	return game


func test_a_change_in_the_middle_of_a_game_never_touches_the_game() -> void:
	var app: App = make_app()
	var play: PlayScreen = start(&"klondike_1", app)
	tap_pile(play, 0)
	var before: Dictionary = play.game.to_data()
	var rects: Dictionary = {}
	for uid: int in 52:
		rects[uid] = play.view.card_rect(uid)
	app.open_settings()
	var screen: SettingsScreen = app.top_page() as SettingsScreen
	for style: StringName in Settings.STYLES:
		_tap(screen, "style:%s" % style)
		assert_eq(play.game.to_data(), before, "%s: the game is unchanged" % style)
	for name: String in ["four_color:on", "high_contrast:on", "reduce_motion:on", "sound:off", "show_timer:on"]:
		_tap(screen, name)
	assert_eq(play.game.to_data(), before)
	_tap(screen, "card_size:large")
	_tap(screen, "left_handed:on")
	assert_eq(play.game.to_data(), before, "a layout change keeps the game")
	assert_eq(play.layout.left_handed, true)


func test_pause_has_a_settings_row_and_pause_comes_back_when_settings_closes() -> void:
	var app: App = make_app()
	var play: PlayScreen = start(&"klondike_1", app)
	play.open_pause()
	var pause: PausePanel = app.top_modal() as PausePanel
	var row: TapButton = pause.button_named(Texts.SETTINGS)
	assert_not_null(row)
	row.tapped.emit()
	assert_eq(app.modal_count(), 0, "Pause closes behind the page")
	assert_true(app.top_page() is SettingsScreen)
	assert_false(play.visible, "the game is hidden under the page")
	assert_eq(app.handle_back(), &"page")
	assert_true(play.visible)
	assert_true(app.top_modal() is PausePanel, "Pause is back")
