# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## Base for the per game search policies. Internal to src/solver/. A policy never
## decides whether a move is legal: every move it offers comes from Rules.legal_moves()
## or passed Rules.is_legal() on the position it is played from.
##
## An action is a move (ARCH 2.4) with a count of stock moves in bits 18 and up. The
## search makes that many stock moves (stock_move()) and then the move. Only Klondike
## uses stock moves this way, to reach a talon card in one action.

const STEP_SHIFT: int = 18
const MOVE_MASK: int = (1 << 18) - 1

## Score range for ordering. A higher score is tried first.
const SCORE_FLOOR: int = -500000
const SCORE_SPAN: int = 1000000

const RANK: PackedInt32Array = Card.RANK_OF
const SUIT: PackedInt32Array = Card.SUIT_OF
const RED: PackedInt32Array = Card.RED_OF

## How promising the position given to the last key() call looks. Higher is better. It
## only orders the search; it never decides what is legal or what is searched.
var last_score: int = 0

## When true, children() also leaves out moves that look pointless. That can lose the
## only win, so a search with it on may answer WIN or UNKNOWN, never NO_WIN.
var prune: bool = false


## Reads what the policy needs from the position the search starts from.
func setup(_root: Board) -> void:
	pass


## An exact key for the position: two positions get the same key only when they are
## the same up to a symmetry of the rules, so either can be won exactly when the other
## can. Positions the search reaches from the same root share the facts read in setup().
## Also sets last_score.
func key(_board: Board) -> Variant:
	return null


## The actions to try from this position, best first. Leaving an action out is allowed
## only where it is proven never to lose the only win (see each policy).
func children(_board: Board) -> PackedInt32Array:
	return PackedInt32Array()


## The actions for a depth first search, best first: children() unless a policy adds
## more (Klondike adds its talon plays).
func dfs_children(board: Board) -> PackedInt32Array:
	return children(board)


## Calls offer with each child's action while the board is at that child, then puts the
## board back. The best child is offered last, so the search tries it first among
## children that score the same.
func expand(board: Board, offer: Callable) -> void:
	var actions: PackedInt32Array = children(board)
	var i: int = actions.size() - 1
	while i >= 0:
		var m: int = actions[i]
		var token: int = Rules.apply(board, m)
		if token >= 0:
			offer.call(m)
			Rules.revert(board, m, token)
		i -= 1


## Klondike: the next stock move from this position (a draw, or a recycle when the
## stock is empty). -1 in the other games.
func stock_move(_board: Board) -> int:
	return -1


## A card's 7 bit code for keys: its face, plus 64 when it is face up. Copy numbers are
## left out, because cards with the same face are interchangeable under the rules.
static func code(card: int) -> int:
	return (card & 63) | ((card >> 3) & 64)


## The first empty pile from first to first + count - 1, or -1.
static func first_empty(board: Board, first: int, count: int) -> int:
	for p: int in range(first, first + count):
		if board.size(p) == 0:
			return p
	return -1


## Adds an action with its score. Ties keep the order they were added in.
static func add(actions: PackedInt32Array, order: PackedInt64Array, action: int, score: int) -> void:
	var clamped: int = clampi(score, SCORE_FLOOR, SCORE_FLOOR + SCORE_SPAN - 1)
	order.append((int(SCORE_FLOOR + SCORE_SPAN - 1 - clamped) << 20) | actions.size())
	actions.append(action)


## The actions sorted by score, highest first, ties in the order they were added.
static func sorted(actions: PackedInt32Array, order: PackedInt64Array) -> PackedInt32Array:
	order.sort()
	var out: PackedInt32Array = PackedInt32Array()
	out.resize(order.size())
	for i: int in order.size():
		out[i] = actions[order[i] & 0xFFFFF]
	return out
