# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## Helpers the deal tools share: command line options, the work files, the text of a
## deals.json, the node files and writing a file by way of a temporary file.
##
## Work files hold one candidate per line, tab separated:
##   candidate index, deal number, outcome (W, L or U), why it stopped, nodes, ms, line
## They live outside data/deals/, so nothing in them can ship.
##
## A node file, tools/deals/nodes/<mode>.json (ARCH 6.2), holds each library deal's
## recorded node count, in library order, so the levels can be worked out and checked
## again from the repository alone. It is under tools/, so it never ships.

const WORK: String = "user://deals_work"
const DEALS_ROOT: String = "res://data/deals"
const NODES_ROOT: String = "res://tools/deals/nodes"
const NODES_FORMAT: int = 1
const NODES_KEYS: PackedStringArray = ["deals", "format", "mode", "nodes"]
const NODES_MAX_BYTES: int = 2097152
## The far ceiling of a recorded node count (RULES 20.2.7, ARCH 6.2).
const MAX_NODE_COUNT: int = 1000000000


## Options given as --name=value after "--". Unknown names are kept too.
static func options() -> Dictionary:
	var result: Dictionary = {}
	for argument: String in OS.get_cmdline_user_args():
		if not argument.begins_with("--"):
			continue
		var body: String = argument.trim_prefix("--")
		var parts: PackedStringArray = body.split("=", true, 1)
		result[parts[0]] = parts[1] if parts.size() == 2 else ""
	return result


static func shard_path(work: String, mode: StringName, shard: int, shards: int) -> String:
	return work.path_join(String(mode)).path_join("shard_%d_of_%d.tsv" % [shard, shards])


## The records of one work file, by candidate index. A line that is not complete (the
## last one, when a run was stopped while writing) is left out.
static func read_records(path: String) -> Dictionary:
	var records: Dictionary = {}
	if not FileAccess.file_exists(path):
		return records
	var text: String = FileAccess.get_file_as_string(path)
	var lines: PackedStringArray = text.split("\n")
	for i: int in lines.size():
		if i == lines.size() - 1:
			break  # after the last newline: empty, or an unfinished line
		var record: Dictionary = parse_record(lines[i])
		if not record.is_empty():
			records[record["k"]] = record
	return records


## {} when the line is not a complete record.
static func parse_record(text: String) -> Dictionary:
	var parts: PackedStringArray = text.split("\t")
	if parts.size() != 7 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return {}
	if not (parts[2] in ["W", "L", "U"]) or not parts[4].is_valid_int() or not parts[5].is_valid_int():
		return {}
	if parts[2] == "W" and Move.parse_line(parts[6]).is_empty():
		return {}
	return {"k": int(parts[0]), "deal": int(parts[1]), "outcome": parts[2], "stopped": parts[3],
		"nodes": int(parts[4]), "ms": int(parts[5]), "line": parts[6]}


static func record_text(k: int, deal: int, result: SolveResult) -> String:
	var outcome: String = ["W", "L", "U"][result.outcome]
	var line: String = Move.line_text(result.line) if result.outcome == SolveResult.WIN else ""
	return "%d\t%d\t%s\t%s\t%d\t%d\t%s\n" % [k, deal, outcome, result.stopped_by, result.nodes, result.elapsed_ms, line]


## The text of a deals.json in format 2 (ARCH 6.2), keys sorted. The merge and the level
## tool both write through here, so the same fields always give the same text. "" when
## JsonFile.to_text() refuses it.
static func deals_text(mode: StringName, daily_count: int, deals: PackedInt32Array, levels: String) -> String:
	return JsonFile.to_text({"daily_count": daily_count, "deals": Array(deals), "format": DealLibrary.DEALS_FORMAT,
		"levels": levels, "mode": String(mode)})


static func nodes_path(root: String, mode: StringName) -> String:
	return root.path_join(String(mode) + ".json")


## The text of a node file (ARCH 6.2), keys sorted. "" when JsonFile.to_text() refuses it.
static func nodes_text(mode: StringName, deals: PackedInt32Array, nodes: PackedInt32Array) -> String:
	return JsonFile.to_text({"deals": Array(deals), "format": NODES_FORMAT, "mode": String(mode), "nodes": Array(nodes)})


## Reads a mode's node file through JsonFile.read() and checks it against the library
## (ARCH 6.2, 6.6): exactly its four keys, format 1, the mode, deals equal to the
## library's list in order, and one count from 1 to MAX_NODE_COUNT per deal. Returns
## {"nodes": PackedInt32Array, "problem": String}: the counts in library order and "", or
## no counts and the first problem, naming the file.
static func read_nodes(root: String, mode: StringName, library: DealLibrary) -> Dictionary:
	var path: String = nodes_path(root, mode)
	var read: Dictionary = JsonFile.read(path, NODES_MAX_BYTES)
	var status: StringName = read["status"]
	match status:
		&"missing":
			return _no_nodes(path, "missing")
		&"locked":
			return _no_nodes(path, "cannot be opened")
		&"bad":
			return _no_nodes(path, "not a valid JSON file of at most its size")
	if typeof(read["data"]) != TYPE_DICTIONARY:
		return _no_nodes(path, "not an object")
	var fields: Dictionary = read["data"]
	if fields.size() != NODES_KEYS.size():
		return _no_nodes(path, "wrong keys")
	for key: String in NODES_KEYS:
		if not fields.has(key):
			return _no_nodes(path, "wrong keys")
	if not Fields.whole(fields["format"], NODES_FORMAT, NODES_FORMAT):
		return _no_nodes(path, "format: not %d" % NODES_FORMAT)
	if typeof(fields["mode"]) != TYPE_STRING or fields["mode"] != String(mode):
		return _no_nodes(path, "mode: not %s" % mode)
	if typeof(fields["deals"]) != TYPE_ARRAY or typeof(fields["nodes"]) != TYPE_ARRAY:
		return _no_nodes(path, "deals and nodes: not arrays")
	var deals: Array = fields["deals"]
	var counts: Array = fields["nodes"]
	var size: int = library.size(mode)
	if deals.size() != size:
		return _no_nodes(path, "deals: %d entries for %d deals in the library" % [deals.size(), size])
	for i: int in size:
		if not Fields.whole(deals[i], Deal.MIN, Deal.MAX) or Fields.to_int(deals[i]) != library.deal_at(mode, i):
			return _no_nodes(path, "deals[%d]: not the library's deal %d" % [i, library.deal_at(mode, i)])
	if counts.size() != size:
		return _no_nodes(path, "nodes: %d counts for %d deals" % [counts.size(), size])
	var nodes: PackedInt32Array = PackedInt32Array()
	for i: int in size:
		if not Fields.whole(counts[i], 1, MAX_NODE_COUNT):
			return _no_nodes(path, "nodes[%d]: not a whole number from 1 to %d" % [i, MAX_NODE_COUNT])
		nodes.append(Fields.to_int(counts[i]))
	return {"nodes": nodes, "problem": ""}


static func _no_nodes(path: String, problem: String) -> Dictionary:
	return {"nodes": PackedInt32Array(), "problem": "%s: %s" % [path, problem]}


## Writes text to path by way of path.tmp, read back and compared, then renamed into
## place. JsonFile.write_atomic() writes inside user:// only, and the library lives in the
## project, so the tools do their own. On any failure, a failed rename included, it removes
## the .tmp, prints the file and the reason, and returns false, so the tool can stop with a
## nonzero exit code. A .tmp left in data/deals/ would ship (ARCH 6.5, security review N3).
static func write_text(path: String, text: String) -> bool:
	var absolute: String = ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
	var tmp: String = absolute + ".tmp"
	var file: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return _write_failed(absolute, "the temporary file cannot be opened")
	file.store_string(text)
	file.flush()
	file.close()
	if FileAccess.get_file_as_string(tmp) != text:
		return _write_failed(absolute, "the temporary file did not read back the same")
	if FileAccess.file_exists(absolute):
		DirAccess.remove_absolute(absolute)
	if DirAccess.rename_absolute(tmp, absolute) != OK:
		return _write_failed(absolute, "the temporary file cannot be renamed into place")
	return true


## Removes absolute.tmp when it is there, prints why the write failed, and returns false.
static func _write_failed(absolute: String, why: String) -> bool:
	var tmp: String = absolute + ".tmp"
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(tmp)
	if FileAccess.file_exists(tmp):
		printerr("cannot write %s: %s, and %s cannot be removed. Delete it by hand." % [absolute, why, tmp])
	else:
		printerr("cannot write %s: %s" % [absolute, why])
	return false


## Sorted ascending copy.
static func sorted_ints(values: PackedInt32Array) -> PackedInt32Array:
	var copy: PackedInt32Array = values.duplicate()
	copy.sort()
	return copy


## The value at fraction p (0 to 1) of a sorted list; 0 when it is empty.
static func percentile(sorted_values: PackedInt32Array, p: float) -> int:
	if sorted_values.is_empty():
		return 0
	var i: int = clampi(int(ceil(p * sorted_values.size())) - 1, 0, sorted_values.size() - 1)
	return sorted_values[i]
