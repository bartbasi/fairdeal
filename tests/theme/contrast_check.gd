# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## The contrast script. Prints every check and exits 1 if any fails. From the
## repo root:
##
##     godot --headless --path . --script res://tests/theme/contrast_check.gd
##
## tests/theme/test_contrast.gd runs the same checks with the test suite.

const Contrast := preload("res://tests/theme/contrast.gd")


func _initialize() -> void:
	var failed: int = 0
	var checks: Array[Dictionary] = Contrast.checks()
	for check: Dictionary in checks:
		var ok: bool = float(check["ratio"]) >= float(check["need"])
		if not ok:
			failed += 1
		print("%s %5.2f:1 (needs %.1f:1)  %s" % ["ok  " if ok else "FAIL", check["ratio"], check["need"], check["name"]])
	print("%d checks, %d failed." % [checks.size(), failed])
	quit(1 if failed > 0 else 0)
