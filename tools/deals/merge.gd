# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## Writes one mode's library from the generator's work files (ARCH 6.1, 6.2, 6.5, 6.6). It
## walks the candidates in order and keeps the proven ones, up to the target. So the
## library is the same however many shards ran. It writes nothing unless every candidate
## up to the target's last one is done and every record it uses passes check(), and
## prints a report of that stretch. Exit code 0 when the library was written.
##
## It writes deals.json in format 2 with no levels ("levels": ""), the lines chunks, and
## the mode's node file: each kept deal's node count, in library order. The level tool,
## levels.gd, sets the levels afterwards from the node file.
##
##   godot --headless --path . --script res://tools/deals/merge.gd -- --mode=spider_4 --shards=8 --target=5000
##
## --mode    one of Modes.ALL
## --shards  how many shards the generator ran (default 1)
## --target  how many deals the library gets
## --work    the folder of the work files (default user://deals_work)
## --out     the library folder (default res://data/deals)
## --nodes   the folder of the node files (default res://tools/deals/nodes)

const Common: GDScript = preload("res://tools/deals/common.gd")
const Limits: GDScript = preload("res://tools/deals/limits.gd")


func _initialize() -> void:
	quit(run(Common.options()))


## The whole tool, with the command line options as a Dictionary of strings. Returns the
## exit code.
static func run(options: Dictionary) -> int:
	var mode: StringName = StringName(String(options.get("mode", "")))
	if not Modes.is_mode(mode):
		printerr("merge: --mode must be one of %s" % ", ".join(Modes.ALL))
		return 2
	var shards: int = int(options.get("shards", "1"))
	var target: int = int(options.get("target", "0"))
	if shards < 1 or target < 1 or target > DealLibrary.MAX_DEALS:
		printerr("merge: need --shards of 1 or more and --target from 1 to %d" % DealLibrary.MAX_DEALS)
		return 2
	var work: String = options.get("work", Common.WORK)
	var out: String = options.get("out", Common.DEALS_ROOT)
	var nodes_root: String = options.get("nodes", Common.NODES_ROOT)
	var records: Dictionary = {}
	for s: int in shards:
		var path: String = Common.shard_path(work, mode, s, shards)
		var shard_records: Dictionary = Common.read_records(path)
		for key: Variant in shard_records:
			if not records.has(key):  # when two files hold a candidate, the first one counts
				var record: Dictionary = shard_records[key]
				record["file"] = ProjectSettings.globalize_path(path)
				records[key] = record
	var used: Array[Dictionary] = []
	var deals: PackedInt32Array = PackedInt32Array()
	var lines: PackedStringArray = PackedStringArray()
	var nodes: PackedInt32Array = PackedInt32Array()
	var too_long: int = 0
	var k: int = 0
	while deals.size() < target:
		if not records.has(k):
			printerr("merge: %s has %d of %d proven deals; candidate %d is not done yet. Run the generator further." % [
				mode, deals.size(), target, k])
			print(_report(mode, used, too_long))
			return 1
		var record: Dictionary = records[k]
		used.append(record)
		if keeps(record):
			deals.append(record["deal"])
			lines.append(record["line"])
			nodes.append(record["nodes"])
		elif record["outcome"] == "W":
			too_long += 1
		k += 1
	var problem: String = check(mode, used)
	if not problem.is_empty():
		printerr("merge: %s: %s. Nothing was written." % [mode, problem])
		return 1
	var report: String = _report(mode, used, too_long)
	if not _write_library(out, mode, deals, lines):
		printerr("merge: could not write the library files")
		return 1
	var nodes_text: String = Common.nodes_text(mode, deals, nodes)
	if nodes_text.is_empty() or not Common.write_text(Common.nodes_path(nodes_root, mode), nodes_text):
		printerr("merge: the library files are written, but the node file is not")
		return 1
	print(report)
	if not Common.write_text(work.path_join(String(mode)).path_join("report.txt"), report + "\n"):
		printerr("merge: the library files are written, but the report is not")
		return 1
	print("merge: wrote %d deals of %s to %s and their node counts to %s" % [deals.size(), mode,
		ProjectSettings.globalize_path(out.path_join(String(mode))), ProjectSettings.globalize_path(Common.nodes_path(nodes_root, mode))])
	return 0


## True when the record goes into the library: a proven deal whose line is at most
## DealLibrary.MAX_LINE_MOVES moves.
static func keeps(record: Dictionary) -> bool:
	return record["outcome"] == "W" and String(record["line"]).length() <= DealLibrary.MAX_LINE_MOVES * 3


## The first problem with the records the merge uses, or "" when there is none (ARCH 6.5,
## 6.6, security review L6). used[k] is the record of candidate k, for k from 0 up. Every
## record's deal must be a deal number, differ from every earlier record's, and equal
## candidate k's deal (Limits.candidates()). Every record the library keeps must have a
## node count from 1 to Common.MAX_NODE_COUNT (RULES 20.2.7), and its line must play from
## the deal to a win through Rules (Solver.wins()). A problem names the work file (the
## record's "file"), the candidate and the deal.
static func check(mode: StringName, used: Array[Dictionary]) -> String:
	if used.size() > Deal.MAX - Deal.MIN + 1:
		return "%d records, more than there are deal numbers" % used.size()
	var candidates: PackedInt32Array = Limits.candidates(mode, used.size())
	var seen: Dictionary = {}
	for k: int in used.size():
		var record: Dictionary = used[k]
		var deal: int = record["deal"]
		var why: String = ""
		if not Deal.is_number(deal):
			why = "the deal is not a deal number"
		elif seen.has(deal):
			why = "the same deal as candidate %d" % seen[deal]
		elif deal != candidates[k]:
			why = "candidate %d is deal %d" % [k, candidates[k]]
		elif keeps(record) and not Fields.whole(record.get("nodes"), 1, Common.MAX_NODE_COUNT):
			why = "its node count is not a whole number from 1 to %d" % Common.MAX_NODE_COUNT
		elif keeps(record) and not Solver.wins(Deal.layout(mode, deal), Move.parse_line(record["line"])):
			why = "its line does not play from the deal to a win"
		if not why.is_empty():
			return "%s, the record of candidate %d (deal %d): %s" % [record.get("file", ""), k, deal, why]
		seen[deal] = k
	return ""


## deals.json in format 2 with no levels, then the lines chunks, unchanged in format 1.
static func _write_library(out: String, mode: StringName, deals: PackedInt32Array, lines: PackedStringArray) -> bool:
	var folder: String = out.path_join(String(mode))
	var daily: int = deals.size() if Daily.MODES.has(mode) else 0
	var text: String = Common.deals_text(mode, daily, deals, "")
	if text.is_empty() or not Common.write_text(folder.path_join("deals.json"), text):
		return false
	var chunk: int = 0
	while chunk * DealLibrary.CHUNK < deals.size():
		var first: int = chunk * DealLibrary.CHUNK
		var part: Array = Array(lines.slice(first, mini(first + DealLibrary.CHUNK, lines.size())))
		var chunk_text: String = JsonFile.to_text({"format": DealLibrary.LINES_FORMAT, "mode": String(mode), "first": first, "lines": part})
		if chunk_text.is_empty() or not Common.write_text(folder.path_join("lines_%03d.json" % chunk), chunk_text):
			return false
		chunk += 1
	# Chunks left from a larger library before would no longer match it.
	var absolute: String = ProjectSettings.globalize_path(folder)
	for name: String in DirAccess.get_files_at(absolute):
		if name.begins_with("lines_") and name.ends_with(".json"):
			var number: String = name.trim_prefix("lines_").trim_suffix(".json")
			if number.is_valid_int() and int(number) >= chunk:
				DirAccess.remove_absolute(absolute.path_join(name))
				if FileAccess.file_exists(absolute.path_join(name)):
					printerr("merge: cannot remove %s, a chunk left from a larger library" % absolute.path_join(name))
					return false
	return true


## Counts, node and time spreads, and line lengths over the candidates used.
static func _report(mode: StringName, used: Array[Dictionary], too_long: int) -> String:
	var counts: Dictionary = {"W": 0, "L": 0, "U": 0}
	var stops: Dictionary = {}
	var ms_all: PackedInt32Array = PackedInt32Array()
	var ms_won: PackedInt32Array = PackedInt32Array()
	var nodes_won: PackedInt32Array = PackedInt32Array()
	var lengths: PackedInt32Array = PackedInt32Array()
	var total_nodes: int = 0
	var total_ms: int = 0
	for r: Dictionary in used:
		counts[r["outcome"]] += 1
		ms_all.append(r["ms"])
		total_nodes += r["nodes"]
		total_ms += r["ms"]
		if r["outcome"] == "U":
			stops[r["stopped"]] = stops.get(r["stopped"], 0) + 1
		if r["outcome"] == "W":
			ms_won.append(r["ms"])
			nodes_won.append(r["nodes"])
			@warning_ignore("integer_division")
			lengths.append(String(r["line"]).length() / 3)
	ms_all = Common.sorted_ints(ms_all)
	ms_won = Common.sorted_ints(ms_won)
	nodes_won = Common.sorted_ints(nodes_won)
	lengths = Common.sorted_ints(lengths)
	var n: int = maxi(1, used.size())
	var parts: PackedStringArray = PackedStringArray()
	parts.append("report %s: limit %d nodes per deal" % [mode, Limits.nodes(mode)])
	parts.append("  candidates used: %d" % used.size())
	parts.append("  proven winnable: %d (%.1f%%), proven lost: %d (%.1f%%), not sure: %d (%.1f%%) %s" % [
		counts["W"], 100.0 * counts["W"] / n, counts["L"], 100.0 * counts["L"] / n, counts["U"], 100.0 * counts["U"] / n, str(stops)])
	parts.append("  lines over %d moves left out: %d" % [DealLibrary.MAX_LINE_MOVES, too_long])
	parts.append("  time per candidate ms: median %d, p90 %d, worst %d, total %d" % [
		Common.percentile(ms_all, 0.5), Common.percentile(ms_all, 0.9), Common.percentile(ms_all, 1.0), total_ms])
	parts.append("  time per proven deal ms: median %d, p90 %d, worst %d" % [
		Common.percentile(ms_won, 0.5), Common.percentile(ms_won, 0.9), Common.percentile(ms_won, 1.0)])
	parts.append("  nodes per proven deal: median %d, p90 %d, worst %d; nodes per second overall %.0f" % [
		Common.percentile(nodes_won, 0.5), Common.percentile(nodes_won, 0.9), Common.percentile(nodes_won, 1.0),
		1000.0 * total_nodes / maxf(1.0, total_ms)])
	parts.append("  line moves: median %d, p95 %d, worst %d" % [
		Common.percentile(lengths, 0.5), Common.percentile(lengths, 0.95), Common.percentile(lengths, 1.0)])
	return "\n".join(parts)
