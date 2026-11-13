# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name DailyRecord extends RefCounted
## The stored part of RULES 16.4 to 16.6: today's result for each daily mode, and the
## daily streak. "In progress" is not stored here: it is a saved game whose daily is
## today's key.

const MAX_STREAK: int = 100000
const MAX_SCORE: int = 1000000000
const MAX_MOVES: int = 1000000
const MAX_TIME_MS: int = 1000000000000
const RESULT_KEYS: PackedStringArray = ["state", "score", "moves", "time_ms"]

var day: String = ""  ## the date the results are for, or ""
var results: Dictionary = {}  ## mode (String) to {"state", "score", "moves", "time_ms"}, for day only
var streak: int = 0
var best_streak: int = 0
var last_win: String = ""


## ARCH 7.5, the three steps for a daily game dealt for date key and ended now. A mode that
## is not a daily mode, or a bad key, changes nothing.
func record_end(key: String, mode: StringName, won: bool, score: int, moves: int, time_ms: int) -> void:
	if not Fields.date_key(key) or not Daily.MODES.has(mode):
		return
	# 1. Results for any other date, earlier or later, are cleared: today's daily is never
	#    blocked by a saved date after today (RULES 16.11.2).
	if day != key:
		day = key
		results = {}
	if day == key:
		var fresh: Dictionary = {
			"state": "won" if won else "played", "score": clampi(score, 0, MAX_SCORE),
			"moves": clampi(moves, 0, MAX_MOVES), "time_ms": clampi(time_ms, 0, MAX_TIME_MS),
		}
		var name: String = String(mode)
		# 2. No result yet: store this one. A played result becomes won with a win. A won
		#    result never changes.
		if not results.has(name) or (results[name]["state"] == "played" and won):
			results[name] = fresh
	# 3. Every daily win runs the streak step, whatever result was stored before.
	if won:
		_win_on(key)


## RULES 16.5 and 16.11.3: the streak when today is on or before the day after the last win
## (so also while the last win is after today), else 0.
func shown_streak(today: String) -> int:
	if last_win == "" or not Fields.date_key(today):
		return 0
	var gap: int = Daily.day_number(today) - Daily.day_number(last_win)
	return streak if gap <= 1 else 0


## {} when that mode has no result for today, else its state ("won" or "played"), score,
## moves and time_ms.
func result(today: String, mode: StringName) -> Dictionary:
	if day == "" or day != today or not results.has(String(mode)):
		return {}
	return (results[String(mode)] as Dictionary).duplicate()


func to_data() -> Dictionary:
	var copy: Dictionary = {}
	for name: String in results:
		copy[name] = (results[name] as Dictionary).duplicate()
	return {"day": day, "results": copy, "streak": streak, "best_streak": best_streak, "last_win": last_win}


## An empty record when anything is bad (ARCH 7.5).
static func from_data(data: Variant) -> DailyRecord:
	var record: DailyRecord = DailyRecord.new()
	if typeof(data) != TYPE_DICTIONARY:
		return record
	var d: Dictionary = data
	for key: String in ["day", "results", "streak", "best_streak", "last_win"]:
		if not d.has(key):
			return record
	var day_value: Variant = d["day"]
	var last_value: Variant = d["last_win"]
	if not ((typeof(day_value) == TYPE_STRING and (day_value == "" or Fields.date_key(day_value)))):
		return record
	if not ((typeof(last_value) == TYPE_STRING and (last_value == "" or Fields.date_key(last_value)))):
		return record
	if not Fields.whole(d["streak"], 0, MAX_STREAK):
		return record
	var streak_value: int = Fields.to_int(d["streak"])
	if not Fields.whole(d["best_streak"], streak_value, MAX_STREAK):
		return record
	if typeof(d["results"]) != TYPE_DICTIONARY:
		return record
	var raw: Dictionary = d["results"]
	if day_value == "" and not raw.is_empty():
		return record
	var clean: Dictionary = {}
	for name: Variant in raw:
		if typeof(name) != TYPE_STRING or not Daily.MODES.has(StringName(name)):
			return record
		var entry: Variant = raw[name]
		if typeof(entry) != TYPE_DICTIONARY:
			return record
		var e: Dictionary = entry
		for key: String in RESULT_KEYS:
			if not e.has(key):
				return record
		if typeof(e["state"]) != TYPE_STRING or (e["state"] != "won" and e["state"] != "played"):
			return record
		if not (Fields.whole(e["score"], 0, MAX_SCORE) and Fields.whole(e["moves"], 0, MAX_MOVES) and Fields.whole(e["time_ms"], 0, MAX_TIME_MS)):
			return record
		clean[name] = {
			"state": e["state"], "score": Fields.to_int(e["score"]), "moves": Fields.to_int(e["moves"]),
			"time_ms": Fields.to_int(e["time_ms"]),
		}
	record.day = day_value
	record.results = clean
	record.streak = streak_value
	record.best_streak = Fields.to_int(d["best_streak"])
	record.last_win = last_value
	return record


## RULES 16.11.4 and 16.5 for a daily win on date w. First the 2 day limit: a last win more than
## 2 days after w keeps only its days up to e, the date 2 days after w.
func _win_on(w: String) -> void:
	if last_win != "":
		var w_day: int = Daily.day_number(w)
		var last_day: int = Daily.day_number(last_win)
		if last_day - w_day > 2:
			var e: int = w_day + 2
			var kept: int = streak - (last_day - e)
			if kept >= 1:
				streak = kept
				last_win = Daily.key_of(e)
			else:
				streak = 0
				last_win = ""
	if last_win == "":
		streak = 1
		last_win = w
	elif w > last_win:
		if Daily.day_number(w) == Daily.day_number(last_win) + 1:
			streak += 1
		else:
			streak = 1
		last_win = w
	streak = mini(streak, MAX_STREAK)
	best_streak = maxi(best_streak, streak)
