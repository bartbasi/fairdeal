# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Fields extends RefCounted
## Field readers for parsed JSON (ARCH 7.2 step 6), used by src/rules/ and src/save/.
## The JSON parser gives every number as a float, so a number field is checked for
## being finite, whole and in range before it becomes an int.

const DAYS_IN_MONTH: PackedInt32Array = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]


## A finite whole number from low to high. An int or a float from the parser. Never a
## bool, a string or anything else.
static func whole(value: Variant, low: int, high: int) -> bool:
	var kind: int = typeof(value)
	if kind == TYPE_INT:
		var as_int: int = value
		return as_int >= low and as_int <= high
	if kind == TYPE_FLOAT:
		var as_float: float = value
		if is_nan(as_float) or is_inf(as_float):
			return false
		if as_float != floorf(as_float):
			return false
		return as_float >= float(low) and as_float <= float(high)
	return false


## The int of a value that whole() accepted.
static func to_int(value: Variant) -> int:
	return int(value)


## "YYYY-MM-DD", a real calendar date from 2000-01-01 to 2200-12-31.
static func date_key(value: Variant) -> bool:
	var kind: int = typeof(value)
	if kind != TYPE_STRING and kind != TYPE_STRING_NAME:
		return false
	var text: String = String(value)
	if text.length() != 10 or text[4] != "-" or text[7] != "-":
		return false
	for i: int in 10:
		if i == 4 or i == 7:
			continue
		var code: int = text.unicode_at(i)
		if code < 48 or code > 57:
			return false
	var year: int = int(text.substr(0, 4))
	var month: int = int(text.substr(5, 2))
	var day: int = int(text.substr(8, 2))
	if year < 2000 or year > 2200 or month < 1 or month > 12 or day < 1:
		return false
	return day <= days_in_month(year, month)


static func days_in_month(year: int, month: int) -> int:
	if month == 2 and (year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)):
		return 29
	return DAYS_IN_MONTH[month - 1]
