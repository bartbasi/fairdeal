# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
class_name AudioService
extends Node
## Plays the game's sounds and the optional ambient track (ARCH 10.4). The App
## creates one, as its own child, and passes it down. Nothing here reads a file:
## every sound is made by SoundSynth.
##
## Sounds. Each style has its own five sounds (deal, flip, place, invalid, win).
## Only the current style's set is kept. set_style() builds the new set first and
## swaps it in, so a sound that is playing finishes with the old stream. Until
## set_style() is first called there is no set and play() makes no sound.
##
## The mix. Every stream is made with the same peak, so the levels are all in
## GAIN_DB: the win sits 6 dB or more above the card sounds. At most 3 voices of
## one sound and 8 in all. Two starts of one sound are at least GAP_MS apart. At
## a cap the new sound takes the voice of the oldest copy of the same sound, else
## the oldest voice of all, so the newest action is always heard. The Sfx bus has
## a limiter as the last guard against clipping, so a fast run of card sounds
## never clips.
##
## Ambient. One quiet looping track shared by all three styles, off by default.
## It is made the first time it is switched on, on a worker thread, and starts
## when it is ready. A style switch never touches it.
##
## Foreground only (phones), as Forkline's: with `gated` the service starts out
## silent and goes to the front on NOTIFICATION_APPLICATION_RESUMED or FOCUS_IN.
## If neither arrives, the second drawn frame counts as in front. PAUSED and
## FOCUS_OUT stop every voice and the ambient track at once. The notifications
## reach this node by themselves, so the App forwards nothing. On Windows and in
## tests the service is always in front unless a test passes `gated`.

const SFX_BUS: StringName = &"Sfx"
const AMBIENT_BUS: StringName = &"Ambient"
## Voices in all, and at most this many of one sound (ARCH 10.4, 12.1).
const VOICES: int = 8
const MAX_SAME: int = 3
## How loud each sound plays, in dB. The streams all peak at the same level.
const GAIN_DB: Dictionary[StringName, float] = {
	&"deal": -10.0, &"flip": -12.0, &"place": -10.0, &"invalid": -11.0, &"win": -4.0,
}
## The least time between two starts of the same sound, in ms.
const GAP_MS: Dictionary[StringName, int] = {
	&"deal": 150, &"flip": 30, &"place": 30, &"invalid": 120, &"win": 1000,
}
## Event kind (ARCH 4.3) to sound. Any other kind is a place.
const EVENT_SOUNDS: Dictionary[StringName, StringName] = {
	&"draw": &"flip", &"recycle": &"deal", &"deal_row": &"deal",
}
## The most sounds waiting to play at once. A whole Finish fits.
const MAX_QUEUE: int = 160
const AMBIENT_DB: float = -22.0
const AMBIENT_FADE_IN: float = 1.5
const AMBIENT_FADE_OUT: float = 0.6
const SILENT_DB: float = -60.0
## Time the audio thread needs to drop stopped playbacks when the service leaves the tree.
const PLAYBACK_DROP_MS: int = 200
## Frames drawn before a phone service counts as in front when no RESUMED or
## FOCUS_IN notification has arrived.
const FRONT_FRAMES: int = 2

var _synth: SoundSynth = SoundSynth.new()
var _style: StringName = &""
var _set: Dictionary[StringName, AudioStreamWAV] = {}
var _enabled: bool = true
var _ambient_on: bool = false
var _voices: Array[AudioStreamPlayer] = []
var _voice_sound: Array[StringName] = []
var _voice_end: PackedInt64Array = PackedInt64Array()
var _last_start: Dictionary[StringName, int] = {}
## Sounds waiting for their time: when (ms) and which.
var _due: PackedInt64Array = PackedInt64Array()
var _queued: Array[StringName] = []
var _ambient: AudioStreamPlayer = null
var _ambient_stream: AudioStreamWAV = null
var _ambient_thread: Thread = null
var _ambient_built: AudioStreamWAV = null
## True while the ambient track is meant to be heard and a stream exists.
var _ambient_playing: bool = false
var _tween: Tween = null
var _front: bool = true
var _gated: bool = false
var _left: bool = false
var _frames: int = 0
## Tests set this to run on their own clock, in ms. -1 means the real clock.
var _clock: int = -1


## With `gated` (the default on a phone) the service stays silent until the app
## is in front. Tests pass it to try that on a desktop.
func _init(gated: bool = OS.has_feature("mobile")) -> void:
	# Everything is set up here, not in _ready, so the service works before it
	# joins the tree and under a test runner.
	_gated = gated
	_front = not gated
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus(SFX_BUS, true)
	_ensure_bus(AMBIENT_BUS, false)
	for i: int in VOICES:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = SFX_BUS
		add_child(player)
		_voices.append(player)
		_voice_sound.append(&"")
		_voice_end.append(0)
	_ambient = AudioStreamPlayer.new()
	_ambient.bus = AMBIENT_BUS
	_ambient.volume_db = AMBIENT_DB
	add_child(_ambient)


func _ready() -> void:
	_refresh_process()
	# tree_exiting fires before the players below leave the tree.
	tree_exiting.connect(_release_playback)
	_ambient_playing = false
	_apply_ambient()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		# No worker thread may outlive the service.
		_join_ambient_thread()
	elif not _gated:
		return
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_left = false
		_set_front(true)
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_left = true
		_set_front(false)


func _process(_delta: float) -> void:
	if not _front:
		if not _left:
			_frames += 1
			if _frames >= FRONT_FRAMES:
				_set_front(true)
		_refresh_process()
		return
	_pump(_now())
	_poll_ambient()
	_refresh_process()


## Settings.style: builds that style's five sounds, then swaps them in. The same
## style again does nothing. An unknown style is a programming error: the
## current set stays.
func set_style(style: StringName) -> void:
	if style == _style:
		return
	if not SoundSynth.STYLES.has(style):
		push_error("AudioService.set_style: unknown style %s" % style)
		return
	_set = _synth.build_set(style)
	_style = style


## Settings.sound: off silences everything, the ambient track too.
func set_enabled(on: bool) -> void:
	if on == _enabled:
		return
	_enabled = on
	if not on:
		_stop_all()
	else:
		_apply_ambient()


## Settings.ambient. Heard only while sound is on and the app is in front.
func set_ambient(on: bool) -> void:
	if on == _ambient_on:
		return
	_ambient_on = on
	if on and _ambient_stream == null and _ambient_thread == null:
		_start_ambient_build()
	_apply_ambient()


## Plays one sound now, if the caps allow it: &"deal", &"flip", &"place",
## &"invalid" or &"win". An unknown name is a programming error.
func play(sound: StringName) -> void:
	if not SoundSynth.SOUNDS.has(sound):
		push_error("AudioService.play: unknown sound %s" % sound)
		return
	if not _can_play():
		return
	_start(sound, _now())


## The events of ARCH 4.3 as sounds, staggered to match the animation. `step_ms`
## is the length of one animation step: event i starts i x step_ms from now, and
## a card turning over adds a flip half a step after its move's sound. A won event
## makes no sound here: the play screen plays the win with the win animation. A
## malformed event is ignored. Sounds still waiting from the call before are
## dropped first; sounds already playing finish.
func play_events(events: Array[Dictionary], step_ms: int) -> void:
	_due.clear()
	_queued.clear()
	if not _can_play():
		_refresh_process()
		return
	var step: int = maxi(step_ms, 0)
	var now: int = _now()
	for i: int in events.size():
		var kind: Variant = events[i].get("kind")
		if typeof(kind) != TYPE_STRING_NAME and typeof(kind) != TYPE_STRING:
			continue
		if String(kind).is_empty():
			continue
		var at: int = now + i * step
		_schedule(EVENT_SOUNDS.get(StringName(kind), &"place"), at, now)
		var turned: Variant = events[i].get("flipped", false)
		if typeof(turned) == TYPE_BOOL and turned:
			_schedule(&"flip", at + step / 2, now)
	_refresh_process()


func is_in_front() -> bool:
	return _front


## The style whose sounds are loaded, or &"" before the first set_style().
func current_style() -> StringName:
	return _style


## True when sound is on.
func is_enabled() -> bool:
	return _enabled


## True when the ambient track is playing right now.
func is_ambient_playing() -> bool:
	return _ambient_playing and _can_play()


## True while the ambient track is still being made.
func is_ambient_building() -> bool:
	return _ambient_thread != null


## Blocks until the ambient track is made, and starts it if it is wanted. For
## tests and tools; the game never needs it.
func wait_for_ambient() -> void:
	if _ambient_thread == null:
		return
	_join_ambient_thread()
	_apply_ambient()


## Voices in use now. With a sound, only that sound's voices.
func voice_count(sound: StringName = &"") -> int:
	var now: int = _now()
	var count: int = 0
	for i: int in _voices.size():
		if _voice_end[i] > now and (sound == &"" or _voice_sound[i] == sound):
			count += 1
	return count


## Sounds waiting for their time.
func queued_count() -> int:
	return _queued.size()


func _now() -> int:
	return _clock if _clock >= 0 else Time.get_ticks_msec()


## True when sound may play: on, and the app in front.
func _can_play() -> bool:
	return _enabled and _front


func _refresh_process() -> void:
	set_process((not _front and not _left) or not _queued.is_empty() or _ambient_thread != null)


## Moves the service to the front or back. Going back stops every voice and the
## ambient track at once. Coming forward brings the wanted ambient track back.
func _set_front(front: bool) -> void:
	if front == _front:
		return
	_front = front
	if not front:
		_stop_all()
	else:
		_frames = 0
		_apply_ambient()
	_refresh_process()


## Stops every voice, the waiting sounds and the ambient track, with no fade.
func _stop_all() -> void:
	_kill_tween()
	for i: int in _voices.size():
		_voices[i].stop()
		_voice_end[i] = 0
	_due.clear()
	_queued.clear()
	_ambient.stop()
	_ambient_playing = false
	_refresh_process()


## Stops every player and lets go of its stream, so no playback outlives the
## service. The audio thread drops a stopped playback on its next mix, so when
## something was playing this waits a moment for that mix. Otherwise a playing
## player at exit leaks its stream and playback.
func _release_playback() -> void:
	_join_ambient_thread()
	_kill_tween()
	var was_playing: bool = false
	for player: AudioStreamPlayer in _voices:
		was_playing = was_playing or player.stream != null
		player.stop()
		player.stream = null
	was_playing = was_playing or _ambient.stream != null
	_ambient.stop()
	_ambient.stream = null
	_ambient_playing = false
	if was_playing:
		OS.delay_msec(PLAYBACK_DROP_MS)


# Card sounds.

## Starts a sound at `at` (ms): now, or later through the queue.
func _schedule(sound: StringName, at: int, now: int) -> void:
	if at <= now:
		_start(sound, now)
	elif _queued.size() < MAX_QUEUE:
		_due.append(at)
		_queued.append(sound)


## Starts every waiting sound whose time has come.
func _pump(now: int) -> void:
	if _queued.is_empty():
		return
	if not _can_play():
		_due.clear()
		_queued.clear()
		return
	var i: int = 0
	while i < _queued.size():
		if _due[i] <= now:
			var sound: StringName = _queued[i]
			_due.remove_at(i)
			_queued.remove_at(i)
			_start(sound, now)
		else:
			i += 1


## Starts one sound if the caps allow it.
func _start(sound: StringName, now: int) -> void:
	var stream: AudioStreamWAV = _set.get(sound)
	if stream == null:
		return
	if now - int(_last_start.get(sound, -1000000)) < int(GAP_MS[sound]):
		return
	var free: int = -1
	var same: int = 0
	var oldest: int = -1
	var oldest_same: int = -1
	for i: int in _voices.size():
		if _voice_end[i] <= now:
			if free < 0:
				free = i
			continue
		if oldest < 0 or _voice_end[i] < _voice_end[oldest]:
			oldest = i
		if _voice_sound[i] == sound:
			same += 1
			if oldest_same < 0 or _voice_end[i] < _voice_end[oldest_same]:
				oldest_same = i
	var slot: int = free
	if same >= MAX_SAME or (free < 0 and oldest_same >= 0):
		slot = oldest_same
	elif free < 0:
		slot = oldest
	var player: AudioStreamPlayer = _voices[slot]
	player.stream = stream
	player.volume_db = float(GAIN_DB[sound])
	if player.is_inside_tree():
		player.play()
	_voice_sound[slot] = sound
	_voice_end[slot] = now + int(stream.get_length() * 1000.0) + 20
	_last_start[sound] = now


# Ambient track.

func _start_ambient_build() -> void:
	_ambient_thread = Thread.new()
	var error: int = _ambient_thread.start(_build_ambient)
	if error != OK:
		# No thread to be had: make it here, once.
		_ambient_thread = null
		_ambient_stream = _synth.build_ambient()
	_refresh_process()


## Runs on the worker thread. It touches nothing but its own SoundSynth and
## writes one field, which is read only after the thread is joined.
func _build_ambient() -> void:
	_ambient_built = SoundSynth.new().build_ambient()


## Joins the worker thread, if there is one, and keeps what it made.
func _join_ambient_thread() -> void:
	if _ambient_thread == null:
		return
	_ambient_thread.wait_to_finish()
	_ambient_thread = null
	_ambient_stream = _ambient_built
	_ambient_built = null


func _poll_ambient() -> void:
	if _ambient_thread != null and not _ambient_thread.is_alive():
		_join_ambient_thread()
		_apply_ambient()


## Makes the player match what is wanted: playing when the ambient row is on,
## sound is on, the app is in front and the track is made. Switching it off fades
## it out; the other ways of going quiet stop it at once.
func _apply_ambient() -> void:
	var wanted: bool = _ambient_on and _can_play() and _ambient_stream != null
	if wanted == _ambient_playing:
		return
	_kill_tween()
	_ambient_playing = wanted
	if wanted:
		_ambient.stream = _ambient_stream
		_ambient.volume_db = SILENT_DB
		if _ambient.is_inside_tree():
			_ambient.play()
			_tween = create_tween()
			_tween.tween_property(_ambient, "volume_db", AMBIENT_DB, AMBIENT_FADE_IN)
	elif is_inside_tree() and _can_play() and _ambient.playing:
		_tween = create_tween()
		_tween.tween_property(_ambient, "volume_db", SILENT_DB, AMBIENT_FADE_OUT)
		_tween.tween_callback(_ambient.stop)
	else:
		_ambient.stop()


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


## Adds a bus under Master if it is missing. The Sfx bus gets a limiter.
func _ensure_bus(bus_name: StringName, limiter: bool) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, &"Master")
	if limiter:
		var effect: AudioEffectLimiter = AudioEffectLimiter.new()
		effect.ceiling_db = -1.0
		effect.threshold_db = -6.0
		AudioServer.add_bus_effect(index, effect)
