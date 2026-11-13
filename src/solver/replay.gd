# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Replay extends RefCounted
## Plays a winning line from a deal, one move at a time, for "Show me how" (RULES 17).
## It never touches a Game, statistics, score, unlocks or the daily result (RULES 17.3).
## Every move is checked with Rules.is_legal() before it is played.

var _mode: StringName = &""
var _board: Board = null
var _line: PackedInt32Array = PackedInt32Array()
var _position: int = 0
var _failed: bool = false


## Null when the mode or the deal number is not valid.
static func create(mode: StringName, deal: int, line: PackedInt32Array) -> Replay:
	var board: Board = Deal.layout(mode, deal)
	if board == null:
		return null
	var replay: Replay = Replay.new()
	replay._mode = mode
	replay._board = board
	replay._line = line.duplicate()
	replay._failed = line.is_empty()
	return replay


## The current position. Read only: never pass it to Rules.apply().
func board() -> Board:
	return _board


## Plays the next move and returns its event, in the shape of ARCH 4.3 ("auto" is
## false: these are the solver's moves, not auto-moves). {} when the replay is done or
## has failed, and when the move is not legal, which makes it fail.
func step() -> Dictionary:
	if _failed or _position >= _line.size():
		return {}
	var move: int = _line[_position]
	if Rules.is_won(_board) or not Rules.is_legal(_board, move):
		_failed = true
		return {}
	var kind: StringName = _kind_of(move)
	var token: int = Rules.apply(_board, move)
	_position += 1
	var won: bool = Rules.is_won(_board)
	if won != (_position == _line.size()):
		_failed = true  # a line must win with its last move, and not before
	return {
		"move": move, "kind": kind, "auto": false, "points": Rules.token_points(token),
		"flipped": Rules.token_flipped(token), "runs": Rules.token_runs(token), "won": won,
		"board": _board.copy(),
	}


## Moves played so far.
func position() -> int:
	return _position


func length() -> int:
	return _line.size()


## The line is played and the board is won.
func is_done() -> bool:
	return not _failed and _position == _line.size() and Rules.is_won(_board)


## A move was not legal, or the line ended without a win, or won before its end.
func failed() -> bool:
	return _failed


## The event kind of ARCH 4.3, from the move and the position before it.
func _kind_of(move: int) -> StringName:
	var from_kind: Board.Kind = _board.kind(Move.from(move))
	var to_kind: Board.Kind = _board.kind(Move.to(move))
	match Modes.game_of(_mode):
		&"klondike":
			if from_kind == Board.Kind.STOCK:
				return &"draw"
			if to_kind == Board.Kind.STOCK:
				return &"recycle"
			if to_kind == Board.Kind.FOUNDATION:
				return &"to_foundation"
			if from_kind == Board.Kind.FOUNDATION:
				return &"from_foundation"
			return &"to_column"
		&"spider":
			return &"deal_row" if from_kind == Board.Kind.STOCK else &"to_column"
		&"freecell":
			if to_kind == Board.Kind.CELL:
				return &"to_cell"
			if to_kind == Board.Kind.FOUNDATION:
				return &"to_foundation"
			return &"to_column"
	return &"draw" if from_kind == Board.Kind.STOCK else &"to_waste"
