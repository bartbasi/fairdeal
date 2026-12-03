# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name GearButton extends TapButton
## The Settings gear on the front door (playbook 6.1), drawn in code as an outline: eight teeth
## and a round hole, in the label color of the button's current state. It reads by shape alone.
## It is a quiet button with no text, and its touch area is Layout.MIN_TOUCH square.

const TEETH: int = 8
const OUTER: float = 0.34   # tooth tip radius, a share of the button's short side
const INNER: float = 0.26   # radius between the teeth
const HOLE: float = 0.11
const LINE: float = 5.0


func _init() -> void:
	super()
	theme_type_variation = UiTheme.QUIET_BUTTON
	custom_minimum_size = Vector2(Layout.MIN_TOUCH, Layout.MIN_TOUCH)
	focus_mode = Control.FOCUS_NONE
	# It has no text, so it gets its name this way, for a screen reader and for the tooltip.
	accessibility_name = Texts.SETTINGS
	tooltip_text = Texts.SETTINGS


## The outline points of the gear around a center, for a short side `side`.
static func outline(center: Vector2, side: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var step: float = TAU / float(TEETH)
	for i: int in TEETH:
		var a: float = step * float(i)
		# A tooth is a short flat top between two flanks.
		for pair: Array in [[-0.30, INNER], [-0.16, OUTER], [0.16, OUTER], [0.30, INNER]]:
			var angle: float = a + step * (pair[0] as float)
			points.append(center + Vector2.from_angle(angle) * (pair[1] as float) * side)
	points.append(points[0])
	return points


func _draw() -> void:
	var color: Color = get_theme_color(&"font_pressed_color") if button_pressed or get_draw_mode() == DRAW_PRESSED else get_theme_color(&"font_color")
	var center: Vector2 = size / 2.0
	var side: float = minf(size.x, size.y)
	draw_polyline(outline(center, side), color, LINE, true)
	draw_arc(center, HOLE * side, 0.0, TAU, 32, color, LINE, true)
