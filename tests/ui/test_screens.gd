# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/ui/play_base.gd"
## The front door, the game choice, the tap rules of TapButton and the coffee button, the HUD's
## touch targets in every layout, and the damaged message in Outfit.


func _mouse(pressed: bool, at: Vector2) -> InputEventMouseButton:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = at
	return event


## A press and a lift on the button, the way the engine routes them, then its own press signal.
func _finger(button: TapButton, down: Vector2, up: Vector2) -> void:
	button._gui_input(_mouse(true, down))
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = up
	motion.relative = up - down
	button._gui_input(motion)
	button._gui_input(_mouse(false, up))
	button._pressed()


# Tap rules -----------------------------------------------------------------------------------------


func test_a_clean_tap_counts_and_a_drag_or_a_scroll_does_not() -> void:
	var button: TapButton = TapButton.new()
	var seen: Array[int] = [0]
	button.tapped.connect(func() -> void: seen[0] += 1)
	_finger(button, Vector2(50.0, 50.0), Vector2(55.0, 52.0))
	assert_eq(seen[0], 1, "a tap inside the dead zone")
	_finger(button, Vector2(50.0, 50.0), Vector2(50.0, 50.0 + TapButton.DEADZONE + 5.0))
	assert_eq(seen[0], 1, "the end of a drag is no tap")
	button._pressed()
	assert_eq(seen[0], 1, "a press with no finger down is no tap")
	button.free()


func test_a_button_in_a_list_scrolls_the_list_and_the_lift_is_no_tap() -> void:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size = Vector2(400.0, 300.0)
	var box: VBoxContainer = VBoxContainer.new()
	scroll.add_child(box)
	var button: TapButton = TapButton.new()
	box.add_child(button)
	var filler: Control = Control.new()
	filler.custom_minimum_size = Vector2(100.0, 2000.0)
	box.add_child(filler)
	scroll.queue_sort()
	var seen: Array[int] = [0]
	button.tapped.connect(func() -> void: seen[0] += 1)
	button._gui_input(_mouse(true, Vector2(50.0, 50.0)))
	assert_eq(button._list_above(), scroll, "the list above is found")
	button._pressed()
	scroll.free()
	assert_eq(seen[0], 0)


# Front door ----------------------------------------------------------------------------------------


func test_the_front_door_has_play_and_coffee_and_play_opens_the_game_choice() -> void:
	var app: App = make_app()
	app.show_front_door()
	var door: FrontDoor = app.top_page() as FrontDoor
	assert_not_null(door)
	assert_eq(door.play_button.text, Texts.PLAY)
	assert_eq(door.play_button.theme_type_variation, UiTheme.PRIMARY_BUTTON)
	assert_eq(door.coffee_button.label, Texts.COFFEE)
	assert_eq(door.coffee_button.theme_type_variation, UiTheme.QUIET_BUTTON)
	door.play_button.tapped.emit()
	assert_eq(app.page_count(), 2)
	assert_true(app.top_page() is GameChoice)
	assert_eq(app.handle_back(), &"page", "back goes to the front door")
	assert_eq(app.handle_back(), &"quit", "and back on the front door leaves")


func test_the_front_door_changes_nothing() -> void:
	var app: App = make_app()
	var played: Game = Game.create(&"klondike_1", 4417, "", app.progress.take_serial())
	played.play(Rules.legal_moves(played.board)[0], false)
	app.game = played
	app.save_game()
	var before: String = FileAccess.get_file_as_string(DIR.path_join("game.json"))
	app.show_front_door()
	assert_eq(FileAccess.get_file_as_string(DIR.path_join("game.json")), before)
	assert_eq(app.game, played)


# Coffee --------------------------------------------------------------------------------------------


func test_the_coffee_button_hands_its_one_constant_over_once_per_tap() -> void:
	var button: CoffeeButton = CoffeeButton.new()
	_finger(button, Vector2(5.0, 5.0), Vector2(6.0, 5.0))
	assert_eq(opened, [Links.COFFEE_URL] as Array[String])
	_finger(button, Vector2(5.0, 5.0), Vector2(6.0, 5.0))
	assert_eq(opened.size(), 1, "a second tap before the app is back does nothing")
	button.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_finger(button, Vector2(5.0, 5.0), Vector2(6.0, 5.0))
	assert_eq(opened.size(), 2, "after coming back it works again")
	button.free()


func test_a_drag_that_ends_on_the_coffee_button_opens_nothing() -> void:
	var button: CoffeeButton = CoffeeButton.new()
	_finger(button, Vector2(5.0, 5.0), Vector2(5.0, 200.0))
	assert_eq(opened.size(), 0)
	button.free()


func test_the_coffee_button_is_quiet_and_a_touch_target() -> void:
	var button: CoffeeButton = CoffeeButton.new()
	assert_eq(button.label, "Buy me a coffee", "normal case")
	assert_eq(button.theme_type_variation, UiTheme.QUIET_BUTTON)
	assert_false(button.disabled)
	assert_true(button.custom_minimum_size.x >= Layout.MIN_TOUCH and button.custom_minimum_size.y >= Layout.MIN_TOUCH)
	button.free()


# Game choice ---------------------------------------------------------------------------------------


func _choice(app: App) -> GameChoice:
	app.open_game_choice()
	return app.top_page() as GameChoice


func test_the_game_choice_has_the_daily_card_and_the_four_games_and_no_continue_card() -> void:
	var app: App = make_app()
	var choice: GameChoice = _choice(app)
	assert_null(choice.continue_button, "no game in progress")
	assert_eq(choice.daily_buttons.size(), 4)
	for mode: StringName in Daily.MODES:
		assert_eq(choice.daily_states[mode], Texts.NOT_PLAYED)
		assert_eq((choice.daily_buttons[mode] as TapButton).text, Texts.PLAY)
	for game_id: StringName in Texts.GAMES:
		assert_not_null(choice.winnable_buttons[game_id], String(game_id))
		assert_not_null(choice.random_buttons[game_id])
	assert_eq(choice.mode_buttons.size(), 5, "Draw 1 and 3, and 1, 2 and 4 suits")
	assert_eq(choice.selected_mode(&"klondike"), &"klondike_1")
	assert_eq(choice.selected_mode(&"spider"), &"spider_1")


func test_the_continue_card_resumes_the_saved_game() -> void:
	var app: App = make_app()
	var saved: Game = Game.create(&"spider_2", 4417, "", app.progress.take_serial())
	saved.play(Rules.legal_moves(saved.board)[0], false)
	app.game = saved
	var choice: GameChoice = _choice(app)
	assert_not_null(choice.continue_button, "a Continue card on top")
	choice.continue_button.tapped.emit()
	var screen: PlayScreen = app.top_page() as PlayScreen
	assert_not_null(screen)
	assert_eq(screen.game, saved)


func test_a_game_card_starts_the_mode_picked_on_it() -> void:
	var app: App = make_app()
	var choice: GameChoice = _choice(app)
	choice.select_mode(&"klondike_3")
	assert_eq(choice.selected_mode(&"klondike"), &"klondike_3")
	var position: int = app.progress.position(&"klondike_3")
	(choice.winnable_buttons[&"klondike"] as TapButton).tapped.emit()
	var screen: PlayScreen = app.top_page() as PlayScreen
	assert_eq(screen.game.mode, &"klondike_3")
	if not Helper.library().has_levels(&"klondike_3"):   # with levels the walk is tested in test_levels.gd
		assert_eq(screen.game.deal, Helper.library().deal_at(&"klondike_3", position), "the library entry at its position")
	assert_true(Helper.library().has(&"klondike_3", screen.game.deal), "a winnable deal")
	assert_eq(app.chosen_modes[&"klondike"], &"klondike_3", "the pick is kept while the app runs")


func test_a_random_deal_comes_from_the_clock_generator_and_leaves_the_library_position() -> void:
	var app: App = make_app()
	var position: int = app.progress.position(&"freecell")
	var choice: GameChoice = _choice(app)
	(choice.random_buttons[&"freecell"] as TapButton).tapped.emit()
	var screen: PlayScreen = app.top_page() as PlayScreen
	assert_eq(screen.game.mode, &"freecell")
	assert_true(Deal.is_number(screen.game.deal))
	assert_eq(app.progress.position(&"freecell"), position, "RULES 3.1.6: only a new winnable deal moves it")
	assert_eq(screen.game.daily, "")


func test_the_daily_card_shows_each_state_plainly() -> void:
	var app: App = make_app()
	var choice: GameChoice = _choice(app)
	# Won, with the score.
	app.progress.daily.record_end(TODAY, &"freecell", true, 500, 80, 1000)
	assert_eq(choice.daily_state(&"freecell"), {"text": "Won, score 500", "button": Texts.PLAY_AGAIN})
	# A started daily that ended without a win is "Played", never "lost".
	app.progress.daily.record_end(TODAY, &"tripeaks", false, 30, 10, 1000)
	assert_eq(choice.daily_state(&"tripeaks"), {"text": Texts.PLAYED, "button": Texts.PLAY_AGAIN})
	# In progress comes from the saved game.
	var deal: int = Helper.library().daily_deal(&"spider_1", TODAY)
	app.game = Game.create(&"spider_1", deal, TODAY, app.progress.take_serial())
	assert_eq(choice.daily_state(&"spider_1"), {"text": Texts.IN_PROGRESS, "button": Texts.CONTINUE})
	# A saved daily of another day is not today's game in progress.
	app.game = Game.create(&"spider_1", deal, "2026-11-19", app.progress.take_serial())
	assert_eq(choice.daily_state(&"spider_1")["text"], Texts.NOT_PLAYED)
	choice.refresh()
	assert_eq(choice.daily_states[&"freecell"], "Won, score 500")


func test_a_daily_button_starts_the_days_deal_and_continue_resumes_it() -> void:
	var app: App = make_app()
	var choice: GameChoice = _choice(app)
	(choice.daily_buttons[&"spider_1"] as TapButton).tapped.emit()
	var screen: PlayScreen = app.top_page() as PlayScreen
	assert_eq(screen.game.daily, TODAY)
	assert_eq(screen.game.mode, &"spider_1")
	assert_eq(screen.game.deal, Helper.library().daily_deal(&"spider_1", TODAY))
	# Back on the choice, the card says "In progress" and its button continues that game.
	app.pop_page()
	choice = app.top_page() as GameChoice
	choice.refresh()
	assert_eq(choice.daily_states[&"spider_1"], Texts.IN_PROGRESS)
	var again: TapButton = choice.daily_buttons[&"spider_1"]
	assert_eq(again.text, Texts.CONTINUE)


# The HUD ---------------------------------------------------------------------------------------------


func test_every_hud_control_is_a_touch_target_inside_its_room_in_every_layout() -> void:
	for mode: StringName in Modes.ALL:
		for layout: TableLayout in Helper.all_layouts(mode):
			var hud: PlayHud = PlayHud.new()
			hud.place(layout)
			var rooms: Array[Rect2] = layout.hud_rects.duplicate()
			var where: String = "%s landscape %s left %s" % [mode, layout.landscape, layout.left_handed]
			for button: TapButton in hud.touch_targets():
				var rect: Rect2 = Rect2(button.position, button.size)
				assert_true(rect.size.x >= Layout.MIN_TOUCH - 0.01 and rect.size.y >= Layout.MIN_TOUCH - 0.01, "%s: %s is under 160 lpx" % [where, button.text])
				var inside: bool = false
				for room: Rect2 in rooms:
					if Helper.inside(room, rect):
						inside = true
				assert_true(inside, "%s: %s is outside the HUD room" % [where, button.text])
				for pile: int in layout.pile_rects.size():
					assert_false(Helper.overlaps(rect, layout.pile_rects[pile]) or Helper.overlaps(rect, layout.touch_rect(pile)), "%s: %s covers pile %d" % [where, button.text, pile])
			var info: Rect2 = hud.info_rect
			assert_true(Helper.inside(layout.hud_rects[0], info), "%s: the info text is inside the top room" % where)
			if hud.free_spare.size != Vector2.ZERO:
				assert_true(Helper.inside(layout.spare, hud.free_spare), "%s: the room left for the coffee button is inside the spare room" % where)
				assert_true(hud.free_spare.size.x >= Layout.MIN_TOUCH and hud.free_spare.size.y >= Layout.MIN_TOUCH)
			hud.free()


func test_the_hud_buttons_show_their_costs_before_the_tap_and_never_depend_on_points() -> void:
	var screen: PlayScreen = start(&"klondike_1")
	assert_eq(screen.hud.hint_button.text, "Hint 20")
	assert_eq(screen.hud.check_button.text, Texts.check_label(true), "stacked on a 160 lpx button")
	assert_eq(Texts.check_label(false), "Can I still win? 20")
	assert_false(screen.hud.hint_button.disabled, "never disabled for lack of points")
	assert_false(screen.hud.check_button.disabled)
	assert_true(screen.hud.undo_button.disabled, "nothing to undo yet")
	assert_false(screen.hud.finish_button.visible)
	assert_eq(screen.hud.hint_button.theme_type_variation, UiTheme.HUD_BUTTON)


func test_the_hud_shows_the_modes_own_counters() -> void:
	var expected: Dictionary = {&"klondike_1": "Stock 24", &"spider_1": "Runs 0 of 8", &"freecell": "Move up to 5 cards", &"tripeaks": "Stock 23"}
	for mode: StringName in expected:
		clean()
		var screen: PlayScreen = start(mode)
		assert_true(screen.hud.info_label.text.contains(expected[mode]), "%s: %s" % [mode, screen.hud.info_label.text])
		assert_true(screen.hud.info_label.text.contains("deal %d" % screen.game.deal), "the deal number")
		assert_true(screen.hud.info_label.text.contains("Score 0"), "the score")


func test_the_freecell_limit_line_is_the_rules_wording() -> void:
	var board: Board = Deal.layout(&"freecell", 1)
	assert_eq(Texts.limit_text(board), "Move up to 5 cards")
	assert_eq(Texts.limit_text(Deal.layout(&"klondike_1", 1)), "")


func test_the_timer_shows_only_when_the_setting_is_on() -> void:
	var app: App = make_app()
	var screen: PlayScreen = start(&"klondike_1", app)
	tap_pile(screen, 0)
	screen.tick(0.25)
	assert_false(screen.hud.info_label.text.contains(":"), "hidden by default")
	var changed: Settings = app.settings.copy()
	changed.show_timer = true
	app.apply_settings(changed)
	assert_true(screen.hud.info_label.text.contains("0:00"), "shown when the row is on")
	assert_eq(Texts.time_text(65000), "1:05")
	assert_eq(Texts.time_text(3723000), "1:02:03")


# The damaged message ------------------------------------------------------------------------------


func test_the_damaged_message_is_shown_in_the_themed_font() -> void:
	var app: App = App.new()
	app.save_dir = DIR
	app.make_audio = false
	app.library_root = "res://tests/ui/no_such_library"
	apps.append(app)
	app.build()
	assert_true(app.damaged)
	assert_not_null(app.theme, "the theme is applied before the message")
	assert_not_null(app.theme.default_font)
	var found: Label = null
	for page: Node in app.get_child(0).get_children():
		var label: Label = page as Label
		if label != null and label.text == App.DAMAGED_TEXT:
			found = label
	assert_not_null(found)
	assert_eq(found.theme_type_variation, UiTheme.HEADING, "styled by the theme, not by a size of its own")
	assert_false(found.has_theme_font_size_override("font_size"))
