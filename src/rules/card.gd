# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Card extends RefCounted
## A card is one int (ARCH 2.2). Bits 0 to 5 hold the face, suit * 13 + rank - 1.
## Bits 6 to 8 hold the copy number. Bit 9 (512) is set when the card is face up.
## Suits: 0 clubs, 1 diamonds, 2 hearts, 3 spades. Ranks: 1 (Ace) to 13 (King).

const UP: int = 512
const RANK_CHARS: PackedStringArray = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]
const SUIT_CHARS: String = "CDHS"

## Lookup tables by face (card & 63), so hot loops need no division. Faces 52 to 63 hold 0.
const RANK_OF: PackedInt32Array = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]  ## rank 1 to 13
const SUIT_OF: PackedInt32Array = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]  ## suit 0 to 3
const RED_OF: PackedInt32Array = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]  ## 1 for diamonds and hearts


## A face down card.
static func make(suit: int, rank: int, copy: int = 0) -> int:
	return (suit * 13 + rank - 1) | (copy << 6)


## 0 to 51.
static func face(card: int) -> int:
	return card & 63


## Unique within one deal. Render keys its nodes by it.
static func uid(card: int) -> int:
	return card & 511


@warning_ignore("integer_division")
static func suit(card: int) -> int:
	return (card & 63) / 13


static func rank(card: int) -> int:
	return (card & 63) % 13 + 1


static func is_up(card: int) -> bool:
	return (card & UP) != 0


## Diamonds or hearts.
static func is_red(card: int) -> bool:
	var s: int = suit(card)
	return s == 1 or s == 2


## "AS", "10H", "KD". For tests and logs, never shown to players.
static func text(card: int) -> String:
	return RANK_CHARS[rank(card) - 1] + SUIT_CHARS[suit(card)]


## The reverse of text(): copy 0, face down. Minus one when the text is not a card.
static func from_text(text_value: String) -> int:
	if text_value.length() < 2 or text_value.length() > 3:
		return -1
	var suit_index: int = SUIT_CHARS.find(text_value[text_value.length() - 1])
	if suit_index < 0:
		return -1
	var rank_text: String = text_value.substr(0, text_value.length() - 1)
	var rank_index: int = RANK_CHARS.find(rank_text)
	if rank_index < 0:
		return -1
	return make(suit_index, rank_index + 1, 0)
