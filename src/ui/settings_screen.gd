# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name SettingsScreen extends PageScreen
## Settings (RULES 19.1, ARCH 10.5): every row of the contract, top to bottom, each a ButtonGroup
## of ChoiceButtons (never an OptionButton). A tap changes a copy of the settings and hands it
## to App.apply_settings(), so the change shows at once, even in the middle of a game. Locked
## tables and card backs show what unlocks them and cannot be chosen (RULES 15.5, 19.4.5). A
## preview of the look sits on top.

const OPEN_ROWS: Array[StringName] = [&"four_color", &"high_contrast", &"reduce_motion", &"auto_move", &"left_handed", &"show_timer", &"sound", &"ambient"]
const ROW_TITLES: Dictionary = {
	&"style": "Card style", &"table": "Table", &"back": "Card back", &"card_size": "Card size",
	&"four_color": "Four-color suits", &"high_contrast": "High contrast", &"reduce_motion": "Reduce motion",
	&"auto_move": "Auto-move safe cards", &"left_handed": "Left-handed layout", &"show_timer": "Show timer",
	&"sound": "Sound", &"ambient": "Ambient track",
}
const ON: String = "On"
const OFF: String = "Off"
const NORMAL: String = "Normal"
const LARGE: String = "Large"
const STYLE_OWN: String = "Style's own"

## Every choice button, by "row:id" ("style:classic", "four_color:on").
var choices: Dictionary = {}
var about_button: TapButton = null
var preview: CardPreview = null


static func create(app_root: App) -> SettingsScreen:
	var screen: SettingsScreen = SettingsScreen.new()
	screen.app = app_root
	screen._build()
	return screen


func _build() -> void:
	build_frame(Texts.SETTINGS)
	preview = CardPreview.new()
	preview.set_look(app.look())
	content.add_child(preview)
	_row(&"style", _style_options())
	_row(&"table", _unlockable_options(Unlocks.TABLES))
	_row(&"back", _unlockable_options(Unlocks.BACKS))
	_row(&"card_size", [[&"normal", NORMAL, true], [&"large", LARGE, true]], true)
	for key: StringName in OPEN_ROWS:
		_row(key, [[&"on", ON, true], [&"off", OFF, true]], true)
	var about: VBoxContainer = add_card()
	about_button = add_button(about, Texts.ABOUT, &"", app.open_about)
	app.settings_changed.connect(_on_settings_changed)
	_sync()


func _style_options() -> Array:
	var result: Array = []
	for id: StringName in Settings.STYLES:
		result.append([id, TableArt.name_of(id), true])
	return result


## "Style's own" first, then the unlockables in unlock order, locked ones saying what opens them.
func _unlockable_options(ids: Array[StringName]) -> Array:
	var wins: int = app.progress.total_wins()
	var result: Array = []
	for id: StringName in ids:
		if id == ids[0]:
			result.append([id, STYLE_OWN, true])
			continue
		var needed: int = Unlocks.wins_needed(id, wins)
		var label: String = TableArt.name_of(id)
		if needed > 0:
			label += "\n" + wins_needed_text(needed)
		result.append([id, label, needed == 0])
	return result


## RULES 15.5: "Win 4 more games", "Win 1 more game".
static func wins_needed_text(needed: int) -> String:
	return "Win %d more game%s" % [needed, "" if needed == 1 else "s"]


## One row: a heading and a ButtonGroup of choices. `side_by_side` puts them in one line.
func _row(key: StringName, options: Array, side_by_side: bool = false) -> void:
	var box: VBoxContainer = add_card()
	add_label(box, ROW_TITLES[key], UiTheme.HEADING)
	var holder: BoxContainer = HBoxContainer.new() if side_by_side else VBoxContainer.new()
	holder.add_theme_constant_override(&"separation", GAP / 2)
	box.add_child(holder)
	var group: ButtonGroup = ButtonGroup.new()
	for option: Array in options:
		var id: StringName = option[0]
		var choice: TapButton = TapButton.new()
		choice.theme_type_variation = UiTheme.CHOICE_BUTTON
		choice.toggle_mode = true
		choice.button_group = group
		choice.text = option[1]
		choice.disabled = not option[2]
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.tapped.connect(func() -> void: pick(key, id))
		holder.add_child(choice)
		choices["%s:%s" % [key, id]] = choice


## A tap on a choice: the new value goes through App.apply_settings() (RULES 19.1.2). A locked
## table or back is refused.
func pick(key: StringName, id: StringName) -> void:
	var changed: Settings = app.settings.copy()
	match key:
		&"style":
			if not Settings.STYLES.has(id):
				return
			changed.style = id
		&"table":
			if not Unlocks.is_open(id, app.progress.total_wins()):
				return
			changed.table = id
		&"back":
			if not Unlocks.is_open(id, app.progress.total_wins()):
				return
			changed.back = id
		&"card_size":
			if not Settings.CARD_SIZES.has(id):
				return
			changed.card_size = id
		_:
			if not OPEN_ROWS.has(key):
				return
			changed.set(key, id == &"on")
	app.apply_settings(changed)


func _on_settings_changed(_old: Settings) -> void:
	_sync()


## The chosen button of every row follows the settings, and the preview the look.
func _sync() -> void:
	var now: Settings = app.settings
	var values: Dictionary = {&"style": now.style, &"table": now.table, &"back": now.back, &"card_size": now.card_size}
	for key: StringName in OPEN_ROWS:
		values[key] = &"on" if now.get(key) else &"off"
	for key: StringName in values:
		for name: String in choices:
			if name.begins_with(String(key) + ":"):
				var button: TapButton = choices[name]
				button.set_pressed_no_signal(name == "%s:%s" % [key, values[key]])
	preview.set_look(app.look())
