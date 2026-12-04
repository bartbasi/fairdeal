# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## QA round two, M1: a slide of more than TapButton.DEADZONE that ends on a toggle button of a row
## (the mode row of the game choice screen, a Settings row, and the level row) must change no choice
## and leave no pressed look. A slide is treated as it is everywhere else in the app: no tap, no
## choice, no pressed look. The toggle flips inside Godot's own button, which only runs in a real
## scene tree with real frames, and the test runner works before the tree runs. So this test runs
## tests/ui/row_frames.gd in a child Godot process and reads its exit code and its problem lines.


func test_a_slide_ending_on_a_mode_row_level_row_or_settings_row_button_changes_nothing() -> void:
	var output: Array = []
	var args: PackedStringArray = PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"),
			"--script", "res://tests/ui/row_frames.gd"])
	var code: int = OS.execute(OS.get_executable_path(), args, output, true)
	var text: String = "".join(PackedStringArray(output))
	var problems: PackedStringArray = PackedStringArray()
	for line: String in text.split("\n"):
		if line.begins_with("PROBLEM"):
			problems.append(line)
	assert_eq(problems, PackedStringArray(), "problems read by row_frames.gd")
	assert_true(text.contains("row_frames: "), "the tool ran to its summary line")
	assert_eq(code, 0, "row_frames.gd exit code")


func test_a_slide_is_no_tap_in_every_direction_and_a_small_wobble_is_one() -> void:
	# The synchronous half: the same TapButton rules as test_screens.gd, here for a slide in every
	# direction and a slide that comes back. `tapped` never fires for a slide, and fires for a tap.
	var button: TapButton = TapButton.new()
	var seen: Array[int] = [0]
	button.tapped.connect(func() -> void: seen[0] += 1)
	var cases: Array[Vector2] = [Vector2(80.0, 0.0), Vector2(0.0, 40.0), Vector2(-60.0, -30.0), Vector2(TapButton.DEADZONE + 1.0, 0.0)]
	for by: Vector2 in cases:
		_finger(button, Vector2(50.0, 50.0), Vector2(50.0, 50.0) + by)
		assert_eq(seen[0], 0, "slide %s is no tap" % by)
	_finger(button, Vector2(50.0, 50.0), Vector2(50.0 + TapButton.DEADZONE - 4.0, 50.0))
	assert_eq(seen[0], 1, "a small wobble is a tap")
	button.free()


func _mouse(pressed: bool, at: Vector2) -> InputEventMouseButton:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = at
	return event


func _finger(button: TapButton, down: Vector2, up: Vector2) -> void:
	button._gui_input(_mouse(true, down))
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = up
	motion.relative = up - down
	button._gui_input(motion)
	button._gui_input(_mouse(false, up))
	button._pressed()
