# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Unlocks extends RefCounted
## Tables and card backs that open by total wins (RULES 15). Nothing is stored: every
## answer follows from Progress.total_wins(). Nothing is ever locked again.

const TABLES: Array[StringName] = [&"table_1", &"table_2", &"table_3", &"table_4", &"table_5"]  ## RULES 19.4.1 order
const BACKS: Array[StringName] = [&"back_1", &"back_2", &"back_3", &"back_4", &"back_5"]
const THRESHOLDS: Array = [[1, &"back_2"], [3, &"table_2"], [6, &"back_3"], [10, &"table_3"],
	[20, &"back_4"], [35, &"table_4"], [50, &"back_5"], [75, &"table_5"]]  ## RULES 0.2.14, 15.2


## table_1 and back_1 ("Style's own") are always open. False for an unknown id.
static func is_open(id: StringName, total_wins: int) -> bool:
	if id == &"table_1" or id == &"back_1":
		return true
	for entry: Array in THRESHOLDS:
		if entry[1] == id:
			return total_wins >= int(entry[0])
	return false


## Wins still needed to open the id, 0 when it is open or unknown (RULES 15.5).
static func wins_needed(id: StringName, total_wins: int) -> int:
	for entry: Array in THRESHOLDS:
		if entry[1] == id:
			return maxi(0, int(entry[0]) - total_wins)
	return 0


## The ids a rise in total wins from before to after opens, in threshold order.
static func newly_open(before: int, after: int) -> Array[StringName]:
	var result: Array[StringName] = []
	for entry: Array in THRESHOLDS:
		var needed: int = int(entry[0])
		if before < needed and after >= needed:
			result.append(entry[1])
	return result
