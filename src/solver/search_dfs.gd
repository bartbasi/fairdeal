# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## One depth first search, on one board, in place. Internal to src/solver/.
##
## Every position reached is keyed by its policy and remembered. A position seen before,
## on this line or any other, is not searched again, so the search visits every position
## it can reach exactly once. It tries each position's actions in the order the policy
## gives (policy.dfs_children()). Positions change only through Rules.apply() and
## Rules.revert().

const Policy: GDScript = preload("res://src/solver/policy.gd")

var _board: Board
var _policy: Policy
var _max_ms: int = 0
var _max_nodes: int = 0
var _max_states: int = 0
var _stop: SolveStop = null
var _visited: Dictionary = {}
var _moves: PackedInt32Array = PackedInt32Array()  ## the line so far
var _tokens: PackedInt64Array = PackedInt64Array()  ## the undo token of each move on the line
var _nodes: int = 0
var _start_ms: int = 0


## board is the search's own copy: the search changes it and puts it back. policy has
## had setup() called on board.
func _init(board: Board, policy: Policy, max_ms: int, max_nodes: int, max_states: int, stop: SolveStop) -> void:
	_board = board
	_policy = policy
	_max_ms = max_ms
	_max_nodes = max_nodes
	_max_states = max_states
	_stop = stop


func run() -> SolveResult:
	_start_ms = Time.get_ticks_msec()
	if Rules.is_won(_board):
		return _result(SolveResult.WIN, &"")
	_visited[_policy.key(_board)] = true
	var stopped: StringName = _limit()
	if stopped != &"":
		return _result(SolveResult.UNKNOWN, stopped)
	_nodes = 1
	# One frame per position on the line: its actions, the next one to try, and the
	# length of the line before the action that led to it.
	var frame_actions: Array[PackedInt32Array] = [_policy.dfs_children(_board)]
	var frame_next: PackedInt32Array = PackedInt32Array([0])
	var frame_mark: PackedInt32Array = PackedInt32Array([0])
	while not frame_actions.is_empty():
		var d: int = frame_actions.size() - 1
		var actions: PackedInt32Array = frame_actions[d]
		var i: int = frame_next[d]
		if i >= actions.size():
			_revert_to(frame_mark[d])
			frame_actions.resize(d)
			frame_next.resize(d)
			frame_mark.resize(d)
			continue
		frame_next[d] = i + 1
		var mark: int = _moves.size()
		if not _perform(actions[i]):
			push_error("Solver: a move the search chose was not legal (a solver bug)")
			return _result(SolveResult.UNKNOWN, &"error")
		if Rules.is_won(_board):
			return _result(SolveResult.WIN, &"")
		var key: Variant = _policy.key(_board)
		if _visited.has(key):
			_revert_to(mark)
			continue
		_visited[key] = true
		stopped = _limit()
		if stopped != &"":
			return _result(SolveResult.UNKNOWN, stopped)
		_nodes += 1
		frame_actions.append(_policy.dfs_children(_board))
		frame_next.append(0)
		frame_mark.append(mark)
	return _result(SolveResult.NO_WIN, &"")


## &"" to go on, else why the search must stop before expanding one more position.
func _limit() -> StringName:
	if _max_nodes > 0 and _nodes >= _max_nodes:
		return &"nodes"
	if _max_states > 0 and _visited.size() > _max_states:
		return &"memory"
	if _max_ms > 0 and Time.get_ticks_msec() - _start_ms >= _max_ms:
		return &"time"
	if _stop != null and _stop.is_cancelled():
		return &"cancel"
	return &""


## Makes the action's stock moves, then its move, recording each on the line. False when
## any of them was refused (Rules.apply() has then pushed an error).
func _perform(action: int) -> bool:
	var steps: int = action >> Policy.STEP_SHIFT
	for s: int in steps:
		if not _apply(_policy.stock_move(_board)):
			return false
	return _apply(action & Policy.MOVE_MASK)


func _apply(move: int) -> bool:
	var token: int = Rules.apply(_board, move)
	if token < 0:
		return false
	_moves.append(move)
	_tokens.append(token)
	return true


## Takes back moves, newest first, until the line has mark moves.
func _revert_to(mark: int) -> void:
	var i: int = _moves.size() - 1
	while i >= mark:
		Rules.revert(_board, _moves[i], _tokens[i])
		i -= 1
	_moves.resize(mark)
	_tokens.resize(mark)


func _result(outcome: int, stopped_by: StringName) -> SolveResult:
	var result: SolveResult = SolveResult.new()
	result.outcome = outcome
	result.stopped_by = stopped_by
	if outcome == SolveResult.WIN:
		result.line = _moves.duplicate()
	result.nodes = _nodes
	result.elapsed_ms = Time.get_ticks_msec() - _start_ms
	return result
