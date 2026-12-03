# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name DealNumberDialog extends ModalPanel
## Typing a deal number (ARCH 3.5, RULES 3): a digits only keypad with up to six digits, leading
## zeros dropped, and a Play button that is enabled only for 1 to 999999. An empty field or 0 shows
## "Type a number from 1 to 999999." The mode is picked first, so a typed number is always a deal of
## that mode. Under the field it says whether the deal is a winnable or a random one (RULES 2.5,
## 3.1.5). The number is only ever read as an integer: it is never put into a path or an address.

const MAX_DIGITS: int = 6

var mode: StringName = &""
var field: LineEdit = null
var play_button: TapButton = null
var note_label: Label = null
var kind_label: Label = null


static func create(app_root: App, deal_mode: StringName) -> DealNumberDialog:
	var dialog: DealNumberDialog = DealNumberDialog.new()
	dialog.app = app_root
	dialog.mode = deal_mode
	dialog.top_aligned = true
	dialog._build()
	return dialog


func _build() -> void:
	add_title(Texts.TYPE_NUMBER)
	add_text(Texts.mode_name(mode), true)
	field = LineEdit.new()
	field.max_length = MAX_DIGITS
	field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.custom_minimum_size = Vector2(0.0, Layout.MIN_TOUCH)
	field.text_changed.connect(_on_text_changed)
	field.text_submitted.connect(func(_text: String) -> void: play())
	add_control(field)
	note_label = add_text(Texts.NUMBER_HINT, true)
	kind_label = add_text("", true)
	play_button = add_button(Texts.PLAY, UiTheme.PRIMARY_BUTTON, play)
	add_button(Texts.CANCEL, &"", close)
	_refresh()


## The number in the field: 0 for an empty field, and for anything that is not 1 to 999999.
func number() -> int:
	return number_of(field.text)


## Digits only, at most six, read as a whole number. Leading zeros are dropped by the reading.
## Never a path, never an address.
static func number_of(text: String) -> int:
	var digits: String = digits_of(text)
	if digits.is_empty():
		return 0
	var value: int = int(digits)
	return value if Deal.is_number(value) else 0


## Only the digits of a text, the first six.
static func digits_of(text: String) -> String:
	var kept: String = ""
	for i: int in text.length():
		var code: int = text.unicode_at(i)
		if code >= 48 and code <= 57:
			kept += text[i]
			if kept.length() == MAX_DIGITS:
				break
	return kept


func _on_text_changed(text: String) -> void:
	var clean: String = digits_of(text)
	if clean != text:
		var caret: int = field.caret_column
		field.text = clean
		field.caret_column = mini(caret, clean.length())
	_refresh()


func _refresh() -> void:
	var value: int = number()
	play_button.disabled = value == 0
	note_label.visible = value == 0
	kind_label.visible = value != 0
	if value != 0:
		kind_label.text = Texts.WINNABLE_NOTE if app.library.has(mode, value) else Texts.RANDOM_NOTE


## Play: closes the dialog, then the App starts the deal (it asks first when a started game is in
## progress, RULES 14.1.2).
func play() -> void:
	var value: int = number()
	if value == 0:
		return
	var application: App = app
	var deal_mode: StringName = mode
	close()
	application.request_number(deal_mode, value)
