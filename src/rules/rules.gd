# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Rules extends RefCounted
## The one place that decides what is legal and what a move does (ARCH 4.1). Every
## function is static and pure. The per game code (KlondikeRules, SpiderRules,
## FreeCellRules, TriPeaksRules) is internal to src/rules/: other areas call Rules.

## Refusal codes. Every move is above 0, so a result below 0 is always one of these.
const FACE_DOWN: int = -1  ## a face down card, or a covered TriPeaks card
const NOT_MOVABLE: int = -2  ## face up but cannot be picked up (not heading a valid group; a FreeCell foundation card)
const NO_TARGET: int = -3  ## it can be picked up but has no legal target (tap), or the target is not legal (drop)
const OVER_LIMIT: int = -4  ## FreeCell: larger than the group limit (RULES 6.4.9)
const DEAL_BLOCKED: int = -5  ## Spider: a row deal refused under RULES 5.4.2
const EMPTY: int = -6  ## an empty pile, or an empty stock with nothing to recycle
const SAME_PILE: int = -7  ## drop_move(): the group was dropped back on the pile it came from
const OK: int = 0  ## can_lift(): the group can be picked up

## The undo token, an int of 0 or above, opaque outside src/rules/. Layout:
##   bit 0       a card turned face up as part of the move (token_flipped)
##   bit 1       the card left on top of the source pile turned face up
##   bits 2-13   the points the move earned, plus 2048
##   bits 14-17  Spider runs the move removed
##   bits 18 up  game data: Klondike the held uid before the move plus 1 (10 bits),
##               TriPeaks the run before the move, Spider 5 bits per removed run
##               (the column 0 to 9, and 16 when a card turned face up after it).
const TOKEN_OWN_FLIP: int = 2
const TOKEN_POINTS_OFFSET: int = 2048
const TOKEN_EXTRA_SHIFT: int = 18


static func legal_moves(board: Board) -> PackedInt32Array:
	match board._game:
		Board.GAME_KLONDIKE:
			return KlondikeRules.legal_moves(board)
		Board.GAME_SPIDER:
			return SpiderRules.legal_moves(board)
		Board.GAME_FREECELL:
			return FreeCellRules.legal_moves(board)
	return TriPeaksRules.legal_moves(board)


static func is_legal(board: Board, move: int) -> bool:
	# A move uses 18 bits (ARCH 2.4): anything above them, or 0 or below, is no move.
	if move <= 0 or move >= 262144 or (move & 63) >= board._n.size() or ((move >> 6) & 63) >= board._n.size():
		return false
	match board._game:
		Board.GAME_KLONDIKE:
			return KlondikeRules.is_legal(board, move)
		Board.GAME_SPIDER:
			return SpiderRules.is_legal(board, move)
		Board.GAME_FREECELL:
			return FreeCellRules.is_legal(board, move)
	return TriPeaksRules.is_legal(board, move)


## Changes the board in place: the move, its flips, Spider runs, held and run. Returns
## the undo token. The move must be legal: push_error, no change and -1 otherwise.
static func apply(board: Board, move: int) -> int:
	if not is_legal(board, move):
		push_error("Rules.apply: illegal move %d" % move)
		return -1
	match board._game:
		Board.GAME_KLONDIKE:
			return KlondikeRules.apply(board, move)
		Board.GAME_SPIDER:
			return SpiderRules.apply(board, move)
		Board.GAME_FREECELL:
			return FreeCellRules.apply(board, move)
	return TriPeaksRules.apply(board, move)


## Exactly undoes apply(). Tokens are reverted newest first.
static func revert(board: Board, move: int, token: int) -> void:
	match board._game:
		Board.GAME_KLONDIKE:
			KlondikeRules.revert(board, move, token)
		Board.GAME_SPIDER:
			SpiderRules.revert(board, move, token)
		Board.GAME_FREECELL:
			FreeCellRules.revert(board, move, token)
		_:
			TriPeaksRules.revert(board, move, token)


## The points the move earned (RULES 9.3 to 9.6). May be negative in Klondike.
static func token_points(token: int) -> int:
	return ((token >> 2) & 4095) - TOKEN_POINTS_OFFSET


## A card turned face up as part of the move.
static func token_flipped(token: int) -> bool:
	return (token & 1) != 0


## Spider runs the move removed.
static func token_runs(token: int) -> int:
	return (token >> 14) & 15


static func is_won(board: Board) -> bool:
	match board._game:
		Board.GAME_KLONDIKE:
			return KlondikeRules.is_won(board)
		Board.GAME_SPIDER:
			return board.runs_done() == 8
		Board.GAME_FREECELL:
			return FreeCellRules.is_won(board)
	return TriPeaksRules.is_won(board)


## The next safe auto-move of RULES 12.1.2 to 12.1.7, or -1. Klondike and FreeCell only.
static func next_auto_move(board: Board) -> int:
	match board._game:
		Board.GAME_KLONDIKE:
			return KlondikeRules.next_auto_move(board)
		Board.GAME_FREECELL:
			return FreeCellRules.next_auto_move(board)
	return -1


## The finishing play of RULES 12.2, or empty when Finish is not offered.
static func finish_line(board: Board) -> PackedInt32Array:
	match board._game:
		Board.GAME_KLONDIKE:
			return KlondikeRules.finish_line(board)
		Board.GAME_SPIDER:
			return SpiderRules.finish_line(board)
		Board.GAME_FREECELL:
			return FreeCellRules.finish_line(board)
	return PackedInt32Array()


## The ARCH 4.3 event kind of a move, read from the board before the move is applied. The one
## mapping Game and Replay both use. Klondike: draw (from the stock), recycle (to the stock),
## to_foundation, from_foundation, else to_column. Spider: deal_row (from the stock), else
## to_column. FreeCell: to_cell, to_foundation, else to_column. TriPeaks: draw (from the
## stock), else to_waste.
static func event_kind(board: Board, move: int) -> StringName:
	var from_kind: Board.Kind = board.kind(move & 63)
	var to_kind: Board.Kind = board.kind((move >> 6) & 63)
	match board._game:
		Board.GAME_KLONDIKE:
			if from_kind == Board.Kind.STOCK:
				return &"draw"
			if to_kind == Board.Kind.STOCK:
				return &"recycle"
			if to_kind == Board.Kind.FOUNDATION:
				return &"to_foundation"
			if from_kind == Board.Kind.FOUNDATION:
				return &"from_foundation"
			return &"to_column"
		Board.GAME_SPIDER:
			return &"deal_row" if from_kind == Board.Kind.STOCK else &"to_column"
		Board.GAME_FREECELL:
			if to_kind == Board.Kind.CELL:
				return &"to_cell"
			if to_kind == Board.Kind.FOUNDATION:
				return &"to_foundation"
			return &"to_column"
	return &"draw" if from_kind == Board.Kind.STOCK else &"to_waste"


## FreeCell: x is the group limit onto a card, y the limit into an empty column
## (RULES 6.4.3). y is 0 when no column is empty. (0, 0) in the other games.
static func freecell_limits(board: Board) -> Vector2i:
	if board._game != Board.GAME_FREECELL:
		return Vector2i.ZERO
	return FreeCellRules.limits(board)


## OK, or FACE_DOWN, NOT_MOVABLE, OVER_LIMIT or EMPTY (RULES 13.2.5).
static func can_lift(board: Board, pile: int, index: int) -> int:
	if pile < 0 or pile >= board._n.size():
		return EMPTY
	match board._game:
		Board.GAME_KLONDIKE:
			return KlondikeRules.can_lift(board, pile, index)
		Board.GAME_SPIDER:
			return SpiderRules.can_lift(board, pile, index)
		Board.GAME_FREECELL:
			return FreeCellRules.can_lift(board, pile, index)
	return TriPeaksRules.can_lift(board, pile, index)


## RULES 13.1: the move for a tap on card index of pile (index -1 for the stock or an
## empty pile), with hint the move a showing hint points at, or -1. A move, or a
## refusal code.
static func tap_move(board: Board, pile: int, index: int, hint: int) -> int:
	if pile < 0 or pile >= board._n.size():
		return EMPTY
	if hint > 0 and _hint_taken(board, pile, index, hint):
		return hint
	match board._game:
		Board.GAME_KLONDIKE:
			return KlondikeRules.tap(board, pile, index)
		Board.GAME_SPIDER:
			return SpiderRules.tap(board, pile, index)
		Board.GAME_FREECELL:
			return FreeCellRules.tap(board, pile, index)
	return TriPeaksRules.tap(board, pile, index)


## RULES 13.2: the move for a group lifted from card index of pile and dropped on pile
## target. A move, or a refusal code: SAME_PILE when target equals pile (checked first),
## OVER_LIMIT when a FreeCell group is larger than the limit into an empty target
## column, else NO_TARGET. A group that could not be lifted gives its can_lift() code.
## A drop on a stock is never a move: only a tap draws, deals or recycles.
static func drop_move(board: Board, pile: int, index: int, target: int) -> int:
	if target == pile:
		return SAME_PILE
	var lift: int = can_lift(board, pile, index)
	if lift != OK:
		return lift
	if target < 0 or target >= board._n.size():
		return NO_TARGET
	if board._kinds[target] == Board.Kind.STOCK:
		return NO_TARGET
	var count: int = board._n[pile] - index
	var move: int = Move.make(pile, target, count)
	if is_legal(board, move):
		return move
	if board._game == Board.GAME_FREECELL and board._kinds[target] == Board.Kind.COLUMN \
			and board._n[target] == 0 and count > FreeCellRules.limits(board).y:
		return OVER_LIMIT
	return NO_TARGET


## RULES 13.1.6: the tap is on a card of the hinted group, or on the stock for a hinted
## stock move, and the hint is legal.
static func _hint_taken(board: Board, pile: int, index: int, hint: int) -> bool:
	if not is_legal(board, hint):
		return false
	var hint_from: int = hint & 63
	var hint_to: int = (hint >> 6) & 63
	var stock: int = board._kfirst[Board.Kind.STOCK]
	if stock >= 0 and (hint_from == stock or hint_to == stock):
		return pile == stock
	if pile != hint_from:
		return false
	var n: int = board._n[pile]
	return index < n and index >= n - ((hint >> 12) & 63)


## Packs an undo token (see the layout above).
static func _token(points: int, any_flip: bool, own_flip: bool, runs: int, extra: int) -> int:
	return (1 if any_flip else 0) | (2 if own_flip else 0) | ((points + TOKEN_POINTS_OFFSET) << 2) \
		| (runs << 14) | (extra << TOKEN_EXTRA_SHIFT)
