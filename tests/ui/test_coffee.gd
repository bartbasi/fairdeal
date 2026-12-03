# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/ui/play_base.gd"
## Buy me a coffee on the play screen (CLAUDE.md, 2026-11-08, ARCH 10.3) and the one button class
## in all its places: only in room nothing else uses, hidden under any overlay, never pausing or
## changing the game, and its cup in its label's color (ARCH 10.1.1).

const MODES: Array[StringName] = [&"klondike_1", &"klondike_3", &"spider_1", &"spider_4", &"freecell", &"tripeaks"]


func _themed(button: CoffeeButton, high: bool = false) -> CoffeeButton:
	button.theme = UiTheme.build(high)
	if button.get_parent() == null:
		(Engine.get_main_loop() as SceneTree).root.add_child(button)
	button.notification(Control.NOTIFICATION_THEME_CHANGED)
	return button


func _rect(control: Control) -> Rect2:
	return Rect2(control.position, control.size)


func _screen(mode: StringName, inner: bool, left: bool) -> PlayScreen:
	var app: App = make_app(Helper.INNER_VIEWPORT if inner else Helper.COVER_VIEWPORT, Helper.INNER_SAFE if inner else Helper.COVER_SAFE)
	var changed: Settings = app.settings.copy()
	changed.left_handed = left
	app.apply_settings(changed)
	return start(mode, app)


func test_the_button_goes_only_into_room_nothing_else_uses_and_never_moves_anything() -> void:
	var shown: int = 0
	for mode: StringName in MODES:
		for inner: bool in [false, true]:
			for left: bool in [false, true]:
				clean()
				var screen: PlayScreen = _screen(mode, inner, left)
				var hud: PlayHud = screen.hud
				var where: String = "%s inner=%s left=%s" % [mode, inner, left]
				var before: Dictionary = {}
				for button: TapButton in hud.touch_targets():
					before[button] = _rect(button)
				before[hud.info_label] = _rect(hud.info_label)
				var piles: Array[Rect2] = screen.layout.pile_rects.duplicate()
				_themed(hud.coffee_button)
				hud.place(screen.layout)
				for button: TapButton in hud.touch_targets():
					assert_eq(_rect(button), before[button], "%s: %s did not move or shrink" % [where, button.text])
				assert_eq(_rect(hud.info_label), before[hud.info_label], "%s: the info text did not move" % where)
				assert_eq(screen.layout.pile_rects, piles, "%s: the table did not move" % where)
				if not hud.coffee_fits():
					assert_false(hud.coffee_button.visible, "%s: no room, so no button" % where)
					continue
				shown += 1
				var rect: Rect2 = _rect(hud.coffee_button)
				assert_true(Helper.inside(hud.free_spare, rect), "%s: inside the free spare room" % where)
				assert_true(rect.size.x >= Layout.MIN_TOUCH - 0.01 and rect.size.y >= Layout.MIN_TOUCH - 0.01, "%s: a touch target" % where)
				for button: TapButton in hud.touch_targets():
					assert_false(Helper.overlaps(rect, _rect(button)), "%s: clear of %s" % [where, button.text])
				assert_false(Helper.overlaps(rect, hud.info_rect), "%s: clear of the info text" % where)
				assert_false(Helper.overlaps(rect, _rect(hud.extra_label)) and hud.extra_label.visible, "%s: clear of the counters" % where)
				for pile: int in screen.layout.pile_rects.size():
					assert_false(Helper.overlaps(rect, screen.layout.pile_rects[pile]) or Helper.overlaps(rect, screen.layout.touch_rect(pile)), "%s: clear of pile %d" % [where, pile])
				for key: Variant in screen.layout.placements(screen.game.board):
					assert_false(Helper.overlaps(rect, (screen.layout.placements(screen.game.board)[key] as Dictionary)["rect"]), "%s: clear of every card" % where)
				assert_true(hud.coffee_button.visible, "%s: shown when nothing is open" % where)
				assert_eq(hud.coffee_button.theme_type_variation, UiTheme.HUD_QUIET_BUTTON)
	assert_true(shown > 0, "some layout has room for it")


func test_it_is_hidden_while_any_overlay_dialog_or_end_screen_is_open() -> void:
	var screen: PlayScreen = _screen(&"klondike_1", false, false)
	var app: App = screen.app
	_themed(screen.hud.coffee_button)
	screen.hud.place(screen.layout)
	assert_true(screen.hud.coffee_fits(), "the cover Klondike has room")
	assert_true(screen.hud.coffee_button.visible)
	tap_pile(screen, 0)
	screen.open_pause()
	assert_false(screen.hud.coffee_button.visible, "hidden under Pause")
	app.close_all_modals()
	assert_true(screen.hud.coffee_button.visible, "back when it closes")
	screen.ask_restart()
	assert_false(screen.hud.coffee_button.visible, "hidden under a confirm")
	app.close_all_modals()
	app.push_modal(DealNumberDialog.create(app, &"klondike_1"))
	assert_false(screen.hud.coffee_button.visible, "hidden under the deal number dialog")
	app.close_all_modals()
	screen.ask_end_game()
	assert_false(screen.hud.coffee_button.visible, "hidden under the end confirm")
	(app.top_modal() as ConfirmDialog).confirm()
	assert_true(app.top_modal() is EndPanel)
	assert_false(screen.hud.coffee_button.visible, "hidden under the end screen")
	app.close_all_modals()
	assert_false(screen.hud.coffee_button.visible, "and while the game is over")


func test_it_is_hidden_after_a_win_and_under_its_end_screen() -> void:
	var app: App = make_app()
	var screen: PlayScreen = start(&"freecell", app)
	_themed(screen.hud.coffee_button)
	screen.hud.place(screen.layout)
	play_line(screen, Helper.library().line(&"freecell", screen.game.deal))
	assert_true(app.top_modal() is EndPanel)
	assert_false(screen.hud.coffee_button.visible)


func test_a_tap_hands_over_the_address_once_and_never_pauses_or_changes_the_game() -> void:
	var screen: PlayScreen = _screen(&"klondike_1", false, false)
	var app: App = screen.app
	tap_pile(screen, 0)
	screen.tick(0.1)
	var before: Dictionary = screen.game.to_data()
	var modals: int = app.modal_count()
	var button: CoffeeButton = screen.hud.coffee_button
	button.tapped.emit()
	assert_eq(opened, [Links.COFFEE_URL] as Array[String])
	assert_eq(app.modal_count(), modals, "no Pause opened")
	assert_false(app.overlay_open())
	assert_eq(screen.game.to_data(), before, "the game is unchanged")
	var ms: int = screen.game.active_ms
	screen.tick(0.2)
	assert_true(screen.game.active_ms > ms, "the time keeps counting: the game is not paused")


func test_the_cup_takes_the_label_color_at_rest_and_pressed_in_every_place_and_setting() -> void:
	for high: bool in [false, true]:
		for on_table: bool in [false, true]:
			var button: CoffeeButton = CoffeeButton.on_table() if on_table else CoffeeButton.new()
			_themed(button, high)
			var rest: Dictionary = button.parts()
			assert_eq(rest["color"], button.get_theme_color(&"font_color"), "rest, table %s hc %s" % [on_table, high])
			button.size = button.needed_size()
			var after: Dictionary = button.parts()
			var cup: Rect2 = after["cup"]
			assert_true(cup.size.x > 0.0 and cup.position.x >= 0.0 and cup.end.x <= button.size.x and cup.position.y >= 0.0 and cup.end.y <= button.size.y, "the cup lies inside the button")
			var font: Font = button.get_theme_font(&"font")
			var font_size: int = button.get_theme_font_size(&"font_size")
			assert_near(cup.size.y, 0.70 * float(font_size), 0.01, "the cup is as tall as the capitals")
			for pen: Array in after["lines"]:
				assert_true((pen[1] as Vector2).x >= cup.end.x, "the label never covers the cup")
				assert_true((pen[1] as Vector2).x + font.get_string_size(pen[0], HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x <= button.size.x + 0.01, "the label fits")
			assert_true(button.size.y >= Layout.MIN_TOUCH - 0.01, "at least a touch target tall")
			button.toggle_mode = true
			button.button_pressed = true
			assert_eq(button.parts()["color"], button.get_theme_color(&"font_pressed_color"), "pressed")
			assert_ne(button.get_theme_color(&"font_pressed_color"), Color(0, 0, 0, 0))
			(Engine.get_main_loop() as SceneTree).root.remove_child(button)
			button.free()


func test_the_stacked_form_is_two_lines_with_the_cup_beside_both() -> void:
	var button: CoffeeButton = CoffeeButton.on_table()
	_themed(button)
	button.set_stacked(true)
	assert_eq(button.label, "Buy me\na coffee")
	button.size = button.needed_size()
	var parts: Dictionary = button.parts()
	assert_eq((parts["lines"] as Array).size(), 2)
	var cup: Rect2 = parts["cup"]
	var first: Vector2 = (parts["lines"] as Array)[0][1]
	var second: Vector2 = (parts["lines"] as Array)[1][1]
	assert_true(cup.get_center().y > first.y - 40.0 and cup.get_center().y < second.y, "centered on the two lines together")
	assert_true(button.size.y <= Layout.MIN_TOUCH + 3.0, "two lines fit in a touch target, give or take the theme padding")
	button.set_stacked(false)
	assert_eq(button.label, Texts.COFFEE)
	(Engine.get_main_loop() as SceneTree).root.remove_child(button)
	button.free()
