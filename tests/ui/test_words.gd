# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/ui/play_base.gd"
## The words and flows of RULES 21: End game and the "Game ended" screen, Next deal of the same
## kind, Play again, "(Random)" after a random deal's number, Rows left, Checking and the FreeCell
## limit message.


func _ended_panel(app: App, screen: PlayScreen) -> EndPanel:
	screen.ask_end_game()
	if app.top_modal() is ConfirmDialog:
		(app.top_modal() as ConfirmDialog).confirm()
	return app.top_modal() as EndPanel


func test_the_texts_of_rules_21_are_the_ones_in_use() -> void:
	assert_eq(Texts.GAME_IN_PROGRESS, "Game in progress")
	assert_eq(Texts.GAME_ENDED, "Game ended")
	assert_eq(Texts.CHECKING, "Checking")
	assert_eq(Texts.LOOKING, "Looking")
	assert_eq(Texts.END_BUTTON, "End game")
	assert_eq(Texts.END_TITLE, "End this game?")
	assert_eq(Texts.END_TEXT, "It will count as not won.")
	assert_eq(Texts.FULL_HISTORY, "This game has reached its move limit. Use Undo or Restart deal to keep playing.")
	assert_eq(Texts.over_limit(1), "You can move up to 1 card right now.")
	assert_eq(Texts.over_limit(4), "You can move up to 4 cards right now.")
	assert_eq(Texts.deal_text(4417, &""), "deal 4417")
	assert_eq(Texts.deal_text(4417, &"random"), "deal 4417 (Random)")
	assert_eq(Texts.deal_text(4417, &"random", true), "Deal 4417 (Random)")
	assert_eq(Texts.deal_text(4417, &"easier"), "deal 4417 (Easier)")
	assert_eq(Texts.deal_text(4417, &"harder", true), "Deal 4417 (Harder)")
	assert_eq(Texts.LEVEL_NOTE, "Easier means our solver's quick first search won the deal. The solver sees every card.")


func test_while_a_check_runs_its_button_says_checking_and_a_hint_says_looking() -> void:
	var screen: PlayScreen = start(&"klondike_1")
	screen.hud.set_buttons(false, false, false, true, false)
	assert_eq(screen.hud.check_button.text, Texts.CHECKING)
	assert_eq(screen.hud.hint_button.text, Texts.hint_label())
	screen.hud.set_buttons(false, false, true, false, false)
	assert_eq(screen.hud.hint_button.text, Texts.LOOKING)
	assert_eq(screen.hud.check_button.text, Texts.check_label(true))


func test_spider_counts_rows_left() -> void:
	var screen: PlayScreen = start(&"spider_1")
	assert_true(screen.hud.info_label.text.contains("Rows left 5"), screen.hud.info_label.text)
	assert_false(screen.hud.info_label.text.contains("Deals left"))


func test_a_random_deal_says_so_on_the_play_screen_the_continue_card_and_the_end_screen() -> void:
	var app: App = make_app()
	app.push_page(Control.new())
	app.request_random(&"klondike_1")
	var screen: PlayScreen = app.top_page() as PlayScreen
	assert_true(screen.is_random())
	assert_true(screen.hud.info_label.text.contains("deal %d (Random)" % screen.game.deal), screen.hud.info_label.text)
	var choice: GameChoice = GameChoice.create(app)
	var shown: bool = false
	for child: Node in choice._content.find_children("*", "Label", true, false):
		if (child as Label).text.contains("(Random)"):
			shown = true
	assert_true(shown, "the Continue card says Random")
	choice.free()
	var panel: EndPanel = _ended_panel(app, screen)
	assert_true(panel.shows_text("Klondike Draw 1, deal %d (Random)" % screen.game.deal))
	app.close_all_modals()
	var winnable: PlayScreen = start(&"freecell", app)
	assert_false(winnable.is_random())
	assert_false(winnable.hud.info_label.text.contains("Random"))


func test_next_deal_gives_the_same_kind_of_deal() -> void:
	var app: App = make_app()
	var first: PlayScreen = start(&"klondike_1", app)
	var panel: EndPanel = _ended_panel(app, first)
	panel.next_deal()
	var second: PlayScreen = app.top_page() as PlayScreen
	assert_false(second.is_random(), "a winnable deal is followed by a winnable deal")
	assert_true(app.library.has(&"klondike_1", second.game.deal))
	app.request_random(&"klondike_1")
	var random: PlayScreen = app.top_page() as PlayScreen
	assert_true(random.is_random())
	var after_random: EndPanel = _ended_panel(app, random)
	after_random.next_deal()
	var third: PlayScreen = app.top_page() as PlayScreen
	assert_true(third.is_random(), "a random deal is followed by a random deal")
	assert_eq(third.game.mode, &"klondike_1")


func test_play_again_deals_the_same_deal_as_a_new_game_and_a_daily_has_no_play_again() -> void:
	var app: App = make_app()
	var screen: PlayScreen = start(&"spider_1", app)
	var deal: int = screen.game.deal
	var old_serial: int = screen.game.serial
	var panel: EndPanel = _ended_panel(app, screen)
	assert_not_null(panel.button_named(Texts.PLAY_AGAIN))
	panel.play_again()
	var again: PlayScreen = app.top_page() as PlayScreen
	assert_eq(again.game.deal, deal)
	assert_eq(again.game.mode, &"spider_1")
	assert_true(again.game.serial > old_serial, "a new game")
	app.close_all_modals()
	app.request_daily(&"tripeaks")
	var daily: PlayScreen = app.top_page() as PlayScreen
	assert_ne(daily.game.daily, "")
	var daily_panel: EndPanel = _ended_panel(app, daily)
	assert_null(daily_panel.button_named(Texts.PLAY_AGAIN), "RULES 21.7.3: a daily leaves Play again out")
	assert_not_null(daily_panel.button_named(Texts.NEXT_DEAL))
	assert_not_null(daily_panel.button_named(Texts.SHOW_ME_HOW))
	assert_not_null(daily_panel.button_named(Texts.CHOOSE_GAME))


func test_after_end_game_the_game_is_over_and_the_board_takes_no_input() -> void:
	var app: App = make_app()
	var screen: PlayScreen = start(&"klondike_1", app)
	tap_pile(screen, 0)
	var moves: int = screen.game.move_count()
	var panel: EndPanel = _ended_panel(app, screen)
	assert_true(panel.shows_text(Texts.GAME_ENDED))
	assert_false(panel.shows_text("Score %d" % screen.game.score()), "no score line after End game (RULES 21.7.2)")
	app.close_all_modals()
	tap_pile(screen, 0)
	screen.request_undo()
	screen.request_hint()
	assert_eq(screen.game.move_count(), moves, "nothing moves after End game")
	assert_true(screen.hud.undo_button.disabled and screen.hud.hint_button.disabled and screen.hud.check_button.disabled)
	screen.open_pause()
	assert_true(app.top_modal() is EndPanel, "Menu and Back show the end screen again")
	assert_eq(app.modal_count(), 1)


func test_the_freecell_message_names_the_limit_that_refused_the_move() -> void:
	var screen: PlayScreen = start(&"freecell")
	var limits: Vector2i = Rules.freecell_limits(screen.game.board)
	screen._react(Rules.OVER_LIMIT, 8, 0)
	assert_eq(screen.message(), Texts.over_limit(limits.x), "a group that cannot be lifted: the limit onto a card")
	screen._clear_message()
	assert_ne(limits.x, 1, "the two limits differ here, so the test can tell them apart")
	screen._react(Rules.OVER_LIMIT, 8, 0, true)
	assert_eq(screen.message(), Texts.over_limit(maxi(1, limits.y)), "a failed drop into an empty column: the lower limit")


func _source_files() -> PackedStringArray:
	var result: PackedStringArray = PackedStringArray()
	for folder: String in ["res://src/ui", "res://src/app"]:
		for file_name: String in DirAccess.get_files_at(folder):
			if file_name.ends_with(".gd"):
				result.append(folder.path_join(file_name))
	return result


func test_the_fixed_words_of_claude_md_are_the_only_forms_in_src_ui_and_src_app() -> void:
	assert_eq(AboutText.COPYRIGHT, "Copyright 2026 Play, Inc.")
	assert_eq(AboutText.MADE_BY, "Made by Bart Basi")
	assert_eq(AboutText.ROWS[0][2], "GNU GPL version 3, with additional terms")
	assert_true(AboutText.LICENSES.contains("with additional terms"))
	var files: PackedStringArray = _source_files()
	assert_true(files.size() > 30, "the scan found the source files")
	for path: String in files:
		var text: String = FileAccess.get_file_as_string(path)
		for line: String in text.split("\n"):
			if line.begins_with("# Fair Deal Solitaire. Copyright 2026 Play, Inc.") or line.begins_with("# Free software under the GNU GPL"):
				continue
			var lower: String = line.to_lower()
			for drift: String in ["added terms", "extra terms", "extra conditions", "added conditions", "two additional", "three additional", "2 additional", "3 additional", "additional conditions"]:
				assert_false(lower.contains(drift), "%s: drift from \"with additional terms\": %s" % [path, line.strip_edges()])
			var at: int = line.find("Copyright ")
			while at >= 0:
				if not line.substr(at).begins_with("Copyright 2026 Play, Inc."):
					# A comment about a license's own copyright lines is not the app's line.
					if not (line.strip_edges().begins_with("##") or line.contains("get_copyright_info") or line.contains("Copyright: %s")):
						fail("%s: the copyright line must read exactly \"Copyright 2026 Play, Inc.\": %s" % [path, line.strip_edges()])
				at = line.find("Copyright ", at + 1)
			var made: int = line.find("Made by")
			while made >= 0:
				if not line.substr(made).begins_with("Made by Bart Basi"):
					fail("%s: it must read \"Made by Bart Basi\": %s" % [path, line.strip_edges()])
				made = line.find("Made by", made + 1)
