# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## Checks the deal library (ARCH 6.5, 6.6, brief section 11). It reads every file the way
## the game does (DealLibrary), then plays every stored line from Deal.layout() through
## Rules: each move must be legal, and the line must win with its last move and not
## before. A winning line that plays legally is a complete proof. It checks each mode's
## node file, and in a mode with levels that each stored level is the one the level tool
## gives from the node count and the stored line. With --resolve it also solves a sample of
## deals per mode again from scratch, with the generator's limits, and checks that the
## solver finds a win with the very same line and the very same node count, and in a mode
## with levels the same level.
##
##   godot --headless --path . --script res://tools/deals/verify.gd -- --resolve=20
##
## --root     the library folder (default res://data/deals)
## --nodes    the folder of the node files (default res://tools/deals/nodes)
## --mode     check one mode only (default every mode)
## --resolve  how many deals per mode to solve again (default 0)
## Exit code 0 when every check passed.

const Common: GDScript = preload("res://tools/deals/common.gd")
const Limits: GDScript = preload("res://tools/deals/limits.gd")
const Levels: GDScript = preload("res://tools/deals/levels.gd")


func _initialize() -> void:
	quit(run(Common.options()))


## The whole tool, with the command line options as a Dictionary of strings. Returns the
## exit code.
static func run(options: Dictionary) -> int:
	var root: String = options.get("root", Common.DEALS_ROOT)
	var nodes_root: String = options.get("nodes", Common.NODES_ROOT)
	var resolve: int = int(options.get("resolve", "0"))
	var modes: Array[StringName] = Modes.ALL.duplicate()
	if options.has("mode"):
		var only: StringName = StringName(String(options["mode"]))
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
		failures += _verify_mode(library, nodes_root, mode, resolve)
	print("verify: %s" % ("every check passed" if failures == 0 else "%d failures" % failures))
	return 0 if failures == 0 else 1


static func _verify_mode(library: DealLibrary, nodes_root: String, mode: StringName, resolve: int) -> int:
	var size: int = library.size(mode)
	if size == 0:
		printerr("verify: %s has no library" % mode)
		return 1
	var failures: int = 0
	var read: Dictionary = Common.read_nodes(nodes_root, mode, library)
	if not String(read["problem"]).is_empty():
		printerr("verify: %s" % read["problem"])
		failures += 1
	var nodes: PackedInt32Array = read["nodes"]  # empty when the node file has a problem
	var levels: bool = library.has_levels(mode) and not nodes.is_empty()
	var bad_lines: int = 0
	var bad_levels: int = 0
	var start_ms: int = Time.get_ticks_msec()
	for i: int in size:
		var deal: int = library.deal_at(mode, i)
		var line: PackedInt32Array = library.line(mode, deal)
		if line.is_empty():
			printerr("verify: %s deal %d (entry %d): its line cannot be read" % [mode, deal, i])
			bad_lines += 1
			continue
		if not Solver.wins(Deal.layout(mode, deal), line):
			printerr("verify: %s deal %d (entry %d): its line does not play to a win" % [mode, deal, i])
			bad_lines += 1
		if levels:
			var stored: StringName = library.level_of(mode, deal)
			var expected: StringName = Levels.level_of(mode, nodes[i], line.size())
			if stored != expected:
				printerr("verify: %s deal %d (entry %d): its stored level is %s, but its %d nodes and %d moves give %s" % [
					mode, deal, i, stored, nodes[i], line.size(), expected])
				bad_levels += 1
	failures += bad_lines + bad_levels
	print("verify %s: %d lines replayed to a win, %d failed, %d ms" % [mode, size - bad_lines, bad_lines, Time.get_ticks_msec() - start_ms])
	if library.has_levels(mode):
		print("verify %s: levels easier %d, harder %d, %d stored levels disagree with the node file" % [mode,
			library.level_size(mode, DealLibrary.EASIER), library.level_size(mode, DealLibrary.HARDER), bad_levels])
	else:
		print("verify %s: no levels" % mode)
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
		elif nodes.is_empty():
			printerr("verify: %s deal %d: no node count to compare with the fresh solve's %d" % [mode, deal, result.nodes])
			failures += 1
		elif result.nodes != nodes[i]:
			printerr("verify: %s deal %d: a fresh solve took %d nodes, the node file says %d" % [mode, deal, result.nodes, nodes[i]])
			failures += 1
		elif library.has_levels(mode) and Levels.level_of(mode, result.nodes, result.line.size()) != library.level_of(mode, deal):
			printerr("verify: %s deal %d: a fresh solve gives level %s, the stored level is %s" % [mode, deal,
				Levels.level_of(mode, result.nodes, result.line.size()), library.level_of(mode, deal)])
			failures += 1
		else:
			same += 1
	print("verify %s: %d of %d fresh solves found the same winning line and node count%s" % [mode, same, count,
		" and level" if library.has_levels(mode) else ""])
	return failures
