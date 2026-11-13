# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## Board (ARCH 2.3): the pile tables, copy, equals and the accessors.

const Helper: GDScript = preload("res://tests/rules/helper.gd")


func test_pile_counts_and_kinds_klondike() -> void:
	var b: Board = Board.new(Modes.KLONDIKE_3)
	assert_eq(b.mode, Modes.KLONDIKE_3)
	assert_eq(b.pile_count(), 13)
	assert_eq(b.kind(0), Board.Kind.STOCK)
	assert_eq(b.kind(1), Board.Kind.WASTE)
	for f: int in range(2, 6):
		assert_eq(b.kind(f), Board.Kind.FOUNDATION)
		assert_eq(b.kind_index(f), f - 2)
	for c: int in range(6, 13):
		assert_eq(b.kind(c), Board.Kind.COLUMN)
		assert_eq(b.kind_index(c), c - 6)
	assert_eq(b.first(Board.Kind.STOCK), 0)
	assert_eq(b.first(Board.Kind.WASTE), 1)
	assert_eq(b.first(Board.Kind.FOUNDATION), 2)
	assert_eq(b.first(Board.Kind.COLUMN), 6)
	assert_eq(b.first(Board.Kind.CELL), -1)
	assert_eq(b.first(Board.Kind.RUNS), -1)
	assert_eq(b.first(Board.Kind.SPOT), -1)
	assert_eq(b.count(Board.Kind.FOUNDATION), 4)
	assert_eq(b.count(Board.Kind.COLUMN), 7)
	assert_eq(b.count(Board.Kind.CELL), 0)


func test_pile_counts_and_kinds_spider() -> void:
	var b: Board = Board.new(Modes.SPIDER_2)
	assert_eq(b.pile_count(), 12)
	assert_eq(b.kind(0), Board.Kind.STOCK)
	for c: int in range(1, 11):
		assert_eq(b.kind(c), Board.Kind.COLUMN)
		assert_eq(b.kind_index(c), c - 1)
	assert_eq(b.kind(11), Board.Kind.RUNS)
	assert_eq(b.first(Board.Kind.COLUMN), 1)
	assert_eq(b.first(Board.Kind.RUNS), 11)
	assert_eq(b.first(Board.Kind.WASTE), -1)
	assert_eq(b.count(Board.Kind.COLUMN), 10)
	assert_eq(b.runs_done(), 0)


func test_pile_counts_and_kinds_freecell() -> void:
	var b: Board = Board.new(Modes.FREECELL)
	assert_eq(b.pile_count(), 16)
	for i: int in 4:
		assert_eq(b.kind(i), Board.Kind.CELL)
		assert_eq(b.kind(4 + i), Board.Kind.FOUNDATION)
	for c: int in range(8, 16):
		assert_eq(b.kind(c), Board.Kind.COLUMN)
		assert_eq(b.kind_index(c), c - 8)
	assert_eq(b.first(Board.Kind.CELL), 0)
	assert_eq(b.first(Board.Kind.FOUNDATION), 4)
	assert_eq(b.first(Board.Kind.STOCK), -1)
	assert_eq(b.count(Board.Kind.CELL), 4)


func test_pile_counts_and_kinds_tripeaks() -> void:
	var b: Board = Board.new(Modes.TRIPEAKS)
	assert_eq(b.pile_count(), 30)
	assert_eq(b.kind(0), Board.Kind.STOCK)
	assert_eq(b.kind(1), Board.Kind.WASTE)
	for s: int in 28:
		assert_eq(b.kind(2 + s), Board.Kind.SPOT)
		assert_eq(b.kind_index(2 + s), s)
	assert_eq(b.first(Board.Kind.SPOT), 2)
	assert_eq(b.count(Board.Kind.SPOT), 28)


func test_accessors() -> void:
	var b: Board = Helper.make(Modes.KLONDIKE_1, {6: "-KS 7H 6C"})
	assert_eq(b.size(6), 3)
	assert_eq(b.card(6, 0), Card.make(3, 13))
	assert_eq(Card.text(b.card(6, 1)), "7H")
	assert_true(Card.is_up(b.card(6, 1)))
	assert_eq(Card.text(b.top(6)), "6C")
	assert_eq(b.top(7), -1, "empty pile")
	assert_eq(b.card(6, 3), -1, "past the top")
	assert_eq(b.card(6, -1), -1)
	assert_eq(b.cards(6).size(), 3)
	assert_eq(b.cards(7).size(), 0)
	var copy_of_cards: PackedInt32Array = b.cards(6)
	copy_of_cards[0] = 0
	assert_eq(b.card(6, 0), Card.make(3, 13), "cards() is a copy")


func test_copy_is_independent_and_equal() -> void:
	var b: Board = Deal.layout(Modes.KLONDIKE_3, 4417)
	var c: Board = b.copy()
	assert_true(b.equals(c))
	assert_eq(c.mode, b.mode)
	Rules.apply(c, Rules.legal_moves(c)[0])
	assert_false(b.equals(c))
	var again: Board = Deal.layout(Modes.KLONDIKE_3, 4417)
	assert_true(b.equals(again), "the original was not touched by a move on the copy")


func test_equals_sees_every_part_of_the_position() -> void:
	var b: Board = Helper.make(Modes.KLONDIKE_1, {6: "-KS 7H", 7: "9C"})
	assert_true(b.equals(b.copy()))
	var other: Board = b.copy()
	other.held = 5
	assert_false(b.equals(other), "held")
	other = b.copy()
	other.run = 3
	assert_false(b.equals(other), "run")
	other = b.copy()
	other._set_pile(6, Helper.pile("KS 7H"))
	assert_false(b.equals(other), "a face")
	other = b.copy()
	other._set_pile(6, Helper.pile("-KS 7D"))
	assert_false(b.equals(other), "a card")
	other = b.copy()
	other._set_pile(8, Helper.pile("2S"))
	assert_false(b.equals(other), "a pile")
	assert_false(Board.new(Modes.KLONDIKE_1).equals(Board.new(Modes.KLONDIKE_3)), "mode")


func test_runs_done_counts_whole_runs() -> void:
	var b: Board = Board.new(Modes.SPIDER_1)
	var run: PackedInt32Array = PackedInt32Array()
	for r: int in range(13, 0, -1):
		run.append(Card.make(3, r) | Card.UP)
	var pile: PackedInt32Array = PackedInt32Array()
	pile.append_array(run)
	pile.append_array(run)
	b._set_pile(11, pile)
	assert_eq(b.runs_done(), 2)
