# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name TableLayout extends RefCounted
## Pure geometry for one game and one window: where every pile and every card goes,
## which card or pile is under a finger, and where a drop lands (docs/ARCHITECTURE.md
## sections 9 and 10.3). No drawing, no input, no nodes. Every number is in lpx.
##
## Build it with build(), or with build_sized() when you have the two index heights
## (exactly 60 and 60 for Normal, 110 and 66 for Large, ARCH 9.3) and no CardLook.
##
## Layout, in short:
##   Portrait: a top bar for the HUD, the table, and a bottom band for the HUD buttons
##   (and, in Spider, the stock and the completed runs).
##   Landscape: a 420 lpx side column on the left (right when left handed) holds the HUD
##   (and, in Spider, the stock and the completed runs); the table takes the rest.
##   Klondike, FreeCell and TriPeaks keep their stock, waste, foundations and free cells
##   in a row on the table, in both layouts.
## Left handed play mirrors the side column, the HUD, the stock, the waste, the free
## cells and the foundations. Columns never mirror, and foundations and free cells keep
## their left to right order (docs/design/RULES.md 1.8).

const MARGIN_PORTRAIT: float = 13.0
const MARGIN_LANDSCAPE: float = 16.0
const GAP_NARROW: float = 6.0          # portrait, except Klondike (ARCH 9.2)
const GAP_WIDE: float = 8.0            # Klondike portrait and every landscape (ARCH 9.7, 9.8)
const TOP_BAR: float = 160.0           # portrait HUD bar (ARCH 9.1)
const BOTTOM_BAR: float = 176.0        # portrait bottom band (ARCH 9.1)
const V_GAP: float = 12.0              # space above and below the table, and between rows
const SIDE_WIDTH: float = 420.0        # landscape side column (ARCH 9.8)
const HUD_BUTTON_GAP: float = 12.0
const HUD_BUTTONS: int = 3             # Undo, Hint, Can I still win?
const HUD_TOP_BLOCK: float = 332.0     # landscape: two touch rows for the menu, deal number and score
const MAX_WIDTH_OF_HEIGHT: float = 0.12   # no card wider than this share of the table height
const WASTE_FAN: float = 0.5           # Draw 3 waste: offset between the top cards, in pitches
const WASTE_SHOWN: int = 3
const SLOT_HIT: float = 24.0           # TriPeaks stock and waste: touch area beyond the card, top and bottom
const MIN_SPARE: float = 160.0         # the least spare room worth giving to anything (Layout.MIN_TOUCH)

var mode: StringName = &""
var landscape: bool = false
var left_handed: bool = false
var card_size: Vector2 = Vector2.ZERO
var pitch: float = 0.0                 # column pitch: card width plus gap
var area: Rect2 = Rect2()              # the table: every card lies inside it
var columns: Rect2 = Rect2()           # where the columns (the TriPeaks field) fan: the full height of the zone
var pile_rects: Array[Rect2] = []      # each pile's resting rect for its bottom card, by pile number
var hud_rects: Array[Rect2] = []       # what the HUD may use: no pile or touch area enters them
var spare: Rect2 = Rect2()             # free room the coffee button may use; zero sized when there is none
var strip: float = 60.0                # face up offset that shows the whole index (CardArt.strip_height)
var peek: float = 60.0                 # face up offset that shows the rank (CardArt.peek_height)

var _gap: float = 6.0
var _x0: float = 0.0                   # left edge of slot 0
var _y0: float = 0.0                   # top of the table zone
var _y1: float = 0.0                   # bottom of the table zone
var _col_top: float = 0.0              # top of the columns
var _edge_l: float = 0.0               # outer edges of the zone, where touch areas end
var _edge_r: float = 0.0
var _slots: int = 7
var _fan_dir: float = 1.0              # which way the Draw 3 waste fans
var _touch: Array[Rect2] = []
var _spot_row: PackedInt32Array = PackedInt32Array()   # TriPeaks: the row (1 to 4) of each spot pile, else 0
var _safe: Rect2 = Rect2()


## The contract's entry point: the index heights come from the look's card size
## (CardArt.strip_height and CardArt.peek_height); nothing else of the look is read.
static func build(mode_id: StringName, viewport: Vector2, safe: Rect2, look: CardLook, left_hand: bool) -> TableLayout:
	return build_sized(mode_id, viewport, safe, CardArt.strip_height(look), CardArt.peek_height(look), left_hand)


## A second entry point, for tests and callers that have the heights but no look. Builds the layout, or null for an unknown mode. `strip_height` and `peek_height` are
## CardArt.strip_height(look) and CardArt.peek_height(look) of the current card size.
static func build_sized(mode_id: StringName, viewport: Vector2, safe: Rect2, strip_height: float, peek_height: float, left_hand: bool) -> TableLayout:
	if not Modes.is_mode(mode_id):
		push_error("TableLayout: unknown mode %s" % mode_id)
		return null
	var layout: TableLayout = TableLayout.new()
	layout._setup(mode_id, viewport, safe, strip_height, peek_height, left_hand)
	return layout


## The number of piles of a mode, the same as Board.pile_count().
static func pile_total(mode_id: StringName) -> int:
	match Modes.game_of(mode_id):
		&"klondike":
			return 13
		&"spider":
			return 12
		&"freecell":
			return 16
	return 30


## Offsets, from the top of the column, of every card of a column that has `available`
## lpx of height, by the compression rule of ARCH 9.5. The card height is card_size.y.
func fan_offsets(cards: PackedInt32Array, available: float) -> PackedFloat32Array:
	return _offsets_of(_fan_steps(cards, available), cards.size())


## Which cards of a column are compact (ARCH 9.3, 9.5 step 6): face up, not the top card,
## with an offset to the card above that ended below `strip`, while `peek` is below `strip`.
## One byte per card, 1 for compact. Normal never has any, since its two heights are equal.
func compact_marks(cards: PackedInt32Array, available: float) -> PackedByteArray:
	return _marks_of(cards, _fan_steps(cards, available))


## Offsets from the top of the column of its n cards, from the steps between them.
func _offsets_of(steps: PackedFloat32Array, n: int) -> PackedFloat32Array:
	var ys: PackedFloat32Array = PackedFloat32Array()
	ys.resize(n)
	var y: float = 0.0
	for i: int in n:
		ys[i] = y
		if i < steps.size():
			y += steps[i]
	return ys


func _marks_of(cards: PackedInt32Array, steps: PackedFloat32Array) -> PackedByteArray:
	var marks: PackedByteArray = PackedByteArray()
	marks.resize(cards.size())
	if peek >= strip:
		return marks
	for i: int in steps.size():
		if Card.is_up(cards[i]) and steps[i] < strip:
			marks[i] = 1
	return marks


## The offset from each card to the next one, by the order of ARCH 9.5 steps 1 to 5.
## One entry less than there are cards.
func _fan_steps(cards: PackedInt32Array, available: float) -> PackedFloat32Array:
	var n: int = cards.size()
	var steps: PackedFloat32Array = PackedFloat32Array()   # steps[i]: from card i to card i + 1
	if n == 0:
		return steps
	steps.resize(n - 1)
	var is_up: PackedByteArray = PackedByteArray()
	is_up.resize(n - 1)
	var down_count: int = 0
	var up_count: int = 0
	var total: float = card_size.y
	for i: int in n - 1:
		if Card.is_up(cards[i]):
			is_up[i] = 1
			steps[i] = strip
			up_count += 1
		else:
			steps[i] = CardArt.DOWN
			down_count += 1
		total += steps[i]
	if total > available:   # 2: face down cards close up
		for i: int in n - 1:
			if is_up[i] == 0:
				total += CardArt.DOWN_MIN - steps[i]
				steps[i] = CardArt.DOWN_MIN
	if total > available:   # 3: face up cards show the rank only, deepest first
		for i: int in n - 1:
			if total <= available:
				break
			if is_up[i] == 1 and peek < steps[i]:
				total += peek - steps[i]
				steps[i] = peek
	if total > available:   # 4: then only the edge, deepest first
		for i: int in n - 1:
			if total <= available:
				break
			if is_up[i] == 1 and CardArt.TIGHT < steps[i]:
				total += CardArt.TIGHT - steps[i]
				steps[i] = CardArt.TIGHT
	if total > available and up_count > 0:   # 5: one offset for all, ending at the bottom
		var each: float = maxf(1.0, (available - card_size.y - float(down_count) * CardArt.DOWN_MIN) / float(up_count))
		for i: int in n - 1:
			if is_up[i] == 1:
				steps[i] = each
	return steps


## The shape TableView.show_cards() takes: card uid to {"card", "rect", "z", "pile", "compact"}.
## "compact" is true for the face up column cards that show the compact face (ARCH 9.5 step 6).
func placements(board: Board) -> Dictionary:
	var result: Dictionary = {}
	for pile: int in board.pile_count():
		var n: int = board.size(pile)
		if n == 0:
			continue
		var base: Rect2 = pile_rects[pile]
		var offsets: PackedFloat32Array = PackedFloat32Array()
		var marks: PackedByteArray = PackedByteArray()
		var shown_from: int = 0
		var fans: bool = Modes.draw_count(mode) == 3
		var kind: Board.Kind = board.kind(pile)
		if kind == Board.Kind.COLUMN:
			var column: PackedInt32Array = board.cards(pile)
			var steps: PackedFloat32Array = _fan_steps(column, _y1 - _col_top)
			offsets = _offsets_of(steps, n)
			marks = _marks_of(column, steps)
		elif kind == Board.Kind.WASTE and fans:
			shown_from = maxi(0, n - WASTE_SHOWN)
		for k: int in n:
			var card: int = board.card(pile, k)
			var rect: Rect2 = base
			var z: int = k + 1
			var compact: bool = false
			if kind == Board.Kind.COLUMN:
				rect.position.y += offsets[k]
				compact = marks[k] == 1
			elif kind == Board.Kind.WASTE and fans:
				if k >= shown_from:
					rect.position.x += _fan_dir * WASTE_FAN * pitch * float(k - shown_from)
			elif kind == Board.Kind.SPOT:
				z = _spot_row[pile]
			result[Card.uid(card)] = {"card": card, "rect": rect, "z": z, "pile": pile, "compact": compact}
	return result


## The CardArt.Slot mark under each pile, by pile number, for this board. A stock shows
## STOCK while it holds cards, STOCK_RECYCLE when it is empty and a recycle is legal,
## else STOCK_EMPTY. Every other pile has one fixed mark.
func slots(board: Board) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	for pile: int in board.pile_count():
		match board.kind(pile):
			Board.Kind.STOCK:
				if board.size(pile) > 0:
					result.append(CardArt.Slot.STOCK)
				elif Modes.game_of(board.mode) == &"klondike" and board.size(1) > 0 and Rules.is_legal(board, Move.make(1, 0, board.size(1))):
					result.append(CardArt.Slot.STOCK_RECYCLE)
				else:
					result.append(CardArt.Slot.STOCK_EMPTY)
			Board.Kind.WASTE:
				result.append(CardArt.Slot.WASTE)
			Board.Kind.CELL:
				result.append(CardArt.Slot.CELL)
			Board.Kind.FOUNDATION:
				result.append(CardArt.Slot.FOUNDATION)
			Board.Kind.COLUMN:
				result.append(CardArt.Slot.COLUMN)
			Board.Kind.RUNS:
				result.append(CardArt.Slot.RUNS)
			_:
				result.append(CardArt.Slot.SPOT)
	return result


## The rect of one card in the board as laid out now. An empty rect for no such card.
func card_rect(board: Board, pile: int, index: int) -> Rect2:
	if pile < 0 or pile >= pile_rects.size() or index < 0 or index >= board.size(pile):
		return Rect2()
	var rect: Rect2 = pile_rects[pile]
	var kind: Board.Kind = board.kind(pile)
	if kind == Board.Kind.COLUMN:
		rect.position.y += fan_offsets(board.cards(pile), _y1 - _col_top)[index]
	elif kind == Board.Kind.WASTE and Modes.draw_count(mode) == 3:
		var from_index: int = maxi(0, board.size(pile) - WASTE_SHOWN)
		if index >= from_index:
			rect.position.x += _fan_dir * WASTE_FAN * pitch * float(index - from_index)
	return rect


## The touch area of a pile: its whole share of the row (ARCH 9.6), gaps included.
func touch_rect(pile: int) -> Rect2:
	if pile < 0 or pile >= _touch.size():
		return Rect2()
	return _touch[pile]


## (pile, card index) under point. Index -1 for the stock (a tap on it is a draw, a
## recycle or a deal) and for a pile with no cards. (-1, -1) when nothing is there.
func hit(board: Board, point: Vector2) -> Vector2i:
	if Modes.game_of(mode) == &"tripeaks":
		return _hit_tripeaks(board, point)
	for pile: int in _touch.size():
		if not _touch[pile].has_point(point):
			continue
		var n: int = board.size(pile)
		match board.kind(pile):
			Board.Kind.STOCK:
				return Vector2i(pile, -1)
			Board.Kind.COLUMN:
				if n == 0:
					return Vector2i(pile, -1)
				var ys: PackedFloat32Array = fan_offsets(board.cards(pile), _y1 - _col_top)
				var local_y: float = point.y - pile_rects[pile].position.y
				var k: int = n - 1
				while k > 0 and local_y < ys[k]:
					k -= 1
				return Vector2i(pile, k)
			Board.Kind.WASTE:
				if n > 1 and Modes.draw_count(mode) == 3:
					return Vector2i(pile, _waste_index(board, pile, point.x))
				return Vector2i(pile, n - 1)
			_:
				return Vector2i(pile, n - 1)
	return Vector2i(-1, -1)


## The pile a drop goes to, or -1 (ARCH 9.6). `point` is the center of the dragged group.
## `legal_targets` are the piles the group may legally go to. A point over the group's own
## pile gives from_pile, so the play screen gets Rules.SAME_PILE. A point over a legal pile
## gives that pile. Otherwise the nearest legal pile within one pitch takes it. Otherwise
## the pile under the point, which the rules then refuse, or -1 when the point is over none.
func drop_target(board: Board, point: Vector2, from_pile: int, legal_targets: PackedInt32Array) -> int:
	var under: int = hit(board, point).x
	if under >= 0 and under == from_pile:
		return from_pile
	if under >= 0 and legal_targets.has(under):
		return under
	var best: int = -1
	var best_distance: float = 0.0
	for target: int in legal_targets:
		if target < 0 or target >= _touch.size():
			continue
		var distance: float = _distance(_touch[target], point)
		if distance > pitch:
			continue
		if best < 0 or distance < best_distance or (distance == best_distance and target < best):
			best = target
			best_distance = distance
	if best >= 0:
		return best
	return under


## The card of the Draw 3 fan under x (RULES 4.2.3, 8.1.3). The top card has its own rect with the
## gap's margin on each side, like a single card. A card under it has only the strip of it that
## shows. A point on neither (room beside the fan, when fewer cards show) is the top card's, as in
## Draw 1, where the whole slot is the waste.
func _waste_index(board: Board, pile: int, x: float) -> int:
	var top: int = board.size(pile) - 1
	var top_rect: Rect2 = card_rect(board, pile, top)
	if x >= top_rect.position.x - _gap / 2.0 and x <= top_rect.end.x + _gap / 2.0:
		return top
	var from: int = maxi(0, board.size(pile) - WASTE_SHOWN)
	for k: int in range(top - 1, from - 1, -1):
		var rect: Rect2 = card_rect(board, pile, k)
		if x < rect.position.x or x > rect.end.x:
			continue
		var covered: bool = false
		for above: int in range(k + 1, top + 1):
			var over: Rect2 = card_rect(board, pile, above)
			if x >= over.position.x and x <= over.end.x:
				covered = true
		if not covered:
			return k
	return top


func _distance(rect: Rect2, point: Vector2) -> float:
	var dx: float = maxf(maxf(rect.position.x - point.x, 0.0), point.x - rect.end.x)
	var dy: float = maxf(maxf(rect.position.y - point.y, 0.0), point.y - rect.end.y)
	return sqrt(dx * dx + dy * dy)


func _hit_tripeaks(board: Board, point: Vector2) -> Vector2i:
	if _touch[0].has_point(point):
		return Vector2i(0, -1)
	if _touch[1].has_point(point):
		return Vector2i(1, board.size(1) - 1)
	for pile: int in range(29, 1, -1):   # row 4 first: it lies on top
		if board.size(pile) > 0 and _touch[pile].has_point(point):
			return Vector2i(pile, 0)
	return Vector2i(-1, -1)


# Building ------------------------------------------------------------------------------


func _setup(mode_id: StringName, viewport: Vector2, safe: Rect2, strip_height: float, peek_height: float, left_hand: bool) -> void:
	mode = mode_id
	left_handed = left_hand
	strip = strip_height
	peek = peek_height
	landscape = Layout.is_landscape(viewport)
	_safe = safe
	_fan_dir = -1.0 if left_handed else 1.0
	var game: StringName = Modes.game_of(mode)
	match game:
		&"klondike":
			_slots = 7
		&"freecell":
			_slots = 8
		_:
			_slots = 10
	_gap = GAP_WIDE if (landscape or game == &"klondike") else GAP_NARROW
	var margin: float = MARGIN_LANDSCAPE if landscape else MARGIN_PORTRAIT
	var row_l: float
	var row_r: float
	var band_h: float = BOTTOM_BAR
	# The default (right handed) zone first. Left handed mirrors it below.
	if landscape:
		row_l = _safe.position.x + margin + SIDE_WIDTH + margin
		row_r = _safe.end.x - margin
		_y0 = _safe.position.y + margin
		_y1 = _safe.end.y - margin
		area = _safe
		_edge_l = row_l
		_edge_r = row_r
	else:
		row_l = _safe.position.x + margin
		row_r = _safe.end.x - margin
		_y0 = _safe.position.y + TOP_BAR + V_GAP
		_y1 = _safe.end.y - BOTTOM_BAR - V_GAP
		area = Rect2(_safe.position.x, _safe.position.y + TOP_BAR, _safe.size.x, _safe.size.y - TOP_BAR)
		_edge_l = _safe.position.x
		_edge_r = _safe.end.x
	if left_handed:
		var mirrored_l: float = _safe.position.x + _safe.end.x - row_r
		row_r = _safe.position.x + _safe.end.x - row_l
		row_l = mirrored_l
		var mirrored_edge: float = _safe.position.x + _safe.end.x - _edge_r
		_edge_r = _safe.position.x + _safe.end.x - _edge_l
		_edge_l = mirrored_edge
	var row_w: float = row_r - row_l
	var cw: float = floorf((row_w - float(_slots - 1) * _gap) / float(_slots))
	cw = minf(cw, floorf(MAX_WIDTH_OF_HEIGHT * (_y1 - _y0)))
	if game == &"spider" and landscape:
		cw = minf(cw, floorf((SIDE_WIDTH - _gap) / 2.0))
	cw = maxf(cw, 1.0)
	var ch: float = roundf(cw * CardArt.ASPECT)
	card_size = Vector2(cw, ch)
	pitch = cw + _gap
	var used_w: float = float(_slots) * cw + float(_slots - 1) * _gap
	_x0 = row_l + (row_w - used_w) / 2.0
	# The outer touch areas are never narrower than a pitch.
	_edge_l = minf(_edge_l, _x0 - _gap / 2.0)
	_edge_r = maxf(_edge_r, _x0 + used_w + _gap / 2.0)
	if game == &"spider" and not landscape:
		band_h = maxf(BOTTOM_BAR, ch + 36.0)
		_y1 = _safe.end.y - band_h - V_GAP
	var count: int = pile_total(mode)
	pile_rects.resize(count)
	_touch.resize(count)
	_spot_row.resize(count)
	for pile: int in count:
		pile_rects[pile] = Rect2()
		_touch[pile] = Rect2()
		_spot_row[pile] = 0
	_col_top = _y0
	match game:
		&"klondike":
			_build_klondike()
		&"spider":
			_build_spider()
		&"freecell":
			_build_freecell()
		_:
			_build_tripeaks()
	columns = Rect2(_edge_l, _col_top, _edge_r - _edge_l, _y1 - _col_top)
	if game == &"tripeaks":
		columns = Rect2(_edge_l, _y0, _edge_r - _edge_l, _y1 - _y0)
	_build_hud(game, margin, band_h)


## Where slot `index` starts, in lpx.
func _slot_x(index: int) -> float:
	return _x0 + float(index) * pitch


func _slot_rect(index: int, y: float) -> Rect2:
	return Rect2(_slot_x(index), y, card_size.x, card_size.y)


## The first slot of a block of `length` slots that sits at `first` in the right handed
## layout. Left handed puts the block at the mirrored place; the order inside it stays.
func _mirror_slot(first: int, length: int) -> int:
	if left_handed:
		return _slots - length - first
	return first


## The touch area of slots first to last (inclusive) between top and bottom. The outer
## slots reach the edge of the zone, so a row has no dead space.
func _slot_touch(first: int, last: int, top: float, bottom: float) -> Rect2:
	var left: float = _slot_x(first) - _gap / 2.0
	var right: float = _slot_x(last) + card_size.x + _gap / 2.0
	if first == 0:
		left = _edge_l
	if last == _slots - 1:
		right = _edge_r
	return Rect2(left, top, right - left, bottom - top)


func _set_pile(pile: int, rect: Rect2, touch: Rect2) -> void:
	pile_rects[pile] = rect
	_touch[pile] = touch


func _build_columns(first_pile: int, count: int, top_touch: float) -> void:
	for i: int in count:
		_set_pile(first_pile + i, _slot_rect(i, _col_top), _slot_touch(i, i, top_touch, _y1))


func _build_klondike() -> void:
	_col_top = _y0 + card_size.y + V_GAP
	var row_bottom: float = _col_top - V_GAP / 2.0
	var top: float = area.position.y
	var stock_slot: int = _mirror_slot(0, 1)
	var waste_slot: int = _mirror_slot(1, 1)
	var waste_other: int = waste_slot + int(_fan_dir)
	var found_slot: int = _mirror_slot(3, 4)
	_set_pile(0, _slot_rect(stock_slot, _y0), _slot_touch(stock_slot, stock_slot, top, row_bottom))
	_set_pile(1, _slot_rect(waste_slot, _y0), _slot_touch(mini(waste_slot, waste_other), maxi(waste_slot, waste_other), top, row_bottom))
	for k: int in 4:
		_set_pile(2 + k, _slot_rect(found_slot + k, _y0), _slot_touch(found_slot + k, found_slot + k, top, row_bottom))
	_build_columns(6, 7, row_bottom)


func _build_freecell() -> void:
	_col_top = _y0 + card_size.y + V_GAP
	var row_bottom: float = _col_top - V_GAP / 2.0
	var top: float = area.position.y
	var cell_slot: int = _mirror_slot(0, 4)
	var found_slot: int = _mirror_slot(4, 4)
	for k: int in 4:
		_set_pile(k, _slot_rect(cell_slot + k, _y0), _slot_touch(cell_slot + k, cell_slot + k, top, row_bottom))
		_set_pile(4 + k, _slot_rect(found_slot + k, _y0), _slot_touch(found_slot + k, found_slot + k, top, row_bottom))
	_build_columns(8, 8, row_bottom)


func _build_spider() -> void:
	_col_top = _y0
	_build_columns(1, 10, area.position.y)


func _build_tripeaks() -> void:
	var dy: float = roundf(card_size.y / 2.0)
	var field_h: float = 3.0 * dy + card_size.y
	var group_gap: float = roundf(card_size.y * 0.5)
	var group_h: float = field_h + group_gap + card_size.y
	var top: float = _y0 + maxf(0.0, ((_y1 - _y0) - group_h) / 2.0)
	for k: int in 28:
		var row: int
		var unit: float
		if k < 3:
			row = 1
			unit = 3.0 * float(k) + 1.5
		elif k < 9:
			row = 2
			unit = 3.0 * float((k - 3) >> 1) + 1.0 + float((k - 3) & 1)
		elif k < 18:
			row = 3
			unit = float(k) - 8.5
		else:
			row = 4
			unit = float(k - 18)
		var rect: Rect2 = Rect2(_x0 + unit * pitch, top + float(row - 1) * dy, card_size.x, card_size.y)
		var touch: Rect2 = Rect2(rect.position.x - _gap / 2.0, rect.position.y, rect.size.x + _gap, rect.size.y)
		_set_pile(k + 2, rect, touch)
		_spot_row[k + 2] = row
	var row_y: float = top + field_h + group_gap
	var stock_slot: int = _mirror_slot(0, 1)
	var waste_slot: int = _mirror_slot(2, 1)
	_set_pile(0, _slot_rect(stock_slot, row_y), _hit_around(_slot_rect(stock_slot, row_y)))
	_set_pile(1, _slot_rect(waste_slot, row_y), _hit_around(_slot_rect(waste_slot, row_y)))


## A touch area of at least MIN_SPARE by MIN_SPARE around a card, kept inside the zone.
func _hit_around(card: Rect2) -> Rect2:
	var width: float = maxf(Layout.MIN_TOUCH, pitch)
	var height: float = maxf(Layout.MIN_TOUCH, card.size.y + 2.0 * SLOT_HIT)
	var left: float = card.position.x + card.size.x / 2.0 - width / 2.0
	left = clampf(left, _edge_l, maxf(_edge_l, _edge_r - width))
	return Rect2(left, card.position.y + card.size.y / 2.0 - height / 2.0, width, height)


func _mirror_rect(rect: Rect2) -> Rect2:
	if not left_handed:
		return rect
	return Rect2(_safe.position.x + _safe.end.x - rect.end.x, rect.position.y, rect.size.x, rect.size.y)


## A rect that is spare only when it is big enough for a touch target.
func _spare_rect(rect: Rect2) -> Rect2:
	if rect.size.x < MIN_SPARE or rect.size.y < MIN_SPARE:
		return Rect2()
	return rect


func _build_hud(game: StringName, margin: float, band_h: float) -> void:
	hud_rects = []
	var is_spider: bool = game == &"spider"
	var button_row: float = float(HUD_BUTTONS) * Layout.MIN_TOUCH + float(HUD_BUTTONS - 1) * HUD_BUTTON_GAP
	if not landscape:
		var band_y: float = _safe.end.y - band_h
		hud_rects.append(Rect2(_safe.position.x, _safe.position.y, _safe.size.x, TOP_BAR))
		var x: float = _safe.position.x + margin
		if is_spider:
			var slot_w: float = maxf(Layout.MIN_TOUCH, card_size.x + 12.0)
			var stock_slot: Rect2 = _mirror_rect(Rect2(x, band_y, slot_w, band_h))
			x += slot_w + HUD_BUTTON_GAP
			var runs_slot: Rect2 = _mirror_rect(Rect2(x, band_y, slot_w, band_h))
			x += slot_w + HUD_BUTTON_GAP
			_set_pile(0, _centered(stock_slot), stock_slot)
			_set_pile(11, _centered(runs_slot), runs_slot)
		hud_rects.append(_mirror_rect(Rect2(x, band_y, button_row, band_h)))
		x += button_row + HUD_BUTTON_GAP
		spare = _spare_rect(_mirror_rect(Rect2(x, band_y, _safe.end.x - margin - x, band_h)))
		return
	var side_x: float = _safe.position.x + margin
	var side_y: float = _safe.position.y + margin
	var side_bottom: float = _safe.end.y - margin
	var top_block: Rect2 = Rect2(side_x, side_y, SIDE_WIDTH, HUD_TOP_BLOCK)
	if is_spider:
		var row_h: float = maxf(card_size.y, Layout.MIN_TOUCH)
		var half: float = SIDE_WIDTH / 2.0
		var stock_slot: Rect2 = _mirror_rect(Rect2(side_x, side_bottom - row_h, half, row_h))
		var runs_slot: Rect2 = _mirror_rect(Rect2(side_x + half, side_bottom - row_h, half, row_h))
		_set_pile(0, _centered(stock_slot), stock_slot)
		_set_pile(11, _centered(runs_slot), runs_slot)
		side_bottom -= row_h + V_GAP
	var buttons: Rect2 = Rect2(side_x, side_bottom - button_row, SIDE_WIDTH, button_row)
	var gap_top: float = top_block.end.y + V_GAP
	hud_rects.append(_mirror_rect(top_block))
	hud_rects.append(_mirror_rect(buttons))
	spare = _spare_rect(_mirror_rect(Rect2(side_x, gap_top, SIDE_WIDTH, buttons.position.y - V_GAP - gap_top)))


## A card centered in a slot.
func _centered(slot: Rect2) -> Rect2:
	return Rect2(slot.position.x + (slot.size.x - card_size.x) / 2.0, slot.position.y + (slot.size.y - card_size.y) / 2.0, card_size.x, card_size.y)
