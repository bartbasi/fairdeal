# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## The level tool (ARCH 6.6, RULES 20.2). Sets one mode's levels in its deals.json from
## the node file merge.gd wrote and the stored lines. It never solves, never reads the
## work files and never touches a lines chunk. It rewrites only deals.json, with the same
## deals and daily_count and the new levels. Exit code 0 when deals.json was written.
##
##   godot --headless --path . --script res://tools/deals/levels.gd -- --mode=klondike_1 --levels=on
##
## --mode    one of Modes.ALL (required)
## --levels  on or off (required, no default, so a run always says what it means). on works
##           out each deal's level with level_of(), then writes the letters, or "" when the
##           mode has no split or a level is under the floor (RULES 20.2.5). off writes "",
##           which takes the mode's levels away (RULES 0.5.5, 20.3.4).
## --root    the library folder (default res://data/deals)
## --nodes   the folder of the node files (default res://tools/deals/nodes)

const Common: GDScript = preload("res://tools/deals/common.gd")


func _initialize() -> void:
	quit(run(Common.options()))


## RULES 20.2.3, the cuts, written once, here. A deal is Easier when the first search of
## its mode's solver plan won it, and Harder when a later search did. From the deal's node
## count (every node of every search run for it) and its stored line's length in moves,
## Easier when:
##   Klondike Draw 1 and Draw 3: nodes is at most 3 x moves.
##   FreeCell and Spider 4 suits: nodes is at most 4 x moves.
##   Spider 2 suits: nodes is at most 10,000.
##   Spider 1 suit: nodes is at most 15,000.
## TriPeaks has one search only, so no split: &"".
static func level_of(mode: StringName, nodes: int, moves: int) -> StringName:
	var easier: bool = false
	if mode == Modes.KLONDIKE_1 or mode == Modes.KLONDIKE_3:
		easier = nodes <= 3 * moves
	elif mode == Modes.FREECELL or mode == Modes.SPIDER_4:
		easier = nodes <= 4 * moves
	elif mode == Modes.SPIDER_2:
		easier = nodes <= 10000
	elif mode == Modes.SPIDER_1:
		easier = nodes <= 15000
	else:
		return &""
	return DealLibrary.EASIER if easier else DealLibrary.HARDER


## The whole tool, with the command line options as a Dictionary of strings. Returns the
## exit code.
static func run(options: Dictionary) -> int:
	var mode: StringName = StringName(String(options.get("mode", "")))
	if not Modes.is_mode(mode):
		printerr("levels: --mode must be one of %s" % ", ".join(Modes.ALL))
		return 2
	var choice: String = options.get("levels", "")
	if choice != "on" and choice != "off":
		printerr("levels: --levels must be on or off")
		return 2
	var root: String = options.get("root", Common.DEALS_ROOT)
	var nodes_root: String = options.get("nodes", Common.NODES_ROOT)
	var library: DealLibrary = DealLibrary.load_from(root)
	for problem: String in library.problems:
		if problem.begins_with(String(mode) + "/"):
			printerr("levels: %s. Nothing was written." % problem)
			return 1
	var read: Dictionary = Common.read_nodes(nodes_root, mode, library)
	if not String(read["problem"]).is_empty():
		printerr("levels: %s. Nothing was written." % read["problem"])
		return 1
	var letters: String = ""
	if choice == "on":
		var made: Dictionary = letters_of(library, mode, read["nodes"])
		if not String(made["problem"]).is_empty():
			printerr("levels: %s. Nothing was written." % made["problem"])
			return 1
		letters = made["letters"]
		print("levels %s" % made["report"])
	else:
		print("levels %s: off, no levels" % mode)
	var deals: PackedInt32Array = PackedInt32Array()
	for i: int in library.size(mode):
		deals.append(library.deal_at(mode, i))
	var text: String = Common.deals_text(mode, library.daily_count(mode), deals, letters)
	var path: String = root.path_join(String(mode)).path_join("deals.json")
	if text.is_empty() or not Common.write_text(path, text):
		printerr("levels: could not write %s" % path)
		return 1
	print("levels: wrote %s" % path)
	return 0


## The levels of a mode, worked out from its node counts (in library order) and its stored
## lines. Returns {"letters": String, "report": String, "problem": String}. letters has one
## letter of DealLibrary.LETTERS per deal, or is "" when the mode has no split or a level
## holds under a tenth of the deals (RULES 20.2.5, 20.10.5). report gives each level's
## count and, for "", why. problem is "" unless a stored line cannot be read.
static func letters_of(library: DealLibrary, mode: StringName, nodes: PackedInt32Array) -> Dictionary:
	var size: int = library.size(mode)
	var counts: PackedInt32Array = PackedInt32Array()
	counts.resize(DealLibrary.LEVELS.size())
	var letters: PackedStringArray = PackedStringArray()
	for i: int in size:
		var deal: int = library.deal_at(mode, i)
		var line: PackedInt32Array = library.line(mode, deal)
		if line.is_empty():
			return {"letters": "", "report": "", "problem": "%s deal %d (entry %d): its stored line cannot be read" % [mode, deal, i]}
		var level: StringName = level_of(mode, nodes[i], line.size())
		if level == &"":
			return {"letters": "", "report": "%s: one search only, no split, no levels" % mode, "problem": ""}
		var k: int = DealLibrary.LEVELS.find(level)
		counts[k] += 1
		letters.append(DealLibrary.LETTERS[k])
	var parts: PackedStringArray = PackedStringArray()
	for k: int in DealLibrary.LEVELS.size():
		parts.append("%s %d" % [DealLibrary.LEVELS[k], counts[k]])
	var report: String = "%s: %s" % [mode, ", ".join(parts)]
	for k: int in DealLibrary.LEVELS.size():
		if counts[k] * DealLibrary.LEVEL_FLOOR < size:
			return {"letters": "", "report": "%s: %s is under the floor, no levels" % [report, DealLibrary.LEVELS[k]], "problem": ""}
	return {"letters": "".join(letters), "report": report, "problem": ""}
