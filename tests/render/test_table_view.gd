# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## TableView with hand built placements: where every card sits, in what order, face up or
## down; the animated path against the instant one; reduced motion; look changes; `settled`.

const Helper := preload("res://tests/render/helper.gd")

var _views: Array[TableView] = []


func after_each() -> void:
	for view: TableView in _views:
		view.free()
	_views.clear()


func _view(scale: float = Helper.SCALE) -> TableView:
	var view: TableView = Helper.make_view(scale)
	Helper.setup(view)
	_views.append(view)
	return view


func _board() -> Board:
	return Deal.layout(&"spider_4", 1)


## The board after the first legal move that is not a row deal.
func _moved(board: Board) -> Board:
	var next: Board = board.copy()
	for move: int in Rules.legal_moves(board):
		if Move.from(move) != 0:
			Rules.apply(next, move)
			return next
	fail("no legal column move in the test deal")
	return next


func _uids(placements: Dictionary) -> Array:
	return placements.keys()


func _check_matches(view: TableView, placements: Dictionary, label: String) -> void:
	assert_eq(view.card_count(), placements.size(), label)
	for uid: int in placements:
		var p: Dictionary = placements[uid]
		var rect: Rect2 = p["rect"]
		var sprite: Sprite2D = view.card_sprite(uid)
		assert_not_null(sprite, "%s: card %d has a node" % [label, uid])
		if sprite == null:
			continue
		assert_eq(view.card_rect(uid), rect, "%s: card %d place" % [label, uid])
		assert_eq(sprite.z_index, p["z"], "%s: card %d z" % [label, uid])
		assert_eq(view.card_shows_face(uid), Card.is_up(p["card"]), "%s: card %d face" % [label, uid])
		assert_eq(sprite.modulate.a, 1.0, "%s: card %d opaque" % [label, uid])
		assert_true(sprite.visible, "%s: card %d visible" % [label, uid])


# Placing ---------------------------------------------------------------------------


func test_show_cards_puts_every_card_at_its_place_in_order_face_up_or_down() -> void:
	var view: TableView = _view()
	var board: Board = _board()
	var placements: Dictionary = Helper.placements(board, Helper.spider_piles())
	view.show_cards(placements, false)
	assert_eq(placements.size(), 104)
	_check_matches(view, placements, "deal")
	assert_eq(view.sprite_count(), 104, "one sprite per card and nothing else")
	assert_false(view.is_busy())


func test_a_card_sprite_is_exactly_its_rect() -> void:
	var view: TableView = _view()
	var board: Board = _board()
	var placements: Dictionary = Helper.placements(board, Helper.spider_piles())
	view.show_cards(placements, false)
	var uid: int = Card.uid(board.top(1))
	var sprite: Sprite2D = view.card_sprite(uid)
	var shown: Vector2 = sprite.region_rect.size * sprite.scale
	assert_near(shown.x, Helper.CARD.x, 0.001)
	assert_near(shown.y, Helper.CARD.y, 0.001)
	assert_eq(sprite.position - view.sprite_offset(), (placements[uid]["rect"] as Rect2).position)


func test_a_face_down_card_never_shows_a_face_cell() -> void:
	var view: TableView = _view()
	var board: Board = _board()
	var placements: Dictionary = Helper.placements(board, Helper.spider_piles())
	view.show_cards(placements, false)
	var back: Rect2 = view.atlas().region(CardAtlas.BACK)
	for uid: int in placements:
		var card: int = placements[uid]["card"]
		var region: Rect2 = view.card_sprite(uid).region_rect
		if Card.is_up(card):
			assert_eq(region, view.atlas().region(Card.face(card)))
		else:
			assert_eq(region, back)


func test_show_cards_moves_only_cards_that_changed() -> void:
	var view: TableView = _view()
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var first: Dictionary = Helper.placements(board, piles)
	view.show_cards(first, false)
	var second: Dictionary = Helper.placements(_moved(board), piles)
	var changed: int = 0
	for uid: int in second:
		if first[uid]["rect"] != second[uid]["rect"] or Card.is_up(first[uid]["card"]) != Card.is_up(second[uid]["card"]):
			changed += 1
	assert_true(changed >= 1 and changed < 10, "a move changes a few cards: %d" % changed)
	view.show_cards(second, true)
	assert_true(view.is_busy())
	view._process(0.001)  # the cards that move are lifted above the resting ones as they start
	var resting: int = 0
	for uid: int in second:
		if view.card_sprite(uid).z_index < TableView.Z_FLY:
			resting += 1
	assert_eq(resting, 104 - changed, "the other cards are not touched")
	assert_true(Helper.drain(view))
	_check_matches(view, second, "after the move")


func test_a_new_game_with_other_cards_leaks_no_nodes() -> void:
	var view: TableView = _view()
	for deal: int in 12:
		var mode: StringName = &"spider_4" if deal % 2 == 0 else &"spider_1"
		var placements: Dictionary = Helper.placements(Deal.layout(mode, deal + 1), Helper.spider_piles())
		view.show_cards(placements, false)
		assert_eq(view.card_count(), 104)
		assert_true(view.sprite_count() <= 104, "sprites stay at the most cards a deal has")
	# A game with fewer cards returns the extra sprites to the pool, hidden.
	var kept: Dictionary = Helper.placements(_board(), Helper.spider_piles())
	var small: Dictionary = {}
	var n: int = 0
	for uid: int in kept:
		small[uid] = kept[uid]
		n += 1
		if n == 20:
			break
	view.show_cards(small, false)
	assert_eq(view.card_count(), 20)
	assert_true(view.sprite_count() <= 104)


# The animated path ----------------------------------------------------------------


func test_the_animated_path_ends_where_the_instant_path_does() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var first: Dictionary = Helper.placements(board, piles)
	var second: Dictionary = Helper.placements(_moved(board), piles)
	var animated: TableView = _view()
	animated.show_cards(first, false)
	animated.show_cards(second, true)
	assert_true(Helper.drain(animated))
	var instant: TableView = _view()
	instant.show_cards(first, false)
	instant.show_cards(second, false)
	assert_eq(Helper.snapshot(animated, _uids(second)), Helper.snapshot(instant, _uids(second)))


func test_a_step_really_moves_cards_on_the_way() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var first: Dictionary = Helper.placements(board, piles)
	var second: Dictionary = Helper.placements(_moved(board), piles)
	var view: TableView = _view()
	view.show_cards(first, false)
	view.show_cards(second, true)
	view._process(0.05)
	var in_between: int = 0
	for uid: int in second:
		var rect: Rect2 = view.card_rect(uid)
		if rect != first[uid]["rect"] and rect != second[uid]["rect"]:
			in_between += 1
			assert_true(view.card_sprite(uid).z_index >= TableView.Z_FLY, "a card in flight is drawn above resting cards")
	assert_true(in_between >= 1, "at least one card is between its two places after 50 ms")
	assert_true(Helper.drain(view))


func test_steps_play_one_after_another() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var one: Board = _moved(board)
	var two: Board = _moved(one)
	var view: TableView = _view()
	view.show_cards(Helper.placements(board, piles), false)
	view.show_cards(Helper.placements(one, piles), true)
	view.show_cards(Helper.placements(two, piles), true)
	for i: int in int(TableView.STEP_MS / 16.0) - 1:
		view._process(0.016)
	assert_true(view.is_busy())
	# The second step has not begun: its cards are still where the first step puts them.
	var p1: Dictionary = Helper.placements(one, piles)
	var p2: Dictionary = Helper.placements(two, piles)
	for uid: int in p2:
		if p1[uid]["rect"] != p2[uid]["rect"]:
			assert_ne(view.card_rect(uid), p2[uid]["rect"], "card %d of step two has not arrived" % uid)
	assert_true(Helper.drain(view))
	_check_matches(view, p2, "after both steps")


func test_flush_ends_running_and_queued_steps_in_the_last_state() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var one: Board = _moved(board)
	var p2: Dictionary = Helper.placements(_moved(one), piles)
	var view: TableView = _view()
	view.show_cards(Helper.placements(board, piles), false)
	view.show_cards(Helper.placements(one, piles), true)
	view.show_cards(p2, true)
	view._process(0.03)
	view.flush()
	assert_false(view.is_busy())
	_check_matches(view, p2, "flushed")


func test_show_cards_without_animation_clears_the_queue() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var p0: Dictionary = Helper.placements(board, piles)
	var view: TableView = _view()
	view.show_cards(p0, false)
	view.show_cards(Helper.placements(_moved(board), piles), true)
	view.show_cards(p0, false)
	assert_false(view.is_busy())
	_check_matches(view, p0, "back at the start")


# Reduced motion --------------------------------------------------------------------


func test_reduced_motion_ends_in_the_same_state() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var first: Dictionary = Helper.placements(board, piles)
	var second: Dictionary = Helper.placements(_moved(board), piles)
	var reduced: TableView = _view()
	reduced.set_reduced_motion(true)
	reduced.show_cards(first, false)
	reduced.show_cards(second, true)
	assert_true(Helper.drain(reduced))
	var instant: TableView = _view()
	instant.show_cards(first, false)
	instant.show_cards(second, false)
	assert_eq(Helper.snapshot(reduced, _uids(second)), Helper.snapshot(instant, _uids(second)))


func test_reduced_motion_never_slides_it_fades_in_at_the_new_place() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var first: Dictionary = Helper.placements(board, piles)
	var second: Dictionary = Helper.placements(_moved(board), piles)
	var view: TableView = _view()
	view.set_reduced_motion(true)
	view.show_cards(first, false)
	view.show_cards(second, true)
	var fading: int = 0
	for step: int in 5:
		for uid: int in second:
			var rect: Rect2 = view.card_rect(uid)
			assert_true(rect == first[uid]["rect"] or rect == second[uid]["rect"], "card %d never sits between places" % uid)
			if view.card_sprite(uid).modulate.a < 1.0:
				fading += 1
				assert_eq(rect, second[uid]["rect"], "a fading card is already at its new place")
		view._process(0.016)
	assert_true(fading >= 1)
	assert_true(Helper.drain(view))


func test_reduced_motion_a_leaving_run_fades_out_where_it_lies_then_shows_in_the_runs_area() -> void:
	var piles: Array[Rect2] = Helper.spider_piles()
	var before: Dictionary = {}
	var after: Dictionary = {}
	for k: int in 13:
		var card: int = Card.make(3, 13 - k, 0) | Card.UP
		before[Card.uid(card)] = {"card": card, "rect": Rect2(piles[1].position + Vector2(0.0, 30.0 * float(k)), Helper.CARD), "z": k + 1, "pile": 1}
		after[Card.uid(card)] = {"card": card, "rect": piles[11], "z": k + 1, "pile": 11}
	var view: TableView = _view()
	view.set_reduced_motion(true)
	view.show_cards(before, false)
	view.show_cards(after, true)
	view._process(0.04)
	for uid: int in before:
		assert_eq(view.card_rect(uid), (before[uid]["rect"] as Rect2), "it fades out where it lies")
		var alpha: float = view.card_sprite(uid).modulate.a
		assert_true(alpha < 1.0 and alpha > 0.0, "fading out: %f" % alpha)
	assert_true(Helper.drain(view))
	_check_matches(view, after, "in the runs area")


func test_a_run_slides_to_the_runs_area_in_normal_motion() -> void:
	var piles: Array[Rect2] = Helper.spider_piles()
	var before: Dictionary = {}
	var after: Dictionary = {}
	for k: int in 13:
		var card: int = Card.make(3, 13 - k, 0) | Card.UP
		before[Card.uid(card)] = {"card": card, "rect": Rect2(piles[1].position + Vector2(0.0, 30.0 * float(k)), Helper.CARD), "z": k + 1, "pile": 1}
		after[Card.uid(card)] = {"card": card, "rect": piles[11], "z": k + 1, "pile": 11}
	var view: TableView = _view()
	view.show_cards(before, false)
	view.show_cards(after, true)
	view._process(0.06)
	var uid: int = after.keys()[0]
	assert_ne(view.card_rect(uid), before[uid]["rect"])
	assert_ne(view.card_rect(uid), after[uid]["rect"])
	assert_true(Helper.drain(view))
	_check_matches(view, after, "in the runs area")


func test_reduced_motion_steps_still_play_one_at_a_time() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var one: Board = _moved(board)
	var two: Board = _moved(one)
	var view: TableView = _view()
	view.set_reduced_motion(true)
	view.show_cards(Helper.placements(board, piles), false)
	view.show_cards(Helper.placements(one, piles), true)
	view.show_cards(Helper.placements(two, piles), true)
	view._process(0.05)
	assert_true(view.is_busy(), "the second step plays after the first")
	assert_true(Helper.drain(view))


func test_turning_reduced_motion_on_mid_step_ends_the_step() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var second: Dictionary = Helper.placements(_moved(board), piles)
	var view: TableView = _view()
	view.show_cards(Helper.placements(board, piles), false)
	view.show_cards(second, true)
	view.set_reduced_motion(true)
	assert_false(view.is_busy())
	_check_matches(view, second, "reduced")


# Look ------------------------------------------------------------------------------


func test_set_look_changes_the_texture_and_moves_no_card() -> void:
	var view: TableView = _view()
	var board: Board = _board()
	var placements: Dictionary = Helper.placements(board, Helper.spider_piles())
	view.show_cards(placements, false)
	var before: Dictionary = Helper.snapshot(view, _uids(placements))
	var regions: Dictionary = {}
	for uid: int in placements:
		regions[uid] = view.card_sprite(uid).region_rect
	var texture: Texture2D = view.atlas_texture()
	var bakes: int = view.bake_count
	var sprites: int = view.sprite_count()
	var look: CardLook = CardLook.new()
	look.four_color = true
	view.set_look(look)
	assert_ne(view.atlas_texture(), texture, "a new atlas")
	assert_eq(view.bake_count, bakes + 1)
	for uid: int in placements:
		assert_eq(view.card_sprite(uid).texture, view.atlas_texture(), "every card uses the new texture")
		assert_eq(view.card_sprite(uid).region_rect, regions[uid], "the cell layout does not change")
	assert_eq(Helper.snapshot(view, _uids(placements)), before, "no card moved, turned or reordered")
	assert_eq(view.sprite_count(), sprites)
	assert_eq(view.card_count(), 104)
	assert_eq(view.mark_sprite(1).texture, view.atlas_texture(), "the marks use it too")


func test_set_look_does_nothing_when_the_look_is_the_same() -> void:
	var view: TableView = _view()
	var texture: Texture2D = view.atlas_texture()
	var bakes: int = view.bake_count
	view.set_look(CardLook.new())
	assert_eq(view.bake_count, bakes)
	assert_eq(view.atlas_texture(), texture)


func test_a_table_change_alone_keeps_the_atlas() -> void:
	var view: TableView = _view()
	var texture: Texture2D = view.atlas_texture()
	var look: CardLook = CardLook.new()
	look.table = &"table_2"
	view.set_look(look)
	assert_eq(view.atlas_texture(), texture)


func test_every_look_field_that_changes_the_cards_bakes_again() -> void:
	var view: TableView = _view()
	var changes: Array[CardLook] = []
	var a: CardLook = CardLook.new()
	a.size = CardLook.LARGE
	changes.append(a)
	var b: CardLook = a.copy()
	b.high_contrast = true
	changes.append(b)
	var c: CardLook = b.copy()
	c.style = &"classic"
	changes.append(c)
	var d: CardLook = c.copy()
	d.back = &"back_2"
	changes.append(d)
	for look: CardLook in changes:
		var bakes: int = view.bake_count
		view.set_look(look)
		assert_eq(view.bake_count, bakes + 1)


func test_a_look_change_mid_step_does_not_touch_the_step() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var second: Dictionary = Helper.placements(_moved(board), piles)
	var view: TableView = _view()
	view.show_cards(Helper.placements(board, piles), false)
	view.show_cards(second, true)
	view._process(0.03)
	var look: CardLook = CardLook.new()
	look.style = &"modern"
	view.set_look(look)
	assert_true(view.is_busy(), "the step is still running")
	assert_true(Helper.drain(view))
	_check_matches(view, second, "step finished with the new look")


func test_a_new_card_size_or_pixel_scale_bakes_again_and_keeps_every_place() -> void:
	var view: TableView = _view()
	var board: Board = _board()
	var placements: Dictionary = Helper.placements(board, Helper.spider_piles())
	view.show_cards(placements, false)
	var bakes: int = view.bake_count
	view.set_layout_rects(Helper.TABLE, Helper.spider_piles(), Helper.CARD)
	assert_eq(view.bake_count, bakes, "the same size and scale: nothing redone")
	view.pixel_scale_override = 0.907
	view.set_layout_rects(Helper.TABLE, Helper.spider_piles(), Helper.CARD)
	assert_eq(view.bake_count, bakes + 1, "a fold changes the pixels per lpx")
	_check_matches(view, placements, "after a fold")
	view.set_layout_rects(Helper.TABLE, Helper.spider_piles(), Vector2(145.0, 203.0))
	assert_eq(view.bake_count, bakes + 2)
	assert_eq(view.atlas().card_px, CardAtlas.plan(Vector2(145.0, 203.0), 0.907).card_px)


# Marks -----------------------------------------------------------------------------


func test_set_slots_changes_only_the_marks_that_changed() -> void:
	var view: TableView = _view()
	var slots: PackedInt32Array = Helper.spider_slots()
	var count: int = view.mark_change_count
	view.set_slots(slots)
	assert_eq(view.mark_change_count, count, "the same marks again: no change")
	var other: PackedInt32Array = slots.duplicate()
	other[0] = CardArt.Slot.STOCK_EMPTY
	view.set_slots(other)
	assert_eq(view.mark_change_count, count + 1)
	assert_eq(view.mark_sprite(0).region_rect, view.atlas().region(CardAtlas.slot_cell(CardArt.Slot.STOCK_EMPTY)))
	assert_true(view.mark_sprite(0).visible)


func test_a_spot_mark_is_hidden() -> void:
	var view: TableView = _view()
	var slots: PackedInt32Array = Helper.spider_slots()
	slots[3] = CardArt.Slot.SPOT
	view.set_slots(slots)
	assert_false(view.mark_sprite(3).visible)
	assert_true(view.mark_sprite(2).visible)


# settled ---------------------------------------------------------------------------


func _counting(view: TableView) -> Helper.Counter:
	var counter: Helper.Counter = Helper.Counter.new()
	view.settled.connect(counter.hit)
	return counter


func test_settled_fires_once_for_an_animated_step() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var view: TableView = _view()
	view.show_cards(Helper.placements(board, piles), false)
	var counter: Helper.Counter = _counting(view)
	view.show_cards(Helper.placements(_moved(board), piles), true)
	assert_eq(counter.count, 0, "not before the step ends")
	assert_true(Helper.drain(view))
	assert_eq(counter.count, 1)
	view._process(0.1)
	assert_eq(counter.count, 1, "and not again")


func test_settled_fires_at_once_when_there_is_nothing_to_animate() -> void:
	var board: Board = _board()
	var placements: Dictionary = Helper.placements(board, Helper.spider_piles())
	var view: TableView = _view()
	view.show_cards(placements, false)
	var counter: Helper.Counter = _counting(view)
	view.show_cards(placements, true)
	assert_eq(counter.count, 1)
	assert_false(view.is_busy())


func test_settled_fires_once_under_reduced_motion() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var view: TableView = _view()
	view.set_reduced_motion(true)
	view.show_cards(Helper.placements(board, piles), false)
	var counter: Helper.Counter = _counting(view)
	view.show_cards(Helper.placements(_moved(board), piles), true)
	assert_eq(counter.count, 0)
	assert_true(Helper.drain(view))
	assert_eq(counter.count, 1)


func test_settled_fires_once_after_a_queue_of_steps() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var one: Board = _moved(board)
	var view: TableView = _view()
	view.show_cards(Helper.placements(board, piles), false)
	var counter: Helper.Counter = _counting(view)
	view.show_cards(Helper.placements(one, piles), true)
	view.show_cards(Helper.placements(_moved(one), piles), true)
	assert_true(Helper.drain(view))
	assert_eq(counter.count, 1, "every queued animation has finished")


func test_settled_fires_once_when_flush_ends_a_step() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var view: TableView = _view()
	view.show_cards(Helper.placements(board, piles), false)
	var counter: Helper.Counter = _counting(view)
	view.show_cards(Helper.placements(_moved(board), piles), true)
	view._process(0.02)
	view.flush()
	assert_eq(counter.count, 1)
	view.flush()
	view._process(0.5)
	assert_eq(counter.count, 1)


func test_an_instant_show_cards_settles_only_when_it_ended_an_animation() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var p0: Dictionary = Helper.placements(board, piles)
	var view: TableView = _view()
	view.show_cards(p0, false)
	var counter: Helper.Counter = _counting(view)
	view.show_cards(p0, false)
	assert_eq(counter.count, 0, "nothing was running")
	view.show_cards(Helper.placements(_moved(board), piles), true)
	view.show_cards(p0, false)
	assert_eq(counter.count, 1, "a running step was ended")


func test_settled_fires_once_for_the_deal_put_back_shake_and_win() -> void:
	var board: Board = _board()
	var placements: Dictionary = Helper.placements(board, Helper.spider_piles())
	var view: TableView = _view()
	var counter: Helper.Counter = _counting(view)
	view.play_deal(placements)
	assert_true(Helper.drain(view))
	assert_eq(counter.count, 1, "deal")
	var uids: PackedInt32Array = PackedInt32Array([Card.uid(board.top(1))])
	view.lift(uids)
	view.drag_to(Vector2(40.0, 40.0))
	view.put_back()
	assert_true(Helper.drain(view))
	assert_eq(counter.count, 2, "put back")
	view.shake(uids)
	assert_true(Helper.drain(view))
	assert_eq(counter.count, 3, "shake")
	view.play_win()
	assert_true(view.is_busy())
	assert_true(Helper.drain(view, 5.0))
	assert_eq(counter.count, 4, "win")
	view.stop_win()
	view.set_reduced_motion(true)
	view.shake(uids)
	assert_true(view.is_busy(), "the outline shows for a moment")
	assert_true(Helper.drain(view))
	assert_eq(counter.count, 5, "reduced shake")
	view.play_deal(placements)
	assert_true(Helper.drain(view))
	assert_eq(counter.count, 6, "reduced deal")
	view.put_back()
	assert_eq(counter.count, 7, "nothing lifted: at once")


# Drag, cues, hint, deal -------------------------------------------------------------


func test_a_lifted_group_follows_drag_to_above_everything_and_goes_home() -> void:
	var board: Board = _board()
	var placements: Dictionary = Helper.placements(board, Helper.spider_piles())
	var view: TableView = _view()
	view.show_cards(placements, false)
	var top: int = Card.uid(board.top(2))
	var below: int = Card.uid(board.card(2, board.size(2) - 2))
	view.lift(PackedInt32Array([below, top]))
	view.drag_to(Vector2(70.0, 500.0))
	for uid: int in [below, top]:
		var rest: Rect2 = placements[uid]["rect"]
		assert_eq(view.card_rect(uid).position, rest.position + Vector2(70.0, 500.0))
		assert_true(view.card_sprite(uid).z_index >= TableView.Z_DRAG)
	assert_true(view.card_sprite(top).z_index > view.card_sprite(below).z_index, "the group keeps its order")
	view.drag_to(Vector2(-20.0, 10.0))
	assert_eq(view.card_rect(top).position, (placements[top]["rect"] as Rect2).position + Vector2(-20.0, 10.0))
	view.put_back()
	assert_true(view.is_busy(), "it slides home")
	assert_true(Helper.drain(view))
	_check_matches(view, placements, "home")


func test_put_back_is_at_once_under_reduced_motion_and_the_drag_still_follows() -> void:
	var board: Board = _board()
	var placements: Dictionary = Helper.placements(board, Helper.spider_piles())
	var view: TableView = _view()
	view.set_reduced_motion(true)
	view.show_cards(placements, false)
	var top: int = Card.uid(board.top(2))
	view.lift(PackedInt32Array([top]))
	view.drag_to(Vector2(0.0, 300.0))
	assert_eq(view.card_rect(top).position.y, (placements[top]["rect"] as Rect2).position.y + 300.0)
	view.put_back()
	assert_false(view.is_busy())
	_check_matches(view, placements, "home")


func test_a_drop_that_makes_a_move_slides_on_from_where_the_finger_left_it() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var p0: Dictionary = Helper.placements(board, piles)
	var p1: Dictionary = Helper.placements(_moved(board), piles)
	var moved_uid: int = -1
	for uid: int in p1:
		if (p1[uid]["rect"] as Rect2) != (p0[uid]["rect"] as Rect2) and Card.is_up(p0[uid]["card"]):
			moved_uid = uid
			break
	assert_true(moved_uid >= 0)
	var view: TableView = _view()
	view.show_cards(p0, false)
	view.lift(PackedInt32Array([moved_uid]))
	view.drag_to(Vector2(33.0, 444.0))
	var at_drop: Vector2 = view.card_rect(moved_uid).position
	view.show_cards(p1, true)
	assert_eq(view.card_rect(moved_uid).position, at_drop, "no jump at the drop")
	assert_true(Helper.drain(view))
	_check_matches(view, p1, "after the drop")


func test_shake_moves_the_card_sideways_and_ends_at_rest() -> void:
	var board: Board = _board()
	var placements: Dictionary = Helper.placements(board, Helper.spider_piles())
	var view: TableView = _view()
	view.show_cards(placements, false)
	var uid: int = Card.uid(board.top(4))
	var rest: Rect2 = placements[uid]["rect"]
	view.shake(PackedInt32Array([uid]))
	assert_true(view.is_busy())
	var moved: bool = false
	for i: int in 8:
		view._process(0.016)
		var rect: Rect2 = view.card_rect(uid)
		assert_eq(rect.position.y, rest.position.y, "a shake is sideways")
		if absf(rect.position.x - rest.position.x) > 0.5:
			moved = true
	assert_true(moved)
	assert_true(Helper.drain(view))
	_check_matches(view, placements, "after the shake")


func test_reduced_motion_shake_moves_nothing() -> void:
	var board: Board = _board()
	var placements: Dictionary = Helper.placements(board, Helper.spider_piles())
	var view: TableView = _view()
	view.set_reduced_motion(true)
	view.show_cards(placements, false)
	var uid: int = Card.uid(board.top(4))
	view.shake(PackedInt32Array([uid]))
	for i: int in 6:
		view._process(0.016)
		assert_eq(view.card_rect(uid), placements[uid]["rect"])
	assert_true(Helper.drain(view))


func test_the_hint_shows_and_clears_without_making_the_view_busy() -> void:
	var board: Board = _board()
	var placements: Dictionary = Helper.placements(board, Helper.spider_piles())
	var view: TableView = _view()
	view.show_cards(placements, false)
	var uid: int = Card.uid(board.top(1))
	view.show_hint(PackedInt32Array([uid]), Rect2(Vector2(200.0, 500.0), Helper.CARD))
	assert_false(view.is_busy())
	for i: int in 30:
		view._process(0.016)
	view.set_reduced_motion(true)
	view.clear_hint()
	assert_false(view.is_busy())


func test_the_deal_ends_where_the_instant_path_does() -> void:
	var board: Board = _board()
	var placements: Dictionary = Helper.placements(board, Helper.spider_piles())
	for reduced: bool in [false, true]:
		var dealt: TableView = _view()
		dealt.set_reduced_motion(reduced)
		dealt.play_deal(placements)
		assert_true(dealt.is_busy())
		assert_true(Helper.drain(dealt))
		var instant: TableView = _view()
		instant.show_cards(placements, false)
		assert_eq(Helper.snapshot(dealt, _uids(placements)), Helper.snapshot(instant, _uids(placements)), "reduced %s" % reduced)


func test_the_deal_flies_cards_from_the_stock() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var placements: Dictionary = Helper.placements(board, piles)
	var view: TableView = _view()
	view.play_deal(placements)
	for i: int in 25:
		view._process(0.016)
	var flying: int = 0
	var waiting: int = 0
	for uid: int in placements:
		var p: Dictionary = placements[uid]
		if p["pile"] == 0:
			continue
		var sprite: Sprite2D = view.card_sprite(uid)
		if not sprite.visible:
			waiting += 1
			assert_eq(view.card_rect(uid).position, piles[0].position, "a card not yet dealt is on the stock")
		elif view.card_rect(uid).position != (p["rect"] as Rect2).position:
			flying += 1
	assert_true(flying >= 1, "some cards are in the air")
	assert_true(waiting >= 1, "later cards wait on the stock")
	assert_true(Helper.drain(view))


func test_play_win_with_nothing_to_show_returns_at_once() -> void:
	var view: TableView = _view()
	var counter: Helper.Counter = _counting(view)
	view.play_win()
	assert_false(view.is_busy())
	assert_eq(counter.count, 1)
	view.stop_win()


func _places(view: TableView, uids: Array) -> Dictionary:
	var result: Dictionary = {}
	for uid: int in uids:
		result[uid] = view.card_rect(uid)
	return result


func test_the_frame_after_a_bake_does_not_advance_an_animation() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var view: TableView = _view()
	view.show_cards(Helper.placements(board, piles), false)
	var next: Dictionary = Helper.placements(_moved(board), piles)
	var look: CardLook = CardLook.new()
	look.four_color = true
	view.set_look(look)  # an atlas bake
	view.show_cards(next, true)
	var before: Dictionary = _places(view, next.keys())
	view._process(0.5)  # the long frame after the bake
	assert_eq(_places(view, next.keys()), before, "nothing jumped ahead")
	assert_true(view.is_busy())
	view._process(0.05)
	assert_true(_places(view, next.keys()) != before, "the next frame advances it")
	assert_true(Helper.drain(view))


func test_a_table_bake_also_skips_one_frame() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var view: TableView = _view()
	view.show_cards(Helper.placements(board, piles), false)
	var next: Dictionary = Helper.placements(_moved(board), piles)
	var look: CardLook = CardLook.new()
	look.table = &"table_2"
	view.set_look(look)  # a table bake only
	assert_eq(view.table_draw_count, 2)
	view.show_cards(next, true)
	var before: Dictionary = _places(view, next.keys())
	view._process(0.5)
	assert_eq(_places(view, next.keys()), before)
	assert_true(Helper.drain(view))


func test_only_the_first_frame_after_a_bake_is_skipped() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var view: TableView = _view()
	view.show_cards(Helper.placements(board, piles), false)
	var look: CardLook = CardLook.new()
	look.four_color = true
	view.set_look(look)
	view._process(0.5)
	view.show_cards(Helper.placements(_moved(board), piles), true)
	var frames: int = 0
	while view.is_busy() and frames < 100:
		view._process(0.05)
		frames += 1
	assert_true(frames <= 4, "a 150 ms step ends in 3 frames of 50 ms, not later: %d" % frames)


func test_a_running_step_allocates_no_objects_per_frame() -> void:
	var board: Board = _board()
	var piles: Array[Rect2] = Helper.spider_piles()
	var view: TableView = _view()
	view.show_cards(Helper.placements(board, piles), false)
	view.show_cards(Helper.placements(_moved(board), piles), true)
	view._process(0.016)
	var before: float = Performance.get_monitor(Performance.OBJECT_COUNT)
	for i: int in 4:
		view._process(0.016)
	assert_eq(Performance.get_monitor(Performance.OBJECT_COUNT), before)
	assert_true(Helper.drain(view))


func test_the_table_is_drawn_again_only_when_it_must() -> void:
	var view: TableView = _view()
	assert_eq(view.table_draw_count, 1)
	view.set_layout_rects(Helper.TABLE, Helper.spider_piles(), Helper.CARD)
	assert_eq(view.table_draw_count, 1, "the same rect and scale: nothing redone")
	var four: CardLook = CardLook.new()
	four.four_color = true
	view.set_look(four)
	assert_eq(view.table_draw_count, 1, "four-color suits do not touch the table")
	var table: CardLook = four.copy()
	table.table = &"table_2"
	view.set_look(table)
	assert_eq(view.table_draw_count, 2)
	var high: CardLook = table.copy()
	high.high_contrast = true
	view.set_look(high)
	assert_eq(view.table_draw_count, 3)
	var style: CardLook = high.copy()
	style.style = &"modern"
	view.set_look(style)
	assert_eq(view.table_draw_count, 4)
	view.set_layout_rects(Rect2(0.0, 0.0, 1998.0, 2400.0), Helper.spider_piles(), Helper.CARD)
	assert_eq(view.table_draw_count, 5, "a new table rect")
	view.pixel_scale_override = 0.907
	view.set_layout_rects(Rect2(0.0, 0.0, 1998.0, 2400.0), Helper.spider_piles(), Helper.CARD)
	assert_eq(view.table_draw_count, 6, "a new pixel scale")


func test_a_view_that_enters_the_tree_after_set_layout_rects_bakes_the_atlas_and_the_table() -> void:
	var view: TableView = TableView.new()
	_views.append(view)
	Helper.setup(view)
	assert_null(view.atlas(), "no pixel scale yet, so nothing baked")
	assert_eq(view.table_draw_count, 0)
	# The tree is still starting up while tests run, so enter it by hand with a known scale.
	view.pixel_scale_override = Helper.SCALE
	view._enter_tree()
	assert_eq(view.bake_count, 1)
	assert_eq(view.table_draw_count, 1)
	assert_not_null(view.atlas_texture())
	view._enter_tree()
	assert_eq(view.bake_count, 1, "entering again with the same scale redoes nothing")
	assert_eq(view.table_draw_count, 1)


func test_a_leaving_run_slides_one_card_after_another() -> void:
	var piles: Array[Rect2] = Helper.spider_piles()
	var before: Dictionary = {}
	var after: Dictionary = {}
	var uids: Array[int] = []
	for k: int in 13:
		var card: int = Card.make(3, 13 - k, 0) | Card.UP
		uids.append(Card.uid(card))
		before[Card.uid(card)] = {"card": card, "rect": Rect2(piles[1].position + Vector2(0.0, 30.0 * float(k)), Helper.CARD), "z": k + 1, "pile": 1}
		after[Card.uid(card)] = {"card": card, "rect": piles[11], "z": k + 1, "pile": 11}
	var view: TableView = _view()
	view.show_cards(before, false)
	view.show_cards(after, true)
	view._process(0.05)
	assert_ne(view.card_rect(uids[0]), before[uids[0]]["rect"], "the King is on its way")
	assert_eq(view.card_rect(uids[12]), before[uids[12]]["rect"], "the Ace has not started")
	# The whole run is down within the step plus twelve staggers.
	var longest: float = (TableView.STEP_MS + 12 * TableView.RUN_STAGGER_MS) * 0.001
	var frames: int = 0
	while view.is_busy() and frames < 120:
		view._process(0.016)
		frames += 1
	assert_true(float(frames) * 0.016 <= longest + 0.05, "%d frames" % frames)
	_check_matches(view, after, "in the runs area")
