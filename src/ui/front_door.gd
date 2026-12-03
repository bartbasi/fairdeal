# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name FrontDoor extends Control
## The front door (playbook 6.1): the Settings gear at the top right, the wordmark with its small
## live illustration (ARCH 10.1.1), the big Play button, Statistics, Info and About, and Buy me a
## coffee at the bottom. Play opens the game choice (CLAUDE.md, 2026-11-07). Opening this screen
## and anything from it changes nothing. Every button works from the first frame: the fan is
## decoration. In a portrait window everything is one column. In a window close to square or wider
## than tall the wordmark and the fan stand on the left and the buttons on the right.

const MARGIN: float = 40.0
const GAP: float = 40.0
const BUTTON_WIDTH_MAX: float = 760.0
const WORDMARK_HEIGHT: float = 280.0
## The fan is never given less than this (docs/art/UI.md: cards at least 100 lpx wide).
const FAN_MIN: float = 580.0
## In two columns the fan is no wider than this, so the cards stay a calm size.
const FAN_WIDE_MAX: float = 700.0

var app: App = null
var settings_button: GearButton = null
var wordmark: WordmarkView = null
var fan: CardFan = null
var play_button: TapButton = null
var stats_button: TapButton = null
var info_button: TapButton = null
var about_button: TapButton = null
var coffee_button: CoffeeButton = null

var _ground: Panel = null


static func create(app_root: App) -> FrontDoor:
	var door: FrontDoor = FrontDoor.new()
	door.app = app_root
	door._build()
	return door


func _build() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ground = Panel.new()
	_ground.theme_type_variation = UiTheme.SCREEN
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_ground)
	wordmark = WordmarkView.create(WORDMARK_HEIGHT, false)
	wordmark.set_high_contrast(app.settings.high_contrast)
	wordmark.custom_minimum_size = Vector2.ZERO   # this screen sizes it itself
	add_child(wordmark)
	fan = CardFan.create(app.look(), app.settings.reduce_motion)
	add_child(fan)
	play_button = _button(Texts.PLAY, UiTheme.PRIMARY_BUTTON, _on_play)
	stats_button = _button(Texts.STATISTICS, &"", app.open_stats)
	info_button = _button(Texts.INFO, &"", app.open_info)
	about_button = _button(Texts.ABOUT, &"", app.open_about)
	coffee_button = CoffeeButton.new()
	add_child(coffee_button)
	settings_button = GearButton.new()
	settings_button.tapped.connect(app.open_settings)
	add_child(settings_button)
	app.settings_changed.connect(_on_settings_changed)


func _button(text: String, variation: StringName, on_tap: Callable) -> TapButton:
	var button: TapButton = TapButton.new()
	if variation != &"":
		button.theme_type_variation = variation
	button.text = text
	button.tapped.connect(on_tap)
	add_child(button)
	return button


## The wordmark and the fan follow the look and High contrast, also while a page is above.
func _on_settings_changed(_old: Settings) -> void:
	wordmark.set_high_contrast(app.settings.high_contrast)
	fan.set_look(app.look())


func apply_layout(window: Vector2, safe: Rect2) -> void:
	position = Vector2.ZERO
	size = window
	var inner: Rect2 = safe.grow(-MARGIN)
	if inner.size.x <= 0.0 or inner.size.y <= 0.0:
		return
	var s: float = Layout.MIN_TOUCH
	settings_button.size = Vector2(s, s)
	settings_button.position = Vector2(inner.end.x - s, inner.position.y)
	var coffee_size: Vector2 = coffee_button.needed_size()
	coffee_button.size = coffee_size
	coffee_button.position = Vector2(inner.position.x + (inner.size.x - coffee_size.x) / 2.0, inner.end.y - coffee_size.y)
	var body: Rect2 = Rect2(inner.position, Vector2(inner.size.x, inner.size.y - coffee_size.y - GAP))
	if Layout.is_landscape(window):
		_place_wide(body, s)
	else:
		_place_tall(body, s)


## One column: the gear row, the wordmark, the fan, then the buttons.
func _place_tall(body: Rect2, s: float) -> void:
	var width: float = minf(body.size.x, BUTTON_WIDTH_MAX)
	var left: float = body.position.x + (body.size.x - width) / 2.0
	# The buttons stand at the foot of the body: Play, Statistics, then Info and About.
	var y: float = body.end.y
	y -= s
	_row(y, left, width, [info_button, about_button])
	y -= GAP + s
	_single(stats_button, y, left, width)
	y -= GAP + s
	_single(play_button, y, left, width)
	var top: float = body.position.y + s + GAP / 2.0
	var above: float = y - GAP
	var mark_h: float = minf(WORDMARK_HEIGHT, maxf(0.0, above - top - FAN_MIN - GAP))
	_place_mark(Rect2(body.position.x, top, body.size.x, mark_h))
	var fan_top: float = top + mark_h + GAP
	fan.position = Vector2(body.position.x, fan_top)
	fan.size = Vector2(body.size.x, maxf(0.0, above - fan_top))
	fan.place()


## Two columns: the wordmark and the fan on the left, the buttons on the right.
func _place_wide(body: Rect2, s: float) -> void:
	var right_w: float = minf(BUTTON_WIDTH_MAX, body.size.x * 0.4)
	var left_w: float = body.size.x - right_w - GAP * 2.0
	var mark_h: float = minf(WORDMARK_HEIGHT, maxf(0.0, body.size.y - FAN_MIN - GAP))
	var fan_w: float = minf(left_w, FAN_WIDE_MAX)
	var fan_left: float = body.position.x + (left_w - fan_w) / 2.0
	# The wordmark and the fan stand as one group, centered in the height there is. The gear's
	# outline starts this far below the top of its box: the group never starts above that.
	var fan_h: float = minf(maxf(0.0, body.size.y - mark_h - GAP), fan_need(fan_w))
	var group: float = mark_h + GAP + fan_h
	var gear_top: float = s * (0.5 - GearButton.OUTER)
	var top: float = body.position.y + maxf(gear_top, (body.size.y - group) / 2.0)
	_place_mark(Rect2(body.position.x, top, left_w, mark_h))
	fan.position = Vector2(fan_left, top + mark_h + GAP)
	fan.size = Vector2(fan_w, fan_h)
	fan.place()
	var left: float = body.end.x - right_w
	var total: float = 4.0 * s + 3.0 * GAP
	var y: float = body.position.y + maxf(s + GAP, (body.size.y - total) / 2.0)
	_single(play_button, y, left, right_w)
	y += s + GAP
	_single(stats_button, y, left, right_w)
	y += s + GAP
	_row(y, left, right_w, [info_button, about_button])


## The height the fanned column takes when its cards are as wide as the fan.
static func fan_need(width: float) -> float:
	var room: Rect2 = Rect2(0.0, 0.0, width, 100000.0)
	var first: Rect2 = BrandArt.illustration_rect(room, 0, 1.0)
	var last: Rect2 = BrandArt.illustration_rect(room, BrandArt.ILLUSTRATION.size() - 1, 1.0)
	return last.end.y - first.position.y


func _place_mark(room: Rect2) -> void:
	var shape: Vector2 = wordmark.shape
	var scale: float = 1.0 if room.size.y <= 0.0 else minf(1.0, minf(room.size.x / shape.x, room.size.y / shape.y))
	var mark_size: Vector2 = shape * scale
	wordmark.size = mark_size
	wordmark.position = room.position + (room.size - mark_size) / 2.0


func _single(button: Control, y: float, left: float, width: float) -> void:
	button.position = Vector2(left, y)
	button.size = Vector2(width, Layout.MIN_TOUCH)


func _row(y: float, left: float, width: float, buttons: Array[TapButton]) -> void:
	var each: float = (width - GAP) / 2.0
	for i: int in buttons.size():
		buttons[i].position = Vector2(left + float(i) * (each + GAP), y)
		buttons[i].size = Vector2(each, Layout.MIN_TOUCH)


func _on_play() -> void:
	app.open_game_choice()
