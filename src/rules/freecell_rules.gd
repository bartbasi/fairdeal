# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name FreeCellRules extends RefCounted
## FreeCell (RULES 6, 9.5, 12, 13). Internal to src/rules/: other areas call Rules.
## Piles: 0 to 3 free cells, 4 to 7 foundations, 8 to 15 columns.

const CELL0: int = 0
const F0: int = 4  ## first foundation
const C0: int = 8  ## first column
const PILES: int = 16

const RANK: PackedInt32Array = Card.RANK_OF
const SUIT: PackedInt32Array = Card.SUIT_OF
const RED: PackedInt32Array = Card.RED_OF


## RULES 6.3.1: an empty foundation takes any Ace, otherwise the next rank of its suit.
static func _fits_foundation(board: Board, f: int, card: int) -> bool:
	var n: int = board._n[f]
	if n == 0:
		return RANK[card & 63] == 1
	var top: int = board._cards[board._base[f] + n - 1] & 63
	return SUIT[top] == SUIT[card & 63] and RANK[top] + 1 == RANK[card & 63]


## RULES 6.4.1: onto a column whose top card is opposite in color and one rank higher, or
## into an empty column.
static func _accepts(board: Board, pile: int, bottom: int) -> bool:
	var n: int = board._n[pile]
	if n == 0:
		return true
	var top: int = board._cards[board._base[pile] + n - 1]
	return RED[top & 63] != RED[bottom & 63] and RANK[top & 63] == RANK[bottom & 63] + 1


## How many cards at the top of a column form a sequence: opposite colors, each one rank
## lower than the card under it (RULES 6.4.4).
static func _group_len(board: Board, pile: int) -> int:
	var n: int = board._n[pile]
	if n == 0:
		return 0
	var b: int = board._base[pile]
	var above: int = board._cards[b + n - 1]
	var u: int = 1
	while u < n:
		var below: int = board._cards[b + n - 1 - u]
		if RED[above & 63] == RED[below & 63] or RANK[below & 63] != RANK[above & 63] + 1:
			break
		above = below
		u += 1
	return u


## RULES 6.4.3: x is the limit onto a card, (F + 1) x 2^E with E every empty column. y is
## the limit into an empty column, which does not count itself. y is 0 with no empty column.
static func limits(board: Board) -> Vector2i:
	var free_cells: int = 0
	for i: int in range(CELL0, F0):
		if board._n[i] == 0:
			free_cells += 1
	var empty_columns: int = 0
	for c: int in range(C0, PILES):
		if board._n[c] == 0:
			empty_columns += 1
	var onto: int = (free_cells + 1) << empty_columns
	var into: int = 0
	if empty_columns > 0:
		into = (free_cells + 1) << (empty_columns - 1)
	return Vector2i(onto, into)


static func legal_moves(board: Board) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	var lim: Vector2i = limits(board)
	for p: int in range(CELL0, F0):
		if board._n[p] == 0:
			continue
		var card: int = board._cards[board._base[p]]
		for f: int in range(F0, C0):
			if _fits_foundation(board, f, card):
				out.append(Move.make(p, f, 1))
		for t: int in range(C0, PILES):
			if _accepts(board, t, card):
				out.append(Move.make(p, t, 1))
	for c: int in range(C0, PILES):
		var n: int = board._n[c]
		if n == 0:
			continue
		var b: int = board._base[c]
		var top: int = board._cards[b + n - 1]
		var u: int = _group_len(board, c)
		for i: int in range(CELL0, F0):
			if board._n[i] == 0:
				out.append(Move.make(c, i, 1))
		for f: int in range(F0, C0):
			if _fits_foundation(board, f, top):
				out.append(Move.make(c, f, 1))
		var top_rank: int = RANK[top & 63]
		for t: int in range(C0, PILES):
			if t == c:
				continue
			var tn: int = board._n[t]
			if tn == 0:
				for k: int in range(1, mini(u, lim.y) + 1):
					out.append(Move.make(c, t, k))
				continue
			var k: int = RANK[board._cards[board._base[t] + tn - 1] & 63] - top_rank
			if k >= 1 and k <= u and k <= lim.x and _accepts(board, t, board._cards[b + n - k]):
				out.append(Move.make(c, t, k))
	return out


static func is_legal(board: Board, move: int) -> bool:
	var from: int = move & 63
	var to: int = (move >> 6) & 63
	var count: int = (move >> 12) & 63
	if from >= PILES or to >= PILES or from == to or count < 1:
		return false
	var n: int = board._n[from]
	if from < F0:
		if n == 0 or count != 1:
			return false
		var card: int = board._cards[board._base[from]]
		if to < F0:
			return false
		if to < C0:
			return _fits_foundation(board, to, card)
		return _accepts(board, to, card)
	if from < C0:
		return false  # RULES 6.4.7: cards never come back down from a foundation
	if count > n or count > _group_len(board, from):
		return false
	var bottom: int = board._cards[board._base[from] + n - count]
	if to < F0:
		return count == 1 and board._n[to] == 0
	if to < C0:
		return count == 1 and _fits_foundation(board, to, bottom)
	if not _accepts(board, to, bottom):
		return false
	var lim: Vector2i = limits(board)
	if board._n[to] == 0:
		return count <= lim.y
	return count <= lim.x


static func apply(board: Board, move: int) -> int:
	var from: int = move & 63
	var to: int = (move >> 6) & 63
	var count: int = (move >> 12) & 63
	var fb: int = board._base[from]
	var fn: int = board._n[from]
	var tb: int = board._base[to]
	var tn: int = board._n[to]
	var start: int = fb + fn - count
	for i: int in count:
		board._cards[tb + tn + i] = board._cards[start + i]
		board._cards[start + i] = 0
	board._n[from] = fn - count
	board._n[to] = tn + count
	var points: int = Scoring.FREECELL_TO_FOUNDATION if (to >= F0 and to < C0) else 0
	return Rules._token(points, false, false, 0, 0)


static func revert(board: Board, move: int, _token: int) -> void:
	var from: int = move & 63
	var to: int = (move >> 6) & 63
	var count: int = (move >> 12) & 63
	var fb: int = board._base[from]
	var fn: int = board._n[from]
	var tb: int = board._base[to]
	var tn: int = board._n[to]
	var start: int = tb + tn - count
	for i: int in count:
		board._cards[fb + fn + i] = board._cards[start + i]
		board._cards[start + i] = 0
	board._n[from] = fn + count
	board._n[to] = tn - count


## RULES 6.5.1: all 52 cards on the foundations.
static func is_won(board: Board) -> bool:
	for f: int in range(F0, C0):
		if board._n[f] != 13:
			return false
	return true


## OK, or NOT_MOVABLE, OVER_LIMIT or EMPTY (RULES 6.4.9, 6.4.7, 13.2.5).
static func can_lift(board: Board, pile: int, index: int) -> int:
	var n: int = board._n[pile]
	if n == 0 or index < 0 or index >= n:
		return Rules.EMPTY
	if pile < F0:
		return Rules.OK
	if pile < C0:
		return Rules.NOT_MOVABLE
	if index < n - _group_len(board, pile):
		return Rules.NOT_MOVABLE
	if n - index > limits(board).x:
		return Rules.OVER_LIMIT
	return Rules.OK


## RULES 13.1.10 to 13.1.12: the move for a tap, or a refusal code.
static func tap(board: Board, pile: int, index: int) -> int:
	var lift: int = can_lift(board, pile, index)
	if lift != Rules.OK:
		return lift
	var count: int = board._n[pile] - index
	var bottom: int = board._cards[board._base[pile] + index]
	if count == 1:
		for f: int in range(F0, C0):
			if _fits_foundation(board, f, bottom):
				return Move.make(pile, f, 1)
	for t: int in range(C0, PILES):
		if t != pile and board._n[t] > 0 and _accepts(board, t, bottom):
			return Move.make(pile, t, count)
	if pile >= C0:
		if count == 1:
			for i: int in range(CELL0, F0):
				if board._n[i] == 0:
					return Move.make(pile, i, 1)
		if index > 0:  # RULES 10.4.1: never a pointless move
			var into: int = limits(board).y
			for t: int in range(C0, PILES):
				if t != pile and board._n[t] == 0:
					if count <= into:
						return Move.make(pile, t, count)
					break
	else:
		for t: int in range(C0, PILES):
			if board._n[t] == 0:
				return Move.make(pile, t, 1)
	return Rules.NO_TARGET


## The foundation a card would go to: the leftmost empty one for an Ace, else the one
## holding its suit. Minus one when none fits.
static func _foundation_for(board: Board, card: int) -> int:
	for f: int in range(F0, C0):
		if _fits_foundation(board, f, card):
			return f
	return -1


## RULES 12.1.2: a card that fits a foundation now is safe when it is an Ace or a 2, or
## when both foundations of the opposite color hold at least its rank minus 1.
static func next_auto_move(board: Board) -> int:
	var h: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
	for f: int in range(F0, C0):
		var fn: int = board._n[f]
		if fn > 0:
			h[SUIT[board._cards[board._base[f] + fn - 1] & 63]] = fn
	var best_rank: int = 99
	var best_move: int = -1
	for p: int in range(CELL0, PILES):
		if p >= F0 and p < C0:
			continue
		var n: int = board._n[p]
		if n == 0:
			continue
		var card: int = board._cards[board._base[p] + n - 1]
		var r: int = RANK[card & 63]
		if r >= best_rank:
			continue
		var f: int = _foundation_for(board, card)
		if f < 0:
			continue
		if r > 2:
			var a: int = 0
			var b: int = 3
			if RED[card & 63] == 0:
				a = 1
				b = 2
			if h[a] < r - 1 or h[b] < r - 1:
				continue
		best_rank = r
		best_move = Move.make(p, f, 1)
	return best_move


## RULES 12.2.4 and 12.2.8: offered when in every column each card is lower than or equal
## in rank to the card under it. The play moves the lowest rank card that can go up.
static func finish_line(board: Board) -> PackedInt32Array:
	var line: PackedInt32Array = PackedInt32Array()
	if is_won(board):
		return line
	for c: int in range(C0, PILES):
		var n: int = board._n[c]
		for i: int in range(1, n):
			if RANK[board._cards[board._base[c] + i] & 63] > RANK[board._cards[board._base[c] + i - 1] & 63]:
				return line
	var b: Board = board.copy()
	var guard: int = 0
	while not is_won(b):
		guard += 1
		if guard > 100:
			return PackedInt32Array()
		var best_rank: int = 99
		var best_move: int = -1
		for p: int in range(CELL0, PILES):
			if p >= F0 and p < C0:
				continue
			var n: int = b._n[p]
			if n == 0:
				continue
			var card: int = b._cards[b._base[p] + n - 1]
			var r: int = RANK[card & 63]
			if r >= best_rank:
				continue
			var f: int = _foundation_for(b, card)
			if f < 0:
				continue
			best_rank = r
			best_move = Move.make(p, f, 1)
		if best_move < 0:
			return PackedInt32Array()
		apply(b, best_move)
		line.append(best_move)
	return line
