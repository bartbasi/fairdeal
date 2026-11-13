# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name SpiderRules extends RefCounted
## Spider, 1, 2 and 4 suits (RULES 5, 9.4, 12.2.3, 12.2.7, 13). Internal to src/rules/:
## other areas call Rules. Piles: 0 stock, 1 to 10 columns, 11 the completed runs area.

const STOCK: int = 0
const C0: int = 1  ## first column
const RUNS: int = 11
const PILES: int = 12

const RANK: PackedInt32Array = Card.RANK_OF
const SUIT: PackedInt32Array = Card.SUIT_OF


## How many cards at the top of a column are face up, of one suit, and each one rank
## lower than the card under it (RULES 5.2.1).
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
		if SUIT[below & 63] != SUIT[above & 63] or RANK[below & 63] != RANK[above & 63] + 1:
			break
		above = below
		u += 1
	return u


## RULES 5.4.2 and 5.4.3: a row can be dealt when no column is empty, or when fewer
## than 10 cards are on the table.
static func deal_allowed(board: Board) -> bool:
	var total: int = 0
	var any_empty: bool = false
	for c: int in range(C0, RUNS):
		var n: int = board._n[c]
		total += n
		if n == 0:
			any_empty = true
	return not any_empty or total < 10


static func legal_moves(board: Board) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	if board._n[STOCK] > 0 and deal_allowed(board):
		out.append(Move.make(STOCK, STOCK, 10))
	for c: int in range(C0, RUNS):
		var u: int = _group_len(board, c)
		if u == 0:
			continue
		var n: int = board._n[c]
		var top_rank: int = RANK[board._cards[board._base[c] + n - 1] & 63]
		for t: int in range(C0, RUNS):
			if t == c:
				continue
			var tn: int = board._n[t]
			if tn == 0:
				for k: int in range(1, u + 1):
					out.append(Move.make(c, t, k))
				continue
			var t_top: int = board._cards[board._base[t] + tn - 1]
			if (t_top & 512) == 0:
				continue
			var k: int = RANK[t_top & 63] - top_rank
			if k >= 1 and k <= u:
				out.append(Move.make(c, t, k))
	return out


static func is_legal(board: Board, move: int) -> bool:
	var from: int = move & 63
	var to: int = (move >> 6) & 63
	var count: int = (move >> 12) & 63
	if from >= RUNS or to >= RUNS or count < 1:
		return false
	if from == STOCK:
		return to == STOCK and count == 10 and board._n[STOCK] > 0 and deal_allowed(board)
	if to == STOCK or from == to:
		return false
	var n: int = board._n[from]
	if count > n or count > _group_len(board, from):
		return false
	var tn: int = board._n[to]
	if tn == 0:
		return true
	var t_top: int = board._cards[board._base[to] + tn - 1]
	var bottom: int = board._cards[board._base[from] + n - count]
	return (t_top & 512) != 0 and RANK[t_top & 63] == RANK[bottom & 63] + 1


## RULES 5.5.1: 13 face up cards on top of the column, one suit, King at the bottom down
## to Ace on top.
static func _complete(board: Board, pile: int) -> bool:
	var n: int = board._n[pile]
	if n < 13:
		return false
	var b: int = board._base[pile]
	var top: int = board._cards[b + n - 1]
	if (top & 512) == 0 or RANK[top & 63] != 1:
		return false
	var s: int = SUIT[top & 63]
	for k: int in range(1, 13):
		var card: int = board._cards[b + n - 1 - k]
		if (card & 512) == 0 or SUIT[card & 63] != s or RANK[card & 63] != k + 1:
			return false
	return true


## RULES 5.5.2 and 5.5.3: removes every completed run from the column, turning up the
## card left on top after each. The runs take the token slots slot, slot + 1 and so on.
## Returns a summary: bits 0 to 3 runs removed, bit 4 a card turned face up, bits 5 to
## 14 the points earned, bits 15 up the token entries, 5 bits per run (the column 0 to
## 9, plus 16 when a card turned face up after that run left).
static func _remove_runs(board: Board, pile: int, slot: int) -> int:
	var runs: int = 0
	var any_flip: int = 0
	var points: int = 0
	var entries: int = 0
	while _complete(board, pile):
		var b: int = board._base[pile]
		var n: int = board._n[pile]
		var rb: int = board._base[RUNS]
		var rn: int = board._n[RUNS]
		for i: int in 13:
			board._cards[rb + rn + i] = board._cards[b + n - 13 + i]
			board._cards[b + n - 13 + i] = 0
		board._n[pile] = n - 13
		board._n[RUNS] = rn + 13
		points += Scoring.SPIDER_RUN
		var flip: int = 0
		if n > 13:
			var idx: int = b + n - 14
			var below: int = board._cards[idx]
			if (below & 512) == 0:
				board._cards[idx] = below | 512
				flip = 16
				points += Scoring.SPIDER_FLIP
				any_flip = 1
		entries |= ((pile - C0) | flip) << (5 * (slot + runs))
		runs += 1
	return runs | (any_flip << 4) | (points << 5) | (entries << 15)


static func apply(board: Board, move: int) -> int:
	var from: int = move & 63
	var to: int = (move >> 6) & 63
	var count: int = (move >> 12) & 63
	var own_flip: bool = false
	var points: int = 0
	var runs: int = 0
	var any_flip: bool = false
	var entries: int = 0
	if from == STOCK:
		for c: int in range(C0, RUNS):
			var sn: int = board._n[STOCK]
			var card: int = board._cards[board._base[STOCK] + sn - 1]
			board._cards[board._base[STOCK] + sn - 1] = 0
			board._n[STOCK] = sn - 1
			board._cards[board._base[c] + board._n[c]] = card | 512
			board._n[c] += 1
		for c: int in range(C0, RUNS):
			if _complete(board, c):
				var res: int = _remove_runs(board, c, runs)
				runs += res & 15
				any_flip = any_flip or ((res >> 4) & 1) == 1
				points += (res >> 5) & 1023
				entries |= res >> 15
	else:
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
		if fn > count:
			var idx: int = start - 1
			var below: int = board._cards[idx]
			if (below & 512) == 0:
				board._cards[idx] = below | 512
				own_flip = true
				any_flip = true
				points = Scoring.SPIDER_FLIP
		if _complete(board, to):
			var res: int = _remove_runs(board, to, 0)
			runs = res & 15
			any_flip = any_flip or ((res >> 4) & 1) == 1
			points += (res >> 5) & 1023
			entries = res >> 15
	return Rules._token(points, any_flip, own_flip, runs, entries)


static func revert(board: Board, move: int, token: int) -> void:
	var from: int = move & 63
	var to: int = (move >> 6) & 63
	var count: int = (move >> 12) & 63
	var runs: int = (token >> 14) & 15
	var entries: int = token >> Rules.TOKEN_EXTRA_SHIFT
	var i: int = runs - 1
	while i >= 0:
		var entry: int = (entries >> (5 * i)) & 31
		var pile: int = C0 + (entry & 15)
		var b: int = board._base[pile]
		var n: int = board._n[pile]
		if (entry & 16) != 0:
			board._cards[b + n - 1] = board._cards[b + n - 1] & 511
		var rb: int = board._base[RUNS]
		var rn: int = board._n[RUNS]
		for j: int in 13:
			board._cards[b + n + j] = board._cards[rb + rn - 13 + j]
			board._cards[rb + rn - 13 + j] = 0
		board._n[pile] = n + 13
		board._n[RUNS] = rn - 13
		i -= 1
	if from == STOCK:
		var c: int = RUNS - 1
		while c >= C0:
			var cn: int = board._n[c]
			var card: int = board._cards[board._base[c] + cn - 1]
			board._cards[board._base[c] + cn - 1] = 0
			board._n[c] = cn - 1
			var sn: int = board._n[STOCK]
			board._cards[board._base[STOCK] + sn] = card & 511
			board._n[STOCK] = sn + 1
			c -= 1
		return
	var fb: int = board._base[from]
	var fn: int = board._n[from]
	if (token & Rules.TOKEN_OWN_FLIP) != 0:
		board._cards[fb + fn - 1] = board._cards[fb + fn - 1] & 511
	var tb: int = board._base[to]
	var tn: int = board._n[to]
	var start: int = tb + tn - count
	for j: int in count:
		board._cards[fb + fn + j] = board._cards[start + j]
		board._cards[start + j] = 0
	board._n[from] = fn + count
	board._n[to] = tn - count


## OK, or FACE_DOWN, NOT_MOVABLE or EMPTY (RULES 5.2, 13.2.5).
static func can_lift(board: Board, pile: int, index: int) -> int:
	var n: int = board._n[pile]
	if pile == STOCK:
		return Rules.EMPTY if n == 0 else Rules.FACE_DOWN
	if n == 0 or index < 0 or index >= n:
		return Rules.EMPTY
	if pile == RUNS:
		return Rules.NOT_MOVABLE
	if (board._cards[board._base[pile] + index] & 512) == 0:
		return Rules.FACE_DOWN
	if index < n - _group_len(board, pile):
		return Rules.NOT_MOVABLE
	return Rules.OK


## RULES 13.1.9 and 5.4: the move for a tap, or a refusal code.
static func tap(board: Board, pile: int, index: int) -> int:
	if pile == STOCK:
		if board._n[STOCK] == 0:
			return Rules.EMPTY
		if not deal_allowed(board):
			return Rules.DEAL_BLOCKED
		return Move.make(STOCK, STOCK, 10)
	var lift: int = can_lift(board, pile, index)
	if lift != Rules.OK:
		return lift
	var count: int = board._n[pile] - index
	var bottom: int = board._cards[board._base[pile] + index]
	var bottom_rank: int = RANK[bottom & 63]
	for t: int in range(C0, RUNS):  # the same suit first
		var tn: int = board._n[t]
		if t == pile or tn == 0:
			continue
		var t_top: int = board._cards[board._base[t] + tn - 1]
		if SUIT[t_top & 63] == SUIT[bottom & 63] and RANK[t_top & 63] == bottom_rank + 1 and (t_top & 512) != 0:
			return Move.make(pile, t, count)
	for t: int in range(C0, RUNS):
		var tn: int = board._n[t]
		if t == pile or tn == 0:
			continue
		var t_top: int = board._cards[board._base[t] + tn - 1]
		if RANK[t_top & 63] == bottom_rank + 1 and (t_top & 512) != 0:
			return Move.make(pile, t, count)
	if index > 0:  # RULES 10.4.1: never a pointless move
		for t: int in range(C0, RUNS):
			if t != pile and board._n[t] == 0:
				return Move.make(pile, t, count)
	return Rules.NO_TARGET


## RULES 12.2.3 and 12.2.7: offered when the stock is empty, no card is face down and
## every non-empty column is one same suit sequence from bottom to top.
static func finish_line(board: Board) -> PackedInt32Array:
	var line: PackedInt32Array = PackedInt32Array()
	if board.runs_done() == 8 or board._n[STOCK] > 0:
		return line
	for c: int in range(C0, RUNS):
		var n: int = board._n[c]
		if n > 0 and _group_len(board, c) != n:
			return line
	var b: Board = board.copy()
	var guard: int = 0
	while b.runs_done() < 8:
		guard += 1
		if guard > 200:
			return PackedInt32Array()
		var found: int = -1
		for x: int in range(C0, RUNS):
			var xn: int = b._n[x]
			if xn == 0:
				continue
			var x_top: int = b._cards[b._base[x] + xn - 1]
			if RANK[x_top & 63] == 1:
				continue
			for y: int in range(C0, RUNS):
				var yn: int = b._n[y]
				if y == x or yn == 0:
					continue
				var y_bottom: int = b._cards[b._base[y]]
				if SUIT[y_bottom & 63] == SUIT[x_top & 63] and RANK[y_bottom & 63] == RANK[x_top & 63] - 1:
					found = Move.make(y, x, yn)
					break
			break
		if found < 0 or not Rules.is_legal(b, found):
			return PackedInt32Array()
		apply(b, found)
		line.append(found)
	return line
