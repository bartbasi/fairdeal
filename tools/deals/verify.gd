# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## Checks the deal library (ARCH 6.5, brief section 11). It reads every file the way the
## game does (DealLibrary), then plays every stored line from Deal.layout() through
## Rules: each move must be legal, and the line must win with its last move and not
## before. A winning line that plays legally is a complete proof. With --resolve it also
## solves a sample of deals per mode again from scratch, with the generator's limits, and
## checks that the solver finds a win with the very same line.
##
##   godot --headless --path . --script res://tools/deals/verify.gd -- --resolve=10
##
## --root     the library folder (default res://data/deals)
## --mode     check one mode only (default every mode)
## --resolve  how many deals per mode to solve again (default 0)
## Exit code 0 when every check passed.

const Common: GDScript = preload("res://tools/deals/common.gd")
const Limits: GDScript = preload("res://tools/deals/limits.gd")


func _initialize() -> void:
	quit(_run())


func _run() -> int:
	var options: Dictionary = Common.options()
	var root: String = options.get("root", Common.DEALS_ROOT)
	var resolve: int = int(options.get("resolve", "0"))
	var modes: Array[StringName] = Modes.ALL.duplicate()
	if options.has("mode"):
		var only: StringName = StringName(options["mode"])
		if not Modes.is_mode(only):
			printerr("verify: --mode must be one of %s" % ", ".join(Modes.ALL))
			return 2
		modes = [only]
	var library: DealLibrary = DealLibrary.load_from(root)
	var failures: int = 0
	for problem: String in library.problems:
		if modes.size() == 1 and not problem.begins_with(String(modes[0]) + "/"):
			continue
		printerr("verify: %s" % problem)
		failures += 1
	for mode: StringName in modes:
		failures += _verify_mode(library, mode, resolve)
	print("verify: %s" % ("every check passed" if failures == 0 else "%d failures" % failures))
	return 0 if failures == 0 else 1


func _verify_mode(library: DealLibrary, mode: StringName, resolve: int) -> int:
	var size: int = library.size(mode)
	if size == 0:
		printerr("verify: %s has no library" % mode)
		return 1
	var failures: int = 0
	var start_ms: int = Time.get_ticks_msec()
	for i: int in size:
		var deal: int = library.deal_at(mode, i)
		var line: PackedInt32Array = library.line(mode, deal)
		if line.is_empty():
			printerr("verify: %s deal %d (entry %d): its line cannot be read" % [mode, deal, i])
			failures += 1
		elif not Solver.wins(Deal.layout(mode, deal), line):
			printerr("verify: %s deal %d (entry %d): its line does not play to a win" % [mode, deal, i])
			failures += 1
	print("verify %s: %d lines replayed to a win, %d failed, %d ms" % [mode, size - failures, failures, Time.get_ticks_msec() - start_ms])
	if resolve <= 0:
		return failures
	var count: int = mini(resolve, size)
	var same: int = 0
	for j: int in count:
		@warning_ignore("integer_division")
		var i: int = j * size / count
		var deal: int = library.deal_at(mode, i)
		var result: SolveResult = Limits.solve(mode, deal)
		if result.outcome != SolveResult.WIN:
			printerr("verify: %s deal %d: a fresh solve did not find a win (%s)" % [mode, deal, result.stopped_by])
			failures += 1
		elif result.line != library.line(mode, deal):
			printerr("verify: %s deal %d: a fresh solve found a different line" % [mode, deal])
			failures += 1
		else:
			same += 1
	print("verify %s: %d of %d fresh solves found the same winning line" % [mode, same, count])
	return failures
