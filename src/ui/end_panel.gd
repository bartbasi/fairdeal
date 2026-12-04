# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name EndPanel extends ModalPanel
## The two end screens (RULES 21.7). After a win: "You won", the score and the moves, the time
## only when the timer is shown in Settings, "New best" next to any record just set, any unlock
## just earned, and how the mode stands now. After End game: "Game ended" and the deal, and
## nothing else. Both offer Next deal, Play again (not for a daily deal), Show me how and
## Choose a game. No shaming: nothing is marked as helped.

var play: PlayScreen = null
var mode: StringName = &""
var deal: int = 0
var daily: bool = false
var random: bool = false


static func open(app_root: App, screen: PlayScreen, won: bool) -> EndPanel:
	var panel: EndPanel = EndPanel.new()
	panel.app = app_root
	panel.play = screen
	var game: Game = screen.game
	panel.mode = game.mode
	panel.deal = game.deal
	panel.daily = game.daily != ""
	panel.random = screen.is_random()
	var deal_line: String = "%s, %s" % [Texts.mode_name(game.mode), Texts.deal_text(game.deal, screen.deal_tag())]
	if won:
		var result: Dictionary = screen.won_result
		var best: Array = result.get("best", [])
		panel.add_title(Texts.YOU_WON)
		panel.add_text(deal_line, true)
		panel.add_text("Score %d%s" % [game.score(), _new_best(best.has(&"best_score"))])
		panel.add_text("Moves %d%s" % [game.move_count(), _new_best(best.has(&"fewest_moves"))])
		if app_root.settings.show_timer:
			panel.add_text("Time %s%s" % [Texts.time_text(game.active_ms), _new_best(best.has(&"best_time"))])
		for id: StringName in result.get("unlocked", []):
			panel.add_text(Texts.NEW_TABLE if String(id).begins_with("table") else Texts.NEW_BACK)
		var stats: ModeStats = app_root.progress.stats(game.mode)
		panel.add_text("%s: won %d of %d played." % [Texts.mode_name(game.mode), stats.won, stats.played], true)
		if panel.daily:
			panel.add_text("Daily streak: %d" % app_root.progress.daily.shown_streak(app_root.today()), true)
	else:
		panel.add_title(Texts.GAME_ENDED)
		panel.add_text(deal_line, true)
	panel.add_button(Texts.NEXT_DEAL, UiTheme.PRIMARY_BUTTON, panel.next_deal)
	if not panel.daily:
		panel.add_button(Texts.PLAY_AGAIN, &"", panel.play_again)
	panel.add_button(Texts.SHOW_ME_HOW, &"", panel.show_me_how)
	panel.add_button(Texts.CHOOSE_GAME, &"", panel.choose_game)
	app_root.push_modal(panel)
	return panel


static func _new_best(is_new: bool) -> String:
	return "   " + Texts.NEW_BEST if is_new else ""


## RULES 21.7.4: a new deal of the same mode and kind: winnable after a winnable deal (a library
## deal, a daily included), random after a random deal.
func next_deal() -> void:
	var application: App = app
	var next_mode: StringName = mode
	var was_random: bool = random
	application.close_all_modals()
	if was_random:
		application.request_random(next_mode)
	else:
		application.request_winnable(next_mode)


## RULES 21.7.5: the same deal again, as a new game (14.2.2).
func play_again() -> void:
	var application: App = app
	var again_mode: StringName = mode
	var again_deal: int = deal
	application.close_all_modals()
	application.request_number(again_mode, again_deal)


## RULES 17: the solver's line for this deal, played with play, pause and step.
func show_me_how() -> void:
	play.show_replay()


## Back to the game choice.
func choose_game() -> void:
	var application: App = app
	application.close_all_modals()
	application.pop_page()


func on_back() -> void:
	choose_game()
