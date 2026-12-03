# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name FrontDoor extends Control
## The front door (playbook 6.1). Round B has the name, the one big Play button, which opens
## the game choice, and Buy me a coffee at the bottom. The Settings gear, Info and About, the
## wordmark and its small illustration come in round C. Opening this screen changes nothing.

const PLAY_WIDTH: float = 560.0
const GAP: int = 40

var app: App = null
var play_button: TapButton = null
var coffee_button: CoffeeButton = null

var _ground: Panel = null
var _column: VBoxContainer = null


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
	_column = VBoxContainer.new()
	_column.add_theme_constant_override(&"separation", GAP)
	add_child(_column)
	var top: Control = Control.new()
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_column.add_child(top)
	var title: Label = Label.new()
	title.theme_type_variation = UiTheme.TITLE
	title.text = Texts.TITLE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_column.add_child(title)
	play_button = TapButton.new()
	play_button.theme_type_variation = UiTheme.PRIMARY_BUTTON
	play_button.text = Texts.PLAY
	play_button.custom_minimum_size.x = PLAY_WIDTH
	play_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_button.tapped.connect(_on_play)
	_column.add_child(play_button)
	var middle: Control = Control.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.size_flags_stretch_ratio = 1.5
	_column.add_child(middle)
	coffee_button = CoffeeButton.new()
	_column.add_child(coffee_button)


func apply_layout(window: Vector2, safe: Rect2) -> void:
	position = Vector2.ZERO
	size = window
	_column.position = safe.position
	_column.size = safe.size


func _on_play() -> void:
	app.open_game_choice()
