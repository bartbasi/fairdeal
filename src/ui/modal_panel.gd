# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name ModalPanel extends Control
## A dialog over a dim scrim: Pause, a confirm, the no moves panel and the end screen are all
## one of these. It is a modal of the App (ARCH 10.3): the App closes it with close(), and a
## press of Back calls on_back(). The scrim stops every touch, so nothing under it is reached.

const WIDTH_MAX: float = 900.0
const SIDE_MARGIN: float = 48.0
const EDGE_MARGIN: float = 24.0   ## the least room between the panel and the top or bottom of the safe area
const GAP: int = 24

var app: App = null
## A panel with a text field sits in the upper half, clear of the phone's keyboard.
var top_aligned: bool = false

var _scrim: Panel = null
var _panel: PanelContainer = null
var _scroll: ScrollContainer = null
var _box: VBoxContainer = null
var _window: Vector2 = Vector2.ZERO
var _safe: Rect2 = Rect2()
var _fitting: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scrim = Panel.new()
	_scrim.theme_type_variation = UiTheme.SCRIM
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_scrim)
	# The panel is placed by fit(), by hand: a CenterContainer keeps the largest size it was ever
	# pushed to while the labels were still unwrapped, and put the panel off the screen (QA H2).
	_panel = PanelContainer.new()
	_panel.theme_type_variation = UiTheme.DIALOG
	add_child(_panel)
	# Content taller than the room scrolls inside the panel.
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_panel.add_child(_scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override(&"separation", GAP)
	_scroll.add_child(_box)
	_box.minimum_size_changed.connect(fit)


## The dialog's width and place follow the window and the safe area.
func apply_layout(window: Vector2, safe: Rect2) -> void:
	_window = window
	_safe = safe
	position = Vector2.ZERO
	size = window
	fit()


## Sizes the panel to its content and puts it in the middle of the safe area (the upper half of
## it for a panel with a text field), never taller than the room. Called when the layout changes
## and whenever the content's size does, so it never waits for a later frame to be right: the
## box is given its width and sorted here, so its labels wrap before their height is read.
func fit() -> void:
	if _fitting or _window == Vector2.ZERO:
		return
	_fitting = true
	var room: Rect2 = Rect2(_safe.position, Vector2(_safe.size.x, _safe.size.y * 0.5 if top_aligned else _safe.size.y))
	var width: float = maxf(0.0, minf(WIDTH_MAX, _safe.size.x - 2.0 * SIDE_MARGIN))
	var frame: StyleBox = _panel.get_theme_stylebox(&"panel")
	var padding: Vector2 = frame.get_minimum_size() if frame != null else Vector2.ZERO
	var inner: float = maxf(0.0, width - padding.x)
	_box.size = Vector2(inner, _box.size.y)
	for child: Node in _box.get_children():
		var label: Label = child as Label
		if label != null:
			label.size = Vector2(inner, label.size.y)   # the box gives it this width on its next sort
			label.get_line_count()                      # shapes the text at that width, so its height is known now
	var content: float = _box.get_combined_minimum_size().y
	var height: float = minf(content + padding.y, maxf(0.0, room.size.y - 2.0 * EDGE_MARGIN))
	_panel.size = Vector2(width, height)
	_panel.position = (room.position + Vector2((room.size.x - width) / 2.0, (room.size.y - height) / 2.0)).round()
	_fitting = false


## The panel's own rect on the screen, for tests and screenshots.
func panel_rect() -> Rect2:
	return _panel.get_global_rect()


func add_title(text: String) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = UiTheme.HEADING
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(label)
	return label


func add_text(text: String, caption: bool = false) -> Label:
	var label: Label = Label.new()
	if caption:
		label.theme_type_variation = UiTheme.CAPTION
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(label)
	return label


## A button as wide as the panel. `variation` is a UiTheme constant, or &"" for the plain look.
func add_button(text: String, variation: StringName, on_tap: Callable) -> TapButton:
	var button: TapButton = TapButton.new()
	if variation != &"":
		button.theme_type_variation = variation
	button.text = text
	button.tapped.connect(on_tap)
	_box.add_child(button)
	return button


## Anything else the panel holds (the coffee row).
func add_control(control: Control) -> void:
	_box.add_child(control)


func buttons() -> Array[TapButton]:
	var result: Array[TapButton] = []
	for child: Node in _box.get_children():
		var button: TapButton = child as TapButton
		if button != null:
			result.append(button)
	return result


## The button with this text, or null.
func button_named(text: String) -> TapButton:
	for button: TapButton in buttons():
		if button.text == text:
			return button
	return null


## True when some label of the panel shows this text.
func shows_text(text: String) -> bool:
	for child: Node in _box.get_children():
		var label: Label = child as Label
		if label != null and label.text == text:
			return true
	return false


func close() -> void:
	if app != null:
		app.close_modal(self)


## A press of Back. The panel closes unless it says otherwise.
func on_back() -> void:
	close()
