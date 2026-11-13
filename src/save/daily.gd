# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Daily extends RefCounted
## Pure date math for the daily deal (RULES 16). Never reads a clock: the App passes
## in the phone's date.

const MODES: Array[StringName] = [&"klondike_1", &"spider_1", &"freecell", &"tripeaks"]  ## RULES 0.2.8, 16.2


## A Time.get_date_dict_from_system() dictionary to "2026-11-08". Empty when the
## dictionary does not hold a real date from 2000 to 2200.
static func today_key(date: Dictionary) -> String:
	if not (date.has("year") and date.has("month") and date.has("day")):
		return ""
	if not (Fields.whole(date["year"], 2000, 2200) and Fields.whole(date["month"], 1, 12) and Fields.whole(date["day"], 1, 31)):
		return ""
	var key: String = "%04d-%02d-%02d" % [Fields.to_int(date["year"]), Fields.to_int(date["month"]), Fields.to_int(date["day"])]
	return key if Fields.date_key(key) else ""


## Days from 2026-01-01 (day 0), worked out from the year, month and day, never from a
## timestamp, so no time zone can shift it (RULES 16.3). 0 for a key that is not a date.
static func day_number(key: String) -> int:
	if not Fields.date_key(key):
		return 0
	return _civil_days(int(key.substr(0, 4)), int(key.substr(5, 2)), int(key.substr(8, 2))) - _civil_days(2026, 1, 1)


## ((D mod N) + N) mod N of RULES 16.3. 0 when count is not above 0.
static func entry(day: int, count: int) -> int:
	if count <= 0:
		return 0
	return posmod(day, count)


## Days since 1970-01-01 of a calendar date (the proleptic Gregorian count).
@warning_ignore("integer_division")
static func _civil_days(year: int, month: int, day: int) -> int:
	var y: int = year - 1 if month <= 2 else year
	var era: int = y / 400
	var year_of_era: int = y - era * 400
	var month_part: int = month - 3 if month > 2 else month + 9
	var day_of_year: int = (153 * month_part + 2) / 5 + day - 1
	var day_of_era: int = year_of_era * 365 + year_of_era / 4 - year_of_era / 100 + day_of_year
	return era * 146097 + day_of_era - 719468
