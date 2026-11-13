# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## Modes, Card and Move (ARCH 2.1, 2.2, 2.4).


func test_modes_ids_and_helpers() -> void:
	assert_eq(Modes.ALL.size(), 7)
	assert_true(Modes.is_mode("klondike_3"))
	assert_true(Modes.is_mode(&"tripeaks"))
	assert_false(Modes.is_mode("klondike"))
	assert_false(Modes.is_mode(3))
	assert_false(Modes.is_mode(null))
	assert_eq(Modes.game_of(Modes.KLONDIKE_1), &"klondike")
	assert_eq(Modes.game_of(Modes.KLONDIKE_3), &"klondike")
	assert_eq(Modes.game_of(Modes.SPIDER_2), &"spider")
	assert_eq(Modes.game_of(Modes.FREECELL), &"freecell")
	assert_eq(Modes.game_of(Modes.TRIPEAKS), &"tripeaks")
	assert_eq(Modes.stream(Modes.KLONDIKE_1), 1)
	assert_eq(Modes.stream(Modes.KLONDIKE_3), 1)
	assert_eq(Modes.stream(Modes.SPIDER_1), 2)
	assert_eq(Modes.stream(Modes.SPIDER_2), 3)
	assert_eq(Modes.stream(Modes.SPIDER_4), 4)
	assert_eq(Modes.stream(Modes.FREECELL), 5)
	assert_eq(Modes.stream(Modes.TRIPEAKS), 6)
	assert_eq(Modes.draw_count(Modes.KLONDIKE_1), 1)
	assert_eq(Modes.draw_count(Modes.KLONDIKE_3), 3)
	assert_eq(Modes.draw_count(Modes.FREECELL), 0)
	assert_eq(Modes.suit_count(Modes.SPIDER_1), 1)
	assert_eq(Modes.suit_count(Modes.SPIDER_2), 2)
	assert_eq(Modes.suit_count(Modes.SPIDER_4), 4)
	assert_eq(Modes.suit_count(Modes.TRIPEAKS), 0)


func test_card_fields() -> void:
	var c: int = Card.make(3, 13, 5)  # King of spades, copy 5
	assert_eq(Card.suit(c), 3)
	assert_eq(Card.rank(c), 13)
	assert_eq(Card.face(c), 51)
	assert_eq(Card.uid(c), 51 | (5 << 6))
	assert_false(Card.is_up(c))
	assert_true(Card.is_up(c | Card.UP))
	assert_eq(Card.uid(c | Card.UP), Card.uid(c))
	assert_eq(Card.face(c | Card.UP), 51)


func test_card_colors() -> void:
	assert_false(Card.is_red(Card.make(0, 5)))  # clubs
	assert_true(Card.is_red(Card.make(1, 5)))  # diamonds
	assert_true(Card.is_red(Card.make(2, 5)))  # hearts
	assert_false(Card.is_red(Card.make(3, 5)))  # spades


@warning_ignore("integer_division")
func test_card_text_round_trip_for_every_face() -> void:
	for face: int in 52:
		var c: int = Card.make(face / 13, face % 13 + 1)
		assert_eq(Card.from_text(Card.text(c)), c, Card.text(c))
	assert_eq(Card.text(Card.make(3, 1)), "AS")
	assert_eq(Card.text(Card.make(2, 10)), "10H")
	assert_eq(Card.text(Card.make(1, 13)), "KD")
	assert_eq(Card.text(Card.make(0, 11)), "JC")
	# The lookup tables agree with the arithmetic.
	for face: int in 52:
		assert_eq(Card.RANK_OF[face], face % 13 + 1)
		assert_eq(Card.SUIT_OF[face], face / 13)
		assert_eq(Card.RED_OF[face], 1 if (face / 13 == 1 or face / 13 == 2) else 0)


func test_card_from_text_refuses_bad_text() -> void:
	for text: String in ["", "A", "1S", "11S", "0S", "AX", "as", "10", "SA", "14H", "AAS", "10HH"]:
		assert_eq(Card.from_text(text), -1, text)
	assert_eq(Card.from_text("QH"), Card.make(2, 12))


func test_move_fields_and_text() -> void:
	var m: int = Move.make(7, 2, 1)
	assert_eq(Move.from(m), 7)
	assert_eq(Move.to(m), 2)
	assert_eq(Move.count(m), 1)
	assert_true(m > 0)
	# The worked examples of ARCH 2.4.
	assert_eq(Move.text(Move.make(7, 2, 1)), "721")
	assert_eq(Move.text(Move.make(0, 1, 3)), "013")
	assert_eq(Move.text(Move.make(1, 0, 24)), "10o")
	assert_eq(Move.text(Move.make(0, 0, 10)), "00a")
	assert_eq(Move.text(Move.make(15, 8, 13)), "f8d")
	assert_eq(Move.text(Move.make(29, 1, 1)), "t11")


func test_move_parse() -> void:
	assert_eq(Move.parse("721"), Move.make(7, 2, 1))
	assert_eq(Move.parse("10o"), Move.make(1, 0, 24))
	assert_eq(Move.parse("t11"), Move.make(29, 1, 1))
	assert_eq(Move.parse("720"), -1, "count 0")
	assert_eq(Move.parse("72"), -1)
	assert_eq(Move.parse("7211"), -1)
	assert_eq(Move.parse("72A"), -1, "capital letter")
	assert_eq(Move.parse("7 1"), -1)
	assert_eq(Move.parse(""), -1)
	assert_eq(Move.parse("zz1"), Move.make(35, 35, 1), "z is 35, the last digit")


func test_move_text_round_trip_for_every_form() -> void:
	for from: int in 30:
		for to: int in 30:
			for count: int in range(1, 30):
				var m: int = Move.make(from, to, count)
				assert_eq(Move.parse(Move.text(m)), m)


func test_move_lines() -> void:
	var moves: PackedInt32Array = PackedInt32Array([Move.make(7, 2, 1), Move.make(0, 1, 3), Move.make(1, 0, 24)])
	assert_eq(Move.line_text(moves), "72101310o")
	assert_eq(Move.parse_line("72101310o"), moves)
	assert_eq(Move.parse_line(""), PackedInt32Array())
	assert_eq(Move.line_text(PackedInt32Array()), "")
	assert_eq(Move.parse_line("7210"), PackedInt32Array(), "length not a multiple of 3")
	assert_eq(Move.parse_line("721720"), PackedInt32Array(), "one bad move voids the line")
