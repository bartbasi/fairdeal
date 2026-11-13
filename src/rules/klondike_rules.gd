# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name KlondikeRules extends RefCounted
## Klondike, Draw 1 and Draw 3 (RULES 4, 9.3, 12, 13). Internal to src/rules/: other
## areas call Rules. Piles: 0 stock, 1 waste, 2 to 5 foundations, 6 to 12 columns.

const STOCK: int = 0
const WASTE: int = 1
const F0: int = 2  ## first foundation
const C0: int = 6  ## first column
const PILES: int = 13

const RANK: PackedInt32Array = Card.RANK_OF
const SUIT: PackedInt32Array = Card.SUIT_OF
const RED: PackedInt32Array = Card.RED_OF


## RULES 4.4.2 and 4.1.2: an empty foundation takes any Ace, otherwise the next rank of
## its own suit.
static func _fits_foundation(board: Board, f: int, card: int) -> bool:
	var n: int = board._n[f]
	if n == 0:
		return RANK[card & 63] == 1
	var top: int = board._cards[board._base[f] + n - 1] & 63
	return SUIT[top] == SUIT[card & 63] and RANK[top] + 1 == RANK[card & 63]


## RULES 4.3.2 and 4.3.3: can a group whose bottom card is bottom go onto column pile.
static func _accepts(board: Board, pile: int, bottom: int) -> bool:
	var n: int = board._n[pile]
	if n == 0:
		return RANK[bottom & 63] == 13
	var top: int = board._cards[board._base[pile] + n - 1]
	return (top & 512) != 0 and RED[top & 63] != RED[bottom & 63] and RANK[top & 63] == RANK[bottom & 63] + 1


## How many cards at the top of a column are face up and form a sequence (RULES 4.3.1).
static func _group_len(board: Board, pile: int) -> int:
	var n: int = board._n[pile]
	if n == 0:
		return 0
	var b: int = board._base[pile]
	var above: int = board._cards[b + n - 1]
	if (above & 512) == 0:
		return 0
	var u: int = 1
	while u < n:
		var below: int = board._cards[b + n - 1 - u]
		if (below & 512) == 0:
			break
		if RED[above & 63] == RED[below & 63] or RANK[below & 63] != RANK[above & 63] + 1:
			break
		above = below
		u += 1
	return u


static func legal_moves(board: Board) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	var stock_n: int = board._n[STOCK]
	var waste_n: int = board._n[WASTE]
	if stock_n > 0:
		out.append(Move.make(STOCK, WASTE, mini(board._draw, stock_n)))
	if waste_n > 0:
		if stock_n == 0:
			out.append(Move.make(WASTE, STOCK, waste_n))
		var w: int = board._cards[board._base[WASTE] + waste_n - 1]
		for f: int in range(F0, C0):
			if _fits_foundation(board, f, w):
				out.append(Move.make(WASTE, f, 1))
		for t: int in range(C0, PILES):
			if _accepts(board, t, w):
				out.append(Move.make(WASTE, t, 1))
	for f: int in range(F0, C0):
		var fn: int = board._n[f]
		if fn == 0:
			continue
		var top: int = board._cards[board._base[f] + fn - 1]
		for t: int in range(C0, PILES):
			if _accepts(board, t, top):
				out.append(Move.make(f, t, 1))
	for c: int in range(C0, PILES):
		var n: int = board._n[c]
		if n == 0:
			continue
		var u: int = _group_len(board, c)
		if u == 0:
			continue
		var b: int = board._base[c]
		var top: int = board._cards[b + n - 1]
		for f: int in range(F0, C0):
			if _fits_foundation(board, f, top):
				out.append(Move.make(c, f, 1))
		var top_rank: int = RANK[top & 63]
		for t: int in range(C0, PILES):
			if t == c:
				continue
			var tn: int = board._n[t]
			var k: int
			if tn == 0:
				k = 14 - top_rank  # a King at the bottom of the group
			else:
				k = RANK[board._cards[board._base[t] + tn - 1] & 63] - top_rank
			if k >= 1 and k <= u and _accepts(board, t, board._cards[b + n - k]):
				out.append(Move.make(c, t, k))
	return out


static func is_legal(board: Board, move: int) -> bool:
	var from: int = move & 63
	var to: int = (move >> 6) & 63
	var count: int = (move >> 12) & 63
	if from >= PILES or to >= PILES or from == to or count < 1:
		return false
	var n: int = board._n[from]
	if from == STOCK:
		return to == WASTE and n > 0 and count == mini(board._draw, n)
	if from == WASTE:
		if to == STOCK:
			return board._n[STOCK] == 0 and n > 0 and count == n
		if n == 0 or count != 1:
			return false
		var w: int = board._cards[board._base[WASTE] + n - 1]
		if to < C0:
			return _fits_foundation(board, to, w)
		return _accepts(board, to, w)
	if to == STOCK or to == WASTE:
		return false
	if from < C0:
		if n == 0 or count != 1 or to < C0:
			return false
		return _accepts(board, to, board._cards[board._base[from] + n - 1])
	if count > n or count > _group_len(board, from):
		return false
	var bottom: int = board._cards[board._base[from] + n - count]
	if to < C0:
		return count == 1 and _fits_foundation(board, to, bottom)
	return _accepts(board, to, bottom)


## Plays the move. The caller has checked that it is legal.
static func apply(board: Board, move: int) -> int:
	var from: int = move & 63
	var to: int = (move >> 6) & 63
	var count: int = (move >> 12) & 63
	var prev_held: int = board.held
	if from == STOCK:
		for i: int in count:
			_move_one(board, STOCK, WASTE, true)
		return Rules._token(0, false, false, 0, prev_held + 1)
	if from == WASTE and to == STOCK:
		for i: int in count:
			_move_one(board, WASTE, STOCK, false)
		return Rules._token(0, false, false, 0, prev_held + 1)
	var fb: int = board._base[from]
	var fn: int = board._n[from]
	var tb: int = board._base[to]
	var tn: int = board._n[to]
	var start: int = fb + fn - count
	var new_held: int = prev_held
	if prev_held >= 0:
		for i: int in count:
			if (board._cards[start + i] & 511) == prev_held:
				new_held = -1
		if tn > 0 and (board._cards[tb + tn - 1] & 511) == prev_held:
			new_held = -1
	if from >= F0 and from < C0:
		new_held = board._cards[start] & 511  # taken down from a foundation: now held (RULES 12.1.7)
	var points: int = 0
	if to < C0:
		points = Scoring.KLONDIKE_TO_FOUNDATION
	elif from == WASTE:
		points = Scoring.KLONDIKE_WASTE_TO_COLUMN
	elif from < C0:
		points = Scoring.KLONDIKE_FROM_FOUNDATION
	for i: int in count:
		board._cards[tb + tn + i] = board._cards[start + i]
		board._cards[start + i] = 0
	board._n[from] = fn - count
	board._n[to] = tn + count
	var flipped: bool = false
	if from >= C0 and fn > count:
		var idx: int = start - 1
		var below: int = board._cards[idx]
		if (below & 512) == 0:
			board._cards[idx] = below | 512
			flipped = true
			points += Scoring.KLONDIKE_FLIP
	board.held = new_held
	return Rules._token(points, flipped, flipped, 0, prev_held + 1)


## Moves the top card of one pile to the top of another, turning it face up or down.
static func _move_one(board: Board, from: int, to: int, face_up: bool) -> void:
	var fn: int = board._n[from]
	var src: int = board._base[from] + fn - 1
	var card: int = board._cards[src]
	board._cards[src] = 0
	board._n[from] = fn - 1
	var tn: int = board._n[to]
	board._cards[board._base[to] + tn] = (card | 512) if face_up else (card & 511)
	board._n[to] = tn + 1


static func revert(board: Board, move: int, token: int) -> void:
	var from: int = move & 63
	var to: int = (move >> 6) & 63
	var count: int = (move >> 12) & 63
	if from == STOCK:
		for i: int in count:
			_move_one(board, WASTE, STOCK, false)
		return
	if from == WASTE and to == STOCK:
		for i: int in count:
			_move_one(board, STOCK, WASTE, true)
		return
	var fb: int = board._base[from]
	var fn: int = board._n[from]
	if (token & Rules.TOKEN_OWN_FLIP) != 0:
		var idx: int = fb + fn - 1
		board._cards[idx] = board._cards[idx] & 511
	var tb: int = board._base[to]
	var tn: int = board._n[to]
	var start: int = tb + tn - count
	for i: int in count:
		board._cards[fb + fn + i] = board._cards[start + i]
		board._cards[start + i] = 0
	board._n[from] = fn + count
	board._n[to] = tn - count
	board.held = ((token >> Rules.TOKEN_EXTRA_SHIFT) & 1023) - 1


## RULES 4.5.1: all 52 cards on the foundations.
static func is_won(board: Board) -> bool:
	for f: int in range(F0, C0):
		if board._n[f] != 13:
			return false
	return true


## OK, or FACE_DOWN, NOT_MOVABLE or EMPTY (RULES 13.2.5, 4.2.3, 4.3.1, 4.4.3).
static func can_lift(board: Board, pile: int, index: int) -> int:
	var n: int = board._n[pile]
	if pile == STOCK:
		return Rules.EMPTY if n == 0 else Rules.FACE_DOWN
	if n == 0 or index < 0 or index >= n:
		return Rules.EMPTY
	if pile < C0:
		return Rules.OK if index == n - 1 else Rules.NOT_MOVABLE
	if (board._cards[board._base[pile] + index] & 512) == 0:
		return Rules.FACE_DOWN
	if index < n - _group_len(board, pile):
		return Rules.NOT_MOVABLE
	return Rules.OK


## RULES 13.1.1 to 13.1.8: the move for a tap, or a refusal code.
static func tap(board: Board, pile: int, index: int) -> int:
	if pile == STOCK:
		var stock_n: int = board._n[STOCK]
		if stock_n > 0:
			return Move.make(STOCK, WASTE, mini(board._draw, stock_n))
		var waste_n: int = board._n[WASTE]
		if waste_n > 0:
			return Move.make(WASTE, STOCK, waste_n)
		return Rules.EMPTY
	var lift: int = can_lift(board, pile, index)
	if lift != Rules.OK:
		return lift
	var n: int = board._n[pile]
	var count: int = n - index
	var bottom: int = board._cards[board._base[pile] + index]
	if pile == WASTE or pile >= C0:
		if count == 1:
			for f: int in range(F0, C0):
				if _fits_foundation(board, f, bottom):
					return Move.make(pile, f, 1)
	for t: int in range(C0, PILES):
		if t != pile and board._n[t] > 0 and _accepts(board, t, bottom):
			return Move.make(pile, t, count)
	if RANK[bottom & 63] == 13 and not (pile >= C0 and index == 0):  # RULES 10.4.1: never a pointless move
		for t: int in range(C0, PILES):
			if t != pile and board._n[t] == 0:
				return Move.make(pile, t, count)
	return Rules.NO_TARGET


## Height of each suit's foundation, indexed by suit. 0 when the suit has none.
static func _heights(board: Board) -> PackedInt32Array:
	var h: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
	for f: int in range(F0, C0):
		var n: int = board._n[f]
		if n > 0:
			h[SUIT[board._cards[board._base[f] + n - 1] & 63]] = n
	return h


## The foundation a card would go to: the leftmost empty one for an Ace, else the one
## holding its suit. Minus one when none fits.
static func _foundation_for(board: Board, card: int) -> int:
	for f: int in range(F0, C0):
		if _fits_foundation(board, f, card):
			return f
	return -1


## RULES 12.1.2: a card that fits a foundation now is safe when it is an Ace or a 2, or
## when every card that could ever need to sit on it is already on a foundation.
static func _is_safe(card: int, h: PackedInt32Array) -> bool:
	var r: int = RANK[card & 63]
	if r <= 2:
		return true
	var s: int = SUIT[card & 63]
	var opposite_a: int = 0
	var opposite_b: int = 3
	if RED[card & 63] == 0:
		opposite_a = 1
		opposite_b = 2
	return h[opposite_a] >= r - 1 and h[opposite_b] >= r - 1 and h[3 - s] >= r - 2


## RULES 12.1.2 to 12.1.7: the lowest rank safe card, ties by pile order. Draw 3 looks at
## column cards only. The held card never moves.
static func next_auto_move(board: Board) -> int:
	var h: PackedInt32Array = _heights(board)
	var best_rank: int = 99
	var best_move: int = -1
	var first_pile: int = WASTE if board._draw == 1 else C0
	for p: int in range(first_pile, PILES):
		if p > WASTE and p < C0:
			continue
		var n: int = board._n[p]
		if n == 0:
			continue
		var card: int = board._cards[board._base[p] + n - 1]
		var r: int = RANK[card & 63]
		if r >= best_rank or (card & 511) == board.held:
			continue
		var f: int = _foundation_for(board, card)
		if f < 0 or not _is_safe(card, h):
			continue
		best_rank = r
		best_move = Move.make(p, f, 1)
	return best_move


## RULES 10.3.10: the number of stock actions (draws and recycles) in a row, with no other
## move, after which every waste top card the stock can show has been seen. T is the cards
## in the stock plus the waste now. Draw 1: T + 1. Draw 3: 2 x ceil(T / 3) + 1.
@warning_ignore("integer_division")
static func full_pass_limit(board: Board) -> int:
	var t: int = board._n[STOCK] + board._n[WASTE]
	if board._draw == 3:
		return 2 * ((t + 2) / 3) + 1
	return t + 1


## RULES 12.2.2 and 12.2.6: offered when no column card is face down and the finishing
## play reaches a win. Empty when it is not offered.
static func finish_line(board: Board) -> PackedInt32Array:
	var line: PackedInt32Array = PackedInt32Array()
	if is_won(board):
		return line
	for c: int in range(C0, PILES):
		for i: int in board._n[c]:
			if (board._cards[board._base[c] + i] & 512) == 0:
				return line
	var b: Board = board.copy()
	var streak: int = 0
	var guard: int = 0
	while not is_won(b):
		guard += 1
		if guard > 4000:
			return PackedInt32Array()
		var move: int = _lowest_foundation_move(b)
		if move > 0:
			apply(b, move)
			line.append(move)
			streak = 0
			continue
		var stock_n: int = b._n[STOCK]
		var waste_n: int = b._n[WASTE]
		var t: int = stock_n + waste_n
		if t == 0 or streak >= full_pass_limit(b):  # RULES 10.3.10, 12.2.6 step 2
			return PackedInt32Array()
		if stock_n > 0:
			move = Move.make(STOCK, WASTE, mini(b._draw, stock_n))
		else:
			move = Move.make(WASTE, STOCK, waste_n)
		apply(b, move)
		line.append(move)
		streak += 1
	return line


## RULES 12.2.6: of the waste top and the column tops that fit a foundation, the lowest
## rank, ties by pile order. Minus one when none.
static func _lowest_foundation_move(board: Board) -> int:
	var best_rank: int = 99
	var best_move: int = -1
	for p: int in range(WASTE, PILES):
		if p > WASTE and p < C0:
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
		best_rank = r
		best_move = Move.make(p, f, 1)
	return best_move
