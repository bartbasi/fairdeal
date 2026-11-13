# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## The cover Spider slice (ARCH 15.1), run headless: taps, drags, refusals, the Long columns
## board, resizing with the game kept, undo and restart.

const Helper: GDScript = preload("res://tests/ui/helper.gd")

var _slices: Array[CoverSlice] = []


func after_each() -> void:
	for slice: CoverSlice in _slices:
		slice.free()
	_slices.clear()


func _slice(deal: int = 4417) -> CoverSlice:
	var slice: CoverSlice = CoverSlice.new()
	slice.game = Game.create(&"spider_4", deal)
	slice.pixel_scale_override = 0.837
	slice.with_probe = false
	slice.build()
	slice.apply_layout(Helper.COVER_VIEWPORT, Helper.COVER_SAFE)
	_slices.append(slice)
	return slice


## A slice on the first deal in which some single card can move from one column onto another
## card (the move comes back in `found`).
func _slice_with_column_move(found: Dictionary) -> CoverSlice:
	for deal: int in range(1, 200):
		var board: Board = Deal.layout(&"spider_4", deal)
		for move: int in Rules.legal_moves(board):
			var from: int = Move.from(move)
			var to: int = Move.to(move)
			if from >= 1 and from <= 10 and to >= 1 and to <= 10 and Move.count(move) == 1 and board.size(to) > 0:
				found["move"] = move
				return _slice(deal)
	fail("no deal with a one card column move")
	return _slice()


func _center_of(slice: CoverSlice, pile: int, index: int) -> Vector2:
	return slice.layout.card_rect(slice.game.board, pile, index).get_center()


func _same_as(slice: CoverSlice, board: Board, label: String) -> void:
	assert_true(slice.game.board.equals(board), label)


# The game -------------------------------------------------------------------------------------


func test_the_default_game_is_the_first_spider_4_deal_of_the_library() -> void:
	var slice: CoverSlice = CoverSlice.new()
	slice.pixel_scale_override = 0.837
	slice.with_probe = false
	slice.build()
	_slices.append(slice)
	var library: DealLibrary = DealLibrary.load_from()
	assert_eq(slice.game.mode, &"spider_4")
	assert_eq(slice.game.deal, library.deal_at(&"spider_4", 0))
	assert_true(slice.game.board.equals(Deal.layout(&"spider_4", slice.game.deal)))


func test_the_frame_is_the_arch_9_1_frame() -> void:
	var slice: CoverSlice = _slice()
	var layout: TableLayout = slice.layout
	assert_eq(layout.card_size, Vector2(100, 140))
	assert_eq(layout.pitch, 106.0)
	assert_true(layout.columns.size.y >= 2240.0)
	assert_eq(layout.hud_rects[0].size.y, 160.0, "a 160 lpx top bar")
	assert_eq(layout.hud_rects[1].size.y, 176.0, "a 176 lpx bottom band")
	assert_true(Helper.inside(Helper.COVER_SAFE, layout.hud_rects[1]))
	for pile: int in [0, 11]:
		assert_true(layout.touch_rect(pile).size.x >= 160.0 and layout.touch_rect(pile).size.y >= 160.0, "the stock and the runs area are 160 lpx targets")


func test_every_control_is_a_touch_target_and_inside_the_room_the_layout_left() -> void:
	var slice: CoverSlice = _slice()
	for viewport: Vector2 in [Helper.COVER_VIEWPORT, Helper.INNER_VIEWPORT]:
		var safe: Rect2 = Helper.COVER_SAFE if viewport == Helper.COVER_VIEWPORT else Helper.INNER_SAFE
		slice.apply_layout(viewport, safe)
		var rooms: Array[Rect2] = slice.layout.hud_rects.duplicate()
		rooms.append(slice.layout.spare)
		var buttons: int = 0
		for child: Node in slice.get_children():
			var control: Control = child as Control
			if control == null:
				continue
			var rect: Rect2 = Rect2(control.position, control.size)
			var inside_room: bool = false
			for room: Rect2 in rooms:
				if room.size != Vector2.ZERO and Helper.inside(room, rect):
					inside_room = true
			assert_true(inside_room, "%s %s is outside the HUD room at %s" % [control.get_class(), rect, viewport])
			if control is Button:
				buttons += 1
				assert_true(rect.size.x >= Layout.MIN_TOUCH - 0.01 and rect.size.y >= Layout.MIN_TOUCH - 0.01, "button %s at %s is under 160 lpx" % [rect.size, viewport])
			for pile: int in slice.layout.pile_rects.size():
				assert_false(Helper.overlaps(rect, slice.layout.pile_rects[pile]), "a control covers pile %d" % pile)
		assert_eq(buttons, 4, "Card size, Undo, Restart and Long columns")


# Taps ----------------------------------------------------------------------------------------------


func test_a_tap_makes_the_move_the_rules_give() -> void:
	var found: Dictionary = {}
	var slice: CoverSlice = _slice_with_column_move(found)
	var move: int = found["move"]
	var from: int = Move.from(move)
	var top: int = slice.game.board.size(from) - 1
	var expected: int = Rules.tap_move(slice.game.board, from, top, -1)
	assert_true(expected > 0, "the rules have a tap move for that card")
	var after: Board = slice.game.board.copy()
	Rules.apply(after, expected)
	slice.tap(slice.layout.hit(slice.game.board, _center_of(slice, from, top)))
	_same_as(slice, after, "the tap played exactly Rules.tap_move()")
	assert_true(slice.game.started)
	assert_eq(slice.cue_count, 0)


func test_a_tap_on_the_stock_deals_a_row() -> void:
	var slice: CoverSlice = _slice()
	var before: Board = slice.game.board.copy()
	var expected: int = Rules.tap_move(before, 0, -1, -1)
	assert_eq(Move.from(expected), 0)
	assert_eq(Move.count(expected), 10)
	Rules.apply(before, expected)
	slice.tap(slice.layout.hit(slice.game.board, slice.layout.touch_rect(0).get_center()))
	_same_as(slice, before, "a row of ten went onto the columns")
	for column: int in range(1, 11):
		assert_true(Card.is_up(slice.game.board.top(column)))


func test_a_blocked_row_deal_changes_nothing_and_says_why() -> void:
	var slice: CoverSlice = _slice()
	slice.game.board.set_pile(1, PackedInt32Array())
	var before: Board = slice.game.board.copy()
	assert_eq(Rules.tap_move(before, 0, -1, -1), Rules.DEAL_BLOCKED)
	slice.tap(Vector2i(0, -1))
	_same_as(slice, before, "nothing changed")
	assert_eq(slice.cue_count, 1, "the no cue")
	assert_eq(slice.message, "Fill every empty column before you deal a new row.")
	assert_false(slice.game.started)


func test_a_refused_tap_changes_nothing_and_asks_for_the_cue() -> void:
	var slice: CoverSlice = _slice()
	var board: Board = slice.game.board
	var target: Vector2i = Vector2i(-1, -1)
	for pile: int in range(1, 11):
		var top: int = board.size(pile) - 1
		var code: int = Rules.tap_move(board, pile, top, -1)
		if code == Rules.NO_TARGET or code == Rules.NOT_MOVABLE:
			target = Vector2i(pile, top)
			break
	assert_true(target.x >= 0, "the test deal has a card with no move")
	var before: Board = board.copy()
	slice.tap(target)
	_same_as(slice, before, "the board is unchanged")
	assert_eq(slice.cue_count, 1)
	assert_true(slice.last_cue.has(Card.uid(board.top(target.x))), "the cue is on the tapped card")
	assert_false(slice.game.started)


func test_a_tap_on_a_face_down_card_does_nothing_at_all() -> void:
	var slice: CoverSlice = _slice()
	var before: Board = slice.game.board.copy()
	slice.tap(Vector2i(1, 0))
	_same_as(slice, before, "")
	assert_eq(slice.cue_count, 0, "no cue, no sound (RULES 8.1.4)")
	slice.tap(Vector2i(-1, -1))
	assert_eq(slice.cue_count, 0)


# Drags -----------------------------------------------------------------------------------------------


func test_a_drop_on_the_cards_own_pile_is_quiet() -> void:
	var slice: CoverSlice = _slice()
	var before: Board = slice.game.board.copy()
	var from: Vector2 = _center_of(slice, 3, slice.game.board.size(3) - 1)
	slice.press(from)
	slice.move(from + Vector2(30.0, 40.0))
	slice.release(from + Vector2(30.0, 40.0))
	_same_as(slice, before, "nothing moved")
	assert_eq(slice.cue_count, 0, "SAME_PILE gives no cue")
	assert_false(slice.game.started)


func test_a_drop_on_a_legal_column_makes_the_move() -> void:
	var found: Dictionary = {}
	var slice: CoverSlice = _slice_with_column_move(found)
	var move: int = found["move"]
	var from: int = Move.from(move)
	var to: int = Move.to(move)
	var top: int = slice.game.board.size(from) - 1
	var after: Board = slice.game.board.copy()
	Rules.apply(after, move)
	var start: Vector2 = _center_of(slice, from, top)
	var end: Vector2 = slice.layout.touch_rect(to).get_center()
	slice.press(start)
	slice.move(start + (end - start) * 0.5)
	slice.release(end)
	_same_as(slice, after, "the dragged card made the move")
	assert_eq(slice.cue_count, 0)


func test_a_near_miss_beside_the_legal_column_still_lands() -> void:
	var found: Dictionary = {}
	var slice: CoverSlice = _slice_with_column_move(found)
	var move: int = found["move"]
	var from: int = Move.from(move)
	var to: int = Move.to(move)
	var top: int = slice.game.board.size(from) - 1
	var after: Board = slice.game.board.copy()
	Rules.apply(after, move)
	var start: Vector2 = _center_of(slice, from, top)
	var center: Vector2 = slice.layout.touch_rect(to).get_center()
	# 70 lpx to the side: over the next column's share, within one pitch of the legal one.
	var aside: float = 70.0 if to < 10 else -70.0
	var neighbour: int = to + (1 if to < 10 else -1)
	if neighbour == from:
		return   # the drop would be over the group's own pile, which never snaps away
	slice.press(start)
	slice.move(start + Vector2(0.0, 40.0))
	slice.release(center + Vector2(aside, 0.0))
	var landed: bool = slice.game.board.equals(after)
	var legal_neighbour: bool = Rules.drop_move(Deal.layout(&"spider_4", slice.game.deal), from, top, neighbour) > 0
	assert_true(landed or legal_neighbour, "the near miss landed on the legal column")


func test_a_drop_on_nothing_puts_the_cards_back_with_the_cue() -> void:
	var slice: CoverSlice = _slice()
	var before: Board = slice.game.board.copy()
	var top: int = before.size(2) - 1
	var start: Vector2 = _center_of(slice, 2, top)
	slice.press(start)
	slice.move(start + Vector2(0.0, -150.0))
	slice.release(Vector2(540.0, 20.0))   # the status bar area, far from every column
	_same_as(slice, before, "no move")
	assert_eq(slice.cue_count, 1, "the no cue")
	assert_false(slice.game.started)


func test_a_card_that_cannot_be_lifted_gives_the_cue_and_no_drag() -> void:
	var slice: CoverSlice = _slice()
	var board: Board = slice.game.board
	# Two face up cards that are not a run.
	board.set_pile(1, PackedInt32Array([Card.make(0, 5) | Card.UP, Card.make(1, 9) | Card.UP]))
	assert_eq(Rules.can_lift(board, 1, 0), Rules.NOT_MOVABLE)
	var before: Board = board.copy()
	var start: Vector2 = Vector2(slice.layout.pile_rects[1].get_center().x, slice.layout.pile_rects[1].position.y + 5.0)
	assert_eq(slice.layout.hit(board, start), Vector2i(1, 0))
	slice.press(start)
	slice.move(start + Vector2(0.0, 100.0))
	slice.release(start + Vector2(0.0, 100.0))
	_same_as(slice, before, "")
	assert_eq(slice.cue_count, 1)


func test_a_press_that_barely_moves_is_a_tap() -> void:
	var found: Dictionary = {}
	var slice: CoverSlice = _slice_with_column_move(found)
	var from: int = Move.from(found["move"])
	var top: int = slice.game.board.size(from) - 1
	var after: Board = slice.game.board.copy()
	Rules.apply(after, Rules.tap_move(after, from, top, -1))
	var point: Vector2 = _center_of(slice, from, top)
	slice.press(point)
	slice.move(point + Vector2(5.0, 5.0))
	slice.release(point + Vector2(5.0, 5.0))
	_same_as(slice, after, "a tap, not a drag")


# Long columns --------------------------------------------------------------------------------------


func test_the_long_columns_board_holds_what_arch_15_1_says() -> void:
	var board: Board = CoverSlice.long_columns_board()
	var seen: Dictionary = {}
	var total: int = 0
	for pile: int in board.pile_count():
		for card: int in board.cards(pile):
			assert_false(seen.has(Card.uid(card)), "uid %d twice" % Card.uid(card))
			seen[Card.uid(card)] = true
			total += 1
	assert_eq(total, 104, "the whole deck")
	var down0: int = 0
	var ranks: Dictionary = {}
	var suits: Dictionary = {}
	var cards0: PackedInt32Array = board.cards(1)
	assert_eq(cards0.size(), 30)
	for card: int in cards0:
		if Card.is_up(card):
			ranks[Card.rank(card)] = true
			suits[Card.suit(card)] = true
		else:
			down0 += 1
	assert_eq(down0, 5, "C0: 5 face down")
	assert_eq(cards0.size() - down0, 25, "C0: 25 face up")
	assert_eq(ranks.size(), 13, "every rank")
	assert_eq(suits.size(), 4, "all four suits")
	var cards1: PackedInt32Array = board.cards(2)
	var down1: int = 0
	for card: int in cards1:
		if not Card.is_up(card):
			down1 += 1
	assert_eq(down1, 5, "C1: 5 face down")
	assert_eq(cards1.size() - down1, 36, "C1: 36 face up")
	for index: int in 5:
		assert_false(Card.is_up(cards0[index]), "the face down cards are at the bottom")
		assert_false(Card.is_up(cards1[index]))


func test_the_long_columns_view_is_read_only_and_leaves_the_game_alone() -> void:
	var slice: CoverSlice = _slice()
	var before: Board = slice.game.board.copy()
	slice.toggle_long_view()
	assert_true(slice.long_view)
	assert_true(slice.shown_board().equals(CoverSlice.long_columns_board()))
	var point: Vector2 = slice.layout.card_rect(slice.shown_board(), 1, 29).get_center()
	slice.press(point)
	slice.release(point)
	slice.tap(Vector2i(0, -1))
	slice.undo()
	slice.restart()
	_same_as(slice, before, "nothing in the view changes the game")
	for large: int in [CardLook.LARGE, CardLook.NORMAL]:
		slice.set_card_size(large)
		var problems: PackedStringArray = Helper.problems(slice.layout, slice.shown_board())
		assert_eq(problems.size(), 0, "the long columns fit at size %d: %s" % [large, problems])
	slice.toggle_long_view()
	assert_false(slice.long_view)
	_same_as(slice, before, "back to the game, unchanged")


# Resizing, undo, restart, card size ------------------------------------------------------------------


func test_a_resize_keeps_the_game_and_gives_the_other_layout() -> void:
	var found: Dictionary = {}
	var slice: CoverSlice = _slice_with_column_move(found)
	slice.game.play(found["move"], false)
	var data: Board = slice.game.board.copy()
	assert_false(slice.layout.landscape)
	for round_number: int in 3:
		slice.apply_layout(Helper.INNER_VIEWPORT, Helper.INNER_SAFE)
		assert_true(slice.layout.landscape, "unfolded: the landscape layout")
		_same_as(slice, data, "unfolded")
		assert_eq(Helper.problems(slice.layout, slice.game.board).size(), 0)
		slice.apply_layout(Helper.COVER_VIEWPORT, Helper.COVER_SAFE)
		assert_false(slice.layout.landscape, "folded: the portrait layout")
		_same_as(slice, data, "folded")
	assert_true(slice.game.can_undo(), "the history is kept")
	assert_true(slice.game.undo())


func test_a_resize_during_a_drag_puts_the_cards_back_and_moves_nothing() -> void:
	var found: Dictionary = {}
	var slice: CoverSlice = _slice_with_column_move(found)
	var from: int = Move.from(found["move"])
	var before: Board = slice.game.board.copy()
	var start: Vector2 = _center_of(slice, from, slice.game.board.size(from) - 1)
	slice.press(start)
	slice.move(start + Vector2(0.0, 80.0))
	slice.apply_layout(Helper.INNER_VIEWPORT, Helper.INNER_SAFE)
	slice.release(start + Vector2(200.0, 80.0))   # the finger comes up later
	_same_as(slice, before, "no move was made")
	assert_false(slice.game.started)


func test_the_card_size_button_takes_effect_at_once_and_keeps_the_game() -> void:
	var found: Dictionary = {}
	var slice: CoverSlice = _slice_with_column_move(found)
	slice.game.play(found["move"], false)
	var board: Board = slice.game.board.copy()
	var normal_size: Vector2 = slice.layout.card_size
	slice.set_card_size(CardLook.LARGE)
	assert_eq(slice.layout.strip, 110.0)
	assert_eq(slice.layout.peek, 66.0)
	assert_eq(slice.layout.card_size, normal_size, "Large is a bigger index, not wider cards")
	_same_as(slice, board, "the game is untouched")
	slice.set_card_size(CardLook.NORMAL)
	assert_eq(slice.layout.strip, 60.0)
	assert_eq(Helper.problems(slice.layout, slice.game.board).size(), 0)


func test_undo_takes_a_move_back_and_restart_goes_to_the_deal() -> void:
	var found: Dictionary = {}
	var slice: CoverSlice = _slice_with_column_move(found)
	var deal_board: Board = Deal.layout(&"spider_4", slice.game.deal)
	slice.tap(Vector2i(0, -1))
	assert_false(slice.game.board.equals(deal_board))
	slice.undo()
	_same_as(slice, deal_board, "undo took back the row deal")
	var from: int = Move.from(found["move"])
	slice.tap(Vector2i(from, slice.game.board.size(from) - 1))
	slice.tap(Vector2i(0, -1))
	assert_false(slice.game.board.equals(deal_board))
	slice.restart()
	_same_as(slice, deal_board, "restart went back to the deal")
	assert_true(slice.game.started, "restart keeps started (RULES 8.4)")
	assert_false(slice.game.can_undo(), "and clears the history")
	assert_eq(Helper.problems(slice.layout, slice.game.board).size(), 0)


func test_a_seeded_game_of_taps_keeps_the_table_whole() -> void:
	var slice: CoverSlice = _slice(7)
	var rng: Pcg32 = Pcg32.new(77, 1000)
	for step: int in 150:
		var pile: int = rng.below(11)
		var board: Board = slice.game.board
		var top: int = board.size(pile) - 1
		slice.tap(Vector2i(pile, top if pile > 0 else -1))
		if step % 23 == 22:
			slice.undo()
		if step % 40 == 39:
			slice.apply_layout(Helper.INNER_VIEWPORT, Helper.INNER_SAFE)
			slice.apply_layout(Helper.COVER_VIEWPORT, Helper.COVER_SAFE)
		var found: PackedStringArray = Helper.problems(slice.layout, slice.game.board)
		if found.size() > 0:
			fail("step %d: %s" % [step, found[0]])
			return
