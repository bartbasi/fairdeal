# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## The deck, the shuffle and the layout of every mode (ARCH 3, RULES 3), checked
## against the vectors of ARCH 3.7 and against the placement rules written out again.

const Vectors: GDScript = preload("res://tests/rules/vectors.gd")
const Helper: GDScript = preload("res://tests/rules/helper.gd")


func _mode_id(text: String) -> StringName:
	return StringName(text)


func _check_of(s: PackedInt32Array) -> int:
	var sum: int = 0
	for k: int in s.size():
		sum += (k + 1) * Card.uid(s[k])
	return sum % 1000000007


func test_every_shuffle_vector() -> void:
	assert_eq(Vectors.ROWS.size(), 24)
	for row: String in Vectors.ROWS:
		var parts: PackedStringArray = row.split("|")
		var mode: StringName = _mode_id(parts[0])
		var number: int = int(parts[1])
		var label: String = "%s deal %d" % [parts[0], number]
		var s: PackedInt32Array = Deal.shuffled(mode, number)
		var texts: PackedStringArray = parts[2].split(" ")
		var uids: PackedStringArray = parts[3].split(" ")
		assert_eq(s.size(), 104 if Modes.suit_count(mode) > 0 else 52, label + " size")
		for k: int in 8:
			assert_eq(Card.text(s[k]), texts[k], "%s card %d" % [label, k])
			assert_eq(Card.uid(s[k]), int(uids[k]), "%s uid %d" % [label, k])
		assert_eq(Card.text(s[s.size() - 1]), parts[4], label + " last card")
		assert_eq(Card.uid(s[s.size() - 1]), int(parts[5]), label + " last uid")
		assert_eq(_check_of(s), int(parts[6]), label + " check")


func test_klondike_draw_3_deals_the_draw_1_sequences() -> void:
	for number: int in [1, 2, 4417, 999999]:
		assert_eq(Deal.shuffled(Modes.KLONDIKE_3, number), Deal.shuffled(Modes.KLONDIKE_1, number))
		var one: Board = Deal.layout(Modes.KLONDIKE_1, number)
		var three: Board = Deal.layout(Modes.KLONDIKE_3, number)
		for p: int in one.pile_count():
			assert_eq(one.cards(p), three.cards(p), "pile %d of deal %d" % [p, number])


func test_other_modes_give_different_deals_for_one_number() -> void:
	var seen: Dictionary = {}
	for mode: StringName in [Modes.KLONDIKE_1, Modes.SPIDER_1, Modes.SPIDER_2, Modes.SPIDER_4, Modes.FREECELL, Modes.TRIPEAKS]:
		var s: PackedInt32Array = Deal.shuffled(mode, 77)
		var key: String = ""
		for k: int in 8:
			key += "%d," % Card.uid(s[k])
		assert_false(seen.has(key), "%s repeats another mode" % mode)
		seen[key] = true


func test_whole_klondike_deal_1_card_by_card() -> void:
	var expected: PackedStringArray = Vectors.KLONDIKE_1_DEAL_1.split(" ")
	var s: PackedInt32Array = Deal.shuffled(Modes.KLONDIKE_1, 1)
	assert_eq(s.size(), 52)
	for k: int in 52:
		assert_eq(Card.text(s[k]), expected[k], "s[%d]" % k)


func test_whole_spider_4_deal_1_uids() -> void:
	var expected: PackedStringArray = Vectors.SPIDER_4_DEAL_1_UIDS.split(" ")
	var s: PackedInt32Array = Deal.shuffled(Modes.SPIDER_4, 1)
	assert_eq(s.size(), 104)
	for k: int in 104:
		assert_eq(Card.uid(s[k]), int(expected[k]), "s[%d]" % k)


func test_same_seed_same_deal() -> void:
	for mode: StringName in Modes.ALL:
		var a: Board = Deal.layout(mode, 31337)
		var b: Board = Deal.layout(mode, 31337)
		assert_true(a.equals(b), "%s deal 31337 twice" % mode)
		var other: Board = Deal.layout(mode, 31338)
		assert_false(a.equals(other), "%s deals 31337 and 31338 differ" % mode)


func test_deal_numbers() -> void:
	assert_eq(Deal.MIN, 1)
	assert_eq(Deal.MAX, 999999)
	assert_false(Deal.is_number(0))
	assert_true(Deal.is_number(1))
	assert_true(Deal.is_number(999999))
	assert_false(Deal.is_number(1000000))
	assert_false(Deal.is_number(-5))
	assert_null(Deal.layout(Modes.KLONDIKE_1, 0))
	assert_null(Deal.layout(Modes.KLONDIKE_1, 1000000))
	assert_null(Deal.layout(&"nonsense", 5))
	assert_not_null(Deal.layout(Modes.TRIPEAKS, 999999))


@warning_ignore("integer_division")
func test_unshuffled_52_card_deck_order() -> void:
	for mode: StringName in [Modes.KLONDIKE_1, Modes.KLONDIKE_3, Modes.FREECELL, Modes.TRIPEAKS]:
		var d: PackedInt32Array = Deal.deck(mode)
		assert_eq(d.size(), 52)
		for i: int in 52:
			assert_eq(Card.suit(d[i]), i / 13)
			assert_eq(Card.rank(d[i]), i % 13 + 1)
			assert_eq(Card.uid(d[i]), i)
			assert_false(Card.is_up(d[i]))


func test_spider_decks_blocks_and_copies() -> void:
	# RULES 3.2.2 and ARCH 3.3: eight blocks; a copy number is the count of earlier blocks of the suit.
	var expected_suits: Dictionary = {
		Modes.SPIDER_4: [0, 1, 2, 3, 0, 1, 2, 3],
		Modes.SPIDER_2: [2, 3, 2, 3, 2, 3, 2, 3],
		Modes.SPIDER_1: [3, 3, 3, 3, 3, 3, 3, 3],
	}
	var expected_copies: Dictionary = {
		Modes.SPIDER_4: [0, 0, 0, 0, 1, 1, 1, 1],
		Modes.SPIDER_2: [0, 0, 1, 1, 2, 2, 3, 3],
		Modes.SPIDER_1: [0, 1, 2, 3, 4, 5, 6, 7],
	}
	for mode: StringName in expected_suits:
		var d: PackedInt32Array = Deal.deck(mode)
		assert_eq(d.size(), 104)
		var uids: Dictionary = {}
		for block: int in 8:
			for r: int in 13:
				var c: int = d[block * 13 + r]
				assert_eq(Card.suit(c), expected_suits[mode][block], "%s block %d suit" % [mode, block])
				assert_eq(Card.rank(c), r + 1, "%s block %d rank" % [mode, block])
				assert_eq((c >> 6) & 7, expected_copies[mode][block], "%s block %d copy" % [mode, block])
				assert_false(uids.has(Card.uid(c)), "%s uid repeats" % mode)
				uids[Card.uid(c)] = true
		assert_eq(uids.size(), 104)


func test_every_layout_keeps_every_card_once() -> void:
	for mode: StringName in Modes.ALL:
		for number: int in [1, 2, 4417, 999999]:
			var board: Board = Deal.layout(mode, number)
			assert_eq(Helper.problems(board), "", "%s deal %d" % [mode, number])


func test_klondike_layout_follows_rules_3_3() -> void:
	for number: int in [1, 4417]:
		var s: PackedInt32Array = Deal.shuffled(Modes.KLONDIKE_1, number)
		var board: Board = Deal.layout(Modes.KLONDIKE_3, number)
		# RULES 3.3.2, written out.
		var columns: Array = [[0], [1, 7], [2, 8, 13], [3, 9, 14, 18], [4, 10, 15, 19, 22], [5, 11, 16, 20, 23, 25], [6, 12, 17, 21, 24, 26, 27]]
		for c: int in 7:
			var pile: int = 6 + c
			assert_eq(board.size(pile), c + 1, "column %d size" % c)
			for i: int in c + 1:
				var card: int = board.card(pile, i)
				assert_eq(Card.face(card), Card.face(s[columns[c][i]]), "column %d card %d" % [c, i])
				assert_eq(Card.is_up(card), i == c, "column %d card %d face" % [c, i])
		# RULES 3.3.3: s28 is the stock's top.
		assert_eq(board.size(0), 24)
		for i: int in 24:
			assert_eq(Card.face(board.card(0, 23 - i)), Card.face(s[28 + i]), "stock card %d" % i)
			assert_false(Card.is_up(board.card(0, i)))
		assert_eq(board.size(1), 0)
		for f: int in range(2, 6):
			assert_eq(board.size(f), 0)


func test_klondike_deal_1_explicit_layout() -> void:
	var board: Board = Deal.layout(Modes.KLONDIKE_1, 1)
	assert_eq(Helper.show(board, 6), "2D")
	assert_eq(Helper.show(board, 7), "-5H 3D")
	assert_eq(Helper.show(board, 12), "-6D -3H -10S -JC -3S -10H KS")
	assert_eq(Card.text(board.top(0)), "4C")
	assert_eq(Card.text(board.card(0, 0)), "9D")


func test_spider_layout_follows_rules_3_4() -> void:
	for mode: StringName in [Modes.SPIDER_1, Modes.SPIDER_2, Modes.SPIDER_4]:
		var s: PackedInt32Array = Deal.shuffled(mode, 4417)
		var board: Board = Deal.layout(mode, 4417)
		for c: int in 10:
			var pile: int = 1 + c
			var rows: int = 6 if c < 4 else 5
			assert_eq(board.size(pile), rows, "%s column %d size" % [mode, c])
			for r: int in rows:
				var card: int = board.card(pile, r)
				assert_eq(card & 511, s[r * 10 + c], "%s column %d row %d" % [mode, c, r])
				assert_eq(Card.is_up(card), r == rows - 1, "%s column %d row %d face" % [mode, c, r])
		# RULES 3.4.3: row n of the stock is s[54 + 10n] to s[63 + 10n]; the next row is on top.
		assert_eq(board.size(0), 50)
		for n: int in 5:
			for c: int in 10:
				var from_top: int = n * 10 + c
				assert_eq(board.card(0, 49 - from_top) & 511, s[54 + from_top], "%s stock row %d card %d" % [mode, n, c])
		assert_eq(board.size(11), 0)
		assert_eq(board.runs_done(), 0)


func test_spider_4_deal_1_explicit_layout() -> void:
	var board: Board = Deal.layout(Modes.SPIDER_4, 1)
	assert_eq(Helper.show(board, 1), "-JD -AD -JH -KS -KS 8C")
	assert_eq(Helper.show(board, 10), "-10C -AC -8D -KH 3D")
	var row: PackedInt32Array = PackedInt32Array([98, 65, 70, 103, 99, 77, 39, 111, 28, 45])
	for c: int in 10:
		assert_eq(Card.uid(board.card(0, 49 - c)), row[c], "first row dealt, column %d" % c)
	assert_eq(Card.text(board.card(0, 49)), "9H")
	# Spider 1 suit deal 1, column 0 as uids.
	var one: Board = Deal.layout(Modes.SPIDER_1, 1)
	var expected: PackedInt32Array = PackedInt32Array([47, 171, 305, 168, 170, 366])
	for r: int in 6:
		assert_eq(Card.uid(one.card(1, r)), expected[r], "spider 1 suit column 0 row %d" % r)


func test_freecell_layout_follows_rules_3_5() -> void:
	var s: PackedInt32Array = Deal.shuffled(Modes.FREECELL, 4417)
	var board: Board = Deal.layout(Modes.FREECELL, 4417)
	for c: int in 8:
		var pile: int = 8 + c
		var rows: int = 7 if c < 4 else 6
		assert_eq(board.size(pile), rows)
		for r: int in rows:
			var card: int = board.card(pile, r)
			assert_eq(card & 511, s[r * 8 + c], "column %d row %d" % [c, r])
			assert_true(Card.is_up(card))
	for p: int in 8:
		assert_eq(board.size(p), 0, "cells and foundations start empty")
	assert_eq(Card.text(board.top(11)), Card.text(s[51]))


func test_freecell_deal_1_explicit_layout() -> void:
	var board: Board = Deal.layout(Modes.FREECELL, 1)
	assert_eq(Helper.show(board, 8), "5S 4C 9S 10D JD AC AD")
	assert_eq(Helper.show(board, 15), "6H 6C QS 4S KH 10H")


func test_tripeaks_layout_follows_rules_3_6() -> void:
	var s: PackedInt32Array = Deal.shuffled(Modes.TRIPEAKS, 4417)
	var board: Board = Deal.layout(Modes.TRIPEAKS, 4417)
	for k: int in 28:
		assert_eq(board.size(2 + k), 1)
		assert_eq(board.top(2 + k) & 511, s[k], "spot T%d" % k)
		assert_eq(Card.is_up(board.top(2 + k)), k >= 18, "spot T%d face (rows 1 to 3 are face down)" % k)
	assert_eq(board.size(1), 1)
	assert_eq(board.top(1) & 511, s[28])
	assert_true(Card.is_up(board.top(1)))
	assert_eq(board.size(0), 23)
	for i: int in 23:
		assert_eq(board.card(0, 22 - i) & 511, s[29 + i], "stock card %d" % i)
		assert_false(Card.is_up(board.card(0, i)))
	assert_eq(board.run, 0)


func test_tripeaks_deal_1_explicit_layout() -> void:
	var board: Board = Deal.layout(Modes.TRIPEAKS, 1)
	assert_eq(Helper.show(board, 2) + " " + Helper.show(board, 3) + " " + Helper.show(board, 4), "-3H -4S -JC")
	var row4: PackedStringArray = PackedStringArray()
	for k: int in range(18, 28):
		row4.append(Helper.show(board, 2 + k))
	assert_eq(" ".join(row4), "7H 7C 6D 8S 10S JD 2H 3D 6C 2S")
	assert_eq(Helper.show(board, 1), "10H")
	assert_eq(Card.text(board.top(0)), "2C")
	assert_eq(Card.text(board.card(0, 0)), "KS")
