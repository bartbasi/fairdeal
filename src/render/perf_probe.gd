# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name PerfProbe extends Node
## Frame times to the log, in debug builds only (ARCH 12.4). Add it to the tree; it prints a
## line every REPORT_SECONDS with the frames per second, the 99th percentile frame, the
## script time, draw calls and objects, and a summary for each scene started with
## set_scene(). Read it with `adb logcat -s godot`.
##
## Nothing is allocated per frame: the samples go into arrays made once. A release build
## switches the node off.

const REPORT_SECONDS: float = 2.0
const MAX_SAMPLES: int = 36000  ## ten minutes at 60 fps; a longer scene keeps its last ten minutes

## The last summary line, for tests.
var last_summary: String = ""

var _scene: String = "idle"
var _samples: PackedFloat32Array = PackedFloat32Array()  # frame ms of the scene, a ring
var _count: int = 0  # frames in the scene, up to MAX_SAMPLES
var _next: int = 0
var _total_ms: float = 0.0  # of all frames of the scene
var _frames: int = 0
var _worst_ms: float = 0.0
var _window: PackedFloat32Array = PackedFloat32Array()  # frame ms since the last line
var _window_count: int = 0
var _window_seconds: float = 0.0
var _last_usec: int = 0


func _init() -> void:
	_samples.resize(MAX_SAMPLES)
	_window.resize(600)


func _ready() -> void:
	if not OS.is_debug_build():
		set_process(false)
		return
	_last_usec = Time.get_ticks_usec()


## Ends the summary of the scene so far and starts a new one: "deal", "drag", "win", "idle", "style".
func set_scene(scene: String) -> void:
	_print_summary()
	_scene = scene
	_count = 0
	_next = 0
	_total_ms = 0.0
	_frames = 0
	_worst_ms = 0.0


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	var ms: float = float(now - _last_usec) / 1000.0
	_last_usec = now
	record_frame(ms)


func _exit_tree() -> void:
	if _frames > 0:
		_print_summary()


## Adds one frame time. _process() calls it; tests call it with made up times.
func record_frame(ms: float) -> void:
	_samples[_next] = ms
	_next = (_next + 1) % MAX_SAMPLES
	_count = mini(_count + 1, MAX_SAMPLES)
	_frames += 1
	_total_ms += ms
	_worst_ms = maxf(_worst_ms, ms)
	if _window_count < _window.size():
		_window[_window_count] = ms
		_window_count += 1
	_window_seconds += ms / 1000.0
	if _window_seconds >= REPORT_SECONDS:
		_print_line()


## The 99th percentile of the first `count` values of `values`.
static func percentile_99(values: PackedFloat32Array, count: int) -> float:
	if count <= 0:
		return 0.0
	var sorted: PackedFloat32Array = values.slice(0, count)
	sorted.sort()
	return sorted[clampi(ceili(0.99 * float(count)) - 1, 0, count - 1)]


func _print_line() -> void:
	var fps: float = float(_window_count) / maxf(_window_seconds, 0.001)
	print("perf %s: fps %.1f, p99 %.1f ms, process %.2f ms, draws %d, objects %d, textures %.1f MB" % [
		_scene, fps, percentile_99(_window, _window_count),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
	_window_count = 0
	_window_seconds = 0.0


func _print_summary() -> void:
	if _frames == 0:
		return
	last_summary = "perf summary %s: %d frames, mean %.1f ms, p99 %.1f ms, worst %.1f ms" % [
		_scene, _frames, _total_ms / float(_frames), percentile_99(_samples, _count), _worst_ms]
	print(last_summary)
