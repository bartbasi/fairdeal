# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## The win animation of each style: WinPlan's targets and ceilings, and TableView's play_win()
## and stop_win() (ARCH 10.2, 12.1).

const Helper := preload("res://tests/render/helper.gd")

var _views: Array[TableView] = []


func after_each() -> void:
	for view: TableView in _views:
		view.free()
	_views.clear()


func _view(style: StringName = &"lamplight") -> TableView:
	var view: TableView = Helper.make_view()
	var look: CardLook = CardLook.new()
	look.style = style
	view.set_look(look)
	Helper.setup(view)
	_views.append(view)
	return view


func _spider_placements() -> Dictionary:
	return Helper.placements(Deal.layout(&"spider_4", 1), Helper.spider_piles())


## 52 cards in four piles of 13 (one suit each), the way a won Klondike looks.
func _suit_piles() -> Dictionary:
	var piles: Array[Rect2] = Helper.spider_piles()
	var result: Dictionary = {}
	for suit: int in 4:
		for rank: int in range(1, 14):
			var card: int = Card.make(suit, rank, 0) | Card.UP
			result[Card.uid(card)] = {"card": card, "rect": piles[1 + suit], "z": rank, "pile": 1 + suit}
	return result


func _sorted(placements: Dictionary) -> Array[int]:
	var uids: Array[int] = []
	for uid: int in placements:
		uids.append(uid)
	uids.sort()
	return uids


func _counting(view: TableView) -> Helper.Counter:
	var counter: Helper.Counter = Helper.Counter.new()
	view.settled.connect(counter.hit)
	return counter


# The plan -------------------------------------------------------------------------------------


func test_every_style_lands_its_last_card_within_the_ceiling() -> void:
	var at: Rect2 = WinPlan.area(Helper.TABLE)
	for style: StringName in CardLook.STYLES:
		for n: int in [52, 104]:
			var landing: float = WinPlan.last_landing(style, n, at, Helper.CARD)
			assert_true(landing <= 2.5, "%s with %d cards lands at %.2f s" % [style, n, landing])
			assert_true(landing >= WinPlan.FLY_S)


func test_every_target_is_inside_the_table() -> void:
	var at: Rect2 = WinPlan.area(Helper.TABLE)
	for style: StringName in CardLook.STYLES:
		for n: int in [52, 104]:
			for i: int in n:
				var goal: Dictionary = WinPlan.target(style, i, n, at, Helper.CARD)
				var pos: Vector2 = goal["pos"]
				assert_true(Helper.TABLE.has_point(pos), "%s %d/%d at %s" % [style, i, n, pos])
				assert_true(float(goal["scale"]) > 0.0 and float(goal["scale"]) <= 1.0)
				assert_true(float(goal["delay"]) >= 0.0)


func test_lamplight_settles_into_four_piles_with_the_king_on_top() -> void:
	var at: Rect2 = WinPlan.area(Helper.TABLE)
	var xs: Dictionary = {}
	for i: int in 52:
		var goal: Dictionary = WinPlan.target(&"lamplight", i, 52, at, Helper.CARD)
		var pos: Vector2 = goal["pos"]
		xs[snappedf(pos.x, 0.01)] = true
		if i % 13 == 12:
			var below: Dictionary = WinPlan.target(&"lamplight", i - 1, 52, at, Helper.CARD)
			var below_pos: Vector2 = below["pos"]
			assert_true(pos.y < below_pos.y, "the King is highest in its pile")
			assert_eq(pos.x, below_pos.x)
	assert_eq(xs.size(), 4, "four piles")


func test_lamplight_stacks_a_spider_deal_in_four_piles_of_26() -> void:
	var at: Rect2 = WinPlan.area(Helper.TABLE)
	var xs: Dictionary = {}
	var top: float = 1.0e9
	var bottom: float = -1.0e9
	for i: int in 104:
		var pos: Vector2 = WinPlan.target(&"lamplight", i, 104, at, Helper.CARD)["pos"]
		xs[snappedf(pos.x, 0.01)] = true
		top = minf(top, pos.y)
		bottom = maxf(bottom, pos.y)
	assert_eq(xs.size(), 4)
	assert_true(bottom - top < Helper.CARD.y * 0.6, "a tall pile is squeezed to about the height of 13 cards")


func test_classic_fans_the_deck_in_order_across_the_table() -> void:
	var at: Rect2 = WinPlan.area(Helper.TABLE)
	var last_rot: float = -10.0
	var last_x: float = -1.0e9
	for i: int in 52:
		var goal: Dictionary = WinPlan.target(&"classic", i, 52, at, Helper.CARD)
		var rot: float = goal["rot"]
		var pos: Vector2 = goal["pos"]
		assert_true(rot > last_rot, "the fan turns one way")
		assert_true(pos.x > last_x, "and runs left to right")
		last_rot = rot
		last_x = pos.x
	assert_near(float(WinPlan.target(&"classic", 0, 52, at, Helper.CARD)["rot"]), deg_to_rad(-72.0), 0.0001)
	assert_near(float(WinPlan.target(&"classic", 51, 52, at, Helper.CARD)["rot"]), deg_to_rad(72.0), 0.0001)


func test_modern_lays_the_deck_out_in_rows_of_thirteen() -> void:
	var at: Rect2 = WinPlan.area(Helper.TABLE)
	for n: int in [52, 104]:
		var rows: Dictionary = {}
		for i: int in n:
			var pos: Vector2 = WinPlan.target(&"modern", i, n, at, Helper.CARD)["pos"]
			var row: int = i / 13
			if not rows.has(row):
				rows[row] = pos.y
			assert_eq(pos.y, rows[row], "a row is level")
			if i % 13 > 0:
				var left: Vector2 = WinPlan.target(&"modern", i - 1, n, at, Helper.CARD)["pos"]
				assert_true(pos.x > left.x)
		assert_eq(rows.size(), n / 13)


func test_the_particle_ceiling_holds_and_the_scatter_repeats() -> void:
	for style: StringName in CardLook.STYLES:
		assert_true(WinPlan.particle_count(style) <= WinPlan.MAX_PARTICLES)
	assert_eq(WinPlan.particle_count(&"modern"), 0, "rings, no particles")
	var one: PackedFloat32Array = WinPlan.scatter(50)
	var two: PackedFloat32Array = WinPlan.scatter(50)
	assert_eq(one.size(), 200)
	assert_eq(one, two, "a fixed seed: the same scatter every time")
	for value: float in one:
		assert_true(value >= 0.0 and value < 1.0)
	var fx: WinFx = WinFx.new()
	fx.begin(&"classic")
	assert_eq(fx.particle_count(), WinPlan.CONFETTI)
	fx.begin(&"lamplight")
	assert_eq(fx.particle_count(), WinPlan.LAMP_MOTES)
	fx.begin(&"modern")
	assert_eq(fx.particle_count(), 0)
	fx.free()


func test_the_effect_fades_in_and_out_and_is_gone_at_its_end() -> void:
	assert_eq(WinPlan.fx_alpha(0.0), 0.0)
	assert_eq(WinPlan.fx_alpha(WinPlan.FX_IN_S), 1.0)
	assert_eq(WinPlan.fx_alpha(WinPlan.FX_S - WinPlan.FX_OUT_S), 1.0)
	assert_true(WinPlan.fx_alpha(WinPlan.FX_S - 0.5) < 1.0)
	assert_eq(WinPlan.fx_alpha(WinPlan.FX_S), 0.0)


# TableView: play_win() and stop_win() ----------------------------------------------------------------


func test_each_style_flies_every_card_to_its_target_and_settles_once() -> void:
	for style: StringName in CardLook.STYLES:
		var view: TableView = _view(style)
		var placements: Dictionary = _spider_placements()
		view.show_cards(placements, false)
		var counter: Helper.Counter = _counting(view)
		view.play_win()
		assert_true(view.is_busy(), "%s: the win takes time" % style)
		assert_eq(counter.count, 0)
		assert_true(Helper.drain(view, 5.0), "%s: the cards land" % style)
		assert_eq(counter.count, 1, "%s: settled once" % style)
		assert_eq(view.card_count(), 104)
		assert_eq(view.sprite_count(), 104, "no node added")
		var uids: Array[int] = _sorted(placements)
		var at: Rect2 = WinPlan.area(Helper.TABLE)
		for i: int in uids.size():
			var goal: Dictionary = WinPlan.target(style, i, uids.size(), at, Helper.CARD)
			var sprite: Sprite2D = view.card_sprite(uids[i])
			assert_eq(sprite.position, goal["pos"], "%s: card %d lands on its target" % [style, i])
			assert_near(sprite.rotation, float(goal["rot"]), 0.00001)
			assert_true(view.card_shows_face(uids[i]), "every card ends face up")
			assert_eq(sprite.z_index, TableView.Z_FLY + i, "stacked in uid order")
		view.stop_win()


func test_the_cards_fly_in_a_stagger_and_not_all_at_once() -> void:
	var view: TableView = _view(&"modern")
	var placements: Dictionary = _spider_placements()
	view.show_cards(placements, false)
	var before: Dictionary = Helper.snapshot(view, placements.keys())
	view.play_win()
	for i: int in 10:
		view._process(0.016)
	var moved: int = 0
	var waiting: int = 0
	for uid: int in placements:
		if view.card_rect(uid) == before[uid][0]:
			waiting += 1
		else:
			moved += 1
	assert_true(moved > 0 and waiting > 0, "some cards are on their way and some wait: %d and %d" % [moved, waiting])
	assert_true(Helper.drain(view, 5.0))
	view.stop_win()


func test_a_face_down_card_turns_over_on_its_way() -> void:
	var view: TableView = _view(&"classic")
	var placements: Dictionary = _spider_placements()
	view.show_cards(placements, false)
	var down: int = -1
	for uid: int in placements:
		var entry: Dictionary = placements[uid]
		if not Card.is_up(entry["card"]):
			down = uid
			break
	assert_true(down >= 0, "the deal has face down cards")
	assert_false(view.card_shows_face(down))
	view.play_win()
	assert_true(Helper.drain(view, 5.0))
	assert_true(view.card_shows_face(down))
	view.stop_win()
	assert_false(view.card_shows_face(down), "back in the game it is face down again")


func test_the_effect_runs_on_after_settled_then_ends_by_itself() -> void:
	var view: TableView = _view()
	view.show_cards(_suit_piles(), false)
	var counter: Helper.Counter = _counting(view)
	view.play_win()
	assert_true(Helper.drain(view, 5.0))
	assert_eq(counter.count, 1)
	assert_true(view._win_fx.visible, "the effect plays on behind the end screen")
	assert_true(view.is_processing())
	for i: int in int((WinPlan.FX_S + 1.0) * 30.0):
		view._process(1.0 / 30.0)
	assert_false(view._win_fx.visible, "and ends after %d s" % int(WinPlan.FX_S))
	view._process(1.0 / 30.0)
	assert_false(view.is_processing(), "the view sleeps again")
	assert_false(view.is_busy())
	assert_eq(counter.count, 1, "the effect's end is not a new settled")
	var uids: Array[int] = _sorted(_suit_piles())
	var at: Rect2 = WinPlan.area(Helper.TABLE)
	assert_eq(view.card_sprite(uids[0]).position, WinPlan.target(&"lamplight", 0, 52, at, Helper.CARD)["pos"], "the cards stay where they landed")
	view.stop_win()


func test_stop_win_puts_every_card_back_and_hides_the_effect() -> void:
	for style: StringName in CardLook.STYLES:
		var view: TableView = _view(style)
		var placements: Dictionary = _spider_placements()
		view.show_cards(placements, false)
		var before: Dictionary = Helper.snapshot(view, placements.keys())
		view.play_win()
		for i: int in 40:
			view._process(0.016)
		view.stop_win()
		assert_false(view.is_busy())
		assert_false(view._win_fx.visible)
		assert_eq(Helper.snapshot(view, placements.keys()), before, "%s: exactly as before the win, rotation and scale included" % style)
		for uid: int in placements:
			assert_eq(view.card_sprite(uid).rotation, 0.0)
		view._process(0.016)
		assert_false(view.is_processing())


func test_stop_win_while_cards_fly_still_settles_once() -> void:
	var view: TableView = _view()
	view.show_cards(_spider_placements(), false)
	var counter: Helper.Counter = _counting(view)
	view.play_win()
	view._process(0.1)
	view.stop_win()
	assert_eq(counter.count, 1)
	assert_false(view.is_busy())


func test_stop_win_does_nothing_when_no_win_plays() -> void:
	var view: TableView = _view()
	var placements: Dictionary = _spider_placements()
	view.show_cards(placements, false)
	var counter: Helper.Counter = _counting(view)
	var before: Dictionary = Helper.snapshot(view, placements.keys())
	view.stop_win()
	assert_eq(Helper.snapshot(view, placements.keys()), before)
	assert_eq(counter.count, 0)


func test_a_new_deal_or_show_cards_ends_the_win() -> void:
	var view: TableView = _view(&"classic")
	var placements: Dictionary = _spider_placements()
	view.show_cards(placements, false)
	view.play_win()
	assert_true(Helper.drain(view, 5.0))
	view.show_cards(placements, false)
	assert_false(view._win_fx.visible)
	for uid: int in placements:
		var entry: Dictionary = placements[uid]
		assert_eq(view.card_rect(uid), entry["rect"])
		assert_eq(view.card_sprite(uid).rotation, 0.0)
		assert_eq(view.card_sprite(uid).scale, view.atlas().unit())
	view.play_win()
	view.play_deal(placements)
	assert_false(view._win_fx.visible)
	assert_true(Helper.drain(view, 5.0))
	for uid: int in placements:
		var entry: Dictionary = placements[uid]
		assert_eq(view.card_rect(uid), entry["rect"])


func test_flush_lands_the_cards_at_once() -> void:
	var view: TableView = _view(&"modern")
	var placements: Dictionary = _spider_placements()
	view.show_cards(placements, false)
	var counter: Helper.Counter = _counting(view)
	view.play_win()
	view._process(0.05)
	view.flush()
	assert_false(view.is_busy())
	assert_eq(counter.count, 1)
	var uids: Array[int] = _sorted(placements)
	var at: Rect2 = WinPlan.area(Helper.TABLE)
	for i: int in uids.size():
		assert_eq(view.card_sprite(uids[i]).position, WinPlan.target(&"modern", i, uids.size(), at, Helper.CARD)["pos"])
	view.stop_win()


func test_play_win_waits_for_nothing_when_a_step_is_running() -> void:
	var view: TableView = _view()
	var board: Board = Deal.layout(&"spider_4", 1)
	var piles: Array[Rect2] = Helper.spider_piles()
	view.show_cards(Helper.placements(board, piles), false)
	var shifted: Dictionary = Helper.placements(board, piles, 40.0)
	view.show_cards(shifted, true)
	view._process(0.05)
	view.play_win()
	assert_true(view.is_busy())
	assert_eq(view._moving.size(), 0, "the step was ended first")
	assert_true(Helper.drain(view, 5.0))
	view.stop_win()
	for uid: int in shifted:
		var entry: Dictionary = shifted[uid]
		assert_eq(view.card_rect(uid), entry["rect"], "stop_win restores the last step's end")


func test_reduced_motion_returns_at_once_and_draws_nothing() -> void:
	var view: TableView = _view(&"classic")
	var placements: Dictionary = _spider_placements()
	view.show_cards(placements, false)
	view.set_reduced_motion(true)
	var counter: Helper.Counter = _counting(view)
	var before: Dictionary = Helper.snapshot(view, placements.keys())
	view.play_win()
	assert_false(view.is_busy())
	assert_eq(counter.count, 1)
	assert_false(view._win_fx.visible)
	assert_false(view.is_processing())
	assert_eq(Helper.snapshot(view, placements.keys()), before, "nothing moved")
	view.stop_win()


func test_reduced_motion_turned_on_mid_win_ends_it() -> void:
	var view: TableView = _view(&"lamplight")
	view.show_cards(_spider_placements(), false)
	view.play_win()
	view._process(0.2)
	view.set_reduced_motion(true)
	assert_false(view.is_busy())
	assert_false(view._win_fx.visible)
	view.stop_win()


func test_play_win_with_no_cards_settles_at_once() -> void:
	var view: TableView = _view()
	var counter: Helper.Counter = _counting(view)
	view.play_win()
	assert_false(view.is_busy())
	assert_eq(counter.count, 1)
	view.stop_win()


func test_playing_the_win_twice_starts_it_again_from_the_game() -> void:
	var view: TableView = _view(&"modern")
	var placements: Dictionary = _spider_placements()
	view.show_cards(placements, false)
	view.play_win()
	assert_true(Helper.drain(view, 5.0))
	view.play_win()
	assert_true(view.is_busy())
	for uid: int in placements:
		var entry: Dictionary = placements[uid]
		assert_eq(view.card_rect(uid), entry["rect"], "back at the start of the plan")
	assert_true(Helper.drain(view, 5.0))
	view.stop_win()


func test_the_win_allocates_nothing_per_frame() -> void:
	var view: TableView = _view(&"lamplight")
	view.show_cards(_spider_placements(), false)
	view.play_win()
	view._process(0.016)
	var before: float = Performance.get_monitor(Performance.OBJECT_COUNT)
	for i: int in 30:
		view._process(0.016)
	assert_eq(Performance.get_monitor(Performance.OBJECT_COUNT), before)
	view.stop_win()


func test_a_layout_change_ends_the_win() -> void:
	var view: TableView = _view()
	var placements: Dictionary = _spider_placements()
	view.show_cards(placements, false)
	view.play_win()
	view._process(0.3)
	view.set_layout_rects(Rect2(0.0, 0.0, 1998.0, 2400.0), Helper.spider_piles(), Helper.CARD)
	assert_false(view._win_fx.visible)
	assert_false(view.is_busy())
	for uid: int in placements:
		var entry: Dictionary = placements[uid]
		assert_eq(view.card_sprite(uid).rotation, 0.0)
		assert_eq(view.card_rect(uid), entry["rect"])


# play_win(area) (ARCH 10.2, round C) ---------------------------------------------------------------


const LAND_TABLE: Rect2 = Rect2(0.0, 0.0, 1998.0, 2400.0)  ## the inner screen
const LAND_AREA: Rect2 = Rect2(420.0, 0.0, 1578.0, 2400.0)  ## the columns' width, the whole height
const LAND_CARD: Vector2 = Vector2(145.0, 203.0)


## The box a card of this size covers after the plan's rotation and scale, around its center.
func _box(pos: Vector2, rot: float, scale: float, card: Vector2) -> Rect2:
	var half: Vector2 = Vector2(
		absf(cos(rot)) * card.x + absf(sin(rot)) * card.y,
		absf(sin(rot)) * card.x + absf(cos(rot)) * card.y) * scale * 0.5
	return Rect2(pos - half, half * 2.0)


func _landscape_view(style: StringName) -> TableView:
	var view: TableView = Helper.make_view(0.907)
	var look: CardLook = CardLook.new()
	look.style = style
	view.set_look(look)
	view.set_layout_rects(LAND_TABLE, Helper.spider_piles(), LAND_CARD)
	view.set_slots(Helper.spider_slots())
	view._process(0.0)
	_views.append(view)
	return view


func test_an_empty_area_gives_the_targets_of_the_table_rect() -> void:
	for style: StringName in CardLook.STYLES:
		var view: TableView = _view(style)
		var placements: Dictionary = _spider_placements()
		view.show_cards(placements, false)
		view.play_win(Rect2())
		assert_eq(view._win_fx.focus, WinPlan.focus(WinPlan.area(Helper.TABLE)), "%s: the effect centers on the table's area" % style)
		assert_true(Helper.drain(view, 5.0))
		var uids: Array[int] = _sorted(placements)
		var at: Rect2 = WinPlan.area(Helper.TABLE)
		for i: int in uids.size():
			assert_eq(view.card_sprite(uids[i]).position, WinPlan.target(style, i, uids.size(), at, Helper.CARD)["pos"])
		view.stop_win()


func test_with_an_area_every_card_and_the_effect_land_inside_it() -> void:
	var cases: Array = [
		[Helper.TABLE, Rect2(0.0, 0.0, 700.0, 2767.0), Helper.CARD],  # a portrait table, a narrower area
		[LAND_TABLE, LAND_AREA, LAND_CARD],
		[LAND_TABLE, Rect2(16.0, 0.0, 1560.0, 2400.0), LAND_CARD],  # the side column on the right
	]
	for style: StringName in CardLook.STYLES:
		for entry: Array in cases:
			var table: Rect2 = entry[0]
			var area: Rect2 = entry[1]
			var card: Vector2 = entry[2]
			for deal: StringName in [&"klondike_1", &"spider_4"]:
				var view: TableView = Helper.make_view(0.907)
				var look: CardLook = CardLook.new()
				look.style = style
				view.set_look(look)
				var piles: Array[Rect2] = Helper.spider_piles()
				view.set_layout_rects(table, piles, card)
				view.set_slots(Helper.spider_slots())
				view._process(0.0)
				_views.append(view)
				var placements: Dictionary = _suit_piles() if deal == &"klondike_1" else _spider_placements()
				view.show_cards(placements, false)
				view.play_win(area)
				var label: String = "%s %s table %s area %s" % [style, deal, table.size, area]
				assert_true(area.has_point(view._win_fx.focus), "%s: the effect's center is inside the area" % label)
				assert_eq(view._win_fx.area, table, "%s: the effect still fills the table rect" % label)
				assert_true(Helper.drain(view, 5.0), "%s: the cards land" % label)
				var uids: Array[int] = _sorted(placements)
				var at: Rect2 = WinPlan.area(area)
				for i: int in uids.size():
					var goal: Dictionary = WinPlan.target(style, i, uids.size(), at, card)
					var sprite: Sprite2D = view.card_sprite(uids[i])
					assert_eq(sprite.position, goal["pos"], "%s: card %d lands on the area's plan" % [label, i])
					var box: Rect2 = _box(sprite.position, sprite.rotation, float(goal["scale"]), card)
					assert_true(area.encloses(box), "%s: card %d lands inside the area: %s" % [label, i, box])
				view.stop_win()


func test_the_inner_screen_win_keeps_clear_of_the_side_column() -> void:
	for style: StringName in CardLook.STYLES:
		var view: TableView = _landscape_view(style)
		var placements: Dictionary = _suit_piles()
		view.show_cards(placements, false)
		view.play_win(LAND_AREA)
		assert_true(Helper.drain(view, 5.0))
		for uid: int in placements:
			assert_true(view.card_rect(uid).position.x + view.sprite_offset().x >= LAND_AREA.position.x, "%s: a card center is right of the side column" % style)
		view.stop_win()


func test_an_area_win_still_returns_at_once_under_reduced_motion() -> void:
	var view: TableView = _landscape_view(&"modern")
	var placements: Dictionary = _suit_piles()
	view.show_cards(placements, false)
	view.set_reduced_motion(true)
	var counter: Helper.Counter = _counting(view)
	var before: Dictionary = Helper.snapshot(view, placements.keys())
	view.play_win(LAND_AREA)
	assert_false(view.is_busy())
	assert_eq(counter.count, 1)
	assert_false(view._win_fx.visible)
	assert_eq(Helper.snapshot(view, placements.keys()), before, "nothing moved")
	view.stop_win()


# The frame after a bake ------------------------------------------------------------------------


func test_the_frame_after_a_bake_does_not_advance_the_win() -> void:
	var view: TableView = _view()
	var placements: Dictionary = _spider_placements()
	view.show_cards(placements, false)
	var big: CardLook = CardLook.new()
	big.style = &"classic"
	view.set_look(big)  # a bake
	view.play_win()
	var first: int = _sorted(placements)[0]
	var start: Vector2 = view.card_sprite(first).position
	view._process(5.0)  # the long frame of the bake
	assert_eq(view.card_sprite(first).position, start, "nothing jumped ahead")
	assert_true(view.is_busy())
	view._process(0.016)
	assert_true(view.card_sprite(first).position.distance_to(start) > 0.0, "the next frame moves it")
	assert_true(Helper.drain(view, 5.0))
	view.stop_win()
