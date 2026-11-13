# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Progress extends RefCounted
## Statistics per mode, the library positions, the daily record and the game serials
## (ARCH 7.5, 7.7). Counters saturate at their ceilings, so the game never writes a value
## its own loader refuses.

const FORMAT: int = 1
const MAX_SERIAL: int = 1000000000000
const MAX_POSITION: int = 1000000

var daily: DailyRecord = DailyRecord.new()

var next_serial: int = 0  ## the serial the next new game takes (ARCH 7.7)
var recorded: int = -1  ## the serial of the last game counted, -1 before the first

var _stats: Dictionary = {}  ## mode (StringName) to ModeStats
var _positions: Dictionary = {}  ## mode (StringName) to the library position, -1 not yet picked


func _init() -> void:
	for mode: StringName in Modes.ALL:
		_stats[mode] = ModeStats.new()
		_positions[mode] = -1


## One mode's row. Read only: change it only through record_game().
func stats(mode: StringName) -> ModeStats:
	if _stats.has(mode):
		return _stats[mode]
	return ModeStats.new()


## Every won game in every mode (RULES 15.1).
func total_wins() -> int:
	var total: int = 0
	for mode: StringName in Modes.ALL:
		total += (_stats[mode] as ModeStats).won
	return total


## Returns next_serial and adds 1. The caller saves.
func take_serial() -> int:
	var serial: int = next_serial
	next_serial = mini(next_serial + 1, MAX_SERIAL)
	return serial


## RULES 14.3, 14.4 and 16: counts the game in its mode, updates the daily record when the
## game has a daily date, and sets recorded to its serial. Returns {"best": Array[StringName]
## of &"best_score", &"best_time" and &"fewest_moves" just set, "unlocked": Array[StringName]
## of the ids this win opened}. Does nothing, and returns empty lists, when the serial is at
## or below recorded: that game was already counted.
func record_game(game: Game, won: bool) -> Dictionary:
	var best: Array[StringName] = []
	var result: Dictionary = {"best": best, "unlocked": [] as Array[StringName]}
	# A game at the serial ceiling plays, saves and resumes, but is never counted: recorded could
	# not be written back below next_serial (security review L2).
	if game.serial <= recorded or game.serial >= MAX_SERIAL or not _stats.has(game.mode):
		return result
	var row: ModeStats = _stats[game.mode]
	var wins_before: int = total_wins()
	var score: int = game.score()
	var moves: int = game.move_count()
	row.played = mini(row.played + 1, ModeStats.MAX_COUNT)
	if won and row.won < row.played:
		row.won += 1
		row.streak = mini(row.streak + 1, row.won)
		row.best_streak = maxi(row.best_streak, row.streak)
	else:
		row.streak = 0
	if score > row.best_score:  # any counted game, won or not
		row.best_score = mini(score, ModeStats.MAX_SCORE)
		if score > 0:
			best.append(&"best_score")
	if won:
		if row.best_time_ms < 0 or game.active_ms < row.best_time_ms:
			row.best_time_ms = mini(game.active_ms, ModeStats.MAX_TIME_MS)
			best.append(&"best_time")
		if row.fewest_moves < 0 or moves < row.fewest_moves:
			row.fewest_moves = mini(moves, Game.MAX_HISTORY_MOVES)
			best.append(&"fewest_moves")
	row.hints = mini(row.hints + game.hints, ModeStats.MAX_TOTAL)
	row.undos = mini(row.undos + game.undos, ModeStats.MAX_TOTAL)
	if game.daily != "":
		daily.record_end(game.daily, game.mode, won, score, moves, game.active_ms)
	recorded = game.serial
	if next_serial <= recorded:
		next_serial = mini(recorded + 1, MAX_SERIAL)
	result["unlocked"] = Unlocks.newly_open(wins_before, total_wins())
	return result


## The library position of the mode, -1 when not yet picked.
func position(mode: StringName) -> int:
	return _positions.get(mode, -1)


## sizes maps a mode to its library size. Picks rng.below(size) for every mode still at -1, in
## Modes.ALL order. A mode with no library (size 0 or missing) is skipped and draws nothing.
func fill_positions(sizes: Dictionary, rng: Pcg32) -> void:
	for mode: StringName in Modes.ALL:
		if _positions[mode] != -1:
			continue
		var size: int = int(sizes.get(mode, 0))
		if size > 0:
			_positions[mode] = rng.below(mini(size, MAX_POSITION))


## RULES 3.1.6: returns position mod size, then moves the position on by one, back to the first
## entry after the last. The caller saves. 0 and no change when size is 0 or less.
func take_position(mode: StringName, size: int) -> int:
	if size <= 0 or not _positions.has(mode):
		return 0
	var current: int = maxi(0, _positions[mode]) % size
	_positions[mode] = (current + 1) % size
	return current


func to_data() -> Dictionary:
	var modes: Dictionary = {}
	for mode: StringName in Modes.ALL:
		var row: Dictionary = (_stats[mode] as ModeStats).to_data()
		row["position"] = _positions[mode]
		modes[String(mode)] = row
	return {
		"format": FORMAT, "next_serial": next_serial, "recorded": recorded, "modes": modes,
		"daily": daily.to_data(),
	}


## Any bad field falls back to its default. A mode entry with any bad field is reset to
## empty, except its position, which is kept when it alone is valid.
static func from_data(data: Variant) -> Progress:
	var progress: Progress = Progress.new()
	if typeof(data) != TYPE_DICTIONARY:
		return progress
	var d: Dictionary = data
	if d.has("next_serial") and Fields.whole(d["next_serial"], 0, MAX_SERIAL):
		progress.next_serial = Fields.to_int(d["next_serial"])
	if d.has("recorded") and Fields.whole(d["recorded"], -1, progress.next_serial - 1):
		progress.recorded = Fields.to_int(d["recorded"])
	if d.has("modes") and typeof(d["modes"]) == TYPE_DICTIONARY:
		var modes: Dictionary = d["modes"]
		for mode: StringName in Modes.ALL:
			var key: String = String(mode)
			if not modes.has(key) or typeof(modes[key]) != TYPE_DICTIONARY:
				continue
			var entry: Dictionary = modes[key]
			var row: ModeStats = ModeStats.from_data(entry)
			if row != null:
				progress._stats[mode] = row
			if entry.has("position") and Fields.whole(entry["position"], -1, MAX_POSITION):
				progress._positions[mode] = Fields.to_int(entry["position"])
	if d.has("daily"):
		progress.daily = DailyRecord.from_data(d["daily"])
	return progress
