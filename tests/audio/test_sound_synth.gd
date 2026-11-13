# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## SoundSynth: every sound of every style is made, sane, quiet enough, free of
## clicks and the same on every run. The ambient loop joins with no jump.

## The shortest and longest a card sound may be, in seconds.
const MIN_SECONDS: float = 0.03
const MAX_SECONDS: float = 2.0
## The first and last samples must be this close to zero.
const EDGE: float = 0.002
## No step between two neighbouring samples of a tone may be larger than this. A
## click is a step far larger than the sound around it. The noise sounds are
## left out: a hiss steps a lot by nature, and their edges are checked instead.
const MAX_STEP: float = 0.3
const TONES: Array[StringName] = [&"invalid", &"win"]

var synth: SoundSynth = null


func before_each() -> void:
	synth = SoundSynth.new()


func _peak(data: PackedFloat32Array) -> float:
	var peak: float = 0.0
	for value: float in data:
		peak = maxf(peak, absf(value))
	return peak


func _rms(data: PackedFloat32Array) -> float:
	var sum: float = 0.0
	for value: float in data:
		sum += value * value
	return sqrt(sum / float(maxi(data.size(), 1)))


func _max_step(data: PackedFloat32Array) -> float:
	var biggest: float = 0.0
	for i: int in range(1, data.size()):
		biggest = maxf(biggest, absf(data[i] - data[i - 1]))
	return biggest


## How bright a sound is: the mean step between samples, over the mean level.
func _brightness(data: PackedFloat32Array) -> float:
	var steps: float = 0.0
	var level: float = 0.0
	for i: int in range(1, data.size()):
		steps += absf(data[i] - data[i - 1])
		level += absf(data[i])
	return steps / maxf(level, 0.000001)


func test_there_are_three_styles_and_five_sounds() -> void:
	assert_eq(SoundSynth.STYLES.size(), 3)
	assert_eq(SoundSynth.SOUNDS, [&"deal", &"flip", &"place", &"invalid", &"win"] as Array[StringName])
	# The synth's styles are the settings' styles (the audio code itself may not
	# use src/save/, so the test checks it).
	assert_eq(SoundSynth.STYLES, Settings.STYLES)


func test_every_sound_of_every_style_is_made_and_sane() -> void:
	for style: StringName in SoundSynth.STYLES:
		for sound: StringName in SoundSynth.SOUNDS:
			var name: String = "%s %s" % [style, sound]
			var data: PackedFloat32Array = synth.samples(style, sound)
			var seconds: float = float(data.size()) / float(SoundSynth.RATE)
			assert_true(seconds >= MIN_SECONDS and seconds <= MAX_SECONDS, "%s is %.3f s long" % [name, seconds])
			var peak: float = _peak(data)
			assert_true(peak <= 1.0, "%s clips: peak %f" % [name, peak])
			assert_near(peak, SoundSynth.PEAK, 0.001, "%s peak" % name)
			assert_true(_rms(data) > 0.01, "%s is nearly silent" % name)
			for value: float in data:
				assert_true(is_finite(value), "%s holds a bad number" % name)
				if not is_finite(value):
					break


func test_every_sound_starts_and_ends_at_zero_with_no_click() -> void:
	for style: StringName in SoundSynth.STYLES:
		for sound: StringName in SoundSynth.SOUNDS:
			var name: String = "%s %s" % [style, sound]
			var data: PackedFloat32Array = synth.samples(style, sound)
			assert_true(absf(data[0]) <= EDGE, "%s starts at %f" % [name, data[0]])
			assert_true(absf(data[data.size() - 1]) <= EDGE, "%s ends at %f" % [name, data[data.size() - 1]])
			if TONES.has(sound):
				assert_true(_max_step(data) <= MAX_STEP, "%s has a step of %f" % [name, _max_step(data)])
			# The last millisecond is quiet: nothing stops abruptly.
			var edge: int = SoundSynth.RATE / 1000
			assert_true(_peak(data.slice(data.size() - edge)) < 0.2 * SoundSynth.PEAK, "%s ends loud" % name)


func test_the_same_style_gives_the_same_samples_every_time() -> void:
	for style: StringName in SoundSynth.STYLES:
		for sound: StringName in SoundSynth.SOUNDS:
			var first: PackedFloat32Array = synth.samples(style, sound)
			# Other sounds in between, and a second synth, change nothing.
			synth.samples(&"modern", &"deal")
			var again: PackedFloat32Array = synth.samples(style, sound)
			var other: PackedFloat32Array = SoundSynth.new().samples(style, sound)
			assert_eq(first.to_byte_array(), again.to_byte_array(), "%s %s changed on a second run" % [style, sound])
			assert_eq(first.to_byte_array(), other.to_byte_array(), "%s %s differs between synths" % [style, sound])


func test_the_styles_sound_different() -> void:
	for sound: StringName in SoundSynth.SOUNDS:
		var lamp: PackedFloat32Array = synth.samples(&"lamplight", sound)
		var classic: PackedFloat32Array = synth.samples(&"classic", sound)
		var modern: PackedFloat32Array = synth.samples(&"modern", sound)
		assert_ne(lamp.to_byte_array(), classic.to_byte_array(), "lamplight and classic %s are alike" % sound)
		assert_ne(classic.to_byte_array(), modern.to_byte_array(), "classic and modern %s are alike" % sound)
		assert_ne(lamp.to_byte_array(), modern.to_byte_array(), "lamplight and modern %s are alike" % sound)


func test_lamplight_is_softer_and_modern_brighter() -> void:
	# The swish and the knock get brighter from Lamplight to Classic to Modern.
	for sound: StringName in [&"deal", &"place"]:
		var lamp: float = _brightness(synth.samples(&"lamplight", sound))
		var classic: float = _brightness(synth.samples(&"classic", sound))
		var modern: float = _brightness(synth.samples(&"modern", sound))
		assert_true(lamp < classic and classic < modern, "%s: %f %f %f" % [sound, lamp, classic, modern])
	# The flip click and the knock are lowest in Lamplight and highest in Modern.
	for key: String in ["flip_tone", "place_tone", "bad_hi"]:
		var a: float = SoundSynth.PARAMS[&"lamplight"][key]
		var b: float = SoundSynth.PARAMS[&"classic"][key]
		var c: float = SoundSynth.PARAMS[&"modern"][key]
		assert_true(a < b and b < c, key)
	# The win chime is lowest in Lamplight and highest in Modern.
	var chime_lamp: Array = SoundSynth.PARAMS[&"lamplight"]["chime"]
	var chime_classic: Array = SoundSynth.PARAMS[&"classic"]["chime"]
	var chime_modern: Array = SoundSynth.PARAMS[&"modern"]["chime"]
	assert_true(float(chime_lamp[0]) < float(chime_classic[0]) and float(chime_classic[0]) < float(chime_modern[0]))


func test_an_unknown_style_or_sound_gives_nothing() -> void:
	assert_true(synth.samples(&"nope", &"deal").is_empty())
	assert_true(synth.samples(&"lamplight", &"nope").is_empty())
	assert_true(synth.build_set(&"nope").is_empty())


func test_a_set_is_five_16_bit_mono_streams_of_about_100_kb() -> void:
	for style: StringName in SoundSynth.STYLES:
		var built: Dictionary[StringName, AudioStreamWAV] = synth.build_set(style)
		assert_eq(built.size(), 5)
		var bytes: int = 0
		for sound: StringName in SoundSynth.SOUNDS:
			var stream: AudioStreamWAV = built[sound]
			assert_not_null(stream, "%s %s" % [style, sound])
			assert_eq(stream.format, AudioStreamWAV.FORMAT_16_BITS)
			assert_false(stream.stereo)
			assert_eq(stream.mix_rate, SoundSynth.RATE)
			assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_DISABLED)
			var data: PackedFloat32Array = synth.samples(style, sound)
			assert_eq(stream.data.size(), data.size() * 2)
			# The 16 bit data is the float data, to the nearest step.
			assert_near(float(stream.data.decode_s16(2 * (data.size() / 2))) / 32767.0, data[data.size() / 2], 0.0001)
			bytes += stream.data.size()
		assert_true(bytes <= 110000, "%s set is %d bytes" % [style, bytes])
		assert_true(bytes >= 60000, "%s set is only %d bytes" % [style, bytes])


func test_the_16_bit_data_never_wraps() -> void:
	var loud: PackedFloat32Array = PackedFloat32Array([0.0, 2.0, -2.0, 1.0, -1.0])
	var bytes: PackedByteArray = SoundSynth.pcm16(loud)
	assert_eq(bytes.decode_s16(2), 32767)
	assert_eq(bytes.decode_s16(4), -32767)


# The ambient track.

func test_the_ambient_loop_has_a_sane_length_and_level() -> void:
	var data: PackedFloat32Array = synth.ambient_samples()
	assert_eq(data.size(), SoundSynth.AMBIENT_RATE * SoundSynth.AMBIENT_SECONDS)
	assert_near(_peak(data), SoundSynth.AMBIENT_PEAK, 0.001)
	assert_true(_peak(data) < SoundSynth.PEAK, "the ambient track is quieter than the card sounds")
	assert_true(_rms(data) > 0.05, "the ambient track is nearly silent")
	var mean: float = 0.0
	for value: float in data:
		assert_true(is_finite(value))
		mean += value
	assert_true(absf(mean / float(data.size())) < 0.02, "the ambient track has an offset")


func test_the_ambient_loop_joins_without_a_jump() -> void:
	var data: PackedFloat32Array = synth.ambient_samples()
	var n: int = data.size()
	var step_max: float = _max_step(data)
	var join: float = data[0] - data[n - 1]
	assert_true(absf(join) <= step_max, "the seam steps %f, the largest step is %f" % [join, step_max])
	# The seam also bends no more than the rest of the loop: the step across it
	# differs from the step before it by no more than any other pair of steps.
	var bend_max: float = 0.0
	for i: int in range(2, n):
		bend_max = maxf(bend_max, absf((data[i] - data[i - 1]) - (data[i - 1] - data[i - 2])))
	var bend_before: float = absf(join - (data[n - 1] - data[n - 2]))
	var bend_after: float = absf((data[1] - data[0]) - join)
	assert_true(bend_before <= bend_max + 0.000001, "the bend into the seam is %f, the most elsewhere is %f" % [bend_before, bend_max])
	assert_true(bend_after <= bend_max + 0.000001, "the bend out of the seam is %f, the most elsewhere is %f" % [bend_after, bend_max])


func test_the_ambient_stream_loops_the_whole_track() -> void:
	var stream: AudioStreamWAV = synth.build_ambient()
	var n: int = SoundSynth.AMBIENT_RATE * SoundSynth.AMBIENT_SECONDS
	assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	assert_eq(stream.loop_begin, 0)
	assert_eq(stream.loop_end, n)
	assert_eq(stream.data.size(), n * 2)
	assert_eq(stream.mix_rate, SoundSynth.AMBIENT_RATE)
	assert_false(stream.stereo)
	assert_eq(stream.format, AudioStreamWAV.FORMAT_16_BITS)


func test_the_ambient_loop_is_the_same_every_time() -> void:
	var first: PackedFloat32Array = synth.ambient_samples()
	var second: PackedFloat32Array = SoundSynth.new().ambient_samples()
	assert_eq(first.to_byte_array(), second.to_byte_array())
