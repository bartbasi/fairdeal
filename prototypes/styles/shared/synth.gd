# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends RefCounted
## Builds the slice sounds in code: deal, flip, place, invalid and win, as
## 16 bit mono AudioStreamWAV. No audio files. The noise comes from a tiny
## xorshift generator with a fixed seed, so the sounds are the same every run.
## Throwaway prototype; the audio engineer owns the real sounds.

const RATE: int = 22050

var _state: int = 0x2545F491


func _noise() -> float:
	_state ^= (_state << 13) & 0xFFFFFFFF
	_state ^= _state >> 17
	_state ^= (_state << 5) & 0xFFFFFFFF
	_state &= 0xFFFFFFFF
	return float(_state) / 2147483648.0 - 1.0


## All five sounds for a style's settings, by name.
func build(s: Dictionary) -> Dictionary:
	return {
		"deal": _wav(_swish(0.085, s["swish_cut"], 0.34)),
		"flip": _wav(_flip(s["flip_tone"], s["bright"])),
		"place": _wav(_place(s["place_tone"], s["bright"])),
		"invalid": _wav(_invalid()),
		"win": _wav(_chime(s["chime"])),
	}


## A soft paper swish: filtered noise with a quick rise and a longer fall.
func _swish(dur: float, cut: float, gain: float) -> PackedFloat32Array:
	var n: int = int(dur * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var lp: float = 0.0
	var lp2: float = 0.0
	for i: int in n:
		var t: float = float(i) / float(n)
		var env: float = minf(1.0, t / 0.18) * pow(1.0 - t, 1.6)
		var k: float = clampf(TAU * cut * (0.6 + 0.8 * (1.0 - t)) / RATE, 0.0, 1.0)
		lp += (_noise() - lp) * k
		lp2 += (lp - lp2) * k
		out[i] = (lp - lp2 * 0.6) * env * gain * 2.2
	return out


func _flip(tone: float, bright: float) -> PackedFloat32Array:
	var a: PackedFloat32Array = _swish(0.05, 3200.0 + bright * 1800.0, 0.22)
	var n: int = a.size()
	for i: int in n:
		var t: float = float(i) / RATE
		a[i] += sin(TAU * tone * t) * exp(-t * 90.0) * 0.10 * (0.5 + bright)
	return a


## A card landing: a low soft knock and a light tick.
func _place(tone: float, bright: float) -> PackedFloat32Array:
	var n: int = int(0.09 * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var lp: float = 0.0
	for i: int in n:
		var t: float = float(i) / RATE
		var f: float = tone * (1.0 + 0.6 * exp(-t * 60.0))
		var knock: float = sin(TAU * f * t) * exp(-t * 55.0) * 0.40
		lp += (_noise() - lp) * (0.25 + bright * 0.5)
		var tick: float = lp * exp(-t * 260.0) * 0.30
		out[i] = knock + tick
	return out


## Two gentle falling tones. Soft on purpose: a wrong move is not a scolding.
func _invalid() -> PackedFloat32Array:
	var n: int = int(0.22 * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in n:
		var t: float = float(i) / RATE
		var second: bool = t > 0.10
		var f: float = 196.0 if second else 233.08
		var lt: float = t - 0.10 if second else t
		var env: float = minf(1.0, lt / 0.01) * exp(-lt * 26.0)
		var ph: float = fmod(f * t, 1.0)
		var tri: float = 4.0 * absf(ph - 0.5) - 1.0
		out[i] = tri * env * 0.22
	return out


func _chime(notes: Array) -> PackedFloat32Array:
	var n: int = int(1.6 * RATE)
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for k: int in notes.size():
		var f: float = notes[k]
		var start: int = int(float(k) * 0.12 * RATE)
		for i: int in range(start, n):
			var t: float = float(i - start) / RATE
			var env: float = minf(1.0, t / 0.006) * exp(-t * 3.2)
			out[i] += (sin(TAU * f * t) + 0.25 * sin(TAU * 2.0 * f * t)) * env * 0.13
	return out


func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples.size() * 2)
	for i: int in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav
