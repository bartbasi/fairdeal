# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://src/solver/policy.gd"
## FreeCell. Internal to src/solver/.
##
## Key: each suit's foundation height, the free cell cards sorted, and the columns
## sorted by their bottom card. Free cells, foundations and columns are each
## interchangeable under the rules, so these positions can be won exactly alike.
##
## Pruning. A safe card that Rules.next_auto_move() would play is the only child: both
## cards that could ever sit on it are already on foundations, which cards never leave
## (RULES 2.4, 6.4.7, 12.1.2). Moves into an empty free cell, foundation or column go to
## the first empty one only. A whole column moved into an empty column gives the same
## position, so it is left out.

const FOUNDATION_WEIGHT: int = 10
const BURIED_WEIGHT: int = 2
const FREE_CELL_WEIGHT: int = 2
const EMPTY_COLUMN_WEIGHT: int = 4

var _cell0: int = 0
var _cell_end: int = 4
var _f0: int = 4
var _f_end: int = 8
var _c0: int = 8
var _c_end: int = 16


func setup(root: Board) -> void:
	_cell0 = root.first(Board.Kind.CELL)
	_cell_end = _cell0 + root.count(Board.Kind.CELL)
	_f0 = root.first(Board.Kind.FOUNDATION)
	_f_end = _f0 + root.count(Board.Kind.FOUNDATION)
	_c0 = root.first(Board.Kind.COLUMN)
	_c_end = _c0 + root.count(Board.Kind.COLUMN)


## Score: cards on foundations count up; so do empty free cells and empty columns. The
## cards on top of each suit's next foundation card count down.
func key(board: Board) -> Variant:
	var k: PackedByteArray = PackedByteArray()
	k.resize(4)
	var heights: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
	var on_foundations: int = 0
	for f: int in range(_f0, _f_end):
		var n: int = board.size(f)
		if n > 0:
			var s: int = SUIT[board.top(f) & 63]
			k[s] = n
			heights[s] = n
			on_foundations += n
	var cells: PackedInt32Array = PackedInt32Array()
	for p: int in range(_cell0, _cell_end):
		if board.size(p) > 0:
			cells.append(code(board.top(p)))
	cells.sort()
	k.append(cells.size())
	for c: int in cells:
		k.append(c)
	var columns: PackedInt32Array = PackedInt32Array()
	var empty_columns: int = 0
	for p: int in range(_c0, _c_end):
		var bottom: int = board.card(p, 0)
		if bottom >= 0:
			columns.append((code(bottom) << 8) | p)
		else:
			empty_columns += 1
	columns.sort()
	var buried: int = 0
	for v: int in columns:
		var cards: PackedInt32Array = board.cards(v & 255)
		var n: int = cards.size()
		k.append(n)
		for i: int in n:
			var face: int = cards[i] & 63
			k.append(code(cards[i]))
			if RANK[face] == heights[SUIT[face]] + 1:
				buried += n - 1 - i
	last_score = FOUNDATION_WEIGHT * on_foundations - BURIED_WEIGHT * buried \
		+ FREE_CELL_WEIGHT * (_cell_end - _cell0 - cells.size()) + EMPTY_COLUMN_WEIGHT * empty_columns
	return k


func children(board: Board) -> PackedInt32Array:
	var actions: PackedInt32Array = PackedInt32Array()
	var order: PackedInt64Array = PackedInt64Array()
	var empty_cell: int = first_empty(board, _cell0, _cell_end - _cell0)
	var empty_f: int = first_empty(board, _f0, _f_end - _f0)
	var empty_c: int = first_empty(board, _c0, _c_end - _c0)
	for m: int in Rules.legal_moves(board):
		var from: int = m & 63
		var to: int = (m >> 6) & 63
		if board.size(to) == 0:
			if to < _f0:
				if to != empty_cell:
					continue
			elif to < _c0:
				if to != empty_f:
					continue
			elif to != empty_c or (from >= _c0 and ((m >> 12) & 63) == board.size(from)):
				continue
		add(actions, order, m, _score(board, m))
	return sorted(actions, order)


func expand(board: Board, offer: Callable) -> void:
	var forced: int = Rules.next_auto_move(board)
	if forced > 0:
		var token: int = Rules.apply(board, forced)
		if token >= 0:
			offer.call(forced)
			Rules.revert(board, forced, token)
		return
	super.expand(board, offer)


## Ordering among positions that score the same. Foundation plays first, then free cell
## cards to columns, then column moves onto cards (one that empties its column first,
## one that leaves a card it could sit on last), then moves into empty columns, then
## moves into free cells.
func _score(board: Board, m: int) -> int:
	var from: int = m & 63
	var to: int = (m >> 6) & 63
	var count: int = (m >> 12) & 63
	if to >= _f0 and to < _f_end:
		return 1000
	if from < _f0:
		return 400 if board.size(to) > 0 else 50
	var n: int = board.size(from)
	var below: int = n - count - 1
	var s: int = 0
	if to < _f0:
		s = -100
	elif board.size(to) > 0:
		s = 100
	else:
		s = -50
	if below < 0:
		if to >= _c0:
			s += 150
	else:
		var under: int = board.card(from, below) & 63
		var group: int = board.card(from, below + 1) & 63
		if RED[under] != RED[group] and RANK[under] == RANK[group] + 1:
			s -= 250
	return s
