# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name EndPanel extends ModalPanel
## The win screen (RULES 14.4.4, 15.4): the score and the moves, the time only when the timer
## is shown in Settings, "New best" next to any record just set, any unlock just earned, and
## how the mode stands now. Next deal starts a new winnable deal of the same mode. "Show me
## how" and the statistics screen join in round C. No shaming: nothing is marked as helped.

var play: PlayScreen = null
var mode: StringName = &""


static func open(app_root: App, screen: PlayScreen) -> EndPanel:
	var panel: EndPanel = EndPanel.new()
	panel.app = app_root
	panel.play = screen
	panel.mode = screen.game.mode
	var game: Game = screen.game
	var result: Dictionary = screen.won_result
	var best: Array = result.get("best", [])
	panel.add_title(Texts.YOU_WON)
	panel.add_text(Texts.mode_name(game.mode) + ", deal %d" % game.deal, true)
	panel.add_text("Score %d%s" % [game.score(), _new_best(best.has(&"best_score"))])
	panel.add_text("Moves %d%s" % [game.move_count(), _new_best(best.has(&"fewest_moves"))])
	if app_root.settings.show_timer:
		panel.add_text("Time %s%s" % [Texts.time_text(game.active_ms), _new_best(best.has(&"best_time"))])
	for id: StringName in result.get("unlocked", []):
		panel.add_text(Texts.NEW_TABLE if String(id).begins_with("table") else Texts.NEW_BACK)
	var stats: ModeStats = app_root.progress.stats(game.mode)
	panel.add_text("%s: won %d of %d played." % [Texts.mode_name(game.mode), stats.won, stats.played], true)
	if game.daily != "":
		panel.add_text("Daily streak: %d" % app_root.progress.daily.shown_streak(app_root.today()), true)
	panel.add_button(Texts.NEXT_DEAL, UiTheme.PRIMARY_BUTTON, panel.next_deal)
	panel.add_button(Texts.CHOOSE_GAME, &"", panel.choose_game)
	app_root.push_modal(panel)
	return panel


static func _new_best(is_new: bool) -> String:
	return "   " + Texts.NEW_BEST if is_new else ""


## A new winnable deal of the same mode. This screen's play page is replaced by the App.
func next_deal() -> void:
	var next_mode: StringName = mode
	var application: App = app
	application.close_all_modals()
	application.request_winnable(next_mode)


## Back to the game choice.
func choose_game() -> void:
	var application: App = app
	application.close_all_modals()
	application.pop_page()


func on_back() -> void:
	choose_game()
