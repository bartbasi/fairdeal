# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name TableView extends Node2D
## The table and every card (ARCH 10.2). It draws what it is told and decides nothing:
## where a card goes is TableLayout's, whether a move is legal is the rules'.
##
## Layers, back to front: the table, the empty pile marks, the cards (one Sprite2D each,
## keyed by Card.uid(), showing a cell of one shared atlas), the hint, the "no" outline.
## Cards are never drawn again after the atlas bake: they only move, and change region
## when they turn over (ARCH 12.3).
##
## Animation is a small stepper in _process() instead of Tween nodes, so it allocates
## nothing per frame, runs only while something moves, and tests can drive it by calling
## _process() with a delta. Every step ends in exactly the state show_cards(placements,
## false) gives.
##
## `settled` is emitted once each time the view goes from busy to idle. One call that
## animates gives one emission; calls queued behind each other give one after the last.
## A call that has nothing to animate emits at once, before it returns, so a caller may
## await `settled` only when is_busy() is true.
##
## The win (play_win) moves every card to its style's end arrangement and draws the style's
## effect behind them (WinPlan, WinFx). The cards are busy for about two and a half seconds;
## the effect then runs on, quietly, until it ends by itself or stop_win() is called.
##
## Add the node to the tree before set_layout_rects(): the pixel scale comes from the screen.
## (Tests set pixel_scale_override instead and never need the tree.)

signal settled()

## The length of one move's slide (ARCH Q4, proposed): 150 ms, cubic ease out. A queued
## chain of auto-moves plays one step after another at this length.
const STEP_MS: int = 150
## Reduced motion: a card fades in at its place (RULES 19.6.2).
const FADE_MS: int = 100
## Cards of one step that land on three or more different piles (a Spider row deal) start
## this far apart, left to right. A group move lands on one pile and never staggers.
const ROW_STAGGER_MS: int = 25
## The cards of a completed Spider run slide to the runs area this far apart.
const RUN_STAGGER_MS: int = 15
## The deal: each card flies this long, and starts this far after the one before it.
const DEAL_FLY_MS: int = 240
const DEAL_STAGGER_MS: int = 11
const DEAL_MAX_SPREAD_MS: int = 700
const PUT_BACK_MS: int = 160
const SHAKE_MS: int = 260
const SHAKE_AMPLITUDE: float = 9.0  ## lpx
const SHAKE_CYCLES: float = 3.0
## Reduced motion: the outline that stands in for the shake.
const CUE_MS: int = 320
const HINT_PULSE_PER_SECOND: float = 1.1

# Draw order (z_index). Cards rest at the z their placement gives, 1 and up.
const Z_TABLE: int = -1000
const Z_MARKS: int = -500
const Z_FLY: int = 1000  ## a card in flight is drawn above every resting card
const Z_DRAG: int = 2000  ## a lifted card is drawn above every card in flight
const Z_HINT: int = 3000
const Z_CUE: int = 3100

## The most pixels a table texture has along one side.
const TABLE_MAX_PX: int = 4096

const _MOVE_EPS: float = 0.0001  ## squared lpx: a card closer than this to its place is there
const _BACK: int = CardAtlas.BACK

# What a card in motion is doing. Combined with |.
const _K_SLIDE: int = 1
const _K_FLIP: int = 2
const _K_FADE_IN: int = 4
const _K_FADE_OUT: int = 8

## Public counters for tests and the performance log.
var bake_count: int = 0  ## atlases drawn
var table_draw_count: int = 0  ## times the table was drawn into its texture
var table_bake_usec: int = 0  ## time the last table spent recording its draw commands
var mark_change_count: int = 0  ## times an empty pile mark changed its cell
## 0 reads the pixel scale from the screen. Tests and tools set it.
var pixel_scale_override: float = 0.0

var _look: CardLook = CardLook.new()
var _reduced: bool = false
var _table_rect: Rect2 = Rect2()
var _piles: Array[Rect2] = []
var _card_size: Vector2 = Vector2.ZERO
var _scale: float = 0.0
var _slots: PackedInt32Array = PackedInt32Array()
var _mark_cells: PackedInt32Array = PackedInt32Array()  # the cell each mark sprite shows, -1 for none
var _atlas: CardAtlas = null
var _unit: Vector2 = Vector2.ONE  # sprite scale: a sprite showing one cell is exactly the card size
var _half: Vector2 = Vector2.ZERO  # from a card's top left to its sprite's center: half the card size, in lpx

var _table: Sprite2D = null  # the table, baked once into a texture: one draw call (ARCH 12.3)
var _table_view: SubViewport = null
var _table_scale: float = 0.0
var _marks: Node2D = null
var _cards: Node2D = null
var _hint: Node2D = null
var _cue: Node2D = null
var _mark_sprites: Array[Sprite2D] = []
var _nodes: Dictionary[int, CardNode] = {}
var _pool: Array[Sprite2D] = []

var _moving: Array[CardNode] = []
var _queue: Array[Dictionary] = []
var _step_active: bool = false
var _lifted: Array[CardNode] = []
var _lift_from: PackedVector2Array = PackedVector2Array()
var _shaking: Array[CardNode] = []
var _shake_left: float = 0.0
var _cue_left: float = 0.0
var _hint_on: bool = false
var _hint_cards: Rect2 = Rect2()
var _hint_target: Rect2 = Rect2()
var _hint_time: float = 0.0
var _cue_rect: Rect2 = Rect2()
var _owe_settled: bool = false
var _skip_dt: bool = false  # a bake happened: the next _process() treats its delta as 0 (ARCH 10.2)

var _win_fx: WinFx = null
var _win_nodes: Array[CardNode] = []  # the cards in the win, in plan order
var _win_from: PackedVector2Array = PackedVector2Array()  # sprite centers
var _win_to: PackedVector2Array = PackedVector2Array()
var _win_rot: PackedFloat32Array = PackedFloat32Array()
var _win_scale: PackedFloat32Array = PackedFloat32Array()
var _win_delay: PackedFloat32Array = PackedFloat32Array()
var _win_done: PackedByteArray = PackedByteArray()
var _win_flip: PackedByteArray = PackedByteArray()  # 1: the card starts face down
var _win_t: float = 0.0
var _win_shown: bool = false  # the cards are in, or on their way to, the win arrangement
var _win_cards: bool = false  # at least one card is still flying (this is what makes the view busy)
var _win_fx_on: bool = false


## One card: its sprite, where it must end up, and what it is doing on the way.
class CardNode extends RefCounted:
	var sprite: Sprite2D = null
	var uid: int = 0
	var card: int = 0
	var up: bool = false  # the face it must show when at rest
	var shown_up: bool = false  # the face its sprite shows now
	var pile: int = -1
	var rect: Rect2 = Rect2()  # where it must end up (lpx, top left)
	var z: int = 0
	var start: Vector2 = Vector2.ZERO  # where the slide starts (lpx, top left)
	var kind: int = 0
	var delay: float = 0.0
	var duration: float = 0.0
	var t: float = 0.0
	var started: bool = false
	var fly_z: int = 0
	var compact: bool = false  # the compact mark it must end with (ARCH 9.3)
	var shown_compact: bool = false  # the mark its sprite shows now


func _init() -> void:
	_table = Sprite2D.new()
	_table.centered = false
	_table.z_index = Z_TABLE
	_table.visible = false
	_table.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_table)
	_marks = Node2D.new()
	_marks.z_index = Z_MARKS
	_marks.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_marks)
	_cards = Node2D.new()
	_cards.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_cards)
	_hint = Node2D.new()
	_hint.z_index = Z_HINT
	_hint.visible = false
	_hint.draw.connect(_draw_hint)
	add_child(_hint)
	_cue = Node2D.new()
	_cue.z_index = Z_CUE
	_cue.visible = false
	_cue.draw.connect(_draw_cue)
	add_child(_cue)
	_win_fx = WinFx.new()
	add_child(_win_fx)
	set_process(false)


func _enter_tree() -> void:
	if _card_size == Vector2.ZERO:
		return
	if _atlas == null or absf(_pixel_scale() - _scale) > 0.0005:
		_rebuild_atlas()
	# A table baked before the tree was there had no pixel scale to bake at.
	if _table_view == null or absf(_pixel_scale() - _table_scale) > 0.0005:
		_rebuild_table()


# The contract -----------------------------------------------------------------------


## Applies a new look at once, with no animation. The atlas is drawn again when the style,
## size, four-color, high contrast or back changed; the table layer when the style, table
## or high contrast changed. No card is created, freed, moved or reordered, and no queued
## step is touched.
func set_look(look: CardLook) -> void:
	if _look.equals(look):
		return
	var old: CardLook = _look
	_look = look.copy()
	var atlas_changed: bool = (old.style != _look.style or old.size != _look.size
		or old.four_color != _look.four_color or old.high_contrast != _look.high_contrast
		or old.back != _look.back)
	var table_changed: bool = (old.style != _look.style or old.table != _look.table
		or old.high_contrast != _look.high_contrast)
	if atlas_changed and _card_size != Vector2.ZERO:
		_rebuild_atlas()
	if table_changed:
		_rebuild_table()
	if _hint_on and (old.style != _look.style or old.high_contrast != _look.high_contrast):
		_hint.queue_redraw()
	if _cue_left > 0.0 and (old.style != _look.style or old.high_contrast != _look.high_contrast):
		_cue.queue_redraw()


## Settings.reduce_motion. Turning it on ends whatever is moving, so nothing slides on.
func set_reduced_motion(on: bool) -> void:
	if on == _reduced:
		return
	_reduced = on
	if on:
		flush()
		_win_fx_on = false
		_win_fx.end()
	if _hint_on:
		_hint.modulate.a = 1.0
	_wake()


## The table area and each pile's resting rect for its bottom card, by pile number;
## card_size in lpx. The atlas is drawn again when the card size in pixels changed.
func set_layout_rects(table: Rect2, piles: Array[Rect2], card_size: Vector2) -> void:
	if _win_shown and (table != _table_rect or card_size != _card_size):
		_end_win()  # the win arrangement was worked out for the old rects
	var table_changed: bool = table != _table_rect
	_table_rect = table
	_piles = piles.duplicate()
	var size_changed: bool = card_size != _card_size
	_card_size = card_size
	_ensure_marks(maxi(_piles.size(), _slots.size()))
	if card_size != Vector2.ZERO and (is_inside_tree() or pixel_scale_override > 0.0):
		if _atlas == null or size_changed or absf(_pixel_scale() - _scale) > 0.0005:
			_rebuild_atlas()
	_place_marks()
	if table_changed or _table_view == null or absf(_pixel_scale() - _table_scale) > 0.0005:
		_rebuild_table()


## The CardArt.Slot mark under each pile, by pile number. Only the marks that changed are
## switched to another cell.
func set_slots(slots: PackedInt32Array) -> void:
	_slots = slots
	_ensure_marks(maxi(_piles.size(), _slots.size()))
	for pile: int in _mark_sprites.size():
		_apply_mark(pile)


## placements: uid to {"card": int, "rect": Rect2, "z": int, "pile": int, "compact": bool}; a
## missing "compact" counts as false. Treated as read only and kept until its step runs. animate false: every card goes to its place now and
## the queue is cleared. animate true: queued after any running step; each step moves the
## cards that changed place or face (RULES 19.6.2 under reduced motion).
func show_cards(placements: Dictionary, animate: bool) -> void:
	_end_win()
	if animate:
		_owe_settled = true
		_queue.append(placements)
		_run_queue()
	else:
		if is_busy():
			_owe_settled = true
		_end_motion()
		_apply_instant(placements)
	_wake()
	_check_settled()


## Ends every running and queued step at once, in the state the last queued step gives.
func flush() -> void:
	if not is_busy():
		return
	var last: Dictionary = {}
	if not _queue.is_empty():
		last = _queue.back()
	_end_motion()
	if not last.is_empty():
		_apply_instant(last)
	_check_settled()


## A drag starts: these cards follow drag_to(), drawn above everything. A drag never waits
## for an animation, so whatever is moving ends first.
func lift(uids: PackedInt32Array) -> void:
	flush()
	_release_lifted()
	for uid: int in uids:
		var node: CardNode = _nodes.get(uid)
		if node == null:
			continue
		_lifted.append(node)
		_lift_from.append(node.sprite.position)
		node.sprite.z_index = Z_DRAG + _lifted.size()


## The lifted cards are `offset` away from where they were lifted. Under reduced motion too.
func drag_to(offset: Vector2) -> void:
	for i: int in _lifted.size():
		_lifted[i].sprite.position = _lift_from[i] + offset


## A drop that made no move: the lifted cards slide home (at once under reduced motion).
func put_back() -> void:
	_owe_settled = true
	for i: int in _lifted.size():
		var node: CardNode = _lifted[i]
		if _reduced:
			_finish_node(node)
			continue
		node.start = node.sprite.position - _half
		node.kind = _K_SLIDE
		node.delay = 0.0
		node.duration = PUT_BACK_MS * 0.001
		node.t = 0.0
		node.started = false
		node.fly_z = Z_DRAG + i + 1
		_moving.append(node)
	_lifted.clear()
	_lift_from.clear()
	_wake()
	_check_settled()


## The "no" cue (RULES 8.1.2): a short shake of these cards, or under reduced motion a
## brief outline around them.
func shake(uids: PackedInt32Array) -> void:
	_owe_settled = true
	_end_cues()
	if _reduced:
		_cue_rect = _union_of(uids).grow(5.0)
		if _cue_rect.size != Vector2.ZERO:
			_cue_left = CUE_MS * 0.001
			_cue.visible = true
			_cue.queue_redraw()
	else:
		for uid: int in uids:
			var node: CardNode = _nodes.get(uid)
			if node == null or _moving.has(node) or _lifted.has(node):
				continue
			_shaking.append(node)
			node.sprite.z_index = Z_FLY + node.z
		if not _shaking.is_empty():
			_shake_left = SHAKE_MS * 0.001
	_wake()
	_check_settled()


## The hint highlight: an outline around the hinted cards and a dashed one with an arrow at
## the target, so it reads by shape as well as color. Steady under reduced motion.
func show_hint(uids: PackedInt32Array, target: Rect2) -> void:
	_hint_cards = _union_of(uids)
	_hint_target = target
	_hint_on = _hint_cards.size != Vector2.ZERO or target.size != Vector2.ZERO
	_hint_time = 0.0
	_hint.modulate.a = 1.0
	_hint.visible = _hint_on
	_hint.queue_redraw()
	_wake()


func clear_hint() -> void:
	_hint_on = false
	_hint.visible = false


## A deal or a Restart: every card flies from the stock to its place, one after another;
## under reduced motion every card fades in at its place, all together.
func play_deal(placements: Dictionary) -> void:
	_end_win()
	_owe_settled = true
	_end_motion()
	_apply_instant(placements)
	if _reduced:
		for node: CardNode in _nodes.values():
			node.sprite.modulate.a = 0.0
			node.kind = _K_FADE_IN
			node.delay = 0.0
			node.duration = FADE_MS * 0.001
			node.t = 0.0
			node.started = false
			_moving.append(node)
	else:
		var order: Array[CardNode] = []
		for node: CardNode in _nodes.values():
			if not _is_stock(node.pile):
				order.append(node)
		order.sort_custom(_deals_before)
		var origin: Vector2 = _stock_origin()
		var spread: float = minf(DEAL_STAGGER_MS, float(DEAL_MAX_SPREAD_MS) / maxf(1.0, float(order.size())))
		for i: int in order.size():
			var node: CardNode = order[i]
			node.start = origin
			node.kind = _K_SLIDE | (_K_FLIP if node.up else 0)
			node.delay = float(i) * spread * 0.001
			node.duration = DEAL_FLY_MS * 0.001
			node.t = 0.0
			node.started = false
			node.fly_z = Z_FLY + i
			node.shown_up = false
			_set_region(node)
			node.sprite.position = origin + _half
			node.sprite.visible = false
			_moving.append(node)
	_step_active = not _moving.is_empty()
	_wake()
	_check_settled()


## The win animation of the current style (WinPlan). Every card flies to the style's end
## arrangement and the style's effect plays behind them. The view is busy until the last
## card lands, then `settled` is emitted; the effect runs on until it ends by itself (12 s)
## or stop_win(). Under reduced motion nothing moves: it returns at once and settled is emitted.
## `area` is where the cards gather (ARCH 10.2, round C): the play screen passes the part of the
## table that has no side column. An empty area means the whole table rect. Either way the
## gathering place is that rect inset as WinPlan.area() says, and the effect radiates from its middle.
func play_win(area: Rect2 = Rect2()) -> void:
	flush()
	_release_lifted()
	_end_win()
	_owe_settled = true
	if _reduced or _nodes.is_empty() or _table_rect.size == Vector2.ZERO or _atlas == null:
		_check_settled()
		return
	var style: StringName = _look.style
	var at: Rect2 = WinPlan.area(_table_rect if area.size == Vector2.ZERO else area)
	var order: Array[CardNode] = []
	for node: CardNode in _nodes.values():
		order.append(node)
	order.sort_custom(_by_uid)
	var n: int = order.size()
	_win_nodes = order
	_win_from.resize(n)
	_win_to.resize(n)
	_win_rot.resize(n)
	_win_scale.resize(n)
	_win_delay.resize(n)
	_win_done.resize(n)
	_win_flip.resize(n)
	for i: int in n:
		var node: CardNode = order[i]
		var goal: Dictionary = WinPlan.target(style, i, n, at, _card_size)
		_win_from[i] = node.sprite.position
		_win_to[i] = goal["pos"]
		_win_rot[i] = goal["rot"]
		_win_scale[i] = goal["scale"]
		_win_delay[i] = goal["delay"]
		_win_done[i] = 0
		_win_flip[i] = 0 if node.shown_up else 1
		node.kind = 0
		node.shown_compact = false  # a flying card shows its whole face
		node.sprite.z_index = Z_FLY + i
		node.sprite.visible = true
		node.sprite.modulate.a = 1.0
		_set_region(node)
	_win_t = 0.0
	_win_shown = true
	_win_cards = true
	_win_fx_on = true
	_win_fx.area = _table_rect
	_win_fx.focus = WinPlan.focus(at)
	_win_fx.high_contrast = _look.high_contrast
	_win_fx.begin(style)
	_wake()


## Ends the win at once and puts every card back at its place in the game.
func stop_win() -> void:
	if not _win_shown and not _win_fx_on:
		return
	_end_win()
	_sleep_if_idle()
	_check_settled()


## A step, the deal, a put back, a shake or an outline is animating.
func is_busy() -> bool:
	return (_step_active or not _queue.is_empty() or not _moving.is_empty() or _shake_left > 0.0 or _cue_left > 0.0
		or _win_cards)


# Read only helpers, for tests and the performance log --------------------------------


func atlas() -> CardAtlas:
	return _atlas


func atlas_texture() -> Texture2D:
	return null if _atlas == null else _atlas.texture()


func card_count() -> int:
	return _nodes.size()


## Every sprite under the cards layer, pooled ones included. It stays at the most cards a deal had.
func sprite_count() -> int:
	return _cards.get_child_count()


func card_sprite(uid: int) -> Sprite2D:
	var node: CardNode = _nodes.get(uid)
	return null if node == null else node.sprite


## Where the card is drawn now, in lpx. An empty rect for an unknown card.
func card_rect(uid: int) -> Rect2:
	var node: CardNode = _nodes.get(uid)
	if node == null:
		return Rect2()
	return Rect2(node.sprite.position - _half, _card_size)


## The face its sprite shows now: true when it shows a face cell, false for the back.
func card_shows_face(uid: int) -> bool:
	var node: CardNode = _nodes.get(uid)
	if node == null or _atlas == null:
		return false
	return node.sprite.region_rect != _atlas.region(_BACK)


func mark_sprite(pile: int) -> Sprite2D:
	if pile < 0 or pile >= _mark_sprites.size():
		return null
	return _mark_sprites[pile]


## From a card's top left to its sprite's position, in lpx.
func sprite_offset() -> Vector2:
	return _half


# Animation --------------------------------------------------------------------------


func _process(delta: float) -> void:
	# The frame after a bake was long: it must not push an animation ahead (ARCH 10.2, 12.2).
	var dt: float = 0.0 if _skip_dt else minf(delta, 0.1)
	_skip_dt = false
	if not _moving.is_empty():
		var i: int = _moving.size() - 1
		while i >= 0:
			if _tick(_moving[i], dt):
				_moving.remove_at(i)
			i -= 1
		if _moving.is_empty():
			_step_active = false
			_run_queue()
	if _shake_left > 0.0:
		_tick_shake(dt)
	if _win_cards or _win_fx_on:
		_tick_win(dt)
	if _cue_left > 0.0:
		_cue_left -= dt
		if _cue_left <= 0.0:
			_cue_left = 0.0
			_cue.visible = false
	if _hint_on and not _reduced:
		_hint_time += dt
		_hint.modulate.a = 0.72 + 0.28 * sin(_hint_time * TAU * HINT_PULSE_PER_SECOND)
	_check_settled()
	_sleep_if_idle()


## One card for one frame. True when it has finished and is at rest.
func _tick(node: CardNode, dt: float) -> bool:
	node.t += dt
	var local: float = node.t - node.delay
	if local < 0.0:
		return false
	if not node.started:
		node.started = true
		node.sprite.visible = true
		if (node.kind & (_K_SLIDE | _K_FLIP)) != 0:
			node.sprite.z_index = node.fly_z
	var f: float = minf(1.0, local / maxf(node.duration, 0.001))
	if f >= 1.0:
		_finish_node(node)
		return true
	if (node.kind & _K_SLIDE) != 0:
		var u: float = 1.0 - f
		node.sprite.position = node.start.lerp(node.rect.position, 1.0 - u * u * u) + _half
	if (node.kind & _K_FLIP) != 0:
		# Turns over about its middle: narrow to nothing, switch the face, widen again.
		if f >= 0.5 and node.shown_up != node.up:
			node.shown_up = node.up
			_set_region(node)
		node.sprite.scale = Vector2(_unit.x * maxf(0.02, absf(1.0 - 2.0 * f)), _unit.y)
	if (node.kind & _K_FADE_IN) != 0:
		node.sprite.modulate.a = f
	elif (node.kind & _K_FADE_OUT) != 0:
		node.sprite.modulate.a = 1.0 - f
	return false


## One frame of the win: each card along its flight, then the effect's clock.
func _tick_win(dt: float) -> void:
	_win_t += dt
	if _win_cards:
		var pending: int = 0
		for i: int in _win_nodes.size():
			if _win_done[i] != 0:
				continue
			var local: float = _win_t - _win_delay[i]
			if local < 0.0:
				pending += 1
				continue
			var f: float = minf(1.0, local / WinPlan.FLY_S)
			_win_place(i, f)
			if f >= 1.0:
				_win_done[i] = 1
			else:
				pending += 1
		if pending == 0:
			_win_cards = false
	if _win_fx_on:
		if _win_t >= WinPlan.FX_S:
			_win_fx_on = false
			_win_fx.end()
		else:
			_win_fx.time = _win_t
			_win_fx.queue_redraw()


## Card i at fraction f of its flight: ease in and out, turning over about its middle if it
## started face down. At f = 1 it is exactly at its target.
func _win_place(i: int, f: float) -> void:
	var node: CardNode = _win_nodes[i]
	var sprite: Sprite2D = node.sprite
	var e: float = 4.0 * f * f * f if f < 0.5 else 1.0 - pow(-2.0 * f + 2.0, 3.0) * 0.5
	if f >= 1.0:
		e = 1.0
	sprite.position = _win_to[i] if f >= 1.0 else _win_from[i].lerp(_win_to[i], e)
	sprite.rotation = _win_rot[i] * e
	var k: float = lerpf(1.0, _win_scale[i], e)
	var squeeze: float = 1.0
	if _win_flip[i] != 0 and f < 1.0:
		if f >= 0.5 and not node.shown_up:
			node.shown_up = true
			_set_region(node)
		squeeze = maxf(0.02, absf(1.0 - 2.0 * f))
	elif _win_flip[i] != 0 and not node.shown_up:
		node.shown_up = true
		_set_region(node)
	sprite.scale = Vector2(_unit.x * k * squeeze, _unit.y * k)


## The cards still flying land at once.
func _finish_win_cards() -> void:
	if not _win_cards:
		return
	for i: int in _win_nodes.size():
		if _win_done[i] == 0:
			_win_place(i, 1.0)
			_win_done[i] = 1
	_win_cards = false


## The win is over: every card back at its place in the game, the effect gone.
func _end_win() -> void:
	_win_fx_on = false
	_win_fx.end()
	_win_cards = false
	if not _win_shown:
		return
	_win_shown = false
	for node: CardNode in _win_nodes:
		_finish_node(node)
	_win_nodes.clear()


func _by_uid(a: CardNode, b: CardNode) -> bool:
	return a.uid < b.uid


func _tick_shake(dt: float) -> void:
	_shake_left -= dt
	if _shake_left <= 0.0:
		_shake_left = 0.0
		for node: CardNode in _shaking:
			_finish_node(node)
		_shaking.clear()
		return
	var f: float = 1.0 - _shake_left / (SHAKE_MS * 0.001)
	var dx: float = SHAKE_AMPLITUDE * (1.0 - f) * sin(f * TAU * SHAKE_CYCLES)
	for node: CardNode in _shaking:
		node.sprite.position = node.rect.position + _half + Vector2(dx, 0.0)


## Starts queued steps until one has something to animate or the queue is empty.
func _run_queue() -> void:
	while not _step_active and not _queue.is_empty():
		var placements: Dictionary = _queue.pop_front()
		_begin_step(placements)


## Works out what one step moves, from where each card is drawn now.
func _begin_step(placements: Dictionary) -> void:
	_end_cues()
	_forget_lifted()  # a dropped card slides on from where the finger left it
	_drop_missing(placements)
	var landing: PackedInt32Array = PackedInt32Array()
	var holders: Array[CardNode] = []  # cards whose compact mark changed and that do not move
	for key: Variant in placements:
		var uid: int = key
		var p: Dictionary = placements[key]
		var card: int = p["card"]
		var rect: Rect2 = p["rect"]
		var z: int = p["z"]
		var pile: int = p["pile"]
		var compact: bool = p.get("compact", false)
		var node: CardNode = _nodes.get(uid)
		if node == null:
			node = _new_node(uid)
			_set_target(node, card, rect, z, pile, compact)
			_finish_node(node)
			continue
		var from: Vector2 = node.sprite.position - _half
		var up: bool = Card.is_up(card)
		var moved: bool = from.distance_squared_to(rect.position) > _MOVE_EPS
		var turned: bool = node.shown_up != up
		var old_pile: int = node.pile
		var mark_changed: bool = node.compact != compact
		_set_target(node, card, rect, z, pile, compact)
		if mark_changed:
			# A card covered or uncovered in this step shows its whole face for the whole step
			# and takes the cell of the step's end when it finishes (ARCH 9.3, 10.2).
			node.shown_compact = false
			_set_region(node)
		if not moved and not turned:
			node.sprite.z_index = z
			if mark_changed:
				holders.append(node)
			continue
		node.start = from
		node.delay = 0.0
		node.t = 0.0
		node.started = false
		if _reduced:
			node.duration = FADE_MS * 0.001
			if moved and pile != old_pile and _is_runs(pile):
				# A completed run fades out where it lies, then shows in the runs area.
				node.kind = _K_FADE_OUT
			else:
				node.kind = _K_FADE_IN
				node.sprite.position = rect.position + _half
				node.sprite.z_index = z
				node.sprite.modulate.a = 0.0
				node.shown_up = up
				_set_region(node)
		else:
			node.kind = (_K_SLIDE if moved else 0) | (_K_FLIP if turned else 0)
			node.duration = STEP_MS * 0.001
			node.fly_z = Z_FLY + z
			if moved and not landing.has(pile):
				landing.append(pile)
		_moving.append(node)
	if landing.size() >= 3:
		landing.sort()
		for node: CardNode in _moving:
			if (node.kind & _K_SLIDE) != 0:
				node.delay = float(landing.find(node.pile)) * ROW_STAGGER_MS * 0.001
	# A completed run leaves one card after another, King first.
	var leaving: Array[CardNode] = []
	for node: CardNode in _moving:
		if (node.kind & _K_SLIDE) != 0 and _is_runs(node.pile):
			leaving.append(node)
	if leaving.size() > 1:
		leaving.sort_custom(_deals_before)
		for i: int in leaving.size():
			leaving[i].delay = float(i) * RUN_STAGGER_MS * 0.001
	# A change of the mark alone is not a move. When the step moves something, the cards that
	# only changed their mark wait in the full face until it ends; otherwise they change now.
	if _moving.is_empty():
		for node: CardNode in holders:
			_finish_node(node)
	else:
		var step_end: float = 0.0
		for node: CardNode in _moving:
			step_end = maxf(step_end, node.delay + node.duration)
		for node: CardNode in holders:
			node.kind = 0
			node.delay = 0.0
			node.duration = step_end
			node.t = 0.0
			node.started = false
			_moving.append(node)
	_step_active = not _moving.is_empty()


## Every card at its place at once. Cards no longer in placements go back to the pool.
func _apply_instant(placements: Dictionary) -> void:
	_forget_lifted()
	_drop_missing(placements)
	for key: Variant in placements:
		var uid: int = key
		var p: Dictionary = placements[key]
		var node: CardNode = _nodes.get(uid)
		if node == null:
			node = _new_node(uid)
		_set_target(node, p["card"], p["rect"], p["z"], p["pile"], p.get("compact", false))
		_finish_node(node)


## Ends every running and queued step, the shake and the outline. Each card ends where its
## last begun step put it. The queue is dropped.
func _end_motion() -> void:
	_finish_win_cards()
	for node: CardNode in _moving:
		_finish_node(node)
	_moving.clear()
	_queue.clear()
	_step_active = false
	_end_cues()


func _end_cues() -> void:
	for node: CardNode in _shaking:
		_finish_node(node)
	_shaking.clear()
	_shake_left = 0.0
	_cue_left = 0.0
	_cue.visible = false


## Lifted cards go back to their place, with no animation.
func _release_lifted() -> void:
	for node: CardNode in _lifted:
		_finish_node(node)
	_forget_lifted()


## The drag is over. The cards stay where they are drawn.
func _forget_lifted() -> void:
	_lifted.clear()
	_lift_from.clear()


func _wake() -> void:
	if not is_processing() and (not _moving.is_empty() or _shake_left > 0.0 or _cue_left > 0.0 or _win_cards or _win_fx_on
			or (_hint_on and not _reduced)):
		set_process(true)


func _sleep_if_idle() -> void:
	if (_moving.is_empty() and _shake_left <= 0.0 and _cue_left <= 0.0 and not _win_cards and not _win_fx_on
			and not (_hint_on and not _reduced)):
		set_process(false)


func _check_settled() -> void:
	if _owe_settled and not is_busy():
		_owe_settled = false
		settled.emit()


# Cards ------------------------------------------------------------------------------


func _set_target(node: CardNode, card: int, rect: Rect2, z: int, pile: int, compact: bool) -> void:
	node.card = card
	node.compact = compact
	node.up = Card.is_up(card)
	node.rect = rect
	node.z = z
	node.pile = pile


## At rest at its target: the face it must show, full alpha, its place and its z.
func _finish_node(node: CardNode) -> void:
	node.kind = 0
	node.started = false
	node.t = 0.0
	node.delay = 0.0
	node.shown_up = node.up
	node.shown_compact = node.compact
	var sprite: Sprite2D = node.sprite
	sprite.position = node.rect.position + _half
	sprite.z_index = node.z
	sprite.rotation = 0.0
	sprite.scale = _unit
	sprite.modulate.a = 1.0
	sprite.visible = true
	_set_region(node)


func _set_region(node: CardNode) -> void:
	if _atlas == null:
		return
	node.sprite.region_rect = _atlas.region(_cell_of(node))


## The atlas cell a card shows: the back, its face, or at Large its compact face.
func _cell_of(node: CardNode) -> int:
	if not node.shown_up:
		return _BACK
	if node.shown_compact and _atlas.has_compact:
		return CardAtlas.COMPACT_FIRST + Card.face(node.card)
	return Card.face(node.card)


func _new_node(uid: int) -> CardNode:
	var node: CardNode = CardNode.new()
	node.uid = uid
	if _pool.is_empty():
		var sprite: Sprite2D = Sprite2D.new()
		sprite.centered = true
		sprite.region_enabled = true
		_cards.add_child(sprite)
		node.sprite = sprite
	else:
		node.sprite = _pool.pop_back()
	node.sprite.texture = atlas_texture()
	node.sprite.visible = false
	_nodes[uid] = node
	return node


func _drop_missing(placements: Dictionary) -> void:
	var gone: Array[int] = []
	for uid: int in _nodes:
		if not placements.has(uid):
			gone.append(uid)
	for uid: int in gone:
		var node: CardNode = _nodes[uid]
		_moving.erase(node)
		_shaking.erase(node)
		node.sprite.visible = false
		node.sprite.z_index = 0
		_pool.append(node.sprite)
		_nodes.erase(uid)


func _union_of(uids: PackedInt32Array) -> Rect2:
	var result: Rect2 = Rect2()
	var first: bool = true
	for uid: int in uids:
		var node: CardNode = _nodes.get(uid)
		if node == null:
			continue
		var rect: Rect2 = Rect2(node.rect.position, _card_size)
		result = rect if first else result.merge(rect)
		first = false
	return result


func _is_stock(pile: int) -> bool:
	if pile < 0 or pile >= _slots.size():
		return false
	var slot: int = _slots[pile]
	return slot == CardArt.Slot.STOCK or slot == CardArt.Slot.STOCK_RECYCLE or slot == CardArt.Slot.STOCK_EMPTY


func _is_runs(pile: int) -> bool:
	return pile >= 0 and pile < _slots.size() and _slots[pile] == CardArt.Slot.RUNS


## Where dealt cards start: the stock pile, or above the middle of the table when the game
## has none (FreeCell).
func _stock_origin() -> Vector2:
	for pile: int in mini(_slots.size(), _piles.size()):
		if _is_stock(pile):
			return _piles[pile].position
	return Vector2(_table_rect.get_center().x - _card_size.x * 0.5, _table_rect.position.y - _card_size.y)


## The order cards are dealt: row by row, left to right (z, then pile).
func _deals_before(a: CardNode, b: CardNode) -> bool:
	if a.z != b.z:
		return a.z < b.z
	return a.pile < b.pile


# Atlas and marks --------------------------------------------------------------------


func _pixel_scale() -> float:
	if pixel_scale_override > 0.0:
		return pixel_scale_override
	if not is_inside_tree():
		return 1.0
	var transform_to_screen: Transform2D = get_viewport().get_final_transform() * get_global_transform_with_canvas()
	return clampf(transform_to_screen.get_scale().x, 0.25, 8.0)


## Draws a new atlas for the current look and card size, switches every sprite to it, then
## frees the old one, so no frame shows a missing card.
func _rebuild_atlas() -> void:
	var old: CardAtlas = _atlas
	var old_half: Vector2 = _half
	_scale = _pixel_scale()
	var fresh: CardAtlas = CardAtlas.plan(_card_size, _scale, _look.size == CardLook.LARGE)
	fresh.bake(_look, self)
	bake_count += 1
	_skip_dt = true
	_atlas = fresh
	_unit = fresh.unit()
	_half = _card_size * 0.5
	var texture: Texture2D = fresh.texture()
	for node: CardNode in _nodes.values():
		node.sprite.texture = texture
		if not _win_shown:
			node.sprite.scale = _unit
		# A card keeps its place; only the sprite's center moves with the cell size.
		node.sprite.position += _half - old_half
		_set_region(node)
	for sprite: Sprite2D in _pool:
		sprite.texture = texture
	for pile: int in _mark_sprites.size():
		_mark_sprites[pile].texture = texture
		_mark_sprites[pile].scale = _unit
		_mark_cells[pile] = -1
		_apply_mark(pile)
	if old != null:
		old.release()
	if OS.is_debug_build() and DisplayServer.get_name() != "headless":
		RenderingServer.frame_post_draw.connect(func() -> void: _log_bake(fresh), CONNECT_ONE_SHOT)


## One line in the log per bake, for the performance numbers (ARCH 12.4).
func _log_bake(atlas_baked: CardAtlas) -> void:
	print("TableView atlas: card %dx%d px, texture %dx%d, %.1f MB, %.1f ms of draw commands, style %s, size %d" % [
		atlas_baked.card_px.x, atlas_baked.card_px.y, atlas_baked.size_px.x, atlas_baked.size_px.y,
		float(atlas_baked.bytes()) / 1048576.0, float(atlas_baked.bake_usec) / 1000.0,
		_look.style, _look.size])


func _ensure_marks(count: int) -> void:
	while _mark_sprites.size() < count:
		var sprite: Sprite2D = Sprite2D.new()
		sprite.centered = true
		sprite.region_enabled = true
		sprite.visible = false
		sprite.scale = _unit
		sprite.texture = atlas_texture()
		_marks.add_child(sprite)
		_mark_sprites.append(sprite)
		_mark_cells.append(-1)


func _place_marks() -> void:
	for pile: int in _mark_sprites.size():
		if pile < _piles.size():
			_mark_sprites[pile].position = _piles[pile].position + _half
		_apply_mark(pile)


## Shows the mark of `pile` (or hides it). Changes the sprite only when its cell changed.
func _apply_mark(pile: int) -> void:
	var sprite: Sprite2D = _mark_sprites[pile]
	var slot: int = _slots[pile] if pile < _slots.size() else -1
	# A cleared TriPeaks spot stays empty wood: the mark draws nothing.
	var cell: int = -1
	if slot >= 0 and slot != CardArt.Slot.SPOT and pile < _piles.size() and _atlas != null:
		cell = CardAtlas.slot_cell(slot)
	if cell == _mark_cells[pile]:
		return
	_mark_cells[pile] = cell
	mark_change_count += 1
	sprite.visible = cell >= 0
	if cell >= 0:
		sprite.region_rect = _atlas.region(cell)


# The table, the hint and the cue ------------------------------------------------------


## The table is far too many draw calls to redraw every frame (the wood is hundreds of lines),
## so it is drawn once into a texture of its own, at device pixels, and shown by one sprite.
## Drawn again when its rect, the pixel scale, the style, the table or high contrast change.
func _rebuild_table() -> void:
	if _table_rect.size.x <= 0.0 or _table_rect.size.y <= 0.0:
		return
	if not (is_inside_tree() or pixel_scale_override > 0.0):
		return
	_table_scale = _pixel_scale()
	table_draw_count += 1
	_skip_dt = true
	var lpx: Vector2i = Vector2i(ceili(_table_rect.size.x - 0.001), ceili(_table_rect.size.y - 0.001))
	var fit: float = minf(_table_scale, minf(float(TABLE_MAX_PX) / float(lpx.x), float(TABLE_MAX_PX) / float(lpx.y)))
	var px: Vector2i = Vector2i(maxi(1, ceili(float(lpx.x) * fit - 0.001)), maxi(1, ceili(float(lpx.y) * fit - 0.001)))
	var sub: SubViewport = SubViewport.new()
	sub.size = px
	sub.size_2d_override = lpx
	sub.size_2d_override_stretch = true
	sub.disable_3d = true
	sub.render_target_update_mode = SubViewport.UPDATE_ONCE
	var canvas: Node2D = Node2D.new()
	canvas.draw.connect(_draw_table_into.bind(canvas, Rect2(Vector2.ZERO, Vector2(lpx)), _look.copy()))
	sub.add_child(canvas)
	add_child(sub)
	var old: SubViewport = _table_view
	_table_view = sub
	_table.texture = sub.get_texture()
	_table.position = _table_rect.position
	_table.scale = Vector2(lpx) / Vector2(px)
	_table.visible = true
	if old != null:
		old.queue_free()
	RenderingServer.frame_post_draw.connect(canvas.queue_free, CONNECT_ONE_SHOT)
	if OS.is_debug_build() and DisplayServer.get_name() != "headless":
		RenderingServer.frame_post_draw.connect(func() -> void: _log_table(px), CONNECT_ONE_SHOT)


func _draw_table_into(canvas: Node2D, rect: Rect2, look: CardLook) -> void:
	var started: int = Time.get_ticks_usec()
	TableArt.draw_table(canvas, rect, look)
	table_bake_usec = Time.get_ticks_usec() - started


func _draw_hint() -> void:
	var glow: Color = Palette.color(_look.style, _look.high_contrast, &"glow")
	var dark: Color = Palette.color(_look.style, _look.high_contrast, &"court_line")
	var radius: float = _card_size.x * 0.1
	if _hint_cards.size != Vector2.ZERO:
		# A solid outline: this is the card, or the group, to move.
		var ring: PackedVector2Array = _round_outline(_hint_cards.grow(6.0), radius + 6.0)
		_hint.draw_polyline(ring, dark, 12.0, true)
		_hint.draw_polyline(ring, glow, 6.0, true)
	if _hint_target.size != Vector2.ZERO:
		# A dashed outline with an arrow: this is where it goes.
		var box: Rect2 = _hint_target.grow(6.0)
		var corners: PackedVector2Array = PackedVector2Array([
			box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
		for i: int in 4:
			var a: Vector2 = corners[i]
			var b: Vector2 = corners[(i + 1) % 4]
			_hint.draw_dashed_line(a, b, dark, 12.0, 22.0, false, true)
		for i: int in 4:
			var a: Vector2 = corners[i]
			var b: Vector2 = corners[(i + 1) % 4]
			_hint.draw_dashed_line(a, b, glow, 6.0, 22.0, false, true)
		var tip: Vector2 = Vector2(box.get_center().x, box.position.y - 6.0)
		var arrow: PackedVector2Array = PackedVector2Array([
			tip + Vector2(-22.0, -34.0), tip + Vector2(22.0, -34.0), tip])
		_hint.draw_colored_polygon(arrow, glow)
		arrow.append(arrow[0])
		_hint.draw_polyline(arrow, dark, 4.0, true)


func _draw_cue() -> void:
	var color: Color = Palette.color(_look.style, _look.high_contrast, &"trim")
	var dark: Color = Palette.color(_look.style, _look.high_contrast, &"court_line")
	var ring: PackedVector2Array = _round_outline(_cue_rect, _card_size.x * 0.1 + 5.0)
	_cue.draw_polyline(ring, dark, 9.0, true)
	_cue.draw_polyline(ring, color, 4.0, true)


## A closed polyline around rect with rounded corners.
func _round_outline(rect: Rect2, radius: float) -> PackedVector2Array:
	var r: float = minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	var points: PackedVector2Array = PackedVector2Array()
	var centers: Array[Vector2] = [
		Vector2(rect.end.x - r, rect.position.y + r), Vector2(rect.end.x - r, rect.end.y - r),
		Vector2(rect.position.x + r, rect.end.y - r), Vector2(rect.position.x + r, rect.position.y + r)]
	for corner: int in 4:
		var first: float = -PI * 0.5 + float(corner) * PI * 0.5
		for step: int in 7:
			var a: float = first + PI * 0.5 * float(step) / 6.0
			points.append(centers[corner] + Vector2(cos(a), sin(a)) * r)
	points.append(points[0])
	return points


func _log_table(px: Vector2i) -> void:
	print("TableView table: texture %dx%d, %.1f MB, %.1f ms of draw commands" % [
		px.x, px.y, float(px.x * px.y * 4) / 1048576.0, float(table_bake_usec) / 1000.0])
