# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## One best first search, on one board, in place. Internal to src/solver/: Solver.solve()
## makes one per solve, so nothing is shared between solves or threads.
##
## Every position reached gets an exact key from its policy and is remembered, so no
## position is entered twice. The search keeps a tree of the positions it has reached
## (each with its parent and the action from it) and always expands the open position
## its policy scores best, newest first among equals. Expanding offers every child the
## policy allows; the policies leave out only moves proven never to lose a win. So when
## no open position is left and no limit was hit, every reachable position was searched
## and there is no win.
##
## The board follows the search around the tree: to expand a position the search takes
## back moves to the nearest position on its current line, then plays the actions down
## to it. Positions change only through Rules.apply() and Rules.revert().

const Policy: GDScript = preload("res://src/solver/policy.gd")

const SCORE_LIMIT: int = 1 << 30
const NODE_LIMIT: int = 0x7FFFFFFF

var _board: Board
var _policy: Policy
var _max_ms: int = 0
var _max_nodes: int = 0
var _max_states: int = 0
var _stop: SolveStop = null
var _visited: Dictionary = {}
var _nodes: int = 0
var _start_ms: int = 0

# The tree: one entry per position reached. Node 0 is the start.
var _parent: PackedInt32Array = PackedInt32Array()
var _action: PackedInt32Array = PackedInt32Array()
var _depth: PackedInt32Array = PackedInt32Array()
# Open positions: a binary heap of (score part << 32) | (NODE_LIMIT - node), smallest first.
var _heap: PackedInt64Array = PackedInt64Array()
# The current line: the tree nodes from the start to the board's position, the length
# of the move list before each node's action, and the moves with their undo tokens.
var _line_nodes: PackedInt32Array = PackedInt32Array()
var _line_mark: PackedInt32Array = PackedInt32Array()
var _moves: PackedInt32Array = PackedInt32Array()
var _tokens: PackedInt64Array = PackedInt64Array()
var _expanding: int = 0
var _won_node: int = -1
var _offer: Callable = Callable()


## board is the search's own copy: the search changes it and puts it back. policy has
## had setup() called on board.
func _init(board: Board, policy: Policy, max_ms: int, max_nodes: int, max_states: int, stop: SolveStop) -> void:
	_board = board
	_policy = policy
	_max_ms = max_ms
	_max_nodes = max_nodes
	_max_states = max_states
	_stop = stop
	_offer = offer


func run() -> SolveResult:
	_start_ms = Time.get_ticks_msec()
	if Rules.is_won(_board):
		return _result(SolveResult.WIN, &"")
	_visited[_policy.key(_board)] = true
	_parent.append(-1)
	_action.append(0)
	_depth.append(0)
	_line_nodes.append(0)
	_line_mark.append(0)
	_push(0, 0)
	while not _heap.is_empty():
		var stopped: StringName = _limit()
		if stopped != &"":
			return _result(SolveResult.UNKNOWN, stopped)
		var node: int = _pop()
		if not _go_to(node):
			return _bug()
		_expanding = node
		_policy.expand(_board, _offer)
		_nodes += 1
		if _won_node >= 0:
			if not _go_to(_won_node):
				return _bug()
			return _result(SolveResult.WIN, &"")
	return _result(SolveResult.NO_WIN, &"")


## Called by the policy with the board at a child of the position being expanded, and
## the action that leads there. Reads the board and never changes it.
func offer(action: int) -> void:
	if _won_node >= 0:
		return
	if Rules.is_won(_board):
		_won_node = _add(action)
		return
	var key: Variant = _policy.key(_board)
	if _visited.has(key):
		return
	_visited[key] = true
	_push(_add(action), _policy.last_score)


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


func _add(action: int) -> int:
	var node: int = _parent.size()
	_parent.append(_expanding)
	_action.append(action)
	_depth.append(_depth[_expanding] + 1)
	return node


## Moves the board to a tree node: back along the current line to the nearest node it
## shares with the node's own line, then forward. False when a move was refused.
func _go_to(node: int) -> bool:
	var down: PackedInt32Array = PackedInt32Array()
	var y: int = node
	while _depth[y] >= _line_nodes.size() or _line_nodes[_depth[y]] != y:
		down.append(y)
		y = _parent[y]
	var keep: int = _depth[y] + 1
	if keep < _line_nodes.size():
		_revert_to(_line_mark[keep])
		_line_nodes.resize(keep)
		_line_mark.resize(keep)
	var i: int = down.size() - 1
	while i >= 0:
		var z: int = down[i]
		_line_nodes.append(z)
		_line_mark.append(_moves.size())
		if not _perform(_action[z]):
			return false
		i -= 1
	return true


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


## Adds an open node. A higher score is expanded first; among equal scores, the newest.
func _push(node: int, score: int) -> void:
	var part: int = SCORE_LIMIT - clampi(score, -SCORE_LIMIT + 1, SCORE_LIMIT - 1)
	var entry: int = (part << 32) | (NODE_LIMIT - node)
	var i: int = _heap.size()
	_heap.append(entry)
	while i > 0:
		@warning_ignore("integer_division")
		var up: int = (i - 1) / 2
		var above: int = _heap[up]
		if above <= entry:
			break
		_heap[i] = above
		i = up
	_heap[i] = entry


func _pop() -> int:
	var best: int = _heap[0]
	var last: int = _heap[_heap.size() - 1]
	_heap.resize(_heap.size() - 1)
	var n: int = _heap.size()
	if n > 0:
		var i: int = 0
		while true:
			var child: int = 2 * i + 1
			if child >= n:
				break
			var value: int = _heap[child]
			if child + 1 < n and _heap[child + 1] < value:
				child += 1
				value = _heap[child]
			if value >= last:
				break
			_heap[i] = value
			i = child
		_heap[i] = last
	return NODE_LIMIT - (best & 0xFFFFFFFF)


func _bug() -> SolveResult:
	push_error("Solver: a move the search chose was not legal (a solver bug)")
	return _result(SolveResult.UNKNOWN, &"error")


func _result(outcome: int, stopped_by: StringName) -> SolveResult:
	var result: SolveResult = SolveResult.new()
	result.outcome = outcome
	result.stopped_by = stopped_by
	if outcome == SolveResult.WIN:
		result.line = _moves.duplicate()
	result.nodes = _nodes
	result.elapsed_ms = Time.get_ticks_msec() - _start_ms
	return result
