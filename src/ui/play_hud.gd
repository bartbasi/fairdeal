# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name PlayHud extends Control
## The controls and texts of the play screen, laid out in the rooms TableLayout leaves for
## them (ARCH 10.3.1): in portrait a top bar (Menu, the deal, score and counters, Finish) and a
## band of three buttons (Undo, Hint, Can I still win?); in landscape a side column with the
## same things stacked. It only shows what it is told and reports taps through signals. A
## message of the game (a refusal, a hint answer) takes the place of the info lines while it shows.
##
## Every button is at least Layout.MIN_TOUCH both ways. Styles come only from UiTheme.

signal menu_tapped()
signal undo_tapped()
signal hint_tapped()
signal check_tapped()
signal finish_tapped()

const GAP: float = 12.0
const MARGIN: float = 13.0
const EXTRA_MAX_HEIGHT: float = 288.0

var menu_button: TapButton = null
var undo_button: TapButton = null
var hint_button: TapButton = null
var check_button: TapButton = null
var finish_button: TapButton = null
## Buy me a coffee in the room nothing else uses (CLAUDE.md, 2026-11-08). It is shown only when it
## fits free_spare whole, never while an overlay is open or the game is over, and it never moves
## or shrinks anything else.
var coffee_button: CoffeeButton = null
var info_label: Label = null
var extra_label: Label = null
var message_label: Label = null
## The room left in the spare rect for the coffee button, in the same coordinates.
var free_spare: Rect2 = Rect2()
var info_rect: Rect2 = Rect2()
## The width the deal line must fit (RULES 21.3.6). Portrait: the label's width while Finish shows, whether
## Finish shows now or not. Landscape: the label's width, which Finish never takes from.
var deal_line_width: float = 0.0

var _landscape: bool = false
var _left: bool = false
var _layout: TableLayout = null
var _coffee_fits: bool = false
var _coffee_blocked: bool = false
var _hint_busy: bool = false
var _check_busy: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_button = _hud_button(Texts.MENU, menu_tapped)
	undo_button = _hud_button(Texts.UNDO, undo_tapped)
	hint_button = _hud_button(Texts.hint_label(), hint_tapped)
	check_button = _hud_button(Texts.check_label(true), check_tapped)
	# The label is broken by hand in a 160 lpx button ("Can I still" over "win? 20"), so it never
	# wraps to a third line. The text may not make the button wider than its slot: "Checking" is
	# 2 lpx wider than the padding leaves, and that 2 lpx sits in the side bearings of its letters.
	check_button.autowrap_mode = TextServer.AUTOWRAP_OFF
	check_button.clip_text = true
	finish_button = _hud_button(Texts.FINISH, finish_tapped)
	finish_button.visible = false
	coffee_button = CoffeeButton.on_table()
	coffee_button.visible = false
	add_child(coffee_button)
	info_label = _hud_label(UiTheme.HUD_LABEL)
	extra_label = _hud_label(UiTheme.HUD_LABEL)
	message_label = _hud_label(UiTheme.HUD_MESSAGE)
	message_label.visible = false
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _hud_button(text: String, signal_to_emit: Signal) -> TapButton:
	var button: TapButton = TapButton.new()
	button.theme_type_variation = UiTheme.HUD_BUTTON
	button.text = text
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size = Vector2(Layout.MIN_TOUCH, Layout.MIN_TOUCH)
	button.tapped.connect(func() -> void: signal_to_emit.emit())
	add_child(button)
	return button


func _hud_label(variation: StringName) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(label)
	return label


# What is shown ------------------------------------------------------------------------------------


## Info: up to three short lines at the top; `extra` is the longer text (landscape: in the side
## column's spare room; portrait: appended as a third line).
func set_info(lines: PackedStringArray, extra: String) -> void:
	if _landscape:
		info_label.text = "\n".join(lines)
		extra_label.text = extra
		extra_label.visible = extra != ""
	else:
		var all: PackedStringArray = lines.duplicate()
		if extra != "":
			all.append(extra)
		info_label.text = "\n".join(all)
		extra_label.visible = false
	_show_info_or_message()


func set_message(text: String) -> void:
	message_label.text = text
	_show_info_or_message()


func message() -> String:
	return message_label.text


func _show_info_or_message() -> void:
	var showing: bool = message_label.text != ""
	message_label.visible = showing
	info_label.visible = not showing


## Which buttons can be used now. A hint or check that is running shows its busy label and
## cannot be tapped again (ARCH 5.2); Finish shows only when it is offered (RULES 12.2.1).
func set_buttons(can_undo: bool, over: bool, hint_busy: bool, check_busy: bool, can_finish: bool) -> void:
	undo_button.disabled = over or not can_undo
	hint_button.disabled = over or hint_busy
	check_button.disabled = over or check_busy
	_hint_busy = hint_busy
	_check_busy = check_busy
	_refresh_labels()
	var was: bool = finish_button.visible
	finish_button.visible = can_finish and not over
	if was != finish_button.visible and _layout != null:
		place(_layout)


## The labels of the two solver buttons: the cost before the tap (RULES 10.1.4, 11.3), or the busy
## word while the solver works (RULES 21.3.1). The check label is one line on a wide button.
func _refresh_labels() -> void:
	hint_button.text = Texts.LOOKING if _hint_busy else Texts.hint_label()
	check_button.text = Texts.CHECKING if _check_busy else Texts.check_label(not _landscape)


# Place --------------------------------------------------------------------------------------------


func _set_rect(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


## Puts everything where the layout left room (hud_rects[0]: the top bar or the top block;
## hud_rects[1]: the three buttons).
func place(layout: TableLayout) -> void:
	_layout = layout
	_landscape = layout.landscape
	_left = layout.left_handed
	_refresh_labels()
	var top: Rect2 = layout.hud_rects[0]
	var strip: Rect2 = layout.hud_rects[1]
	var touch: float = Layout.MIN_TOUCH
	var buttons: Array[TapButton] = [undo_button, hint_button, check_button]
	free_spare = layout.spare
	if not _landscape:
		var menu: Rect2 = Rect2(top.position.x + MARGIN, top.position.y, touch, touch)
		var finish: Rect2 = Rect2(top.end.x - MARGIN - touch, top.position.y, touch, touch)
		if _left:
			menu.position.x = top.end.x - MARGIN - touch
			finish.position.x = top.position.x + MARGIN
		_set_rect(menu_button, menu)
		_set_rect(finish_button, finish)
		var from: float = (menu.end.x if not _left else top.position.x + MARGIN) + (GAP if not _left else 0.0)
		var to: float = (top.end.x - MARGIN) if not _left else menu.position.x - GAP
		var narrow_from: float = finish.end.x + GAP if _left else from
		var narrow_to: float = to if _left else finish.position.x - GAP
		deal_line_width = narrow_to - narrow_from
		if finish_button.visible:
			from = narrow_from
			to = narrow_to
		info_rect = Rect2(from, top.position.y, to - from, top.size.y)
		for i: int in buttons.size():
			_set_rect(buttons[i], Rect2(strip.position.x + float(i) * (touch + GAP), strip.position.y + (strip.size.y - touch) / 2.0, touch, touch))
	else:
		var menu: Rect2 = Rect2(top.position.x, top.position.y, touch, touch)
		var finish: Rect2 = Rect2(top.position.x + touch + GAP, top.position.y, touch, touch)
		if _left:
			menu.position.x = top.end.x - touch
			finish.position.x = top.end.x - 2.0 * touch - GAP
		_set_rect(menu_button, menu)
		_set_rect(finish_button, finish)
		info_rect = Rect2(top.position.x, top.position.y + touch + GAP, top.size.x, top.size.y - touch - GAP)
		deal_line_width = info_rect.size.x
		for i: int in buttons.size():
			_set_rect(buttons[i], Rect2(strip.position.x, strip.position.y + float(i) * (touch + GAP), strip.size.x, touch))
		if layout.spare.size != Vector2.ZERO:
			var height: float = minf(EXTRA_MAX_HEIGHT, layout.spare.size.y)
			_set_rect(extra_label, Rect2(layout.spare.position, Vector2(layout.spare.size.x, height)))
			var rest: float = layout.spare.size.y - height - GAP
			free_spare = Rect2(layout.spare.position.x, layout.spare.position.y + height + GAP, layout.spare.size.x, rest) if rest >= Layout.MIN_TOUCH else Rect2()
	extra_label.visible = _landscape and extra_label.text != ""
	_set_rect(info_label, info_rect)
	_set_rect(message_label, info_rect)
	_place_coffee()


## The coffee button goes into free_spare when its one line form, or else its stacked form, fits
## there whole. If neither does, there is no spare room worth the name and it is not shown: the
## Pause row is the way to reach it (CLAUDE.md, 2026-11-08).
func _place_coffee() -> void:
	_coffee_fits = false
	var room: Rect2 = free_spare
	if room.size.x >= Layout.MIN_TOUCH and room.size.y >= Layout.MIN_TOUCH:
		for stack: bool in [false, true]:
			coffee_button.set_stacked(stack)
			var need: Vector2 = coffee_button.needed_size()
			if need.x <= room.size.x and need.y <= room.size.y:
				coffee_button.size = need
				coffee_button.position = room.position + (room.size - need) / 2.0
				_coffee_fits = true
				break
	_update_coffee()


## True while an overlay is open or the game is over: the button is hidden then.
func set_coffee_blocked(blocked: bool) -> void:
	_coffee_blocked = blocked
	_update_coffee()


func _update_coffee() -> void:
	coffee_button.visible = _coffee_fits and not _coffee_blocked


## Whether the button has room on this layout, whatever else hides it.
func coffee_fits() -> bool:
	return _coffee_fits


## Every control that must be a touch target, for tests.
func touch_targets() -> Array[TapButton]:
	return [menu_button, undo_button, hint_button, check_button, finish_button]
