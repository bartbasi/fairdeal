# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name Solver extends RefCounted
## Finds a winning line from a position, or proves there is none (ARCH 5.1). Pure: no
## Nodes, no shared state, so a solve can run on a worker thread (ARCH 5.2).
##
## "Yes" is never a guess: a winning line is played again on a fresh copy of the board,
## move by move through Rules, before WIN is returned. "No" is never a guess: NO_WIN
## comes only from a search that reached every position it could without hitting a
## limit, with pruning proven never to lose a win. Anything else is UNKNOWN.

const Policy: GDScript = preload("res://src/solver/policy.gd")
const KlondikePolicy: GDScript = preload("res://src/solver/policy_klondike.gd")
const SpiderPolicy: GDScript = preload("res://src/solver/policy_spider.gd")
const FreeCellPolicy: GDScript = preload("res://src/solver/policy_freecell.gd")
const TriPeaksPolicy: GDScript = preload("res://src/solver/policy_tripeaks.gd")
const BestFirst: GDScript = preload("res://src/solver/search.gd")
const DepthFirst: GDScript = preload("res://src/solver/search_dfs.gd")
const Beam: GDScript = preload("res://src/solver/search_beam.gd")

const HINT_MS: int = 1000  ## RULES 10.3.1
const CHECK_MS: int = 3000  ## RULES 11.1
const SHOW_MS: int = 10000  ## RULES 17.4, 17.5: "Show me how" for a deal not in the library
const PHONE_MAX_STATES: int = 400000  ## positions remembered at most during one solve on the phone (ARCH 12)


## The phases of a solve, per mode, in order: [kind, width, prune, share]. kind is
## &"depth", &"best" or &"beam"; width is the beam width; prune turns on the policy's
## pruning of moves that look pointless; share is the percent of the budget still left
## that the phase may use. The last phase takes the rest. It never prunes and is
## complete, so it alone can prove NO_WIN. The earlier phases find most wins faster.
const PLANS: Dictionary = {
	&"klondike_1": [[&"beam", 4, true, 10], [&"beam", 64, true, 40], [&"depth", 0, false, 100]],
	&"klondike_3": [[&"beam", 4, true, 10], [&"beam", 64, true, 40], [&"depth", 0, false, 100]],
	&"spider_1": [[&"depth", 0, true, 30], [&"beam", 64, true, 50], [&"best", 0, false, 100]],
	&"spider_2": [[&"depth", 0, true, 20], [&"beam", 64, true, 70], [&"best", 0, false, 100]],
	&"spider_4": [[&"beam", 4, true, 10], [&"beam", 64, true, 70], [&"best", 0, false, 100]],
	&"freecell": [[&"beam", 4, false, 10], [&"beam", 32, false, 30], [&"best", 0, false, 100]],
	&"tripeaks": [[&"best", 0, false, 100]],
}
## The node budget of each phase before the last when a solve has no limit at all.
const OPEN_PHASE_NODES: int = 50000


## Synchronous. max_ms 0 means no time limit, max_nodes 0 no node limit, max_states 0
## no limit on positions remembered (max_states holds for each phase). Never changes
## board: every phase works on its own copy. With max_ms 0 the same board and limits
## give the same result on every machine.
static func solve(board: Board, max_ms: int, max_nodes: int, max_states: int, stop: SolveStop = null) -> SolveResult:
	var plan: Array = PLANS.get(board.mode, PLANS[&"tripeaks"])
	var start_ms: int = Time.get_ticks_msec()
	var nodes: int = 0
	var stopped_by: StringName = &"nodes"
	for i: int in plan.size():
		var phase: Array = plan[i]
		var last: bool = i == plan.size() - 1
		var share: int = phase[3]
		var phase_nodes: int = 0
		if max_nodes > 0:
			var left: int = max_nodes - nodes
			if left <= 0:
				stopped_by = &"nodes"
				break
			@warning_ignore("integer_division")
			phase_nodes = left if last else maxi(1, left * share / 100)
		elif max_ms <= 0 and not last:
			phase_nodes = OPEN_PHASE_NODES
		var phase_ms: int = 0
		if max_ms > 0:
			var left_ms: int = max_ms - (Time.get_ticks_msec() - start_ms)
			if left_ms <= 0:
				stopped_by = &"time"
				break
			@warning_ignore("integer_division")
			phase_ms = left_ms if last else maxi(1, left_ms * share / 100)
		var result: SolveResult = run_search(board, phase[0], phase[1], phase[2], phase_ms, phase_nodes, max_states, stop)
		nodes += result.nodes
		result.nodes = nodes
		result.elapsed_ms = Time.get_ticks_msec() - start_ms
		if result.outcome != SolveResult.UNKNOWN or result.stopped_by == &"cancel" or result.stopped_by == &"error":
			return result
		# A phase that stopped early hands what is left to the next phase. Only the last
		# phase's reason counts, and "pruned" never ends a solve.
		if result.stopped_by != &"pruned":
			stopped_by = result.stopped_by
	if max_ms > 0 and Time.get_ticks_msec() - start_ms >= max_ms:
		stopped_by = &"time"
	var unknown: SolveResult = SolveResult.new()
	unknown.outcome = SolveResult.UNKNOWN
	unknown.stopped_by = stopped_by
	unknown.nodes = nodes
	unknown.elapsed_ms = Time.get_ticks_msec() - start_ms
	return unknown


## One search of the given kind (&"best", &"depth" or &"beam" of the given width), with
## or without pruning of moves that look pointless. With prune on, NO_WIN becomes
## UNKNOWN (&"pruned"), since such a search may have left out the only win. A beam that
## runs out of positions also gives UNKNOWN (&"pruned"). A WIN is always checked by wins().
static func run_search(board: Board, kind: StringName, width: int, prune: bool, max_ms: int, max_nodes: int, max_states: int, stop: SolveStop) -> SolveResult:
	var work: Board = board.copy()
	var policy: Policy = make_policy(work)
	policy.prune = prune
	var result: SolveResult
	if kind == &"depth":
		result = DepthFirst.new(work, policy, max_ms, max_nodes, max_states, stop).run()
	elif kind == &"beam":
		result = Beam.new(work, policy, width, max_ms, max_nodes, max_states, stop).run()
	else:
		result = BestFirst.new(work, policy, max_ms, max_nodes, max_states, stop).run()
	if result.outcome == SolveResult.NO_WIN and prune:
		result.outcome = SolveResult.UNKNOWN
		result.stopped_by = &"pruned"
	if result.outcome == SolveResult.WIN and not wins(board, result.line):
		push_error("Solver: a winning line failed its replay check (a solver bug)")
		result.outcome = SolveResult.UNKNOWN
		result.line = PackedInt32Array()
		result.stopped_by = &"error"
	return result


## The policy for the board's game, set up on it.
static func make_policy(board: Board) -> Policy:
	var policy: Policy
	match Modes.game_of(board.mode):
		&"klondike":
			policy = KlondikePolicy.new()
		&"spider":
			policy = SpiderPolicy.new()
		&"freecell":
			policy = FreeCellPolicy.new()
		_:
			policy = TriPeaksPolicy.new()
	policy.setup(board)
	return policy


## True when line, played from a copy of board through Rules.is_legal() and
## Rules.apply(), is legal at every move, wins with its last move and not before.
## An empty line wins only a board that is already won.
static func wins(board: Board, line: PackedInt32Array) -> bool:
	var b: Board = board.copy()
	if line.is_empty():
		return Rules.is_won(b)
	for i: int in line.size():
		if Rules.is_won(b) or not Rules.is_legal(b, line[i]):
			return false
		Rules.apply(b, line[i])
	return Rules.is_won(b)
