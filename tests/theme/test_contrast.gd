# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## Runs the contrast checks of tests/theme/contrast.gd with the suite.

const Contrast := preload("res://tests/theme/contrast.gd")


func test_every_contrast_check_passes() -> void:
	var checks: Array[Dictionary] = Contrast.checks()
	assert_true(checks.size() >= 28, "the checks ran")
	for check: Dictionary in Contrast.failures():
		fail("%s: %.2f:1, needs %.1f:1" % [check["name"], check["ratio"], check["need"]])


func test_the_formula_matches_known_values() -> void:
	assert_near(Contrast.ratio(Color.BLACK, Color.WHITE), 21.0, 0.01)
	assert_near(Contrast.ratio(Color.WHITE, Color.WHITE), 1.0, 0.001)
	# WCAG's own example: #777777 on white is 4.48:1.
	assert_near(Contrast.ratio(Color("#777777"), Color.WHITE), 4.48, 0.01)
