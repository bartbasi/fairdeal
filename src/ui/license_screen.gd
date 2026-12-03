# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name LicenseScreen extends PageScreen
## One license text of About (playbook 6.3). The text is reflowed (LicenseText) and built in
## pieces: the first screenful at once, the rest a few paragraphs a frame, so the page opens fast
## and scrolls smoothly. A text that cannot be read shows the missing text instead.

## Paragraphs built at once when the page opens, and in each frame after that.
const FIRST_PIECE: int = 12
const PIECE: int = 24

var which: StringName = LicenseText.APP
var missing: bool = false
## Paragraphs not built yet.
var pending: PackedStringArray = PackedStringArray()
var labels: Array[Label] = []

var _box: VBoxContainer = null


static func create(app_root: App, license: StringName) -> LicenseScreen:
	var screen: LicenseScreen = LicenseScreen.new()
	screen.app = app_root
	screen.which = license
	screen._build()
	return screen


func _build() -> void:
	build_frame(LicenseText.title_of(which))
	_box = add_card()
	pending = LicenseText.paragraphs(which)
	if pending.is_empty():
		missing = true
		add_label(_box, LicenseText.MISSING)
	else:
		build_next(FIRST_PIECE)
	set_process(not pending.is_empty())
	scroll_to_top()


## Builds the next `count` paragraphs. Returns how many are still waiting.
func build_next(count: int) -> int:
	var made: int = 0
	var rest: PackedStringArray = PackedStringArray()
	for i: int in pending.size():
		if made < count:
			_add_paragraph(pending[i])
			made += 1
		else:
			rest.append(pending[i])
	pending = rest
	return pending.size()


func _add_paragraph(text: String) -> void:
	if text == LicenseText.SEPARATOR:
		var line: HSeparator = HSeparator.new()
		_box.add_child(line)
		return
	labels.append(add_label(_box, text))


func _process(_delta: float) -> void:
	if build_next(PIECE) == 0:
		set_process(false)
