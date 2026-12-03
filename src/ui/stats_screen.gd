# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name StatsScreen extends PageScreen
## Statistics (RULES 14.4): one card for each of the seven modes with the rows of 14.4.2, and the
## daily streak (16.5). Hints and undos used sit at the bottom of each card as plain numbers,
## with no judgment (14.4.3). There is no reset button (14.4.5).

const ROWS: PackedStringArray = ["Played", "Won", "Win rate", "Current streak", "Best streak", "Best score", "Best time", "Fewest moves", "Hints used", "Undos used"]
const NO_GAMES: String = "No games yet"
const NONE: String = "-"   # a record nobody has set yet: best time and fewest moves wait for a win
const DAILY_TITLE: String = "Daily deals"
const DAILY_STREAK: String = "Daily streak"
const DAILY_BEST: String = "Best daily streak"

## Every value shown, by mode then row title: {"klondike_1": {"Played": "3", ...}}.
var values: Dictionary = {}


static func create(app_root: App) -> StatsScreen:
	var screen: StatsScreen = StatsScreen.new()
	screen.app = app_root
	screen._build()
	return screen


func _build() -> void:
	build_frame(Texts.STATISTICS)
	var daily: VBoxContainer = add_card()
	add_label(daily, DAILY_TITLE, UiTheme.HEADING)
	_row(daily, DAILY_STREAK, str(app.progress.daily.shown_streak(app.today())))
	_row(daily, DAILY_BEST, str(app.progress.daily.best_streak))
	for mode: StringName in Modes.ALL:
		var box: VBoxContainer = add_card()
		add_label(box, Texts.mode_name(mode), UiTheme.HEADING)
		var shown: Dictionary = rows_of(app.progress.stats(mode))
		values[mode] = shown
		for title: String in ROWS:
			_row(box, title, shown[title])
	scroll_to_top()


## The text of every row of RULES 14.4.2 for one mode's numbers.
static func rows_of(stats: ModeStats) -> Dictionary:
	var percent: int = stats.win_percent()
	return {
		"Played": str(stats.played),
		"Won": str(stats.won),
		"Win rate": NO_GAMES if percent < 0 else "%d%%" % percent,
		"Current streak": str(stats.streak),
		"Best streak": str(stats.best_streak),
		"Best score": NONE if stats.best_score < 0 else str(stats.best_score),
		"Best time": NONE if stats.best_time_ms < 0 else Texts.time_text(stats.best_time_ms),
		"Fewest moves": NONE if stats.fewest_moves < 0 else str(stats.fewest_moves),
		"Hints used": str(stats.hints),
		"Undos used": str(stats.undos),
	}


func _row(box: Control, title: String, value: String) -> void:
	var line: HBoxContainer = HBoxContainer.new()
	box.add_child(line)
	var name_label: Label = Label.new()
	name_label.text = title
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name_label)
	var value_label: Label = Label.new()
	value_label.text = value
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(value_label)
