# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends SceneTree
## The deal library generator (ARCH 6.5). Solves the candidates of one mode, in candidate
## order, and appends each result to this shard's work file. Run it again with the same
## options and it carries on where it stopped. Run several at once with the same --shards
## and a different --shard each: shard s takes candidates s, s + n, s + 2n and so on.
## Then run merge.gd to write the library.
##
##   godot --headless --path . --script res://tools/deals/generate.gd -- --mode=spider_4 --until=7000 --shard=0 --shards=8
##
## --mode    one of Modes.ALL
## --until   solve the candidates numbered 0 to until - 1
## --shard   this process's shard, 0 to shards - 1 (default 0)
## --shards  how many shards in all (default 1)
## --work    the folder for work files (default user://deals_work)

const Common: GDScript = preload("res://tools/deals/common.gd")
const Limits: GDScript = preload("res://tools/deals/limits.gd")


func _initialize() -> void:
	quit(_run())


func _run() -> int:
	var options: Dictionary = Common.options()
	var mode: StringName = StringName(options.get("mode", ""))
	if not Modes.is_mode(mode):
		printerr("generate: --mode must be one of %s" % ", ".join(Modes.ALL))
		return 2
	var until: int = int(options.get("until", "0"))
	var shards: int = int(options.get("shards", "1"))
	var shard: int = int(options.get("shard", "0"))
	if until < 1 or shards < 1 or shard < 0 or shard >= shards:
		printerr("generate: need --until of 1 or more and 0 <= --shard < --shards")
		return 2
	var work: String = options.get("work", Common.WORK)
	var path: String = Common.shard_path(work, mode, shard, shards)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var records: Dictionary = Common.read_records(path)
	if not _rewrite_complete(path, records):
		printerr("generate: cannot write %s" % ProjectSettings.globalize_path(path))
		return 1
	var file: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file == null:
		printerr("generate: cannot open %s" % ProjectSettings.globalize_path(path))
		return 1
	file.seek_end()
	var deals: PackedInt32Array = Limits.candidates(mode, until)
	print("generate %s shard %d of %d, candidates below %d, %d nodes each, work file %s" % [
		mode, shard, shards, until, Limits.nodes(mode), ProjectSettings.globalize_path(path)])
	print("resuming with %d candidates already done" % records.size())
	var start_ms: int = Time.get_ticks_msec()
	var done: int = 0
	var proven: int = 0
	for k: int in range(shard, until, shards):
		if records.has(k):
			if records[k]["outcome"] == "W":
				proven += 1
			continue
		var deal: int = deals[k]
		var result: SolveResult = Limits.solve(mode, deal)
		if result.outcome == SolveResult.UNKNOWN and result.stopped_by == &"error":
			printerr("generate: solver error on candidate %d, deal %d; stopping" % [k, deal])
			file.close()
			return 1
		file.store_string(Common.record_text(k, deal, result))
		file.flush()
		done += 1
		if result.outcome == SolveResult.WIN:
			proven += 1
		var seconds: float = (Time.get_ticks_msec() - start_ms) / 1000.0
		print("%s candidate %d deal %d: %s, %d nodes, %d ms, line %d | this run %d in %.0f s, %.2f per minute | proven in shard %d" % [
			mode, k, deal, ["proven", "lost", "not sure (%s)" % result.stopped_by][result.outcome], result.nodes,
			result.elapsed_ms, result.line.size(), done, seconds, done * 60.0 / maxf(seconds, 0.001), proven])
	file.close()
	print("generate %s shard %d of %d: finished, %d proven in this shard" % [mode, shard, shards, proven])
	return 0


## Rewrites the work file with only its complete records, so an unfinished last line from a
## stopped run does not run into the next record.
func _rewrite_complete(path: String, records: Dictionary) -> bool:
	if not FileAccess.file_exists(path):
		return true
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty() or text.ends_with("\n") and text.count("\n") == records.size():
		return true
	var keys: Array = records.keys()
	keys.sort()
	var lines: PackedStringArray = PackedStringArray()
	for k: Variant in keys:
		var r: Dictionary = records[k]
		lines.append("%d\t%d\t%s\t%s\t%d\t%d\t%s\n" % [r["k"], r["deal"], r["outcome"], r["stopped"], r["nodes"], r["ms"], r["line"]])
	return Common.write_text(path, "".join(lines))
