# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://src/solver/policy.gd"
## TriPeaks. Internal to src/solver/.
##
## Key: which tableau spots still hold their card (the cards never change spots), the
## stock size (the stock only ever loses its top card) and the rank of the waste's top
## card. Those decide every legal move from here on: a play needs only the waste top's
## rank, and the waste never gives a card back. The run count does not change legality.
## Every move here is final, so no position repeats on a line. No pruning.

const CLEARED_WEIGHT: int = 10
const STOCK_WEIGHT: int = 4

var _stock: int = 0
var _waste: int = 1
var _t0: int = 2
var _spots: int = 28


func setup(root: Board) -> void:
	_stock = root.first(Board.Kind.STOCK)
	_waste = root.first(Board.Kind.WASTE)
	_t0 = root.first(Board.Kind.SPOT)
	_spots = root.count(Board.Kind.SPOT)


## Score: cleared spots count up, and so do cards left in the stock.
func key(board: Board) -> Variant:
	var mask: int = 0
	var cleared: int = 0
	for s: int in _spots:
		if board.size(_t0 + s) > 0:
			mask |= 1 << s
		else:
			cleared += 1
	var top: int = board.top(_waste)
	var rank: int = 0 if top < 0 else RANK[top & 63]
	var stock_n: int = board.size(_stock)
	last_score = CLEARED_WEIGHT * cleared + STOCK_WEIGHT * stock_n
	return mask | (stock_n << 28) | (rank << 36)


## Plays before draws. Among plays, one that turns up a face down card first.
func children(board: Board) -> PackedInt32Array:
	var actions: PackedInt32Array = PackedInt32Array()
	var order: PackedInt64Array = PackedInt64Array()
	for m: int in Rules.legal_moves(board):
		if (m & 63) == _stock:
			add(actions, order, m, 0)
			continue
		var token: int = Rules.apply(board, m)
		if token < 0:
			continue
		Rules.revert(board, m, token)
		add(actions, order, m, 200 if Rules.token_flipped(token) else 100)
	return sorted(actions, order)
