# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name SoundSynth
extends RefCounted
## Makes every sound of the game in code: the five card sounds of each style and
## the one ambient track. No audio files. A sound is built as float samples
## first (`samples()`, `ambient_samples()`), then packed into a 16 bit mono
## AudioStreamWAV. The samples are the same on every run: the only noise is a
## small xorshift generator that is reseeded from a constant for each sound.
##
## Every card sound is scaled to the same peak (PEAK). How loud it plays is the
## mix's job (AudioService.GAIN_DB), so all the levels live in one table.
## Each sound starts at zero and is faded out at its end, so it never clicks.

## Sample rate of the card sounds (ARCH 10.4).
const RATE: int = 22050
## Sample rate of the ambient track (ARCH 10.4: the same as the card sounds).
const AMBIENT_RATE: int = RATE
## Length of the ambient loop in seconds. At most 20 and under 1 MB (ARCH 10.4).
const AMBIENT_SECONDS: int = 12
## The peak of every card sound, below full scale.
const PEAK: float = 0.85
## The peak of the ambient track.
const AMBIENT_PEAK: float = 0.5
## Fade in at the start of every card sound, in seconds.
const FADE_IN: float = 0.001
## Fade out at the end of a card sound, in seconds. The win chime has a longer one.
const FADE_OUT: float = 0.004
const FADE_OUT_WIN: float = 0.08

const STYLES: Array[StringName] = [&"lamplight", &"classic", &"modern"]
const SOUNDS: Array[StringName] = [&"deal", &"flip", &"place", &"invalid", &"win"]

## What makes the styles differ (docs/art, "Sound"). Lamplight is lower and
## softer, Classic is neutral, Modern is brighter and crisper. `swish_cut` is the
## low pass of the paper swish in Hz. `flip_tone` is the click's pitch, `place_tone`
## the knock's pitch. `bright` runs from 0 (dull) to 1 (crisp). `bad_hi` and
## `bad_lo` are the two falling tones of the invalid sound. `chime` is the four
## notes of the win arpeggio: G major, C major and D major.
const PARAMS: Dictionary = {
	&"lamplight": {
		"swish_cut": 1500.0, "flip_tone": 1100.0, "place_tone": 140.0, "bright": 0.25,
		"bad_hi": 207.65, "bad_lo": 174.61, "chime": [392.0, 493.88, 587.33, 783.99],
	},
	&"classic": {
		"swish_cut": 2400.0, "flip_tone": 1500.0, "place_tone": 175.0, "bright": 0.55,
		"bad_hi": 233.08, "bad_lo": 196.0, "chime": [523.25, 659.25, 783.99, 1046.5],
	},
	&"modern": {
		"swish_cut": 3200.0, "flip_tone": 2100.0, "place_tone": 210.0, "bright": 0.8,
		"bad_hi": 261.63, "bad_lo": 220.0, "chime": [587.33, 739.99, 880.0, 1174.66],
	},
}

## The ambient pad: four notes of an open A fifth, each as two oscillators a few
## hundredths of a Hz apart, so the pad slowly swells and fades by itself. Each
## entry is: frequency in Hz, detune in whole cycles per loop, start phase, level.
const PAD: Array = [
	[110.0, 1.0, 0.0, 1.0],
	[164.81, 2.0, 1.7, 0.7],
	[220.0, 1.0, 3.3, 0.5],
	[329.63, 3.0, 4.9, 0.25],
]

var _state: int = 0x2545F491


## The float samples of one card sound, from -PEAK to PEAK. An unknown style or
## sound gives an empty array.
func samples(style: StringName, sound: StringName) -> PackedFloat32Array:
	if not PARAMS.has(style) or not SOUNDS.has(sound):
		return PackedFloat32Array()
	var p: Dictionary = PARAMS[style]
	_state = 0x2545F491 + SOUNDS.find(sound) * 7919
	var out: PackedFloat32Array
	match sound:
		&"deal":
			out = _riffle(float(p["swish_cut"]))
		&"flip":
			out = _flip(float(p["flip_tone"]), float(p["bright"]))
		&"place":
			out = _place(float(p["place_tone"]), float(p["bright"]))
		&"invalid":
			out = _invalid(float(p["bad_hi"]), float(p["bad_lo"]))
		_:
			out = _chime(p["chime"])
	_finish(out, PEAK, FADE_OUT_WIN if sound == &"win" else FADE_OUT)
	return out


## The ambient loop as float samples. The loop is exact: every oscillator makes
## a whole number of cycles in it, so the sample after the last one is the first.
func ambient_samples() -> PackedFloat32Array:
	var n: int = AMBIENT_RATE * AMBIENT_SECONDS
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for note: Array in PAD:
		var cycles: int = roundi(float(note[0]) * float(AMBIENT_SECONDS))
		var level: float = note[3]
		_oscillate(out, cycles, 0.0, level)
		_oscillate(out, cycles + int(note[1]), float(note[2]), level)
	_scale(out, AMBIENT_PEAK)
	return out


## A loop of the ambient samples, or one shot of a card sound, as a stream.
func stream_of(data: PackedFloat32Array, rate: int, loop: bool) -> AudioStreamWAV:
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = pcm16(data)
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = data.size()
	return wav


## All five card sounds of a style, by name. An unknown style gives {}.
func build_set(style: StringName) -> Dictionary[StringName, AudioStreamWAV]:
	var out: Dictionary[StringName, AudioStreamWAV] = {}
	if not PARAMS.has(style):
		return out
	for sound: StringName in SOUNDS:
		out[sound] = stream_of(samples(style, sound), RATE, false)
	return out


func build_ambient() -> AudioStreamWAV:
	return stream_of(ambient_samples(), AMBIENT_RATE, true)


## 16 bit little endian PCM. Samples are clamped, so nothing wraps around.
static func pcm16(data: PackedFloat32Array) -> PackedByteArray:
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(data.size() * 2)
	for i: int in data.size():
		bytes.encode_s16(i * 2, roundi(clampf(data[i], -1.0, 1.0) * 32767.0))
	return bytes


# Voices.

func _noise() -> float:
	_state ^= (_state << 13) & 0xFFFFFFFF
	_state ^= _state >> 17
	_state ^= (_state << 5) & 0xFFFFFFFF
	_state &= 0xFFFFFFFF
	return float(_state) / 2147483648.0 - 1.0


func _silence(seconds: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(int(seconds * RATE))
	return out


## Adds one soft paper swish into `out` from sample `start`: low passed noise
## with a quick rise and a longer fall.
func _swish(out: PackedFloat32Array, start: int, seconds: float, cut: float, gain: float) -> void:
	var n: int = mini(int(seconds * RATE), out.size() - start)
	var lp: float = 0.0
	var lp2: float = 0.0
	# The filter pole at the start and the end, from the exact one pole formula.
	var k0: float = 1.0 - exp(-TAU * cut * 1.4 / RATE)
	var k1: float = 1.0 - exp(-TAU * cut * 0.6 / RATE)
	var inv: float = 1.0 / float(n)
	var state: int = _state
	# The noise is the xorshift of _noise(), written out here because this loop
	# is the hot one of the sound set.
	for i: int in n:
		var t: float = float(i) * inv
		var fall: float = 1.0 - t
		var env: float = minf(1.0, t * 5.5556) * fall * sqrt(fall)
		var k: float = k0 + (k1 - k0) * t
		state ^= (state << 13) & 0xFFFFFFFF
		state ^= state >> 17
		state ^= (state << 5) & 0xFFFFFFFF
		state &= 0xFFFFFFFF
		lp += (float(state) / 2147483648.0 - 1.0 - lp) * k
		lp2 += (lp - lp2) * k
		out[start + i] += (lp - lp2 * 0.6) * env * gain
	_state = state


## Adds a ringing tone: a sine that fades out as exp(-decay * t), after a short
## linear attack. `octave` is the level of a soft second harmonic, which fades
## twice as fast. It runs as a turning pair of numbers, so a sample costs a few
## multiplications and no sin() or exp(). The harmonic is free: sin(2x) is
## 2 sin(x) cos(x), which the pair already holds.
func _ring(out: PackedFloat32Array, start: int, freq: float, amp: float, decay: float, attack: float, octave: float = 0.0) -> void:
	var w: float = TAU * freq / RATE
	var r: float = exp(-decay / RATE)
	var rc: float = r * cos(w)
	var rs: float = r * sin(w)
	var re: float = 1.0
	var im: float = 0.0
	var n: int = out.size()
	var attack_end: int = mini(start + int(attack * RATE), n)
	var ramp: float = 1.0 / maxf(float(attack_end - start), 1.0)
	var h: float = 2.0 * octave
	for i: int in range(start, attack_end):
		out[i] += amp * float(i - start) * ramp * (im + h * re * im)
		var next_re: float = re * rc - im * rs
		im = re * rs + im * rc
		re = next_re
	for i: int in range(attack_end, n):
		out[i] += amp * (im + h * re * im)
		var next_re: float = re * rc - im * rs
		im = re * rs + im * rc
		re = next_re


## Adds an endless sine with a whole number of cycles over the array.
func _oscillate(out: PackedFloat32Array, cycles: int, phase: float, amp: float) -> void:
	var w: float = TAU * float(cycles) / float(out.size())
	var c: float = cos(w)
	var s: float = sin(w)
	var re: float = cos(phase)
	var im: float = sin(phase)
	for i: int in out.size():
		out[i] += amp * im
		var next_re: float = re * c - im * s
		im = re * s + im * c
		re = next_re


# The five sounds.

## Dealing: a quick run of six soft flicks that settle.
func _riffle(cut: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _silence(0.33)
	for k: int in 6:
		var gain: float = 1.0 - 0.08 * float(k)
		_swish(out, int(float(k) * 0.05 * RATE), 0.07, cut * (1.0 - 0.04 * float(k)), gain)
	return out


## A card turning over: a short, light swish and a tiny click.
func _flip(tone: float, bright: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _silence(0.05)
	_swish(out, 0, 0.05, 2000.0 + bright * 2000.0, 1.0)
	_ring(out, 0, tone, 0.45 * (0.5 + bright), 90.0, 0.0005)
	return out


## A card landing: a low soft knock and a light tick.
func _place(tone: float, bright: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _silence(0.09)
	var lp: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / RATE
		var f: float = tone * (1.0 + 0.6 * exp(-t * 60.0))
		var knock: float = sin(TAU * f * t) * exp(-t * 55.0) * 0.40
		lp += (_noise() - lp) * (0.25 + bright * 0.5)
		out[i] = knock + lp * exp(-t * 260.0) * 0.30
	return out


## Two gentle falling tones. Soft on purpose: a wrong move is not a scolding.
func _invalid(high: float, low: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _silence(0.22)
	var second: int = int(0.10 * RATE)
	_ring(out, 0, high, 0.5, 26.0, 0.010, 0.24)
	_ring(out, second, low, 0.5, 26.0, 0.010, 0.24)
	return out


## The win: four notes of a major arpeggio, each with a soft octave above it.
func _chime(notes: Array) -> PackedFloat32Array:
	var out: PackedFloat32Array = _silence(1.4)
	for k: int in notes.size():
		var start: int = int(float(k) * 0.12 * RATE)
		var f: float = notes[k]
		_ring(out, start, f, 1.0, 3.6, 0.006, 0.25)
	return out


# Finishing.

## Scales so the largest sample is exactly `peak`.
func _scale(out: PackedFloat32Array, peak: float) -> void:
	var biggest: float = 0.0
	for i: int in out.size():
		biggest = maxf(biggest, absf(out[i]))
	if biggest <= 0.0:
		return
	var k: float = peak / biggest
	for i: int in out.size():
		out[i] *= k


## Fades in a hair and fades out smoothly, so the first and last samples are
## zero, then scales to the peak.
func _finish(out: PackedFloat32Array, peak: float, fade_out: float) -> void:
	var n: int = out.size()
	var head: int = mini(int(FADE_IN * RATE), n)
	for i: int in head:
		out[i] *= float(i) / float(head)
	var tail: int = mini(int(fade_out * RATE), n)
	for i: int in tail:
		var f: float = float(i) / float(tail)
		out[n - 1 - i] *= 0.5 - 0.5 * cos(PI * f)
	_scale(out, peak)
