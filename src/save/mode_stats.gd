# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name ModeStats extends RefCounted
## One mode's row of RULES 14.4.2, with the ceilings and relations of ARCH 7.5.

const MAX_COUNT: int = 1000000000  ## played and won
const MAX_SCORE: int = 1000000000
const MAX_TIME_MS: int = 1000000000000
const MAX_TOTAL: int = 1000000000000  ## hints and undos
const KEYS: PackedStringArray = ["played", "won", "streak", "best_streak", "best_score", "best_time_ms", "fewest_moves", "hints", "undos"]

var played: int = 0
var won: int = 0
var streak: int = 0
var best_streak: int = 0
var best_score: int = -1  ## -1 for none
var best_time_ms: int = -1  ## -1 for none
var fewest_moves: int = -1  ## -1 for none
var hints: int = 0
var undos: int = 0


## Rounded to nearest, half up: (200 * won + played) / (2 * played). -1 when played is 0.
@warning_ignore("integer_division")
func win_percent() -> int:
	if played <= 0:
		return -1
	return (200 * won + played) / (2 * played)


func to_data() -> Dictionary:
	return {
		"played": played, "won": won, "streak": streak, "best_streak": best_streak, "best_score": best_score,
		"best_time_ms": best_time_ms, "fewest_moves": fewest_moves, "hints": hints, "undos": undos,
	}


## The row, or null when any field is bad or breaks a relation (won at most played, streak
## at most won, best_streak from streak to won).
static func from_data(data: Variant) -> ModeStats:
	if typeof(data) != TYPE_DICTIONARY:
		return null
	var d: Dictionary = data
	for key: String in KEYS:
		if not d.has(key):
			return null
	if not (Fields.whole(d["played"], 0, MAX_COUNT) and Fields.whole(d["won"], 0, MAX_COUNT)):
		return null
	var row: ModeStats = ModeStats.new()
	row.played = Fields.to_int(d["played"])
	row.won = Fields.to_int(d["won"])
	if row.won > row.played:
		return null
	if not Fields.whole(d["streak"], 0, row.won):
		return null
	row.streak = Fields.to_int(d["streak"])
	if not Fields.whole(d["best_streak"], row.streak, row.won):
		return null
	row.best_streak = Fields.to_int(d["best_streak"])
	if not (Fields.whole(d["best_score"], -1, MAX_SCORE) and Fields.whole(d["best_time_ms"], -1, MAX_TIME_MS)):
		return null
	if not (Fields.whole(d["fewest_moves"], -1, Game.MAX_HISTORY_MOVES) and Fields.whole(d["hints"], 0, MAX_TOTAL)):
		return null
	if not Fields.whole(d["undos"], 0, MAX_TOTAL):
		return null
	row.best_score = Fields.to_int(d["best_score"])
	row.best_time_ms = Fields.to_int(d["best_time_ms"])
	row.fewest_moves = Fields.to_int(d["fewest_moves"])
	row.hints = Fields.to_int(d["hints"])
	row.undos = Fields.to_int(d["undos"])
	return row
