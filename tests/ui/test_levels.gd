# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/ui/play_base.gd"
## Difficulty levels on the screens (RULES 20, ARCH 13.1, round D2). Which modes have levels is
## never read from the shipped data: every test here that needs a mode with levels and one without
## uses a fixture library (Helper.fixture_library), so taking a mode's levels away stays a data change.

var FIXTURE: String = "user://tests/ui/levels_%d" % OS.get_process_id()
## The fixture: Klondike (both modes), Spider 2 suits and FreeCell have levels. Spider 1 suit, Spider 4
## suits and TriPeaks have none. Daily modes: Klondike Draw 1 and FreeCell with, Spider 1 suit and TriPeaks without.
const WITH_LEVELS: Dictionary = {&"klondike_1": true, &"klondike_3": true, &"spider_2": true, &"freecell": true}


func after_each() -> void:
	super.after_each()
	Helper.remove_fixture(FIXTURE)


func _library(levels: Dictionary = WITH_LEVELS) -> DealLibrary:
	return Helper.fixture_library(FIXTURE, levels)


func _app(levels: Dictionary = WITH_LEVELS) -> App:
	return make_app(Helper.COVER_VIEWPORT, Helper.COVER_SAFE, _library(levels))


## The state of the clock generator, to see that a call drew nothing.
func _rng_state(app: App) -> Array[int]:
	return [app.rng._hi, app.rng._lo, app.rng._inc_hi, app.rng._inc_lo]


## Every position of every mode and level, for "nothing moved".
func _positions(app: App) -> Dictionary:
	var result: Dictionary = {}
	for mode: StringName in Modes.ALL:
		result[String(mode)] = app.progress.position(mode)
		for level: StringName in Progress.LEVELS:
			result["%s/%s" % [mode, level]] = app.progress.level_position(mode, level)
	return result


func _level_labels(root: Control) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for node: Node in root.find_children("*", "Label", true, false):
		parts.append((node as Label).text)
	return "\n".join(parts)


func _ended_panel(app: App, screen: PlayScreen) -> EndPanel:
	screen.ask_end_game()
	if app.top_modal() is ConfirmDialog:
		(app.top_modal() as ConfirmDialog).confirm()
	return app.top_modal() as EndPanel


# The two lists agree -------------------------------------------------------------------------------


func test_the_level_lists_of_the_library_and_the_progress_agree() -> void:
	assert_eq(Progress.LEVELS, DealLibrary.LEVELS)
	var expected: Array[StringName] = [Progress.ANY]
	expected.append_array(DealLibrary.LEVELS)
	assert_eq(Progress.CHOICES, expected)


# The level row -------------------------------------------------------------------------------------


func _choice(app: App) -> GameChoice:
	app.open_game_choice()
	return app.top_page() as GameChoice


func test_the_level_row_shows_only_while_the_mode_on_the_card_has_levels() -> void:
	var app: App = _app()
	var choice: GameChoice = _choice(app)
	assert_true((choice.level_boxes[&"klondike"] as Control).visible, "Draw 1 has levels")
	choice.select_mode(&"klondike_3")
	assert_true((choice.level_boxes[&"klondike"] as Control).visible, "Draw 3 has levels")
	assert_false((choice.level_boxes[&"spider"] as Control).visible, "Spider 1 suit has none")
	choice.select_mode(&"spider_2")
	assert_true((choice.level_boxes[&"spider"] as Control).visible, "2 suits shows the row")
	choice.select_mode(&"spider_4")
	assert_false((choice.level_boxes[&"spider"] as Control).visible, "4 suits hides it again")
	choice.select_mode(&"spider_2")
	assert_true((choice.level_boxes[&"spider"] as Control).visible)
	assert_true((choice.level_boxes[&"freecell"] as Control).visible)
	assert_false((choice.level_boxes[&"tripeaks"] as Control).visible, "TriPeaks has none")


func test_with_no_mode_having_levels_no_card_shows_a_row() -> void:
	var app: App = _app({})
	var choice: GameChoice = _choice(app)
	for game_id: StringName in Texts.GAMES:
		assert_false((choice.level_boxes[game_id] as Control).visible, String(game_id))


func test_the_row_has_any_easier_harder_and_the_line_of_rules_20_1_6() -> void:
	var app: App = _app()
	var choice: GameChoice = _choice(app)
	var by_choice: Dictionary = choice.level_buttons[&"freecell"]
	assert_eq(by_choice.keys(), Progress.CHOICES as Array)
	assert_eq((by_choice[&"any"] as TapButton).text, "Any")
	assert_eq((by_choice[&"easier"] as TapButton).text, "Easier")
	assert_eq((by_choice[&"harder"] as TapButton).text, "Harder")
	assert_true(_level_labels(choice.level_boxes[&"freecell"]).contains("Easier means our solver's quick first search won the deal. The solver sees every card."))
	for choice_id: StringName in by_choice:
		var button: TapButton = by_choice[choice_id]
		assert_true(button.custom_minimum_size.x >= Layout.MIN_TOUCH and button.custom_minimum_size.y >= Layout.MIN_TOUCH, "touch target")


func test_any_is_pressed_by_default_and_each_mode_shows_its_own_choice() -> void:
	var app: App = _app()
	var choice: GameChoice = _choice(app)
	var klondike: Dictionary = choice.level_buttons[&"klondike"]
	assert_true((klondike[&"any"] as TapButton).button_pressed, "Any is the default")
	app.set_level_choice(&"klondike_1", &"harder")
	app.set_level_choice(&"klondike_3", &"easier")
	choice.select_mode(&"klondike_1")
	assert_true((klondike[&"harder"] as TapButton).button_pressed)
	assert_false((klondike[&"any"] as TapButton).button_pressed)
	choice.select_mode(&"klondike_3")
	assert_true((klondike[&"easier"] as TapButton).button_pressed)
	assert_false((klondike[&"harder"] as TapButton).button_pressed)
	choice.refresh()
	assert_eq(choice.selected_mode(&"klondike"), &"klondike_3")
	assert_true(((choice.level_buttons[&"klondike"] as Dictionary)[&"easier"] as TapButton).button_pressed, "a rebuilt card keeps the choice")


func test_a_tap_saves_the_choice_and_leaves_the_game_alone() -> void:
	var app: App = _app()
	var started: Game = Game.create(&"klondike_3", 303, "", app.progress.take_serial())
	started.play(Rules.legal_moves(started.board)[0], true)
	started.started = true
	app.game = started
	var before: Dictionary = started.to_data()
	var choice: GameChoice = _choice(app)
	((choice.level_buttons[&"freecell"] as Dictionary)[&"harder"] as TapButton).tapped.emit()
	assert_eq(app.level_choice(&"freecell"), &"harder")
	assert_eq(store().load_progress().level_choice(&"freecell"), &"harder", "progress.json holds the choice")
	assert_eq(app.modal_count(), 0, "no confirm, no dialog (RULES 20.4.5)")
	assert_eq(app.game, started, "the game in progress stays")
	assert_eq(started.to_data(), before, "and is unchanged")
	assert_true(app.has_game())
	assert_eq(app.top_page(), choice, "the screen stays")


func test_a_choice_saved_for_a_mode_without_levels_counts_as_any() -> void:
	var app: App = _app()
	app.progress.set_level_choice(&"spider_1", &"harder")
	assert_eq(app.progress.level_choice(&"spider_1"), &"harder", "the progress keeps what was written")
	assert_eq(app.level_choice(&"spider_1"), Progress.ANY, "the App counts it as Any")
	app.set_level_choice(&"spider_4", &"easier")
	assert_eq(app.progress.level_choice(&"spider_4"), Progress.ANY, "a mode without levels takes no choice")
	app.set_level_choice(&"klondike_1", &"sideways")
	assert_eq(app.level_choice(&"klondike_1"), Progress.ANY, "a choice that is not Any, Easier or Harder is refused")


func test_set_level_choice_does_nothing_when_damaged() -> void:
	var app: App = App.new()
	app.save_dir = DIR
	app.make_audio = false
	app.auto_front_door = false
	app.library_root = "res://tests/ui/no_such_library"
	apps.append(app)
	app.build()
	assert_true(app.damaged)
	app.set_level_choice(&"klondike_1", &"harder")
	assert_eq(app.level_choice(&"klondike_1"), Progress.ANY)
	assert_false(FileAccess.file_exists(DIR.path_join("progress.json")), "nothing saved")


# The pick ------------------------------------------------------------------------------------------


func test_a_new_winnable_deal_at_easier_or_harder_has_that_level_and_moves_only_that_walk() -> void:
	for level: StringName in Progress.LEVELS:
		var other: StringName = &"harder" if level == &"easier" else &"easier"
		var app: App = _app()
		var library: DealLibrary = app.library
		app.set_level_choice(&"klondike_1", level)
		var single: int = app.progress.position(&"klondike_1")
		var other_position: int = app.progress.level_position(&"klondike_1", other)
		var size: int = library.level_size(&"klondike_1", level)
		var walk: int = app.progress.level_position(&"klondike_1", level)
		var rng_before: Array[int] = _rng_state(app)
		for i: int in 30:
			app.request_winnable(&"klondike_1")
			assert_eq(library.level_of(&"klondike_1", app.game.deal), level, "%s: deal %d" % [level, i])
			assert_eq(app.game.deal, library.level_deal_at(&"klondike_1", level, walk + i), "%s: the entry at the walk's position" % level)
			assert_eq(app.progress.level_position(&"klondike_1", level), (walk + i + 1) % size)
		assert_eq(app.progress.position(&"klondike_1"), single, "the single position does not move in a mode with levels")
		assert_eq(app.progress.level_position(&"klondike_1", other), other_position, "the other level does not move")
		assert_eq(_rng_state(app), rng_before, "no draw for Easier or Harder")


func test_any_is_seeded_and_the_same_progress_and_seed_give_the_same_deals() -> void:
	var first: App = _app()
	var second: App = _app()   # built from the saves the first one made: the same positions, no draws at launch
	assert_eq(_positions(first), _positions(second))
	first.rng = Pcg32.new(77, 7)
	second.rng = Pcg32.new(77, 7)
	var kinds: Dictionary = {}
	for i: int in 40:
		first.request_winnable(&"freecell")
		second.request_winnable(&"freecell")
		assert_eq(first.game.deal, second.game.deal, "deal %d" % i)
		kinds[first.library.level_of(&"freecell", first.game.deal)] = true
	assert_eq(kinds.size(), 2, "Any gave both levels over 40 deals")
	assert_eq(_positions(first), _positions(second))


func test_a_mixed_run_of_any_and_a_level_gives_every_deal_of_a_level_before_a_repeat() -> void:
	var app: App = _app()
	var library: DealLibrary = app.library
	var choices: Array[StringName] = [&"any", &"easier", &"any", &"harder", &"any", &"any", &"easier"]
	var sequences: Dictionary = {&"easier": [], &"harder": []}
	for i: int in 300:
		app.set_level_choice(&"spider_2", choices[i % choices.size()])
		app.request_winnable(&"spider_2")
		var deal: int = app.game.deal
		(sequences[library.level_of(&"spider_2", deal)] as Array).append(deal)
	for level: StringName in Progress.LEVELS:
		var seen: Array = sequences[level]
		var size: int = library.level_size(&"spider_2", level)
		assert_true(seen.size() >= 2 * size, "%s: the walk wrapped (%d deals of %d)" % [level, seen.size(), size])
		for i: int in size:
			assert_eq(seen.slice(0, size).count(seen[i]), 1, "%s: no repeat inside one pass" % level)
		for i: int in range(size, seen.size()):
			assert_eq(seen[i], seen[i - size], "%s: a deal comes again only after every other one of its level" % level)


func test_a_mode_without_levels_walks_its_single_position() -> void:
	var app: App = _app()
	var library: DealLibrary = app.library
	var position: int = app.progress.position(&"spider_1")
	for i: int in 5:
		app.request_winnable(&"spider_1")
		assert_eq(app.game.deal, library.deal_at(&"spider_1", position + i), "RULES 20.5.6")
	assert_eq(app.progress.position(&"spider_1"), (position + 5) % library.size(&"spider_1"))
	for level: StringName in Progress.LEVELS:
		assert_eq(app.progress.level_position(&"spider_1", level), -1, "no level position is picked for it")


func test_launch_picks_each_levels_position_for_a_mode_with_levels_only() -> void:
	var app: App = _app()
	for mode: StringName in Modes.ALL:
		for level: StringName in Progress.LEVELS:
			var picked: int = app.progress.level_position(mode, level)
			if app.library.has_levels(mode):
				assert_true(picked >= 0 and picked < app.library.level_size(mode, level), "%s %s" % [mode, level])
			else:
				assert_eq(picked, -1, "%s %s" % [mode, level])
	var saved: Progress = store().load_progress()
	assert_eq(saved.level_position(&"klondike_1", &"easier"), app.progress.level_position(&"klondike_1", &"easier"), "saved at launch")
	# The draws come after the library positions, in Modes.ALL order, easier before harder (ARCH 3.6).
	var rng: Pcg32 = Pcg32.new(SEED, 7)
	for mode: StringName in Modes.ALL:
		assert_eq(app.progress.position(mode), rng.below(app.library.size(mode)), "%s: library position" % mode)
	for mode: StringName in Modes.ALL:
		if app.library.has_levels(mode):
			for level: StringName in Progress.LEVELS:
				assert_eq(app.progress.level_position(mode, level), rng.below(app.library.level_size(mode, level)), "%s %s" % [mode, level])


func test_typed_numbers_dailies_play_again_and_restart_move_no_position_and_draw_nothing() -> void:
	var app: App = _app()
	var library: DealLibrary = app.library
	var positions: Dictionary = _positions(app)
	var rng_before: Array[int] = _rng_state(app)
	app.request_number(&"klondike_1", library.deal_at(&"klondike_1", 3))
	app.request_number(&"klondike_1", 424242)
	app.request_daily(&"freecell")
	app.request_daily(&"freecell")   # the Daily Deal card's Play again
	var screen: PlayScreen = app.top_page() as PlayScreen
	var panel: EndPanel = _ended_panel(app, screen)
	assert_null(panel.button_named(Texts.PLAY_AGAIN), "a daily has no Play again on its end screen; a typed number does, next")
	app.close_all_modals()
	app.request_number(&"spider_2", library.deal_at(&"spider_2", 4))
	screen = app.top_page() as PlayScreen
	panel = _ended_panel(app, screen)
	panel.play_again()
	screen = app.top_page() as PlayScreen
	screen.restart_deal()
	assert_eq(_positions(app), positions, "no position moved (RULES 20.5.5)")
	assert_eq(_rng_state(app), rng_before, "and the clock generator was not asked")


func test_next_deal_deals_at_the_level_choice_after_a_winnable_deal_a_daily_and_a_typed_library_number() -> void:
	var app: App = _app()
	var library: DealLibrary = app.library
	app.set_level_choice(&"freecell", &"harder")
	var openers: Array[Callable] = [
		func() -> void: app.request_winnable(&"freecell"),
		func() -> void: app.request_daily(&"freecell"),
		func() -> void: app.request_number(&"freecell", library.deal_at(&"freecell", 5)),
	]
	for start_deal: Callable in openers:
		start_deal.call()
		var screen: PlayScreen = app.top_page() as PlayScreen
		var panel: EndPanel = _ended_panel(app, screen)
		for level: StringName in [&"harder", &"easier"]:
			app.set_level_choice(&"freecell", level)
			var walk: int = app.progress.level_position(&"freecell", level)
			panel.next_deal()
			var next: PlayScreen = app.top_page() as PlayScreen
			assert_eq(library.level_of(&"freecell", next.game.deal), level, "Next deal follows the choice")
			assert_eq(app.progress.level_position(&"freecell", level), (walk + 1) % library.level_size(&"freecell", level))
			panel = _ended_panel(app, next)
	app.request_random(&"freecell")
	var random: PlayScreen = app.top_page() as PlayScreen
	var after_random: EndPanel = _ended_panel(app, random)
	after_random.next_deal()
	assert_true((app.top_page() as PlayScreen).is_random(), "after a random deal it is random")


# The words -----------------------------------------------------------------------------------------


func test_the_play_screen_names_the_level_in_portrait_and_landscape() -> void:
	for landscape: bool in [false, true]:
		var app: App = _app() if not landscape else make_app(Helper.INNER_VIEWPORT, Helper.INNER_SAFE, _library())
		for level: StringName in Progress.LEVELS:
			app.set_level_choice(&"freecell", level)
			app.request_winnable(&"freecell")
			var screen: PlayScreen = app.top_page() as PlayScreen
			assert_eq(screen.layout.landscape, landscape)
			var tag: String = "(%s)" % Texts.level_name(level)
			var expected: String = ("Deal %d %s" if landscape else "FreeCell, deal %d %s") % [screen.game.deal, tag]
			assert_true(screen.hud.info_label.text.contains(expected), "%s: %s" % [expected, screen.hud.info_label.text])
			assert_false(screen.hud.info_label.text.contains("Random"))


func test_a_library_deal_of_a_mode_without_levels_shows_no_tag_and_a_random_deal_still_does() -> void:
	var app: App = _app()
	app.request_winnable(&"tripeaks")
	var plain: PlayScreen = app.top_page() as PlayScreen
	assert_eq(plain.deal_tag(), &"")
	assert_true(plain.hud.info_label.text.contains("TriPeaks, deal %d" % plain.game.deal))
	assert_false(plain.hud.info_label.text.contains("("), plain.hud.info_label.text)
	app.request_random(&"klondike_1")
	var random: PlayScreen = app.top_page() as PlayScreen
	assert_eq(random.deal_tag(), &"random")
	assert_true(random.hud.info_label.text.contains("deal %d (Random)" % random.game.deal))


func test_deal_tag_follows_the_library_each_time() -> void:
	var app: App = _app()
	var library: DealLibrary = app.library
	assert_eq(app.deal_tag(&"klondike_1", 424242), &"random")
	assert_eq(app.deal_tag(&"klondike_1", library.level_deal_at(&"klondike_1", &"easier", 2)), &"easier")
	assert_eq(app.deal_tag(&"klondike_1", library.level_deal_at(&"klondike_1", &"harder", 2)), &"harder")
	assert_eq(app.deal_tag(&"spider_1", library.deal_at(&"spider_1", 2)), &"", "a library deal of a mode without levels")
	# A typed number that is in the library shows its level.
	var typed: int = library.level_deal_at(&"klondike_3", &"harder", 1)
	app.request_number(&"klondike_3", typed)
	assert_true((app.top_page() as PlayScreen).hud.info_label.text.contains("deal %d (Harder)" % typed))


func test_the_continue_card_and_both_end_screens_name_the_level() -> void:
	var app: App = _app()
	app.set_level_choice(&"klondike_1", &"harder")
	app.request_winnable(&"klondike_1")
	var screen: PlayScreen = app.top_page() as PlayScreen
	var deal: int = screen.game.deal
	var choice: GameChoice = GameChoice.create(app)
	assert_true(_level_labels(choice).contains("Klondike Draw 1, deal %d (Harder)" % deal), "the Continue card")
	choice.free()
	var ended: EndPanel = _ended_panel(app, screen)
	assert_true(ended.shows_text("Klondike Draw 1, deal %d (Harder)" % deal), "Game ended")
	app.close_all_modals()
	screen.won_result = {}
	var won: EndPanel = EndPanel.open(app, screen, true)
	assert_true(won.shows_text("Klondike Draw 1, deal %d (Harder)" % deal), "You won")
	app.close_all_modals()
	app.request_winnable(&"spider_1")
	var plain: PlayScreen = app.top_page() as PlayScreen
	var plain_end: EndPanel = _ended_panel(app, plain)
	assert_true(plain_end.shows_text("Spider 1 suit, deal %d" % plain.game.deal), "no tag without levels")


func test_a_saved_game_loaded_by_a_new_app_shows_its_level() -> void:
	var first: App = _app()
	first.set_level_choice(&"klondike_3", &"easier")
	first.request_winnable(&"klondike_3")
	var deal: int = first.game.deal
	var second: App = _app()
	assert_not_null(second.game, "the saved game came back")
	assert_eq(second.game.deal, deal)
	assert_eq(second.deal_tag(&"klondike_3", deal), &"easier", "the level is looked up, never saved")
	second.continue_game()
	assert_true((second.top_page() as PlayScreen).hud.info_label.text.contains("deal %d (Easier)" % deal))
	var choice: GameChoice = GameChoice.create(second)
	assert_true(_level_labels(choice).contains("Klondike Draw 3, deal %d (Easier)" % deal))
	choice.free()


func test_the_replay_title_names_the_level() -> void:
	var app: App = _app()
	var deal: int = app.library.level_deal_at(&"freecell", &"harder", 0)
	app.open_replay(&"freecell", deal)   # a fixture has no lines, so it fails at once, with its title
	var replay: ReplayScreen = app.top_page() as ReplayScreen
	assert_true(replay.info_label.text.contains("FreeCell, deal %d (Harder)" % deal), replay.info_label.text)


## The name label of one row of the Daily Deal card.
func _daily_name(choice: GameChoice, mode: StringName) -> String:
	var row: Node = (choice.daily_buttons[mode] as Control).get_parent()
	return ((row.get_child(0) as Control).get_child(0) as Label).text


func test_the_daily_deal_card_shows_the_level_beside_a_mode_that_has_levels() -> void:
	var app: App = _app()
	var library: DealLibrary = app.library
	var choice: GameChoice = _choice(app)
	var text: String = _level_labels(choice)
	for mode: StringName in Daily.MODES:
		var level: StringName = library.level_of(mode, library.daily_deal(mode, TODAY))
		if library.has_levels(mode):
			assert_true(level == &"easier" or level == &"harder", "a daily of a mode with levels has one")
			assert_true(text.contains("%s (%s)" % [Texts.mode_name(mode), Texts.level_name(level)]), String(mode))
		else:
			assert_eq(level, &"")
	assert_eq(Texts.mode_with_level(&"freecell", &"easier"), "FreeCell (Easier)")
	assert_eq(Texts.mode_with_level(&"tripeaks", &""), "TriPeaks")
	for mode: StringName in Daily.MODES:
		var shown: String = _daily_name(choice, mode)
		if library.has_levels(mode):
			assert_true(shown.begins_with(Texts.mode_name(mode) + " ("), shown)
		else:
			assert_eq(shown, Texts.mode_name(mode), "the name alone")
	var plain: App = _app({})
	var plain_choice: GameChoice = _choice(plain)
	for mode: StringName in Daily.MODES:
		assert_eq(_daily_name(plain_choice, mode), Texts.mode_name(mode), "%s: the name alone when no mode has levels" % mode)


func test_the_level_never_changes_which_deal_is_the_daily() -> void:
	var app: App = _app()
	var expected: int = app.library.daily_deal(&"freecell", TODAY)
	app.set_level_choice(&"freecell", &"harder")
	app.request_daily(&"freecell")
	assert_eq(app.game.deal, expected)
	assert_eq(app.game.daily, TODAY)


func test_the_longest_deal_line_fits_the_top_bar_on_the_cover() -> void:
	var app: App = _app()
	var screen: PlayScreen = start(&"klondike_1", app)
	var tag: StringName = &"harder"
	var line: String = "Daily: %s, %s" % [Texts.mode_name(&"klondike_1"), Texts.deal_text(999999, tag)]
	assert_eq(line, "Daily: Klondike Draw 1, deal 999999 (Harder)")
	assert_eq(line.length(), 44)
	# One probe label in the HUD's own look, no wrapping: its size is the size of the text.
	var probe: Label = Label.new()
	probe.theme = app.theme
	probe.theme_type_variation = UiTheme.HUD_LABEL
	probe.text = "
".join(PackedStringArray([line, "Score 1234   Moves 321   59:59", "Stock 24"]))
	var room: Rect2 = screen.hud.info_rect
	assert_true(probe.get_minimum_size().x <= room.size.x, "the longest line is %d lpx, the bar has %d" % [probe.get_minimum_size().x, room.size.x])
	assert_true(probe.get_minimum_size().y <= room.size.y, "three lines are %d lpx high, the bar has %d" % [probe.get_minimum_size().y, room.size.y])
	probe.free()


# The other screens ---------------------------------------------------------------------------------


func test_the_deal_number_dialog_shows_no_level() -> void:
	var app: App = _app()
	var deal: int = app.library.level_deal_at(&"klondike_1", &"harder", 1)
	app.open_number_dialog(&"klondike_1")
	var dialog: DealNumberDialog = app.top_modal() as DealNumberDialog
	dialog.field.text = str(deal)
	dialog.field.text_changed.emit(dialog.field.text)
	assert_eq(dialog.kind_label.text, Texts.WINNABLE_NOTE, "the winnable line only")
	for node: Node in dialog.find_children("*", "Label", true, false):
		var text: String = (node as Label).text
		assert_false(text.contains("Easier") or text.contains("Harder"), "no level in the dialog: %s" % text)
	for button: TapButton in dialog.buttons():
		assert_false(button.text.contains("Easier") or button.text.contains("Harder"))


# Info ----------------------------------------------------------------------------------------------


func test_info_lists_the_modes_with_levels_from_the_library() -> void:
	var app: App = _app()
	app.open_info()
	var text: String = _level_labels(app.top_page())
	assert_true(text.contains("In Klondike, Spider 2 suits and FreeCell, winnable deals have a level: Easier or Harder."), "the fixture's list")
	assert_true(text.contains("Deals in the other games and modes have no levels."))
	assert_true(text.find("Random deals are any shuffle at all.") < text.find("In Klondike"), "after the random paragraph")
	assert_true(text.find("In Klondike") < text.find("Restart takes you back"), "before the restart paragraph")


func test_info_follows_the_shipped_library_without_naming_its_modes() -> void:
	var app: App = make_app()
	var with_levels: Array[StringName] = []
	for mode: StringName in Modes.ALL:
		if Helper.library().has_levels(mode):
			with_levels.append(mode)
	app.open_info()
	var text: String = _level_labels(app.top_page())
	var paragraphs: PackedStringArray = InfoText.level_paragraphs(with_levels)
	for paragraph: String in paragraphs:
		assert_true(text.contains(paragraph), paragraph)
	assert_eq(text.contains("winnable deals have a level"), not with_levels.is_empty())


func test_info_leaves_the_level_paragraphs_out_when_no_mode_has_levels() -> void:
	var app: App = _app({})
	app.open_info()
	var text: String = _level_labels(app.top_page())
	assert_false(text.contains("have a level"))
	assert_false(text.contains("Easier") or text.contains("Harder"))
	assert_false(text.contains("have no levels"))
	assert_true(text.contains("Random deals are any shuffle at all."))
	assert_true(text.contains("Restart takes you back"))


func test_info_leaves_the_other_modes_line_out_when_every_mode_has_levels() -> void:
	var all: Dictionary = {}
	for mode: StringName in Modes.ALL:
		all[mode] = true
	var app: App = _app(all)
	app.open_info()
	var text: String = _level_labels(app.top_page())
	assert_true(text.contains("In Klondike, Spider, FreeCell and TriPeaks, winnable deals have a level"))
	assert_false(text.contains("have no levels"))


func test_the_list_function_joins_names_as_rules_18_1_says() -> void:
	var one: Array[StringName] = [&"freecell"]
	assert_eq(InfoText.join_names(InfoText.level_names(one)), "FreeCell")
	var two: Array[StringName] = [&"klondike_1", &"klondike_3", &"tripeaks"]
	assert_eq(InfoText.join_names(InfoText.level_names(two)), "Klondike and TriPeaks")
	var three: Array[StringName] = [&"klondike_1", &"klondike_3", &"spider_2", &"freecell"]
	assert_eq(InfoText.join_names(InfoText.level_names(three)), "Klondike, Spider 2 suits and FreeCell")
	assert_eq(InfoText.join_names(PackedStringArray()), "")


func test_a_game_is_named_alone_only_when_every_one_of_its_modes_has_levels() -> void:
	var half: Array[StringName] = [&"klondike_3", &"spider_1", &"spider_2", &"spider_4"]
	assert_eq(InfoText.level_names(half), PackedStringArray(["Klondike Draw 3", "Spider"]))
	var two_suits: Array[StringName] = [&"spider_1", &"spider_4"]
	assert_eq(InfoText.level_names(two_suits), PackedStringArray(["Spider 1 suit", "Spider 4 suits"]), "two modes of one game keep their full names")
	var out_of_order: Array[StringName] = [&"tripeaks", &"freecell", &"spider_2", &"klondike_1"]
	assert_eq(InfoText.level_names(out_of_order), PackedStringArray(["Klondike Draw 1", "Spider 2 suits", "FreeCell", "TriPeaks"]), "the order of RULES 1.10")


func test_the_level_paragraphs_come_only_with_levels_and_the_other_line_only_with_a_mode_without() -> void:
	var none: Array[StringName] = []
	assert_eq(InfoText.level_paragraphs(none).size(), 0)
	var some: Array[StringName] = [&"freecell"]
	var paragraphs: PackedStringArray = InfoText.level_paragraphs(some)
	assert_eq(paragraphs.size(), 2)
	assert_true(paragraphs[0].begins_with("In FreeCell, winnable deals have a level: Easier or Harder. Our solver tries a quick search first"))
	assert_eq(paragraphs[1], "Deals in the other games and modes have no levels.")
	var every: Array[StringName] = []
	every.append_array(Modes.ALL)
	assert_eq(InfoText.level_paragraphs(every).size(), 1)


# M1 of QA round two: a slide on the level row ------------------------------------------------------


## The level row's buttons are the same TapButtons as the mode row's. A slide on one is no tap, so the
## saved choice stays. The toggle itself (no pressed look after the slide) is checked in a real scene
## tree by tests/ui/row_frames.gd, which tests/ui/test_row_buttons.gd runs.
func test_a_slide_on_a_level_button_leaves_the_saved_choice() -> void:
	var app: App = _app()
	var choice: GameChoice = _choice(app)
	var harder: TapButton = (choice.level_buttons[&"freecell"] as Dictionary)[&"harder"]
	assert_eq(app.level_choice(&"freecell"), &"any")
	for by: Vector2 in [Vector2(80.0, 0.0), Vector2(0.0, 40.0)]:
		harder._gui_input(_press(true, Vector2(10.0, 30.0)))
		var motion: InputEventMouseMotion = InputEventMouseMotion.new()
		motion.position = Vector2(10.0, 30.0) + by
		motion.relative = by
		harder._gui_input(motion)
		harder._gui_input(_press(false, Vector2(10.0, 30.0) + by))
		harder._pressed()
		assert_eq(app.level_choice(&"freecell"), &"any", "slide %s" % by)
	harder.tapped.emit()
	assert_eq(app.level_choice(&"freecell"), &"harder", "a tap picks it")


func _press(down: bool, at: Vector2) -> InputEventMouseButton:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	return event
