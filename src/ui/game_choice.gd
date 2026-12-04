# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name GameChoice extends Control
## The game choice screen (CLAUDE.md, 2026-11-07; ARCH 10.3 step 2): a Continue card on top when
## a game is in progress, the Daily Deal card with each daily game's state today (RULES 16.4.1),
## then Klondike, Spider, FreeCell and TriPeaks, each with its modes, a new winnable deal and a
## new random deal, labeled honestly (RULES 2.5). Each game card also has a Type a number button (ARCH 3.5).
## The cards are built again whenever the screen shows, so they follow the game just played.

const MARGIN: float = 40.0
const WIDTH_MAX: float = 900.0
const GAP: int = 28

var app: App = null
var continue_button: TapButton = null
var daily_buttons: Dictionary = {}     # mode id to its TapButton
var daily_states: Dictionary = {}      # mode id to the state text shown
var mode_buttons: Dictionary = {}      # mode id to its ChoiceButton
var winnable_buttons: Dictionary = {}  # game id to its TapButton
var random_buttons: Dictionary = {}    # game id to its TapButton
var number_buttons: Dictionary = {}    # game id to its TapButton
var level_boxes: Dictionary = {}       # game id to the VBoxContainer of its level row and line
var level_buttons: Dictionary = {}     # game id to {choice id: its TapButton}
var back_button: TapButton = null

var _ground: Panel = null
var _frame: VBoxContainer = null
var _scroll: ScrollContainer = null
var _content: VBoxContainer = null
var _title: Label = null


static func create(app_root: App) -> GameChoice:
	var choice: GameChoice = GameChoice.new()
	choice.app = app_root
	choice._build()
	return choice


func _build() -> void:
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
	back_button.tapped.connect(_on_back)
	bar.add_child(back_button)
	_title = Label.new()
	_title.theme_type_variation = UiTheme.TITLE
	_title.text = Texts.CHOOSE_GAME
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_title)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER   # no bar: equal margins
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_frame.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override(&"separation", GAP)
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_content)
	visibility_changed.connect(_on_visibility_changed)
	refresh()


func apply_layout(window: Vector2, safe: Rect2) -> void:
	position = Vector2.ZERO
	size = window
	var width: float = minf(WIDTH_MAX, safe.size.x - 2.0 * MARGIN)
	_frame.position = Vector2(safe.position.x + (safe.size.x - width) / 2.0, safe.position.y + MARGIN)
	_frame.size = Vector2(width, safe.size.y - 2.0 * MARGIN)


## Builds every card again from the App's game, progress and today's date.
func refresh() -> void:
	for child: Node in _content.get_children():
		_content.remove_child(child)
		child.free()
	continue_button = null
	daily_buttons.clear()
	daily_states.clear()
	mode_buttons.clear()
	winnable_buttons.clear()
	random_buttons.clear()
	number_buttons.clear()
	level_boxes.clear()
	level_buttons.clear()
	if app.has_game():
		_build_continue()
	_build_daily()
	for game_id: StringName in Texts.GAMES:
		_build_game(game_id)


func _on_visibility_changed() -> void:
	if visible and app != null:
		refresh()


func _on_back() -> void:
	app.pop_page()


# Cards ---------------------------------------------------------------------------------------------


## A card of the screen: returns the box its rows go in.
func _card() -> VBoxContainer:
	var card: PanelContainer = PanelContainer.new()
	card.theme_type_variation = UiTheme.CARD
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(card)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override(&"separation", GAP / 2)
	card.add_child(box)
	return box


func _label(box: Control, text: String, variation: StringName = &"") -> Label:
	var label: Label = Label.new()
	if variation != &"":
		label.theme_type_variation = variation
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(label)
	return label


func _button(box: Control, text: String, variation: StringName, on_tap: Callable) -> TapButton:
	var button: TapButton = TapButton.new()
	if variation != &"":
		button.theme_type_variation = variation
	button.text = text
	button.tapped.connect(on_tap)
	box.add_child(button)
	return button


func _build_continue() -> void:
	var box: VBoxContainer = _card()
	var game: Game = app.game
	_label(box, Texts.GAME_IN_PROGRESS, UiTheme.HEADING)
	_label(box, "%s, %s" % [Texts.mode_name(game.mode), Texts.deal_text(game.deal, app.deal_tag(game.mode, game.deal))])
	_label(box, "Score %d, %d moves" % [game.score(), game.move_count()], UiTheme.CAPTION)
	continue_button = _button(box, Texts.CONTINUE, UiTheme.PRIMARY_BUTTON, app.continue_game)


func _build_daily() -> void:
	var box: VBoxContainer = _card()
	_label(box, Texts.DAILY_DEAL, UiTheme.HEADING)
	var streak: int = app.progress.daily.shown_streak(app.today())
	if streak > 0:
		_label(box, "Daily streak: %d" % streak, UiTheme.CAPTION)
	for mode: StringName in Daily.MODES:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", GAP)
		box.add_child(row)
		var texts: VBoxContainer = VBoxContainer.new()
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(texts)
		_label(texts, Texts.mode_with_level(mode, daily_level(mode)))
		var state: Dictionary = daily_state(mode)
		daily_states[mode] = state["text"]
		_label(texts, state["text"], UiTheme.CAPTION)
		var button: TapButton = _button(row, state["button"], UiTheme.PRIMARY_BUTTON if state["button"] != Texts.PLAY_AGAIN else &"",
				func() -> void: _on_daily(mode, state["button"] == Texts.CONTINUE))
		daily_buttons[mode] = button


## What one daily game shows today (RULES 16.4.1): {"text": the state, "button": its button}.
func daily_state(mode: StringName) -> Dictionary:
	var today: String = app.today()
	var game: Game = app.game
	if game != null and game.daily == today and game.mode == mode:
		return {"text": Texts.IN_PROGRESS, "button": Texts.CONTINUE}
	var result: Dictionary = app.progress.daily.result(today, mode)
	if result.is_empty():
		return {"text": Texts.NOT_PLAYED, "button": Texts.PLAY}
	if result["state"] == "won":
		return {"text": "%s, score %d" % [Texts.WON, result["score"]], "button": Texts.PLAY_AGAIN}
	return {"text": Texts.PLAYED, "button": Texts.PLAY_AGAIN}


## RULES 20.6.4: the level of today's daily deal in the mode, &"" for a mode without levels.
func daily_level(mode: StringName) -> StringName:
	return app.library.level_of(mode, app.library.daily_deal(mode, app.today()))


func _on_daily(mode: StringName, resume: bool) -> void:
	if resume:
		app.continue_game()
	else:
		app.request_daily(mode)


func _build_game(game_id: StringName) -> void:
	var box: VBoxContainer = _card()
	_label(box, Texts.game_name(game_id), UiTheme.HEADING)
	var modes: Array[StringName] = Texts.modes_of(game_id)
	if modes.size() > 1:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", GAP / 2)
		box.add_child(row)
		var group: ButtonGroup = ButtonGroup.new()
		var picked: StringName = selected_mode(game_id)
		for mode: StringName in modes:
			var choice: TapButton = TapButton.new()
			choice.theme_type_variation = UiTheme.CHOICE_BUTTON
			choice.toggle_mode = true
			choice.button_group = group
			choice.text = Texts.variant_name(mode)
			choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			choice.button_pressed = mode == picked
			choice.tapped.connect(func() -> void: select_mode(mode))
			row.add_child(choice)
			mode_buttons[mode] = choice
	_build_level_row(box, game_id)
	winnable_buttons[game_id] = _button(box, Texts.NEW_WINNABLE, UiTheme.PRIMARY_BUTTON,
			func() -> void: app.request_winnable(selected_mode(game_id)))
	_label(box, Texts.WINNABLE_NOTE, UiTheme.CAPTION)
	random_buttons[game_id] = _button(box, Texts.NEW_RANDOM, &"",
			func() -> void: app.request_random(selected_mode(game_id)))
	_label(box, Texts.RANDOM_NOTE, UiTheme.CAPTION)
	number_buttons[game_id] = _button(box, Texts.TYPE_NUMBER, &"",
			func() -> void: app.open_number_dialog(selected_mode(game_id)))


## RULES 20.4.1: Any, Easier, Harder, and the line of RULES 20.1.6 under them. It shows only while the
## mode picked on the card has levels.
func _build_level_row(box: VBoxContainer, game_id: StringName) -> void:
	var holder: VBoxContainer = VBoxContainer.new()
	holder.add_theme_constant_override(&"separation", GAP / 2)
	box.add_child(holder)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", GAP / 2)
	holder.add_child(row)
	var group: ButtonGroup = ButtonGroup.new()
	var by_choice: Dictionary = {}
	for choice_id: StringName in Progress.CHOICES:
		var choice: TapButton = TapButton.new()
		choice.theme_type_variation = UiTheme.CHOICE_BUTTON
		choice.toggle_mode = true
		choice.button_group = group
		choice.text = Texts.level_name(choice_id)
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.tapped.connect(func() -> void: select_level(game_id, choice_id))
		row.add_child(choice)
		by_choice[choice_id] = choice
	_label(holder, Texts.LEVEL_NOTE, UiTheme.CAPTION)
	level_boxes[game_id] = holder
	level_buttons[game_id] = by_choice
	show_level_row(game_id)


## Shows or hides a card's level row for the mode now picked on it, and presses that mode's own choice.
func show_level_row(game_id: StringName) -> void:
	var mode: StringName = selected_mode(game_id)
	var has_levels: bool = app.library.has_levels(mode)
	(level_boxes[game_id] as VBoxContainer).visible = has_levels
	var chosen: StringName = app.level_choice(mode)
	var by_choice: Dictionary = level_buttons[game_id]
	for choice_id: StringName in by_choice:
		(by_choice[choice_id] as TapButton).button_pressed = has_levels and choice_id == chosen


## A tap on the level row (RULES 20.4.5): stored and saved by the App, nothing else happens.
func select_level(game_id: StringName, choice: StringName) -> void:
	app.set_level_choice(selected_mode(game_id), choice)


## The mode a game card is set to: the last one picked while the app ran, else its first.
func selected_mode(game_id: StringName) -> StringName:
	var modes: Array[StringName] = Texts.modes_of(game_id)
	var picked: Variant = app.chosen_modes.get(game_id)
	if picked is StringName and modes.has(picked):
		return picked
	return modes[0]


func select_mode(mode: StringName) -> void:
	var game_id: StringName = Modes.game_of(mode)
	app.chosen_modes[game_id] = mode
	if level_boxes.has(game_id):
		show_level_row(game_id)
