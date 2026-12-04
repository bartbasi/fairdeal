# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/ui/play_base.gd"
## QA round two, M2: the deal line of the play screen never wraps and is the first form of RULES 21.3.6
## that fits. The three checks of "What must hold": every mode, daily or not, each tag, both layouts, the
## cover and the inner size, High contrast on and off, the form shown fits and is the first that fits;
## the last resort fits the worst case; showing or hiding Finish never changes the text. A form is
## measured in the HUD label's own font and size by Godot's own text measure, from a fresh theme, so the
## test does not lean on the screen's own copy of it.

const MODES: Array[StringName] = [&"klondike_1", &"klondike_3", &"spider_1", &"spider_2", &"spider_4", &"freecell", &"tripeaks"]
const FIRST_DEAL: int = 400000
## A six digit number not in the fixture: a random deal.
const RANDOM_DEAL: int = 400555
var FIXTURE: String = "user://tests/ui/deal_line_%d" % OS.get_process_id()
var cleanup: Array[String] = []


func after_each() -> void:
	super.after_each()
	for path: String in cleanup:
		Helper.remove_fixture(path)
	cleanup.clear()


## A fixture library of six digit deals: 400000 and up, "e" on i % 5 of 0 or 2 and "h" elsewhere.
func _library(levels: bool) -> DealLibrary:
	var root: String = FIXTURE + ("_levels" if levels else "_plain")
	cleanup.append(root)
	for i: int in Modes.ALL.size():
		var folder: String = root.path_join(String(Modes.ALL[i]))
		DirAccess.make_dir_recursive_absolute(folder)
		var deals: Array[int] = []
		var letters: String = ""
		for k: int in 20:
			deals.append(FIRST_DEAL + k)
			letters += "e" if (k % 5 == 0 or k % 5 == 2) else "h"
		var file: FileAccess = FileAccess.open(folder.path_join("deals.json"), FileAccess.WRITE)
		file.store_string(JSON.stringify({"format": 2, "mode": String(Modes.ALL[i]), "daily_count": 10, "deals": deals,
				"levels": letters if levels else ""}))
		file.close()
	return DealLibrary.load_from(root)


func _width(text: String, high: bool) -> float:
	var theme: Theme = UiTheme.build(high)
	var font: Font = theme.get_font(&"font", UiTheme.HUD_LABEL)
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, theme.get_font_size(&"font_size", UiTheme.HUD_LABEL)).x


## Leaves the game and every page above the first, so the next game starts clean.
func _leave(app: App) -> void:
	app.end_game(false)
	app.close_all_modals()
	while app.page_count() > 1:
		app.pop_page()


## A game of `mode` on the deal, as a daily or not, shown on the app's window.
func _open(app: App, mode: StringName, deal: int, daily: bool) -> PlayScreen:
	app.request_number(mode, deal)
	var screen: PlayScreen = app.top_page() as PlayScreen
	assert_not_null(screen, "a game of %s deal %d opened" % [mode, deal])
	if daily:
		screen.game.daily = app.today()
	screen.apply_layout(app.window_size, app.safe_area)
	return screen


## Shows Finish (as when auto-complete is offered) or hides it, and lays the HUD out again.
func _finish(screen: PlayScreen, shown: bool) -> void:
	screen.hud.set_buttons(true, false, false, false, shown)


func _lines(screen: PlayScreen) -> PackedStringArray:
	return screen.hud.info_label.text.split("\n")


## The checks of RULES 21.3.6 for one open game.
func _check(screen: PlayScreen, where: String, high: bool) -> void:
	var game: Game = screen.game
	var daily: bool = game.daily != ""
	var tag: StringName = screen.deal_tag()
	var hud: PlayHud = screen.hud
	_finish(screen, false)
	var before: PackedStringArray = _lines(screen)
	_finish(screen, true)
	assert_eq(_lines(screen), before, "%s: showing Finish never changes the text" % where)
	# The width the form was measured against: the label's own width while Finish shows.
	var width: float = hud.info_label.size.x
	assert_near(width, hud.deal_line_width, 0.01, "%s: the width used is the label's width with Finish showing" % where)
	var lines: PackedStringArray = _lines(screen)
	if screen.layout.landscape:
		_assert_first_fit(lines[0], Texts.mode_forms(game.mode, daily), width, high, where + " mode line")
		_assert_first_fit(lines[1], Texts.deal_forms(game.deal, tag), width, high, where + " deal line")
	else:
		_assert_first_fit(lines[0], Texts.portrait_forms(game.mode, daily, game.deal, tag), width, high, where + " deal line")
	_finish(screen, false)
	assert_eq(_lines(screen), before, "%s: hiding Finish never changes the text" % where)


func _assert_first_fit(shown: String, forms: PackedStringArray, width: float, high: bool, where: String) -> void:
	var at: int = forms.find(shown)
	assert_true(at >= 0, "%s: '%s' is one of the forms %s" % [where, shown, forms])
	if at < 0:
		return
	assert_true(_width(shown, high) <= width + 0.001, "%s: '%s' is %.1f lpx, the label is %.1f" % [where, shown, _width(shown, high), width])
	for earlier: int in at:
		assert_true(_width(forms[earlier], high) > width, "%s: '%s' fits (%.1f of %.1f), so it should have been shown" % [where, forms[earlier], _width(forms[earlier], high), width])


func _app(window: Vector2, safe: Rect2, library: DealLibrary, high: bool) -> App:
	var app: App = make_app(window, safe, library)
	var changed: Settings = app.settings.copy()
	changed.high_contrast = high
	app.apply_settings(changed)
	return app


# What must hold -------------------------------------------------------------------------------------


func test_the_form_shown_fits_and_is_the_first_that_fits_in_every_mode_tag_layout_size_and_weight() -> void:
	var cases: int = 0
	for levels: bool in [true, false]:
		var library: DealLibrary = _library(levels)
		var deals: Array[int] = [FIRST_DEAL, RANDOM_DEAL]
		if levels:
			deals.append(FIRST_DEAL + 1)
		for inner: bool in [false, true]:
			for high: bool in [false, true]:
				clean()
				var window: Vector2 = Helper.INNER_VIEWPORT if inner else Helper.COVER_VIEWPORT
				var safe: Rect2 = Helper.INNER_SAFE if inner else Helper.COVER_SAFE
				var app: App = _app(window, safe, library, high)
				for mode: StringName in MODES:
					for deal: int in deals:
						for daily: bool in [false, true]:
							var screen: PlayScreen = _open(app, mode, deal, daily)
							var where: String = "%s deal %d tag '%s' daily=%s inner=%s high=%s" % [mode, deal, screen.deal_tag(), daily, inner, high]
							_check(screen, where, high)
							cases += 1
							_leave(app)
	assert_true(cases >= 250, "the loop ran (%d cases)" % cases)


func test_the_forms_drop_words_from_the_front_and_keep_the_number_and_tag_whole() -> void:
	var forms: PackedStringArray = Texts.portrait_forms(&"klondike_1", true, 372533, &"harder")
	assert_eq(forms, PackedStringArray(["Daily: Klondike Draw 1, deal 372533 (Harder)", "Klondike Draw 1, deal 372533 (Harder)", "Deal 372533 (Harder)"]))
	assert_eq(Texts.portrait_forms(&"freecell", false, 902, &"random")[0], Texts.portrait_forms(&"freecell", false, 902, &"random")[1], "not a daily: the first two are the same")
	assert_eq(Texts.mode_forms(&"klondike_1", true), PackedStringArray(["Daily: Klondike Draw 1", "Klondike Draw 1"]))
	assert_eq(Texts.deal_forms(372533, &"harder"), PackedStringArray(["Deal 372533 (Harder)", "372533 (Harder)"]))
	assert_eq(Texts.deal_forms(372533, &""), PackedStringArray(["Deal 372533", "372533"]), "a mode without levels has no tag")
	assert_eq(Texts.full_deal_line(&"freecell", true, 902, &"easier"), "Daily: FreeCell, deal 902 (Easier)")


func test_the_last_resort_fits_the_widest_deal_in_the_cover_top_bar_and_the_side_column() -> void:
	var library: DealLibrary = _library(true)
	for inner: bool in [false, true]:
		for high: bool in [false, true]:
			clean()
			var window: Vector2 = Helper.INNER_VIEWPORT if inner else Helper.COVER_VIEWPORT
			var safe: Rect2 = Helper.INNER_SAFE if inner else Helper.COVER_SAFE
			var app: App = _app(window, safe, library, high)
			var screen: PlayScreen = _open(app, &"klondike_3", 400000, true)
			var last: String = "Deal 400000 (Random)" if not screen.layout.landscape else "400000 (Random)"
			var room: float = screen.hud.deal_line_width
			assert_true(_width("Deal 400000 (Random)", high) <= room, "inner=%s high=%s: 'Deal 400000 (Random)' is %.1f of %.1f lpx" % [inner, high, _width("Deal 400000 (Random)", high), room])
			assert_true(_width(last, high) <= room)
			_leave(app)


## A fold, an unfold and a High contrast switch choose again; Finish never does.
func test_the_form_is_chosen_again_for_a_new_window_and_a_new_weight_only() -> void:
	var library: DealLibrary = _library(true)
	clean()
	var app: App = _app(Helper.COVER_VIEWPORT, Helper.COVER_SAFE, library, false)
	var screen: PlayScreen = _open(app, &"klondike_3", RANDOM_DEAL, true)
	var cover: String = _lines(screen)[0]
	assert_false(cover.begins_with("Daily: "), "a six digit random Draw 3 daily drops 'Daily: ' on the cover: '%s'" % cover)
	app.apply_layout(Helper.INNER_VIEWPORT, Helper.INNER_SAFE)
	assert_true(screen.layout.landscape, "the inner screen is landscape")
	assert_eq(_lines(screen)[0], "Daily: Klondike Draw 3", "the side column holds the full mode line")
	assert_eq(_lines(screen)[1], "Deal 400555 (Random)")
	app.apply_layout(Helper.COVER_VIEWPORT, Helper.COVER_SAFE)
	assert_eq(_lines(screen)[0], cover, "folding back gives the cover's form again")
	var high: Settings = app.settings.copy()
	high.high_contrast = true
	app.apply_settings(high)
	_check(screen, "after a switch to High contrast", true)
	high = app.settings.copy()
	high.high_contrast = false
	app.apply_settings(high)
	_check(screen, "after a switch back", false)
	_leave(app)


func test_the_line_is_the_same_while_finish_comes_and_goes() -> void:
	var screen: PlayScreen = start(&"freecell")
	var before: String = _lines(screen)[0]
	for i: int in 3:
		_finish(screen, true)
		assert_eq(_lines(screen)[0], before)
		_finish(screen, false)
		assert_eq(_lines(screen)[0], before)


# Pause ----------------------------------------------------------------------------------------------


func test_pause_shows_the_deal_in_its_full_form_whatever_the_top_bar_shows() -> void:
	var library: DealLibrary = _library(true)
	clean()
	var app: App = _app(Helper.COVER_VIEWPORT, Helper.COVER_SAFE, library, false)
	var screen: PlayScreen = _open(app, &"klondike_3", RANDOM_DEAL, true)
	assert_false(_lines(screen)[0].begins_with("Daily: "), "the bar dropped it")
	screen.open_pause()
	var panel: ModalPanel = app.top_modal() as ModalPanel
	assert_true(panel is PausePanel)
	assert_true(panel.shows_text("Daily: Klondike Draw 3, deal %d (Random)" % RANDOM_DEAL), "Pause names the mode, the daily and the tag in full")
	assert_true(panel.shows_text(Texts.PAUSED))
	_leave(app)
