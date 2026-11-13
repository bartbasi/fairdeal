# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Move extends RefCounted
## A move is one int: from | (to << 6) | (count << 12) (ARCH 2.4). Every real
## move is above 0, so negative ints are free for refusal codes.

const ALPHABET: String = "0123456789abcdefghijklmnopqrstuvwxyz"


static func make(from: int, to: int, count: int) -> int:
	return from | (to << 6) | (count << 12)


static func from(move: int) -> int:
	return move & 63


static func to(move: int) -> int:
	return (move >> 6) & 63


static func count(move: int) -> int:
	return (move >> 12) & 63


## Three characters of the base 36 alphabet: from, to, count.
static func text(move: int) -> String:
	return ALPHABET[move & 63] + ALPHABET[(move >> 6) & 63] + ALPHABET[(move >> 12) & 63]


## Minus one when the text is not 3 characters of the alphabet, or count is 0.
## Checks the form only. Whether a move is legal is always Rules.is_legal().
static func parse(text_value: String) -> int:
	if text_value.length() != 3:
		return -1
	var from_value: int = ALPHABET.find(text_value[0])
	var to_value: int = ALPHABET.find(text_value[1])
	var count_value: int = ALPHABET.find(text_value[2])
	if from_value < 0 or to_value < 0 or count_value <= 0:
		return -1
	if from_value > 63 or to_value > 63 or count_value > 63:
		return -1
	return make(from_value, to_value, count_value)


static func line_text(moves: PackedInt32Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for move: int in moves:
		parts.append(text(move))
	return "".join(parts)


## Empty when the length is not a multiple of 3 or any move fails parse().
static func parse_line(text_value: String) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	if text_value.length() % 3 != 0:
		return PackedInt32Array()
	@warning_ignore("integer_division")
	var steps: int = text_value.length() / 3
	for i: int in steps:
		var move: int = parse(text_value.substr(i * 3, 3))
		if move < 0:
			return PackedInt32Array()
		result.append(move)
	return result
