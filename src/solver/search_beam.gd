# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## One beam search. Internal to src/solver/. It keeps at most width positions at each
## depth: from all the children of one level it keeps the width best by the policy's
## score, never a position it kept before. It cannot prove that no win exists, so it
## answers WIN or UNKNOWN only. Positions change only through Rules.apply() and
## Rules.revert(), on copies of the start position.

const Policy: GDScript = preload("res://src/solver/policy.gd")
const SCORE_LIMIT: int = 1 << 30

var _root: Board
var _policy: Policy
var _width: int = 1
var _max_ms: int = 0
var _max_nodes: int = 0
var _max_states: int = 0
var _stop: SolveStop = null
var _start_ms: int = 0
var _nodes: int = 0
var _kept: Dictionary = {}  ## keys of every position kept so far
# Every kept position: its parent's entry and the action from it. Entry 0 is the start.
var _parent: PackedInt32Array = PackedInt32Array()
var _action: PackedInt32Array = PackedInt32Array()
# Children offered while expanding one level.
var _cand_order: PackedInt64Array = PackedInt64Array()
var _cand_parent: PackedInt32Array = PackedInt32Array()
var _cand_action: PackedInt32Array = PackedInt32Array()
var _cand_keys: Array = []
var _level_keys: Dictionary = {}
var _expanding: int = 0
var _expanding_board: Board = null
var _won_parent: int = -1
var _won_action: int = 0
var _offer: Callable = Callable()


## root is the search's own copy. policy has had setup() called on root.
func _init(root: Board, policy: Policy, width: int, max_ms: int, max_nodes: int, max_states: int, stop: SolveStop) -> void:
	_root = root
	_policy = policy
	_width = maxi(1, width)
	_max_ms = max_ms
	_max_nodes = max_nodes
	_max_states = max_states
	_stop = stop
	_offer = offer


func run() -> SolveResult:
	_start_ms = Time.get_ticks_msec()
	if Rules.is_won(_root):
		return _result(SolveResult.WIN, &"", PackedInt32Array())
	_kept[_policy.key(_root)] = true
	_parent.append(-1)
	_action.append(0)
	var level: Array[Board] = [_root.copy()]
	var level_entries: PackedInt32Array = PackedInt32Array([0])
	while true:
		_cand_order.clear()
		_cand_parent.clear()
		_cand_action.clear()
		_cand_keys.clear()
		_level_keys.clear()
		for i: int in level.size():
			var stopped: StringName = _limit()
			if stopped != &"":
				return _result(SolveResult.UNKNOWN, stopped, PackedInt32Array())
			_expanding = level_entries[i]
			_expanding_board = level[i]
			_policy.expand(level[i], _offer)
			_nodes += 1
			if _won_parent >= 0:
				return _result(SolveResult.WIN, &"", _line_to(_won_parent, _won_action))
		if _cand_order.is_empty():
			return _result(SolveResult.UNKNOWN, &"pruned", PackedInt32Array())
		_cand_order.sort()
		var next: Array[Board] = []
		var next_entries: PackedInt32Array = PackedInt32Array()
		var parents_board: Dictionary = {}
		for i: int in level.size():
			parents_board[level_entries[i]] = level[i]
		for j: int in mini(_width, _cand_order.size()):
			var c: int = _cand_order[j] & 0xFFFFFFFF
			var board: Board = (parents_board[_cand_parent[c]] as Board).copy()
			if not _perform(board, _cand_action[c], PackedInt32Array()):
				push_error("Solver: a move the search chose was not legal (a solver bug)")
				return _result(SolveResult.UNKNOWN, &"error", PackedInt32Array())
			_kept[_cand_keys[c]] = true
			next_entries.append(_parent.size())
			_parent.append(_cand_parent[c])
			_action.append(_cand_action[c])
			next.append(board)
		level = next
		level_entries = next_entries
	return _result(SolveResult.UNKNOWN, &"pruned", PackedInt32Array())


## Called by the policy while the board being expanded is at one of its children.
func offer(action: int) -> void:
	if _won_parent >= 0:
		return
	if Rules.is_won(_expanding_board):
		_won_parent = _expanding
		_won_action = action
		return
	var key: Variant = _policy.key(_expanding_board)
	if _kept.has(key) or _level_keys.has(key):
		return
	_level_keys[key] = true
	var part: int = SCORE_LIMIT - clampi(_policy.last_score, -SCORE_LIMIT + 1, SCORE_LIMIT - 1)
	_cand_order.append((part << 32) | _cand_parent.size())
	_cand_parent.append(_expanding)
	_cand_action.append(action)
	_cand_keys.append(key)


func _limit() -> StringName:
	if _max_nodes > 0 and _nodes >= _max_nodes:
		return &"nodes"
	if _max_states > 0 and _kept.size() > _max_states:
		return &"memory"
	if _max_ms > 0 and Time.get_ticks_msec() - _start_ms >= _max_ms:
		return &"time"
	if _stop != null and _stop.is_cancelled():
		return &"cancel"
	return &""


## The raw moves from the start to the child reached by action from entry parent.
func _line_to(parent: int, action: int) -> PackedInt32Array:
	var actions: PackedInt32Array = PackedInt32Array([action])
	var e: int = parent
	while e > 0:
		actions.append(_action[e])
		e = _parent[e]
	actions.reverse()
	var board: Board = _root.copy()
	var line: PackedInt32Array = PackedInt32Array()
	for a: int in actions:
		if not _perform(board, a, line):
			return PackedInt32Array()
	return line


## Makes the action's stock moves, then its move, on board, adding each to line.
func _perform(board: Board, action: int, line: PackedInt32Array) -> bool:
	var steps: int = action >> Policy.STEP_SHIFT
	for s: int in steps:
		var sm: int = _policy.stock_move(board)
		if Rules.apply(board, sm) < 0:
			return false
		line.append(sm)
	var m: int = action & Policy.MOVE_MASK
	if Rules.apply(board, m) < 0:
		return false
	line.append(m)
	return true


func _result(outcome: int, stopped_by: StringName, line: PackedInt32Array) -> SolveResult:
	var result: SolveResult = SolveResult.new()
	result.outcome = outcome
	result.stopped_by = stopped_by
	result.line = line
	result.nodes = _nodes
	result.elapsed_ms = Time.get_ticks_msec() - _start_ms
	return result
