# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/ui/play_base.gd"
## Info (RULES 18) and Statistics (RULES 14.4).


func _all_text(screen: Control) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for node: Node in screen.find_children("*", "Label", true, false):
		parts.append((node as Label).text)
	return "\n".join(parts)


func test_info_has_the_deals_the_scores_and_every_game_and_opens_at_the_top() -> void:
	var app: App = make_app()
	app.open_info()
	var info: InfoScreen = app.top_page() as InfoScreen
	assert_not_null(info)
	var text: String = _all_text(info)
	for needle: String in ["Every deal has a number.", "Winnable deals are the default.", "Random deals are any shuffle at all.",
			"Undo is free and has no limit.", "costs 20 points", "Not sure is free.", "Klondike", "Spider", "FreeCell", "TriPeaks",
			"like a red 6 on a black 7", "Clear all eight runs to win.", "Use the four free cells", "Clear the three peaks.",
			"A King and an Ace count as next to each other.", "Points: 100 for each finished run"]:
		assert_true(text.contains(needle), needle)
	assert_eq(info.example_rows.size(), 4, "one example for each game")
	for row: CardRow in info.example_rows:
		assert_true(row.cards.size() >= 2)
	info.scroll.scroll_vertical = 500
	info.visible = false
	info.visible = true
	assert_eq(info.scroll.scroll_vertical, 0, "always scrolled to the top")
	assert_eq(info.scroll.scroll_vertical, 0)


func test_info_has_the_spider_four_suits_paragraph_of_rules_18_2_after_the_check() -> void:
	var paragraph: String = "Spider 4 suits is the hardest game to check. There the check often runs out of time and says not sure, and a hint is more often a sensible move than one we checked still leads to a win."
	assert_eq(InfoText.SCORES.size(), 4)
	assert_eq(InfoText.SCORES[3], paragraph)
	assert_true(InfoText.SCORES[2].begins_with("\"Can I still win?\""), "it comes after the check paragraph")
	var app: App = make_app()
	app.open_info()
	assert_true(_all_text(app.top_page()).contains(paragraph), "Info shows it")


func test_the_info_words_hold_no_rule_numbers_and_no_levels_yet() -> void:
	var all: String = "\n".join(InfoText.DEALS) + "\n".join(InfoText.SCORES)
	for game: Dictionary in InfoText.GAMES:
		all += game["how"] + "\n".join(game["rules"])
	assert_false(all.contains("Easier") or all.contains("Harder"), "levels are a later round")
	assert_false(all.contains("RULES"))


func test_the_info_examples_follow_the_look() -> void:
	var app: App = make_app()
	app.open_info()
	var info: InfoScreen = app.top_page() as InfoScreen
	var changed: Settings = app.settings.copy()
	changed.style = &"modern"
	changed.four_color = true
	app.apply_settings(changed)
	for row: CardRow in info.example_rows:
		assert_eq(row.look.style, &"modern")
		assert_true(row.look.four_color)


func test_pause_has_info_and_the_game_stays_while_it_is_read() -> void:
	var app: App = make_app()
	var play: PlayScreen = start(&"klondike_1", app)
	tap_pile(play, 0)
	var before: Dictionary = play.game.to_data()
	play.open_pause()
	(app.top_modal() as PausePanel).button_named(Texts.INFO).tapped.emit()
	assert_true(app.top_page() is InfoScreen)
	app.handle_back()
	assert_true(app.top_modal() is PausePanel, "Pause is back after Info")
	assert_eq(play.game.to_data(), before)


func test_statistics_show_every_row_of_rules_14_4_2_for_all_seven_modes() -> void:
	var app: App = make_app()
	app.open_stats()
	var stats: StatsScreen = app.top_page() as StatsScreen
	assert_not_null(stats)
	assert_eq(stats.values.size(), 7)
	for mode: StringName in Modes.ALL:
		var shown: Dictionary = stats.values[mode]
		assert_eq(shown["Played"], "0")
		assert_eq(shown["Win rate"], "No games yet")
		assert_eq(shown["Best time"], StatsScreen.NONE)
		assert_eq(shown["Fewest moves"], StatsScreen.NONE)
		assert_eq(shown["Hints used"], "0")
	var text: String = _all_text(stats)
	for title: String in StatsScreen.ROWS:
		assert_true(text.contains(title), title)
	assert_true(text.contains("Klondike Draw 3") and text.contains("Spider 4 suits") and text.contains("TriPeaks"))


func test_statistics_follow_the_progress_and_never_judge() -> void:
	var app: App = make_app()
	var game: Game = Game.create(&"freecell", Helper.library().deal_at(&"freecell", 0), "", app.progress.take_serial())
	game.pay_hint()
	for move: int in Helper.library().line(&"freecell", game.deal):
		game.play(move, false)
	game.undos = 2
	app.progress.record_game(game, true)
	var lost: Game = Game.create(&"freecell", 12345, "", app.progress.take_serial())
	lost.play(Rules.legal_moves(lost.board)[0], false)
	app.progress.record_game(lost, false)
	var shown: Dictionary = StatsScreen.rows_of(app.progress.stats(&"freecell"))
	assert_eq(shown["Played"], "2")
	assert_eq(shown["Won"], "1")
	assert_eq(shown["Win rate"], "50%")
	assert_eq(shown["Current streak"], "0")
	assert_eq(shown["Best streak"], "1")
	assert_eq(shown["Best score"], str(game.score()))
	assert_eq(shown["Fewest moves"], str(game.move_count()))
	assert_eq(shown["Hints used"], "1")
	assert_eq(shown["Undos used"], "2")
	assert_eq(shown["Best time"], "0:00")
	for title: String in shown:
		for word: String in ["helped", "cheat", "lost", "failed", "assist"]:
			assert_false(String(shown[title]).to_lower().contains(word))
	app.open_stats()
	var text: String = _all_text(app.top_page())
	for word: String in ["helped", "cheat", "failed", "assist", "reset"]:
		assert_false(text.to_lower().contains(word), word)
	assert_eq(StatsScreen.rows_of(ModeStats.new())["Win rate"], "No games yet")
