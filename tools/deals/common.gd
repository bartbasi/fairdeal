# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## Helpers the deal tools share: command line options, the work files and writing a file
## by way of a temporary file.
##
## Work files hold one candidate per line, tab separated:
##   candidate index, deal number, outcome (W, L or U), why it stopped, nodes, ms, line
## They live outside data/deals/, so nothing in them can ship.

const WORK: String = "user://deals_work"
const DEALS_ROOT: String = "res://data/deals"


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


## Writes text to path by way of path.tmp, read back and compared, then renamed into
## place. JsonFile.write_atomic() writes inside user:// only, and the library lives in the
## project, so the tools do their own. False on any failure.
static func write_text(path: String, text: String) -> bool:
	var absolute: String = ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(absolute.get_base_dir())
	var tmp: String = absolute + ".tmp"
	var file: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.flush()
	file.close()
	if FileAccess.get_file_as_string(tmp) != text:
		DirAccess.remove_absolute(tmp)
		return false
	if FileAccess.file_exists(absolute):
		DirAccess.remove_absolute(absolute)
	return DirAccess.rename_absolute(tmp, absolute) == OK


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
