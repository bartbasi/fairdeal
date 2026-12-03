# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name AboutScreen extends PageScreen
## About (playbook 6.3 and 16.3). The brand block comes first, so the wordmark, the version,
## "Made by Bart Basi", the copyright line and the source line are all in the first screenful.
## Then the sections in the playbook's order: What it is, Offline no data, Supporting (with the
## coffee button), Licenses (one row for each license text), and Feedback. The source line and
## Send feedback hand their constants to Links, which is the only way out of the app.

const WORDMARK_HEIGHT: float = 240.0

var wordmark: WordmarkView = null
var version_label: Label = null
var made_by_label: Label = null
var copyright_label: Label = null
var source_button: TapButton = null
var coffee_button: CoffeeButton = null
var feedback_button: TapButton = null
var license_buttons: Dictionary[StringName, TapButton] = {}


static func create(app_root: App) -> AboutScreen:
	var screen: AboutScreen = AboutScreen.new()
	screen.app = app_root
	screen._build()
	return screen


func _build() -> void:
	build_frame(AboutText.TITLE)
	_brand_block()
	var what: VBoxContainer = add_card()
	add_label(what, AboutText.WHAT_TITLE, UiTheme.HEADING)
	add_label(what, AboutText.WHAT)
	var offline: VBoxContainer = add_card()
	add_label(offline, AboutText.OFFLINE_TITLE, UiTheme.HEADING)
	add_label(offline, AboutText.OFFLINE)
	var support: VBoxContainer = add_card()
	add_label(support, AboutText.SUPPORT_TITLE, UiTheme.HEADING)
	add_label(support, AboutText.SUPPORT)
	coffee_button = CoffeeButton.new()
	support.add_child(coffee_button)
	var licenses: VBoxContainer = add_card()
	add_label(licenses, AboutText.LICENSES_TITLE, UiTheme.HEADING)
	add_label(licenses, AboutText.LICENSES)
	for row: Array in AboutText.ROWS:
		var id: StringName = row[0]
		var button: TapButton = add_button(licenses, "%s\n%s" % [row[1], row[2]], &"", app.open_license.bind(id))
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # the longest row is wider than the cover column unless it wraps
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		license_buttons[id] = button
	var feedback: VBoxContainer = add_card()
	add_label(feedback, AboutText.FEEDBACK_TITLE, UiTheme.HEADING)
	add_label(feedback, AboutText.FEEDBACK)
	feedback_button = add_button(feedback, AboutText.SEND_FEEDBACK, &"", Links.send_feedback)
	app.settings_changed.connect(_on_settings_changed)
	visibility_changed.connect(scroll_to_top)
	scroll_to_top()


func _brand_block() -> void:
	var box: VBoxContainer = add_card()
	wordmark = WordmarkView.create(WORDMARK_HEIGHT, true)
	wordmark.set_high_contrast(app.settings.high_contrast)
	wordmark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(wordmark)
	var space: Control = Control.new()
	space.custom_minimum_size = Vector2(0.0, 16.0)
	box.add_child(space)
	var version: String = AboutText.version_text()
	if version != "":
		version_label = _centered(box, version)
	made_by_label = _centered(box, AboutText.MADE_BY)
	copyright_label = _centered(box, AboutText.COPYRIGHT)
	source_button = add_button(box, AboutText.source_text(), UiTheme.QUIET_BUTTON, Links.open_source)
	source_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	source_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _centered(box: Control, text: String) -> Label:
	var label: Label = add_label(box, text)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _on_settings_changed(_old: Settings) -> void:
	wordmark.set_high_contrast(app.settings.high_contrast)
