# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name PageScreen extends Control
## The frame of a full screen that scrolls: the paper ground, a Back button with the title, and
## a column of cards inside a scroll container, as wide as the safe area allows. Settings,
## Info, About and Statistics are built on it. A page always opens scrolled to the top.

const MARGIN: float = 40.0
const WIDTH_MAX: float = 900.0
const GAP: int = 28

var app: App = null
var back_button: TapButton = null
var title_label: Label = null
var scroll: ScrollContainer = null
var content: VBoxContainer = null

var _ground: Panel = null
var _frame: VBoxContainer = null


## Builds the frame. Call once, before adding any card.
func build_frame(title: String) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ground = Panel.new()
	_ground.theme_type_variation = UiTheme.SCREEN
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_ground)
	_frame = VBoxContainer.new()
	_frame.add_theme_constant_override(&"separation", GAP)
	add_child(_frame)
	var bar: HBoxContainer = HBoxContainer.new()
	bar.add_theme_constant_override(&"separation", GAP)
	_frame.add_child(bar)
	back_button = TapButton.new()
	back_button.text = Texts.BACK
	back_button.tapped.connect(go_back)
	bar.add_child(back_button)
	title_label = Label.new()
	title_label.theme_type_variation = UiTheme.TITLE
	title_label.text = title
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(title_label)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Scrolling works, but the bar is not drawn and takes no room, so the cards keep equal margins.
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame.add_child(scroll)
	content = VBoxContainer.new()
	content.add_theme_constant_override(&"separation", GAP)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	scroll.scroll_vertical = 0


func apply_layout(window: Vector2, safe: Rect2) -> void:
	position = Vector2.ZERO
	size = window
	var width: float = minf(WIDTH_MAX, safe.size.x - 2.0 * MARGIN)
	_frame.position = Vector2(safe.position.x + (safe.size.x - width) / 2.0, safe.position.y + MARGIN)
	_frame.size = Vector2(width, safe.size.y - 2.0 * MARGIN)


## The Back button, and the Back key through the App: the page closes.
func go_back() -> void:
	app.pop_page()


func scroll_to_top() -> void:
	scroll.scroll_vertical = 0


## A card of the screen: returns the box its rows go in.
func add_card() -> VBoxContainer:
	var card: PanelContainer = PanelContainer.new()
	card.theme_type_variation = UiTheme.CARD
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(card)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override(&"separation", GAP / 2)
	card.add_child(box)
	return box


func add_label(box: Control, text: String, variation: StringName = &"") -> Label:
	var label: Label = Label.new()
	if variation != &"":
		label.theme_type_variation = variation
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(label)
	return label


func add_button(box: Control, text: String, variation: StringName, on_tap: Callable) -> TapButton:
	var button: TapButton = TapButton.new()
	if variation != &"":
		button.theme_type_variation = variation
	button.text = text
	button.tapped.connect(on_tap)
	box.add_child(button)
	return button
