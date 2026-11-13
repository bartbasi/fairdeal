# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Hints extends RefCounted
## The fallback hint (ARCH 4.4, RULES 10.3.4 to 10.3.10 and 10.4). The solver half of a hint
## is in ARCH 5.3. The fallback uses the first category of its game's list that has a move,
## breaks ties by the keys of RULES 10.3.4 (a move onto a card before a move into an empty
## column, lowest card rank, source pile, target pile), and never suggests a pointless move.

const RANK: PackedInt32Array = Card.RANK_OF
const SUIT: PackedInt32Array = Card.SUIT_OF
const RED: PackedInt32Array = Card.RED_OF


## A move, or -1 for "No helpful move found".
static func fallback(game: Game) -> int:
	if game.is_won():
		return -1
	match Modes.game_of(game.mode):
		&"klondike":
			return _klondike(game)
		&"spider":
			return _spider(game.board)
		&"freecell":
			return _freecell(game.board)
	return _tripeaks(game.board)


# Klondike (RULES 10.3.6)


static func _klondike(game: Game) -> int:
	var board: Board = game.board
	var moves: PackedInt32Array = Rules.legal_moves(board)
	var heights: PackedInt32Array = KlondikeRules._heights(board)
	var safe_up: PackedInt32Array = PackedInt32Array()
	var flips: PackedInt32Array = PackedInt32Array()
	var other_up: PackedInt32Array = PackedInt32Array()
	var waste_down: PackedInt32Array = PackedInt32Array()
	var stock_moves: PackedInt32Array = PackedInt32Array()
	for move: int in moves:
		if _pointless(board, move):
			continue
		var from_kind: Board.Kind = board.kind(Move.from(move))
		var to_kind: Board.Kind = board.kind(Move.to(move))
		if from_kind == Board.Kind.STOCK or to_kind == Board.Kind.STOCK:
			stock_moves.append(move)
		elif to_kind == Board.Kind.FOUNDATION:
			if KlondikeRules._is_safe(board.top(Move.from(move)), heights):
				safe_up.append(move)
			else:
				other_up.append(move)
		elif from_kind == Board.Kind.COLUMN and to_kind == Board.Kind.COLUMN and _turns_up(board, move):
			flips.append(move)
		elif from_kind == Board.Kind.WASTE and to_kind == Board.Kind.COLUMN:
			waste_down.append(move)
	for category: PackedInt32Array in [safe_up, flips, other_up, waste_down]:
		if not category.is_empty():
			return _best(board, category)
	# A draw or a recycle, unless a full pass was made with no other move (RULES 10.3.10).
	if not stock_moves.is_empty() and game.stock_streak() < KlondikeRules.full_pass_limit(board):
		return stock_moves[0]
	return -1


# Spider (RULES 10.3.7)


static func _spider(board: Board) -> int:
	var moves: PackedInt32Array = Rules.legal_moves(board)
	var work: Board = board.copy()
	var completes: PackedInt32Array = PackedInt32Array()
	var same_suit_flips: PackedInt32Array = PackedInt32Array()
	var flips: PackedInt32Array = PackedInt32Array()
	var builds: PackedInt32Array = PackedInt32Array()
	var to_empty: PackedInt32Array = PackedInt32Array()
	var deal: int = -1
	var stock_left: bool = board.size(0) > 0
	var empty_column: bool = false
	for c: int in range(1, 11):
		if board.size(c) == 0:
			empty_column = true
	for move: int in moves:
		var from: int = Move.from(move)
		var to: int = Move.to(move)
		if board.kind(from) == Board.Kind.STOCK:
			deal = move
			continue
		var count: int = Move.count(move)
		var n: int = board.size(from)
		var bottom: int = board.card(from, n - count)
		var token: int = Rules.apply(work, move)
		Rules.revert(work, move, token)
		if Rules.token_runs(token) > 0:
			completes.append(move)
			continue
		var below: int = board.card(from, n - count - 1)
		var turns_up: bool = count < n and not Card.is_up(below)
		var empties: bool = count == n
		var target_empty: bool = board.size(to) == 0
		var same_suit_target: bool = not target_empty and SUIT[board.top(to) & 63] == SUIT[bottom & 63]
		if (turns_up or empties) and not _pointless(board, move):
			if same_suit_target:
				same_suit_flips.append(move)
			else:
				flips.append(move)  # other cards and empty columns: _best() puts cards before empty columns
			continue
		if same_suit_target:
			var sitting: bool = count < n and Card.is_up(below) and SUIT[below & 63] == SUIT[bottom & 63] \
				and RANK[below & 63] == RANK[bottom & 63] + 1
			if not sitting:
				builds.append(move)
		elif target_empty and count == 1 and n >= 2 and stock_left and empty_column:
			to_empty.append(move)
	for category: PackedInt32Array in [completes, same_suit_flips, flips, builds, to_empty]:
		if not category.is_empty():
			return _best(board, category)
	return deal


# FreeCell (RULES 10.3.8)


static func _freecell(board: Board) -> int:
	var moves: PackedInt32Array = Rules.legal_moves(board)
	var heights: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
	for f: int in range(4, 8):
		var fn: int = board.size(f)
		if fn > 0:
			heights[SUIT[board.top(f) & 63]] = fn
	var safe_up: PackedInt32Array = PackedInt32Array()
	var other_up: PackedInt32Array = PackedInt32Array()
	var cell_down: PackedInt32Array = PackedInt32Array()
	var builds: PackedInt32Array = PackedInt32Array()
	for move: int in moves:
		if _pointless(board, move):
			continue
		var from_kind: Board.Kind = board.kind(Move.from(move))
		var to_kind: Board.Kind = board.kind(Move.to(move))
		if to_kind == Board.Kind.FOUNDATION:
			var card: int = board.top(Move.from(move))
			var rank: int = RANK[card & 63]
			var opposite_a: int = 0
			var opposite_b: int = 3
			if RED[card & 63] == 0:
				opposite_a = 1
				opposite_b = 2
			if rank <= 2 or (heights[opposite_a] >= rank - 1 and heights[opposite_b] >= rank - 1):
				safe_up.append(move)
			else:
				other_up.append(move)
		elif from_kind == Board.Kind.CELL and to_kind == Board.Kind.COLUMN:
			cell_down.append(move)
		elif from_kind == Board.Kind.COLUMN and to_kind == Board.Kind.COLUMN and board.size(Move.to(move)) > 0:
			builds.append(move)  # _pointless() already dropped a group sitting on a card it could sit on
	for category: PackedInt32Array in [safe_up, other_up, cell_down, builds]:
		if not category.is_empty():
			return _best(board, category)
	return -1


# TriPeaks (RULES 10.3.9)


static func _tripeaks(board: Board) -> int:
	var moves: PackedInt32Array = Rules.legal_moves(board)
	var work: Board = board.copy()
	var plays: PackedInt32Array = PackedInt32Array()
	var uncovering: PackedInt32Array = PackedInt32Array()
	var draw: int = -1
	for move: int in moves:
		if board.kind(Move.from(move)) == Board.Kind.STOCK:
			draw = move
			continue
		plays.append(move)
		var token: int = Rules.apply(work, move)
		Rules.revert(work, move, token)
		if Rules.token_flipped(token):
			uncovering.append(move)
	# Higher rows first, then left to right: the lowest spot number (moves are sorted by it).
	if not uncovering.is_empty():
		return uncovering[0]
	if not plays.is_empty():
		return plays[0]
	return draw


# Shared


## RULES 10.4: a move the fallback never suggests.
static func _pointless(board: Board, move: int) -> bool:
	var from: int = Move.from(move)
	var to: int = Move.to(move)
	var from_kind: Board.Kind = board.kind(from)
	var to_kind: Board.Kind = board.kind(to)
	if from_kind == Board.Kind.FOUNDATION and board.mode != Modes.FREECELL and to_kind == Board.Kind.COLUMN:
		return true  # 10.4.3: taking a card down in Klondike
	if from_kind != Board.Kind.COLUMN or to_kind != Board.Kind.COLUMN:
		return false
	var count: int = Move.count(move)
	var n: int = board.size(from)
	if n == count and board.size(to) == 0:
		return true  # 10.4.1: the board looks the same afterwards
	if board.size(to) > 0 and count < n:
		# 10.4.2: from a card the group could legally sit on to another such card, turning
		# nothing up and emptying nothing.
		var bottom: int = board.card(from, n - count)
		var below: int = board.card(from, n - count - 1)
		if Card.is_up(below) and RANK[below & 63] == RANK[bottom & 63] + 1:
			match Modes.game_of(board.mode):
				&"spider":
					return true
				_:
					return RED[below & 63] != RED[bottom & 63]
	return false


## A column group move that turns a face down card face up.
static func _turns_up(board: Board, move: int) -> bool:
	var from: int = Move.from(move)
	var n: int = board.size(from)
	var count: int = Move.count(move)
	return count < n and not Card.is_up(board.card(from, n - count - 1))


## Of the moves, the best by the keys of RULES 10.3.4, in this order: a move onto a card before
## a move into an empty column, the lowest card rank (for a group, its bottom card), the lowest
## source pile, the lowest target pile. (Spider's same-suit-first rule is its own category
## split, made before this is called.)
static func _best(board: Board, moves: PackedInt32Array) -> int:
	var best: int = -1
	var best_key: int = 0
	for move: int in moves:
		var from: int = Move.from(move)
		var to: int = Move.to(move)
		# The keys of 10.3.4 are the whole tie order: two moves never tie on all four (the RULES 10.3.4
		# note), so no further key decides anything.
		var into_empty: int = 1 if (board.kind(to) == Board.Kind.COLUMN and board.size(to) == 0) else 0
		var rank: int = RANK[board.card(from, board.size(from) - Move.count(move)) & 63]
		var key: int = into_empty * 100000000 + rank * 1000000 + from * 10000 + to * 100 + Move.count(move)
		if best < 0 or key < best_key:
			best = move
			best_key = key
	return best
