# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name SolveTask extends RefCounted
## One solve on a worker thread, so the main thread keeps its whole frame (ARCH 5.2).
## The play screen polls is_done() once a frame, then calls finish(). Tests call start()
## then finish(), which waits. A task must be finished before it is dropped; if it is
## dropped anyway, it cancels and waits for its worker first.


## What the worker owns. The worker holds only this, never the task, so the task is
## always freed on the thread that holds it.
class Job extends RefCounted:
	var board: Board
	var max_ms: int = 0
	var stop: SolveStop = SolveStop.new()
	var mutex: Mutex = Mutex.new()
	var done: bool = false
	var result: SolveResult = null

	func run() -> void:
		var solved: SolveResult = Solver.solve(board, max_ms, 0, Solver.PHONE_MAX_STATES, stop)
		mutex.lock()
		result = solved
		done = true
		mutex.unlock()


var _thread: Thread = null
var _job: Job = null


## Copies board and starts the solve on a new low priority thread, with Solver's phone
## limit on positions remembered and no node limit. A task still running is cancelled
## and finished first.
func start(board: Board, max_ms: int) -> void:
	if _thread != null:
		cancel()
		finish()
	_job = Job.new()
	_job.board = board.copy()
	_job.max_ms = max_ms
	_thread = Thread.new()
	if _thread.start(_job.run, Thread.PRIORITY_LOW) != OK:
		_thread = null
		_job.result = _stopped()
		_job.done = true


## True once the worker has returned, and when no task was started.
func is_done() -> bool:
	if _job == null:
		return true
	_job.mutex.lock()
	var value: bool = _job.done
	_job.mutex.unlock()
	return value


## Returns at once. The worker stops within a few milliseconds with UNKNOWN, &"cancel".
func cancel() -> void:
	if _job != null:
		_job.stop.cancel()


## Joins the worker and returns its result. Blocks until the worker returns, so call it
## only after is_done() or cancel(). With no task started, UNKNOWN with &"cancel".
func finish() -> SolveResult:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	if _job == null or _job.result == null:
		return _stopped()
	return _job.result


## While the task is being freed its own methods cannot be called, so this reaches the
## job and the thread directly.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _thread != null:
		if _job != null:
			_job.stop.cancel()
		_thread.wait_to_finish()
		_thread = null


static func _stopped() -> SolveResult:
	var result: SolveResult = SolveResult.new()
	result.outcome = SolveResult.UNKNOWN
	result.stopped_by = &"cancel"
	return result
