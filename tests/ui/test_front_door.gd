# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/ui/play_base.gd"
## The front door with its brand art (playbook 6.1, ARCH 10.1.1): the gear, the wordmark, the
## illustration, Play, Statistics, Info, About and Buy me a coffee, in every window.

const WINDOWS: Array = [
	["cover", Vector2(1080.0, 2767.0), Rect2(0.0, 102.0, 1080.0, 2601.0)],
	["inner", Vector2(1998.0, 2400.0), Rect2(0.0, 0.0, 1998.0, 2261.0)],
	["wide", Vector2(2400.0, 1080.0), Rect2(0.0, 0.0, 2400.0, 1016.0)],
]


func _door(window: Vector2 = Helper.COVER_VIEWPORT, safe: Rect2 = Helper.COVER_SAFE, calm: bool = true) -> FrontDoor:
	var app: App = make_app(window, safe)
	app.settings.reduce_motion = calm
	app.show_front_door()
	return app.top_page() as FrontDoor


func _rect(control: Control) -> Rect2:
	return Rect2(control.position, control.size)


func _all(door: FrontDoor) -> Array[Control]:
	return [door.settings_button, door.wordmark, door.fan, door.play_button, door.stats_button, door.info_button, door.about_button, door.coffee_button]


func test_every_control_is_inside_the_safe_area_clear_of_the_others_and_a_touch_target() -> void:
	for entry: Array in WINDOWS:
		clean()
		var window: Vector2 = entry[1]
		var safe: Rect2 = entry[2]
		var door: FrontDoor = _door(window, safe)
		var where: String = entry[0]
		var controls: Array[Control] = _all(door)
		for control: Control in controls:
			assert_true(safe.encloses(_rect(control).grow(0.01)), "%s: %s inside the safe area" % [where, control.name])
		for button: Control in [door.settings_button, door.play_button, door.stats_button, door.info_button, door.about_button, door.coffee_button]:
			assert_true(button.size.x >= Layout.MIN_TOUCH - 0.01 and button.size.y >= Layout.MIN_TOUCH - 0.01, "%s: a touch target %s" % [where, button.size])
		for i: int in controls.size():
			for j: int in range(i + 1, controls.size()):
				assert_false(Helper.overlaps(_rect(controls[i]), _rect(controls[j])), "%s: %d and %d overlap" % [where, i, j])
		assert_true(door.fan.size.y >= 580.0 - 0.01 or door.fan.size.y >= safe.size.y - 1200.0, "%s: the fan has its room, %s" % [where, door.fan.size])
		assert_true(door.coffee_button.position.y > door.about_button.position.y, "%s: coffee at the bottom" % where)
		assert_true(door.settings_button.position.x > door.play_button.position.x, "%s: the gear is at the right" % where)
		assert_true(door.settings_button.position.y < door.play_button.position.y, "%s: and above" % where)


func test_the_fan_keeps_cards_at_least_a_full_index_wide_in_every_window() -> void:
	for entry: Array in WINDOWS:
		clean()
		var door: FrontDoor = _door(entry[1], entry[2])
		var card: Vector2 = door.fan.cards[0].size
		assert_true(card.x >= 100.0 - 0.01, "%s: a card %s wide" % [entry[0], card.x])
		for fanned: FrontDoor in [door]:
			assert_eq(fanned.fan.cards.size(), BrandArt.ILLUSTRATION.size())


func test_the_buttons_open_settings_statistics_info_and_about_and_change_nothing() -> void:
	var door: FrontDoor = _door()
	var app: App = door.app
	var settings: Dictionary = app.settings.to_data()
	var progress: Dictionary = app.progress.to_data()
	var pairs: Array = [[door.settings_button, SettingsScreen], [door.stats_button, StatsScreen], [door.info_button, InfoScreen], [door.about_button, AboutScreen]]
	for pair: Array in pairs:
		(pair[0] as TapButton).tapped.emit()
		assert_true(is_instance_of(app.top_page(), pair[1]), "%s opens its page" % (pair[0] as Control).name)
		app.handle_back()
		assert_eq(app.top_page(), door, "back to the front door")
	assert_eq(app.settings.to_data(), settings, "RULES 14: opening anything from the front door changes nothing")
	assert_eq(app.progress.to_data(), progress)
	assert_true(opened.is_empty())
	door.coffee_button.tapped.emit()
	assert_eq(opened, [Links.COFFEE_URL] as Array[String])
	assert_eq(app.page_count(), 1)


func test_under_reduce_motion_the_fan_lies_fanned_from_the_first_frame_and_never_moves() -> void:
	var door: FrontDoor = _door(Helper.COVER_VIEWPORT, Helper.COVER_SAFE, true)
	assert_eq(door.fan.t, 1.0)
	assert_false(door.fan.playing())
	assert_false(door.fan.is_processing())
	var area: Rect2 = Rect2(Vector2.ZERO, door.fan.size)
	for i: int in door.fan.cards.size():
		assert_eq(door.fan.cards[i].position, BrandArt.illustration_rect(area, i, 1.0).position)
	var before: PackedVector2Array = PackedVector2Array()
	for card: CardFan.FanCard in door.fan.cards:
		before.append(card.position)
	door.fan.tick(0.5)
	for i: int in door.fan.cards.size():
		assert_eq(door.fan.cards[i].position, before[i])


func test_otherwise_the_fan_plays_once_in_its_time_and_then_stops_processing() -> void:
	var door: FrontDoor = _door(Helper.COVER_VIEWPORT, Helper.COVER_SAFE, false)
	var fan: CardFan = door.fan
	assert_eq(fan.t, 0.0)
	assert_true(fan.playing())
	var area: Rect2 = Rect2(Vector2.ZERO, fan.size)
	for card: CardFan.FanCard in fan.cards:
		assert_eq(card.position, BrandArt.illustration_rect(area, 0, 0.0).position, "stacked at the start")
	fan.tick(BrandArt.ILLUSTRATION_S / 2.0)
	assert_near(fan.t, 0.5, 0.0001)
	for i: int in fan.cards.size():
		assert_eq(fan.cards[i].position, BrandArt.illustration_rect(area, i, 0.5).position, "half way")
	fan.tick(BrandArt.ILLUSTRATION_S)
	assert_eq(fan.t, 1.0)
	assert_false(fan.playing())
	assert_false(fan.is_processing(), "it stops processing")
	# Buttons took no part: they stood at once and work at t = 0 as well.
	var fresh: FrontDoor = _door(Helper.COVER_VIEWPORT, Helper.COVER_SAFE, false)
	assert_eq(fresh.fan.t, 0.0)
	fresh.play_button.tapped.emit()
	assert_true(fresh.app.top_page() is GameChoice, "Play works in the first frame")


func test_a_page_closing_above_does_not_play_it_again() -> void:
	var door: FrontDoor = _door(Helper.COVER_VIEWPORT, Helper.COVER_SAFE, false)
	door.fan.tick(10.0)
	door.app.open_info()
	door.app.handle_back()
	assert_eq(door.app.top_page(), door)
	assert_eq(door.fan.t, 1.0)
	assert_false(door.fan.playing())


func test_each_card_asks_to_draw_once_and_only_a_new_size_or_look_asks_again() -> void:
	var door: FrontDoor = _door(Helper.COVER_VIEWPORT, Helper.COVER_SAFE, false)
	var fan: CardFan = door.fan
	for card: CardFan.FanCard in fan.cards:
		assert_true(card.requests <= 2, "drawn when sized, not more")
	var asked: PackedInt32Array = PackedInt32Array()
	for card: CardFan.FanCard in fan.cards:
		asked.append(card.requests)
	for i: int in 20:
		fan.tick(0.05)
	for i: int in fan.cards.size():
		assert_eq(fan.cards[i].requests, asked[i], "moving the fan draws nothing")
	fan.set_look(door.app.look())
	for i: int in fan.cards.size():
		assert_eq(fan.cards[i].requests, asked[i], "the same look draws nothing")
	var changed: Settings = door.app.settings.copy()
	changed.style = &"classic"
	changed.four_color = true
	door.app.apply_settings(changed)
	for i: int in fan.cards.size():
		assert_eq(fan.cards[i].requests, asked[i] + 1, "a new look draws once")
		assert_true(fan.cards[i].look.equals(door.app.look()), "in the player's look")
	var more: PackedInt32Array = PackedInt32Array()
	for card: CardFan.FanCard in fan.cards:
		more.append(card.requests)
	door.apply_layout(Helper.INNER_VIEWPORT, Helper.INNER_SAFE)
	var sized: bool = false
	for i: int in fan.cards.size():
		if fan.cards[i].requests > more[i]:
			sized = true
	assert_true(sized, "a new size draws again")


func test_the_wordmark_has_no_mark_here_and_follows_high_contrast() -> void:
	var door: FrontDoor = _door()
	assert_false(door.wordmark.with_mark, "the illustration says what the mark says")
	assert_false(door.wordmark.high_contrast)
	var changed: Settings = door.app.settings.copy()
	changed.high_contrast = true
	door.app.apply_settings(changed)
	assert_true(door.wordmark.high_contrast)
	assert_true(door.wordmark.size.x > 0.0 and door.wordmark.size.y > 0.0)
	assert_true(door.wordmark.size.y <= FrontDoor.WORDMARK_HEIGHT + 0.01)


func test_the_gear_is_a_quiet_square_button_drawn_in_code() -> void:
	var door: FrontDoor = _door()
	assert_eq(door.settings_button.text, "")
	assert_eq(door.settings_button.theme_type_variation, UiTheme.QUIET_BUTTON)
	var points: PackedVector2Array = GearButton.outline(Vector2(80.0, 80.0), 160.0)
	assert_eq(points.size(), GearButton.TEETH * 4 + 1)
	for point: Vector2 in points:
		assert_true(point.distance_to(Vector2(80.0, 80.0)) <= 0.5 * 160.0, "inside the button")


func test_in_two_columns_the_wordmark_and_fan_are_one_centered_group_below_the_gears_top() -> void:
	for entry: Array in WINDOWS:
		if entry[0] == "cover":
			continue
		clean()
		var window: Vector2 = entry[1]
		var safe: Rect2 = entry[2]
		var door: FrontDoor = _door(window, safe)
		var inner: Rect2 = safe.grow(-FrontDoor.MARGIN)
		var coffee_top: float = door.coffee_button.position.y
		var body: Rect2 = Rect2(inner.position, Vector2(inner.size.x, coffee_top - FrontDoor.GAP - inner.position.y))
		var top: float = door.wordmark.position.y
		var bottom: float = door.fan.position.y + door.fan.size.y
		var gear_ink_top: float = door.settings_button.position.y + 0.5 * Layout.MIN_TOUCH - GearButton.OUTER * Layout.MIN_TOUCH
		assert_true(top >= gear_ink_top - 0.01, "%s: the wordmark starts no higher than the gear's outline (%f, %f)" % [entry[0], top, gear_ink_top])
		var above: float = top - body.position.y
		var below: float = body.end.y - bottom
		assert_true(absf(above - below) <= 2.0 or above <= (0.5 - GearButton.OUTER) * Layout.MIN_TOUCH + 2.0, "%s: balanced, %f above and %f below" % [entry[0], above, below])
		assert_true(safe.encloses(Rect2(door.wordmark.position, door.wordmark.size)) and safe.encloses(Rect2(door.fan.position, door.fan.size)))
		var middle: float = door.play_button.position.y + door.play_button.size.y
		assert_true(door.play_button.position.x > door.fan.position.x + door.fan.size.x, "%s: the buttons stand right of the fan" % entry[0])
		assert_true(middle > 0.0)


func test_the_gear_has_an_accessible_name_and_a_touch_sized_box() -> void:
	var door: FrontDoor = _door()
	assert_eq(door.settings_button.accessibility_name, "Settings")
	assert_eq(door.settings_button.tooltip_text, "Settings")
	assert_true(door.settings_button.size.x >= Layout.MIN_TOUCH and door.settings_button.size.y >= Layout.MIN_TOUCH)
