# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name TriPeaksRules extends RefCounted
## TriPeaks (RULES 7, 9.6, 13.1.13). Internal to src/rules/: other areas call Rules.
## Piles: 0 stock, 1 waste, 2 to 29 tableau spots (spot Tk is pile k + 2).
## King and Ace wrap (RULES 7.3.2). The stock is played through once (RULES 7.4.3).

const STOCK: int = 0
const WASTE: int = 1
const T0: int = 2  ## pile of spot T0
const SPOTS: int = 28
const PILES: int = 30

const RANK: PackedInt32Array = Card.RANK_OF

## The two spots that cover each spot (RULES 3.6.5). -1 for the ten row 4 spots.
const COVER_A: PackedInt32Array = [3, 5, 7, 9, 10, 12, 13, 15, 16, 18, 19, 20, 21, 22, 23, 24, 25, 26, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1]
const COVER_B: PackedInt32Array = [4, 6, 8, 10, 11, 13, 14, 16, 17, 19, 20, 21, 22, 23, 24, 25, 26, 27, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1]
## The spots each spot covers, the inverse of the table above. -1 for none.
const COVERS_A: PackedInt32Array = [-1, -1, -1, 0, 0, 1, 1, 2, 2, 3, 3, 4, 5, 5, 6, 7, 7, 8, 9, 9, 10, 11, 12, 13, 14, 15, 16, 17]
const COVERS_B: PackedInt32Array = [-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, 4, -1, -1, 6, -1, -1, 8, -1, -1, 10, 11, 12, 13, 14, 15, 16, 17, -1]


## RULES 7.3.1 and 7.3.2: one rank higher or lower, the King next to the Ace.
static func _fits(a: int, b: int) -> bool:
	var d: int = (RANK[a & 63] - RANK[b & 63] + 13) % 13
	return d == 1 or d == 12


## RULES 7.2.1: both cards that cover the spot have left the tableau.
static func _uncovered(board: Board, spot: int) -> bool:
	var a: int = COVER_A[spot]
	if a < 0:
		return true
	return board._n[T0 + a] == 0 and board._n[T0 + COVER_B[spot]] == 0


static func legal_moves(board: Board) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	if board._n[STOCK] > 0:
		out.append(Move.make(STOCK, WASTE, 1))
	var waste_n: int = board._n[WASTE]
	if waste_n == 0:
		return out
	var w: int = board._cards[board._base[WASTE] + waste_n - 1]
	for s: int in SPOTS:
		if board._n[T0 + s] == 1 and _uncovered(board, s) and _fits(board._cards[board._base[T0 + s]], w):
			out.append(Move.make(T0 + s, WASTE, 1))
	return out


static func is_legal(board: Board, move: int) -> bool:
	var from: int = move & 63
	var to: int = (move >> 6) & 63
	if to != WASTE or ((move >> 12) & 63) != 1 or from >= PILES:
		return false
	if from == STOCK:
		return board._n[STOCK] > 0
	if from == WASTE:
		return false
	var waste_n: int = board._n[WASTE]
	if waste_n == 0 or board._n[from] != 1 or not _uncovered(board, from - T0):
		return false
	return _fits(board._cards[board._base[from]], board._cards[board._base[WASTE] + waste_n - 1])


static func apply(board: Board, move: int) -> int:
	var from: int = move & 63
	var prev_run: int = board.run
	var waste_n: int = board._n[WASTE]
	var wb: int = board._base[WASTE]
	if from == STOCK:
		var sn: int = board._n[STOCK]
		var src: int = board._base[STOCK] + sn - 1
		board._cards[wb + waste_n] = board._cards[src] | 512
		board._cards[src] = 0
		board._n[STOCK] = sn - 1
		board._n[WASTE] = waste_n + 1
		board.run = 0
		return Rules._token(0, false, false, 0, prev_run)
	var spot: int = from - T0
	var sb: int = board._base[from]
	board._cards[wb + waste_n] = board._cards[sb]
	board._cards[sb] = 0
	board._n[from] = 0
	board._n[WASTE] = waste_n + 1
	board.run = prev_run + 1
	var points: int = Scoring.TRIPEAKS_RUN_STEP * board.run
	if spot < 3:
		points += Scoring.TRIPEAKS_PEAK
	var a: int = COVERS_A[spot]
	var b: int = COVERS_B[spot]
	var flipped: bool = false
	if a >= 0 and board._n[T0 + a] == 1 and _uncovered(board, a):
		board._cards[board._base[T0 + a]] |= 512
		flipped = true
	if b >= 0 and board._n[T0 + b] == 1 and _uncovered(board, b):
		board._cards[board._base[T0 + b]] |= 512
		flipped = true
	return Rules._token(points, flipped, false, 0, prev_run)


static func revert(board: Board, move: int, token: int) -> void:
	var from: int = move & 63
	var waste_n: int = board._n[WASTE]
	var wb: int = board._base[WASTE]
	if from == STOCK:
		var card: int = board._cards[wb + waste_n - 1]
		board._cards[wb + waste_n - 1] = 0
		board._n[WASTE] = waste_n - 1
		var sn: int = board._n[STOCK]
		board._cards[board._base[STOCK] + sn] = card & 511
		board._n[STOCK] = sn + 1
	else:
		var spot: int = from - T0
		# The cards this move turned face up turn face down again: the covered spots whose
		# other cover is gone are exactly the ones it uncovered.
		var a: int = COVERS_A[spot]
		var b: int = COVERS_B[spot]
		if a >= 0 and board._n[T0 + a] == 1 and _uncovered(board, a):
			board._cards[board._base[T0 + a]] &= 511
		if b >= 0 and board._n[T0 + b] == 1 and _uncovered(board, b):
			board._cards[board._base[T0 + b]] &= 511
		board._cards[board._base[from]] = board._cards[wb + waste_n - 1]
		board._cards[wb + waste_n - 1] = 0
		board._n[from] = 1
		board._n[WASTE] = waste_n - 1
	board.run = (token >> Rules.TOKEN_EXTRA_SHIFT) & 63


## RULES 7.5.1: all 28 tableau cards are gone.
static func is_won(board: Board) -> bool:
	for s: int in SPOTS:
		if board._n[T0 + s] != 0:
			return false
	return true


## OK, or FACE_DOWN, NOT_MOVABLE or EMPTY (RULES 7.2.2, 13.2.5).
static func can_lift(board: Board, pile: int, index: int) -> int:
	var n: int = board._n[pile]
	if pile == STOCK:
		return Rules.EMPTY if n == 0 else Rules.FACE_DOWN
	if n == 0 or index < 0 or index >= n:
		return Rules.EMPTY
	if pile == WASTE:
		return Rules.NOT_MOVABLE
	if not _uncovered(board, pile - T0):
		return Rules.FACE_DOWN
	return Rules.OK


## RULES 13.1.13 and 7.4: the move for a tap, or a refusal code.
static func tap(board: Board, pile: int, index: int) -> int:
	if pile == STOCK:
		return Move.make(STOCK, WASTE, 1) if board._n[STOCK] > 0 else Rules.EMPTY
	var lift: int = can_lift(board, pile, index)
	if lift != Rules.OK:
		return lift
	var move: int = Move.make(pile, WASTE, 1)
	return move if is_legal(board, move) else Rules.NO_TARGET
