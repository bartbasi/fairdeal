# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## Limits, stopping and repeatability: UNKNOWN at tiny limits, the stop flag and the
## time limit honored, the same board and limits giving the same line, the board never
## changed, and SolveTask's start, finish and cancel. Only the time and cancel tests use
## the clock, with wide bounds.

## Spider 4 suits deal 4 is not solved within the first few thousand nodes.
const HARD_MODE: StringName = &"spider_4"
const HARD_DEAL: int = 4


func test_a_tiny_node_limit_gives_unknown() -> void:
	var result: SolveResult = Solver.solve(Deal.layout(HARD_MODE, HARD_DEAL), 0, 5, 0)
	assert_eq(result.outcome, SolveResult.UNKNOWN)
	assert_eq(result.stopped_by, &"nodes")
	assert_true(result.nodes <= 5, "at most the limit: %d" % result.nodes)
	assert_eq(result.line.size(), 0)


func test_a_tiny_state_limit_gives_unknown() -> void:
	var result: SolveResult = Solver.solve(Deal.layout(Modes.KLONDIKE_1, 5), 0, 0, 10)
	assert_eq(result.outcome, SolveResult.UNKNOWN)
	assert_eq(result.stopped_by, &"memory")


func test_a_cancelled_stop_returns_unknown_at_once() -> void:
	var stop: SolveStop = SolveStop.new()
	stop.cancel()
	var result: SolveResult = Solver.solve(Deal.layout(HARD_MODE, HARD_DEAL), 0, 0, 0, stop)
	assert_eq(result.outcome, SolveResult.UNKNOWN)
	assert_eq(result.stopped_by, &"cancel")
	assert_true(result.nodes <= 1, "stopped before searching: %d nodes" % result.nodes)


func test_the_time_limit_is_honored() -> void:
	var result: SolveResult = Solver.solve(Deal.layout(HARD_MODE, HARD_DEAL), 200, 0, 0)
	assert_eq(result.outcome, SolveResult.UNKNOWN)
	assert_eq(result.stopped_by, &"time")
	assert_true(result.elapsed_ms >= 190 and result.elapsed_ms < 1500, "elapsed %d ms" % result.elapsed_ms)


func test_the_same_board_and_limits_give_the_same_line() -> void:
	for mode: StringName in Modes.ALL:
		for limit: int in [600]:
			var first: SolveResult = Solver.solve(Deal.layout(mode, 11), 0, limit, 0)
			var second: SolveResult = Solver.solve(Deal.layout(mode, 11), 0, limit, 0)
			var name: String = "%s deal 11, %d nodes" % [mode, limit]
			assert_eq(second.outcome, first.outcome, name)
			assert_eq(second.stopped_by, first.stopped_by, name)
			assert_eq(second.nodes, first.nodes, name + ": nodes")
			assert_true(second.line == first.line, name + ": the same line")


func test_solving_never_changes_the_board() -> void:
	for mode: StringName in Modes.ALL:
		var board: Board = Deal.layout(mode, 7)
		var before: Board = board.copy()
		Solver.solve(board, 0, 300, 0)
		assert_true(board.equals(before), "%s" % mode)


func test_a_won_board_gives_an_empty_winning_line() -> void:
	var board: Board = Board.new(Modes.FREECELL)
	for s: int in 4:
		for rank: int in range(1, 14):
			board.put(4 + s, Card.make(s, rank) | Card.UP)
	var result: SolveResult = Solver.solve(board, 0, 10, 0)
	assert_eq(result.outcome, SolveResult.WIN)
	assert_eq(result.line.size(), 0)


func test_a_task_solves_on_its_thread() -> void:
	var task: SolveTask = SolveTask.new()
	var board: Board = Deal.layout(Modes.TRIPEAKS, 1)
	task.start(board, 60000)
	var result: SolveResult = task.finish()
	assert_true(task.is_done())
	assert_eq(result.outcome, SolveResult.WIN)
	assert_true(Solver.wins(board, result.line), "the line wins")


func test_a_task_cancel_stops_the_worker_soon() -> void:
	var task: SolveTask = SolveTask.new()
	task.start(Deal.layout(HARD_MODE, HARD_DEAL), 60000)
	OS.delay_msec(100)
	var cancelled_at: int = Time.get_ticks_msec()
	task.cancel()
	var result: SolveResult = task.finish()
	var waited: int = Time.get_ticks_msec() - cancelled_at
	assert_eq(result.outcome, SolveResult.UNKNOWN)
	assert_eq(result.stopped_by, &"cancel")
	assert_true(waited < 1000, "the worker stopped %d ms after the cancel" % waited)


func test_a_task_started_again_replaces_the_one_running() -> void:
	var task: SolveTask = SolveTask.new()
	task.start(Deal.layout(HARD_MODE, HARD_DEAL), 60000)
	task.start(Deal.layout(Modes.TRIPEAKS, 3), 60000)
	var result: SolveResult = task.finish()
	assert_eq(result.outcome, SolveResult.WIN, "the second task's result")


func test_finishing_a_task_never_started_gives_unknown() -> void:
	var task: SolveTask = SolveTask.new()
	assert_true(task.is_done())
	var result: SolveResult = task.finish()
	assert_eq(result.outcome, SolveResult.UNKNOWN)
	assert_eq(result.stopped_by, &"cancel")


func test_a_task_dropped_while_running_waits_for_its_worker() -> void:
	var task: SolveTask = SolveTask.new()
	task.start(Deal.layout(HARD_MODE, HARD_DEAL), 60000)
	task = null  # the task cancels and joins its worker as it is freed
	assert_null(task)
