# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name PausePanel extends ModalPanel
## Pause (playbook 6.4, RULES 21.4): Resume, Restart deal, End game (with a confirm when the game
## was started), Info, Settings, Main menu, and a quiet Buy me a coffee row.
## While it is open the active time does not count (RULES 14.3.2). Back is the same as Resume.

var play: PlayScreen = null
var coffee_button: CoffeeButton = null


## Builds Pause for this play screen and shows it as a modal.
static func open(app_root: App, screen: PlayScreen) -> PausePanel:
	var panel: PausePanel = PausePanel.new()
	panel.app = app_root
	panel.play = screen
	panel.add_title(Texts.PAUSED)
	# RULES 21.4.5: the deal in its full form, whatever form the top bar uses. It may wrap here.
	panel.add_text(Texts.full_deal_line(screen.game.mode, screen.game.daily != "", screen.game.deal, screen.deal_tag()), true)
	panel.add_button(Texts.RESUME, UiTheme.PRIMARY_BUTTON, panel.close)
	panel.add_button(Texts.RESTART_DEAL, &"", screen.ask_restart)
	panel.add_button(Texts.END_BUTTON, &"", screen.ask_end_game)
	panel.add_button(Texts.INFO, &"", func() -> void: screen.open_page_from_pause(InfoScreen.create(app_root)))
	panel.add_button(Texts.SETTINGS, &"", func() -> void: screen.open_page_from_pause(SettingsScreen.create(app_root)))
	panel.add_button(Texts.MAIN_MENU, &"", screen.leave_to_menu)
	panel.coffee_button = CoffeeButton.new()
	panel.add_control(panel.coffee_button)
	app_root.push_modal(panel)
	return panel
