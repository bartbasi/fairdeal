# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name SolveStop extends RefCounted
## A cancel flag that is safe to set on one thread and read on another (ARCH 5.1).

var _mutex: Mutex = Mutex.new()
var _cancelled: bool = false


func cancel() -> void:
	_mutex.lock()
	_cancelled = true
	_mutex.unlock()


func is_cancelled() -> bool:
	_mutex.lock()
	var value: bool = _cancelled
	_mutex.unlock()
	return value
