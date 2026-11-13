# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://src/solver/policy.gd"
## Klondike, Draw 1 and Draw 3. Internal to src/solver/.
##
## Talon plays. Stock moves change only the stock and the waste, so they can always be
## made later, just before the waste card they reach is played. So the search never
## makes a stock move on its own: it plays a talon card in one action, made of the stock
## moves that bring it to the top of the waste, then the play. Every winning line can be
## put in that form, so nothing is lost.
##
## The talon is the waste, bottom to top, then the stock, top to bottom. Draws and
## recycles keep its order, and cards only leave it, so at every position the search
## reaches it is a subsequence of the talon at the start, and a bit mask names it. In
## Draw 1 every place of the waste boundary can reach every other with stock moves
## alone, so the key leaves the boundary out. In Draw 3 the boundary decides which cards
## can be reached, so the key keeps the waste size.
##
## Pruning. A safe card that Rules.next_auto_move() would play is the only child: a safe
## card on a foundation is never needed again (RULES 2.4, 12.1.2, 12.1.3). Moves into
## an empty foundation or an empty column go to the first empty one only, since the
## piles of a kind are interchangeable and the key treats them so. A whole column moved
## into an empty column gives the same position, so it is left out. In Draw 1 a safe
## card anywhere in the talon is forced too (see _forced()).
##
## With prune on, children() also keeps only the moves _progress() finds worth trying.
## That can lose the only win, so such a search never answers NO_WIN (policy.gd).

const FOUNDATION_WEIGHT: int = 10
const FACE_DOWN_WEIGHT: int = 10

var _stock: int = 0
var _waste: int = 1
var _f0: int = 2
var _f_end: int = 6
var _c0: int = 6
var _c_end: int = 13
var _draw: int = 1
var _talon_bit: PackedInt32Array = PackedInt32Array()  ## face to its place in the start talon, or -1
var _talon_bytes: int = 0


func setup(root: Board) -> void:
	_stock = root.first(Board.Kind.STOCK)
	_waste = root.first(Board.Kind.WASTE)
	_f0 = root.first(Board.Kind.FOUNDATION)
	_f_end = _f0 + root.count(Board.Kind.FOUNDATION)
	_c0 = root.first(Board.Kind.COLUMN)
	_c_end = _c0 + root.count(Board.Kind.COLUMN)
	_draw = Modes.draw_count(root.mode)
	_talon_bit.resize(64)
	_talon_bit.fill(-1)
	var order: PackedInt32Array = root.cards(_waste)
	var stock: PackedInt32Array = root.cards(_stock)
	var i: int = stock.size() - 1
	while i >= 0:
		order.append(stock[i])
		i -= 1
	for k: int in order.size():
		_talon_bit[order[k] & 63] = k
	@warning_ignore("integer_division")
	_talon_bytes = (order.size() + 7) / 8


## Score: cards on foundations count up, face down cards count down.
func key(board: Board) -> Variant:
	var k: PackedByteArray = PackedByteArray()
	k.resize(4)
	var on_foundations: int = 0
	for f: int in range(_f0, _f_end):
		var n: int = board.size(f)
		if n > 0:
			k[SUIT[board.top(f) & 63]] = n
			on_foundations += n
	var mask: int = 0
	var waste: PackedInt32Array = board.cards(_waste)
	for c: int in waste:
		mask |= 1 << _talon_bit[c & 63]
	for c: int in board.cards(_stock):
		mask |= 1 << _talon_bit[c & 63]
	for b: int in _talon_bytes:
		k.append((mask >> (8 * b)) & 255)
	if _draw != 1:
		k.append(waste.size())
	# Columns with face down cards keep their place: those cards never move, so the pile
	# and their count name them. Columns without any are sorted by their bottom card.
	var face_down: int = 0
	var free: PackedInt32Array = PackedInt32Array()
	for p: int in range(_c0, _c_end):
		var cards: PackedInt32Array = board.cards(p)
		var n: int = cards.size()
		if n == 0:
			continue
		if (cards[0] & 512) != 0:
			free.append((code(cards[0]) << 8) | p)
			continue
		var down: int = 1
		while down < n and (cards[down] & 512) == 0:
			down += 1
		face_down += down
		k.append(128 | p)
		k.append(down)
		k.append(n - down)
		for i: int in range(down, n):
			k.append(code(cards[i]))
	k.append(255)
	free.sort()
	for v: int in free:
		var cards: PackedInt32Array = board.cards(v & 255)
		k.append(cards.size())
		for c: int in cards:
			k.append(code(c))
	last_score = FOUNDATION_WEIGHT * on_foundations - FACE_DOWN_WEIGHT * face_down
	return k


func stock_move(board: Board) -> int:
	var n: int = board.size(_stock)
	if n > 0:
		return Move.make(_stock, _waste, mini(_draw, n))
	return Move.make(_waste, _stock, board.size(_waste))


## Every legal move except stock moves, best first. Talon plays come from expand().
func children(board: Board) -> PackedInt32Array:
	var actions: PackedInt32Array = PackedInt32Array()
	var order: PackedInt64Array = PackedInt64Array()
	var empty_f: int = first_empty(board, _f0, _f_end - _f0)
	var empty_c: int = first_empty(board, _c0, _c_end - _c0)
	for m: int in Rules.legal_moves(board):
		var from: int = m & 63
		var to: int = (m >> 6) & 63
		if from == _stock or to == _stock:
			continue  # stock moves are made as part of talon plays
		if board.size(to) == 0:
			if to < _c0:
				if to != empty_f:
					continue
			elif to != empty_c or (from >= _c0 and ((m >> 12) & 63) == board.size(from)):
				continue
		if prune and not _progress(board, m):
			continue
		add(actions, order, m, _score(board, m))
	return sorted(actions, order)


## For pruning: no card taken down from a foundation, and a column to column move only
## when it turns up a face down card, empties its column, or leaves on top a card that
## can then go to a foundation.
func _progress(board: Board, m: int) -> bool:
	var from: int = m & 63
	var to: int = (m >> 6) & 63
	if from < _c0:
		return from == _waste
	if to < _c0:
		return true
	var below: int = board.size(from) - ((m >> 12) & 63) - 1
	if below < 0 or (board.card(from, below) & 512) == 0:
		return true
	var token: int = Rules.apply(board, m)
	if token < 0:
		return false
	var frees: bool = false
	for f: int in range(_f0, _f_end):
		if Rules.is_legal(board, Move.make(from, f, 1)):
			frees = true
			break
	Rules.revert(board, m, token)
	return frees


## children() plus the talon plays, best first, for a depth first search.
func dfs_children(board: Board) -> PackedInt32Array:
	var forced: int = _forced(board)
	if forced > 0:
		return PackedInt32Array([forced])
	var actions: PackedInt32Array = PackedInt32Array()
	var order: PackedInt64Array = PackedInt64Array()
	for m: int in children(board):
		add(actions, order, m, _score(board, m))
	var empty_f: int = first_empty(board, _f0, _f_end - _f0)
	var empty_c: int = first_empty(board, _c0, _c_end - _c0)
	_walk_talon(board, empty_f, empty_c, actions, order, Callable())
	return sorted(actions, order)


func expand(board: Board, offer: Callable) -> void:
	var forced: int = _forced(board)
	if forced > 0:
		var made: PackedInt32Array = PackedInt32Array()
		var tokens: PackedInt64Array = PackedInt64Array()
		for s: int in forced >> STEP_SHIFT:
			var sm: int = stock_move(board)
			made.append(sm)
			tokens.append(Rules.apply(board, sm))
		var m: int = forced & MOVE_MASK
		var token: int = Rules.apply(board, m)
		if token >= 0:
			offer.call(forced)
			Rules.revert(board, m, token)
		var i: int = made.size() - 1
		while i >= 0:
			Rules.revert(board, made[i], tokens[i])
			i -= 1
		return
	var empty_f: int = first_empty(board, _f0, _f_end - _f0)
	var empty_c: int = first_empty(board, _c0, _c_end - _c0)
	_walk_talon(board, empty_f, empty_c, PackedInt32Array(), PackedInt64Array(), offer)
	super.expand(board, offer)


## The only action worth trying here, or -1. A safe card that Rules.next_auto_move()
## would play now. In Draw 1 also a safe card anywhere in the talon, with the stock moves
## that bring it to the top of the waste: every place of the waste boundary can reach
## every other with stock moves alone, so the position is the same for winning.
func _forced(board: Board) -> int:
	var now: int = Rules.next_auto_move(board)
	if now > 0 or _draw != 1:
		return now
	var total: int = board.size(_stock) + board.size(_waste)
	if total == 0:
		return -1
	var made: PackedInt32Array = PackedInt32Array()
	var tokens: PackedInt64Array = PackedInt64Array()
	var found: int = -1
	var start: int = board.size(_waste)
	while made.size() <= total:
		var sm: int = stock_move(board)
		var token: int = Rules.apply(board, sm)
		if token < 0:
			break
		made.append(sm)
		tokens.append(token)
		var w: int = board.size(_waste)
		if w == start:
			break
		if w > 0:
			var m: int = Rules.next_auto_move(board)
			if m > 0 and (m & 63) == _waste:
				found = m | (made.size() << STEP_SHIFT)
				break
	var i: int = made.size() - 1
	while i >= 0:
		Rules.revert(board, made[i], tokens[i])
		i -= 1
	return found


## Walks the stock moves from here until the waste boundary comes back to a place it has
## been. At each new place, every legal play of the waste's top card, with the stock
## moves that led there, is offered to offer, or added to actions when offer is not
## valid. The current place is covered by children(). The board ends as it began.
func _walk_talon(board: Board, empty_f: int, empty_c: int, actions: PackedInt32Array, order: PackedInt64Array, offer: Callable) -> void:
	var total: int = board.size(_stock) + board.size(_waste)
	if total == 0:
		return
	var seen: PackedByteArray = PackedByteArray()
	seen.resize(total + 1)
	seen[board.size(_waste)] = 1
	var made: PackedInt32Array = PackedInt32Array()
	var tokens: PackedInt64Array = PackedInt64Array()
	var offering: bool = offer.is_valid()
	while true:
		var sm: int = stock_move(board)
		var token: int = Rules.apply(board, sm)
		if token < 0:
			break
		made.append(sm)
		tokens.append(token)
		var w: int = board.size(_waste)
		if seen[w] != 0:
			break
		seen[w] = 1
		if w == 0:
			continue
		var steps: int = made.size() << STEP_SHIFT
		for t: int in range(_f0, _c_end):
			if board.size(t) == 0 and t != empty_f and t != empty_c:
				continue
			var m: int = Move.make(_waste, t, 1)
			if not Rules.is_legal(board, m):
				continue
			if not offering:
				add(actions, order, m | steps, _score(board, m) - made.size())
				continue
			var play: int = Rules.apply(board, m)
			if play >= 0:
				offer.call(m | steps)
				Rules.revert(board, m, play)
	var i: int = made.size() - 1
	while i >= 0:
		Rules.revert(board, made[i], tokens[i])
		i -= 1


## Ordering among positions that score the same. Foundation plays first, then plays that
## turn up a face down card (more face down cards under it first), then waste cards to
## columns, then the rest. Taking a card down from a foundation comes last.
func _score(board: Board, m: int) -> int:
	var from: int = m & 63
	var to: int = (m >> 6) & 63
	var count: int = (m >> 12) & 63
	if from == _waste:
		return 1000 if to < _c0 else 300
	if from < _c0:
		return -1000
	var n: int = board.size(from)
	var below: int = n - count - 1
	var flip: int = 0
	if below >= 0 and (board.card(from, below) & 512) == 0:
		flip = 600 + below
	if to < _c0:
		return 1000 + flip
	if flip > 0:
		return flip
	return 100 if below < 0 else 0
