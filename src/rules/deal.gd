# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Deal extends RefCounted
## From a deal number to a dealt board (ARCH 3, RULES 3).

const MIN: int = 1
const MAX: int = 999999


static func is_number(value: int) -> bool:
	return value >= MIN and value <= MAX


## The unshuffled deck (ARCH 3.3 step 1, RULES 3.2). Face down. Spider cards carry
## a copy number so every uid in a deal is unique.
static func deck(mode: StringName) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	var suits: int = Modes.suit_count(mode)
	if suits == 0:
		for i: int in 52:
			@warning_ignore("integer_division")
			result.append(Card.make(i / 13, i % 13 + 1, 0))
		return result
	for block: int in 8:
		var suit_value: int = 3
		var copy: int = block
		if suits == 4:
			suit_value = block % 4
			@warning_ignore("integer_division")
			copy = block / 4
		elif suits == 2:
			suit_value = 2 + block % 2
			@warning_ignore("integer_division")
			copy = block / 2
		for rank_value: int in range(1, 14):
			result.append(Card.make(suit_value, rank_value, copy))
	return result


## The shuffled sequence s of RULES 3.2.3 (ARCH 3.3): Fisher and Yates from the end,
## drawing from Pcg32 seeded with the deal number and the mode's stream.
static func shuffled(mode: StringName, number: int) -> PackedInt32Array:
	var cards: PackedInt32Array = deck(mode)
	var rng: Pcg32 = Pcg32.new(number, Modes.stream(mode))
	var i: int = cards.size() - 1
	while i >= 1:
		var j: int = rng.below(i + 1)
		var swap: int = cards[i]
		cards[i] = cards[j]
		cards[j] = swap
		i -= 1
	return cards


## The deal as RULES 3.3 to 3.6 place it. Null when the mode or the number is invalid.
static func layout(mode: StringName, number: int) -> Board:
	if not Modes.is_mode(mode) or not is_number(number):
		return null
	var s: PackedInt32Array = shuffled(mode, number)
	var board: Board = Board.new(mode)
	match Modes.game_of(mode):
		&"klondike":
			_layout_klondike(board, s)
		&"spider":
			_layout_spider(board, s)
		&"freecell":
			_layout_freecell(board, s)
		&"tripeaks":
			_layout_tripeaks(board, s)
	return board


## RULES 3.3: seven rounds; column c gets a card in each round r up to c, face up
## when c equals r. The stock is s51 (bottom) up to s28 (top).
static func _layout_klondike(board: Board, s: PackedInt32Array) -> void:
	var k: int = 0
	for r: int in 7:
		for c: int in range(r, 7):
			var card: int = s[k]
			if c == r:
				card |= Card.UP
			board._put(6 + c, card)
			k += 1
	var i: int = 51
	while i >= 28:
		board._put(0, s[i])
		i -= 1


## RULES 3.4: s[k] goes to column k mod 10 for k 0 to 53, the top card of each column
## face up. The stock is s103 (bottom) up to s54 (top).
static func _layout_spider(board: Board, s: PackedInt32Array) -> void:
	for k: int in 54:
		var card: int = s[k]
		if k >= 44:
			card |= Card.UP
		board._put(1 + k % 10, card)
	var i: int = 103
	while i >= 54:
		board._put(0, s[i])
		i -= 1


## RULES 3.5: s[k] goes to column k mod 8, all face up.
static func _layout_freecell(board: Board, s: PackedInt32Array) -> void:
	for k: int in 52:
		board._put(8 + k % 8, s[k] | Card.UP)


## RULES 3.6: s[k] goes to spot Tk, row 4 (T18 to T27) face up. s28 goes face up on
## the waste. The stock is s51 (bottom) up to s29 (top).
static func _layout_tripeaks(board: Board, s: PackedInt32Array) -> void:
	for k: int in 28:
		var card: int = s[k]
		if k >= 18:
			card |= Card.UP
		board._put(2 + k, card)
	board._put(1, s[28] | Card.UP)
	var i: int = 51
	while i >= 29:
		board._put(0, s[i])
		i -= 1
