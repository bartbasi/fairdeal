# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name CoffeeButton extends TapButton
## Buy me a coffee (playbook section 5, CLAUDE.md 2026-11-08). Small and quiet: no face at rest,
## no outline, a muted label, only as wide as its content, a light fill while pressed, never
## disabled. Its touch area is still at least Layout.MIN_TOUCH. A clean tap (TapButton) hands
## the one fixed address to Links once. Opening the browser sends the app to the background,
## so a second tap is ignored until the app is back. If nothing can open it, nothing happens
## and no message shows. Tapping it never changes or pauses the game.
##
## The small cup icon drawn in code comes in round C, with the wordmark.

## Taps are ignored for this long after a hand-off, when no resume reaches the button first.
const LOCK_MS: int = 2000

var _locked_until: int = 0


func _init() -> void:
	super()
	text = Texts.COFFEE
	theme_type_variation = UiTheme.QUIET_BUTTON
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tapped.connect(_open)


func _open() -> void:
	if Time.get_ticks_msec() < _locked_until:
		return
	_locked_until = Time.get_ticks_msec() + LOCK_MS
	Links.open_coffee()


func _notification(what: int) -> void:
	super(what)
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_locked_until = 0
