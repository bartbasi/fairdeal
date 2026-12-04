# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name TapButton extends Button
## The button every screen uses. It emits `tapped` only for a real tap: the finger went down
## and came up on the button, moved less than DEADZONE, and no scroll container above it moved
## in between. The end of a drag or a scroll never counts. Connect to `tapped`, not to
## `pressed`. This is the playbook's tap rule (section 5), the same as Forkline's.
##
## A button takes the touch, so a list above it would never see a drag that starts on the
## button. Once the finger has moved DEADZONE up or down, this button scrolls the nearest
## scroll container above it by the finger's movement, lets go of the press, and the lift is
## no tap. A drag that stays inside the dead zone is still a tap.

signal tapped()

## Finger travel allowed during a tap, in lpx (about 8 dp on the Fold5).
const DEADZONE: float = 24.0

var _down: bool = false
var _down_at: Vector2 = Vector2.ZERO
var _travel: float = 0.0
var _scroll_at: int = 0
var _tap_ok: bool = false
var _pulled: float = 0.0
var _scroller: ScrollContainer = null
var _scroll_pos: float = 0.0


func _init() -> void:
	# Touch only: no focus ring, no keyboard presses.
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(Layout.MIN_TOUCH, Layout.MIN_TOUCH)


func _gui_input(event: InputEvent) -> void:
	# A touch that starts on a button belongs to the button. Its mouse twin (Godot sends one
	# for every touch) does the work, so the touch itself must not scroll a list a second time.
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		accept_event()
		return
	var button_event: InputEventMouseButton = event as InputEventMouseButton
	if button_event != null:
		if button_event.button_index != MOUSE_BUTTON_LEFT:
			return
		if button_event.pressed:
			_down = true
			_down_at = button_event.position
			_travel = 0.0
			_pulled = 0.0
			_scroller = null
			_scroll_at = _scroll_now()
			_tap_ok = false
		else:
			_tap_ok = _down and _scroller == null and _travel < DEADZONE and _scroll_now() == _scroll_at
			if not _tap_ok:
				# Not a tap, so the lift must change nothing: no toggle flip, no pressed look.
				# This runs before the button's own handling of the lift.
				_let_go()
			_down = false
			_scroller = null
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and _down:
		_travel = maxf(_travel, motion.position.distance_to(_down_at))
		if _travel >= DEADZONE:
			# A slide in any direction ends the press at once, as a scroll does.
			_let_go()
		_drag_list(motion.relative.y)


## Called by the button when a press ends on it. Only a clean tap goes on.
func _pressed() -> void:
	if _tap_ok:
		_tap_ok = false
		tapped.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED or what == NOTIFICATION_EXIT_TREE:
		_down = false
		_tap_ok = false
		_scroller = null


## Follows the finger up or down. `dy` is how far it moved since the last event.
func _drag_list(dy: float) -> void:
	if _scroller == null:
		_pulled += dy
		if absf(_pulled) < DEADZONE:
			return
		_scroller = _list_above()
		if _scroller == null:
			_pulled = 0.0
			return
		_scroll_pos = float(_scroller.scroll_vertical)
		dy = _pulled
		_let_go()
	var bar: VScrollBar = _scroller.get_v_scroll_bar()
	var most: float = maxf(0.0, bar.max_value - bar.page)
	_scroll_pos = clampf(_scroll_pos - dy, 0.0, most)
	_scroller.scroll_vertical = roundi(_scroll_pos)


## Drops the press, so the button stops drawing as pressed and the lift is no tap. A toggle button
## keeps the state it had: only a clean tap changes a choice.
func _let_go() -> void:
	if disabled:
		return
	disabled = true
	disabled = false


func _list_above() -> ScrollContainer:
	var node: Node = get_parent()
	while node != null:
		var scroll: ScrollContainer = node as ScrollContainer
		if scroll != null and scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
			return scroll
		node = node.get_parent()
	return null


func _scroll_now() -> int:
	var node: Node = get_parent()
	while node != null:
		var scroll: ScrollContainer = node as ScrollContainer
		if scroll != null:
			return scroll.scroll_vertical + scroll.scroll_horizontal * 100000
		node = node.get_parent()
	return 0
