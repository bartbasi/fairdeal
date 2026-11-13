# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## PerfProbe: the 99th percentile, and a summary line per scene.


func test_the_99th_percentile_of_a_hundred_frames_is_the_second_worst() -> void:
	var values: PackedFloat32Array = PackedFloat32Array()
	values.resize(200)
	for i: int in 100:
		values[i] = 16.0
	values[37] = 40.0
	values[80] = 25.0
	assert_eq(PerfProbe.percentile_99(values, 100), 25.0)
	assert_eq(PerfProbe.percentile_99(values, 0), 0.0)
	assert_eq(PerfProbe.percentile_99(values, 1), 16.0)


func test_a_scene_summary_has_mean_p99_and_worst() -> void:
	var probe: PerfProbe = PerfProbe.new()
	probe.set_scene("deal")
	for i: int in 99:
		probe.record_frame(10.0)
	probe.record_frame(110.0)
	probe.set_scene("drag")
	assert_true(probe.last_summary.begins_with("perf summary deal: 100 frames"), probe.last_summary)
	assert_true(probe.last_summary.contains("mean 11.0 ms"), probe.last_summary)
	assert_true(probe.last_summary.contains("p99 10.0 ms"), probe.last_summary)
	assert_true(probe.last_summary.contains("worst 110.0 ms"), probe.last_summary)
	probe.free()


func test_a_new_scene_starts_a_new_summary() -> void:
	var probe: PerfProbe = PerfProbe.new()
	probe.set_scene("idle")
	probe.record_frame(16.0)
	probe.set_scene("win")
	probe.record_frame(33.0)
	probe.set_scene("idle")
	assert_true(probe.last_summary.begins_with("perf summary win: 1 frames"), probe.last_summary)
	assert_true(probe.last_summary.contains("worst 33.0 ms"), probe.last_summary)
	probe.free()
