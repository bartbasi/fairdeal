# Fair Deal Solitaire. Copyright 2026 Play, Inc.
# Free software under the GNU GPL v3 with additional terms: see LICENSE and NOTICE.
extends "res://tests/base_test.gd"
## AudioService: the style sets, Sound off, the event map, the voice caps, the
## mix and the ambient track. The service runs on its own clock (`_clock`), so
## no test waits. It is used outside the scene tree, where voice bookkeeping and
## the caps work as in the game and only the engine's play() call is skipped.

## One animation step, as the play screen passes it (TableView.STEP_MS).
const STEP: int = 150

const KINDS: Array[StringName] = [
	&"draw", &"recycle", &"deal_row", &"to_foundation", &"from_foundation",
	&"to_cell", &"to_column", &"to_waste",
]

var service: AudioService = null


func before_each() -> void:
	service = AudioService.new(false)
	service.set_style(&"lamplight")
	service._clock = 10000


func after_each() -> void:
	service.free()
	service = null


func _advance(ms: int) -> void:
	service._clock += ms
	service._pump(service._clock)


func _event(kind: StringName, flipped: bool = false) -> Dictionary:
	return {"move": 1, "kind": kind, "auto": false, "points": 0, "flipped": flipped, "runs": 0, "won": false}


func _events(kind: StringName, count: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i: int in count:
		out.append(_event(kind))
	return out


func _playing_players() -> int:
	var count: int = 0
	for child: Node in service.get_children():
		if child is AudioStreamPlayer and (child as AudioStreamPlayer).playing:
			count += 1
	return count


# Styles.

func test_set_style_swaps_all_five_and_keeps_only_one_style() -> void:
	assert_eq(service.current_style(), &"lamplight")
	assert_eq(service._set.size(), 5)
	var old: Dictionary[StringName, AudioStreamWAV] = service._set.duplicate()
	service.set_style(&"modern")
	assert_eq(service.current_style(), &"modern")
	assert_eq(service._set.size(), 5, "only one style's sounds are kept")
	for sound: StringName in SoundSynth.SOUNDS:
		assert_true(service._set.has(sound), "%s missing" % sound)
		assert_true(service._set[sound] != old[sound], "%s was not swapped" % sound)
		assert_ne(service._set[sound].data, old[sound].data, "%s is the old sound" % sound)
	service.set_style(&"classic")
	assert_eq(service._set.size(), 5)
	assert_eq(service.current_style(), &"classic")
	# The set is exactly the classic one.
	var classic: Dictionary[StringName, AudioStreamWAV] = SoundSynth.new().build_set(&"classic")
	for sound: StringName in SoundSynth.SOUNDS:
		assert_eq(service._set[sound].data, classic[sound].data, "%s is not the classic sound" % sound)


func test_every_style_can_be_set() -> void:
	for style: StringName in SoundSynth.STYLES:
		service.set_style(style)
		assert_eq(service.current_style(), style)
		assert_eq(service._set.size(), 5)


func test_the_same_style_again_does_nothing() -> void:
	var before: AudioStreamWAV = service._set[&"win"]
	service.set_style(&"lamplight")
	assert_true(service._set[&"win"] == before, "the same style built a new set")


func test_an_unknown_style_keeps_the_current_set() -> void:
	var before: AudioStreamWAV = service._set[&"win"]
	service.set_style(&"no_such_style")
	assert_eq(service.current_style(), &"lamplight")
	assert_true(service._set[&"win"] == before)
	assert_eq(service._set.size(), 5)


func test_a_playing_sound_finishes_with_its_old_stream() -> void:
	service.play(&"win")
	var player: AudioStreamPlayer = service._voices[0]
	var old: AudioStreamWAV = service._set[&"win"]
	assert_true(player.stream == old)
	service.set_style(&"modern")
	assert_true(player.stream == old, "the playing voice kept its stream")
	assert_eq(service.voice_count(&"win"), 1)


func test_no_sound_plays_before_a_style_is_set() -> void:
	var bare: AudioService = AudioService.new(false)
	bare._clock = 10000
	bare.play(&"place")
	bare.play_events(_events(&"to_column", 1), STEP)
	assert_eq(bare.voice_count(), 0)
	assert_eq(bare.current_style(), &"")
	bare.free()


# Sound off.

func test_sound_off_plays_nothing() -> void:
	service.set_enabled(false)
	assert_false(service.is_enabled())
	for sound: StringName in SoundSynth.SOUNDS:
		service.play(sound)
	for kind: StringName in KINDS:
		service.play_events(_events(kind, 3), STEP)
	var flipped: Array[Dictionary] = [_event(&"to_column", true)]
	service.play_events(flipped, STEP)
	assert_eq(service.voice_count(), 0)
	assert_eq(service.queued_count(), 0)
	assert_eq(_playing_players(), 0)
	assert_false(service.is_ambient_playing())


func test_sound_off_stops_what_is_playing_and_waiting() -> void:
	service.play(&"win")
	service.play(&"deal")
	var flipped: Array[Dictionary] = [_event(&"to_column", true), _event(&"to_column")]
	service.play_events(flipped, STEP)
	assert_true(service.voice_count() > 0)
	assert_true(service.queued_count() > 0)
	service.set_enabled(false)
	assert_eq(service.voice_count(), 0)
	assert_eq(service.queued_count(), 0)
	service.set_enabled(true)
	assert_eq(service.voice_count(), 0, "turning sound back on starts nothing by itself")
	service._clock += 100
	service.play(&"place")
	assert_eq(service.voice_count(&"place"), 1)


func test_the_set_is_kept_while_sound_is_off() -> void:
	service.set_enabled(false)
	service.set_style(&"classic")
	service.set_enabled(true)
	assert_eq(service.current_style(), &"classic")
	service.play(&"flip")
	assert_eq(service.voice_count(&"flip"), 1)


# Events.

func test_every_event_kind_maps_to_its_sound() -> void:
	var expected: Dictionary[StringName, StringName] = {
		&"draw": &"flip", &"recycle": &"deal", &"deal_row": &"deal",
		&"to_foundation": &"place", &"from_foundation": &"place", &"to_cell": &"place",
		&"to_column": &"place", &"to_waste": &"place",
	}
	for kind: StringName in KINDS:
		var fresh: AudioService = AudioService.new(false)
		fresh.set_style(&"lamplight")
		fresh._clock = 10000
		fresh.play_events([_event(kind)] as Array[Dictionary], STEP)
		assert_eq(fresh.voice_count(expected[kind]), 1, "%s should make a %s" % [kind, expected[kind]])
		assert_eq(fresh.voice_count(), 1, "%s made more than one sound" % kind)
		fresh.free()


func test_a_turned_card_adds_a_flip_just_after_the_move() -> void:
	service.play_events([_event(&"to_column", true)] as Array[Dictionary], STEP)
	assert_eq(service.voice_count(&"place"), 1)
	assert_eq(service.voice_count(&"flip"), 0, "the flip waits")
	assert_eq(service.queued_count(), 1)
	_advance(STEP / 2 - 1)
	assert_eq(service.voice_count(&"flip"), 0)
	_advance(1)
	assert_eq(service.voice_count(&"flip"), 1)
	assert_eq(service.queued_count(), 0)


func test_events_in_one_call_are_staggered() -> void:
	service.play_events(_events(&"to_column", 4), STEP)
	assert_eq(service.voice_count(&"place"), 1)
	assert_eq(service.queued_count(), 3)
	_advance(STEP)
	assert_eq(service.queued_count(), 2)
	_advance(STEP)
	assert_eq(service.queued_count(), 1)
	_advance(STEP)
	assert_eq(service.queued_count(), 0)


func test_the_stagger_follows_the_step_passed_in() -> void:
	# Reduced motion passes a shorter step; audio keeps no step of its own.
	for step: int in [100, 150, 300]:
		var fresh: AudioService = AudioService.new(false)
		fresh.set_style(&"lamplight")
		fresh._clock = 10000
		fresh.play_events([_event(&"to_column", true), _event(&"to_column")] as Array[Dictionary], step)
		assert_eq(fresh.queued_count(), 2, "the flip and the second move wait")
		assert_eq(fresh._due[0], 10000 + step / 2, "the flip is half a step after the move (step %d)" % step)
		assert_eq(fresh._due[1], 10000 + step, "event 1 is one step after event 0 (step %d)" % step)
		fresh.free()


func test_a_new_call_drops_the_sounds_still_waiting_from_the_last() -> void:
	service.play_events(_events(&"to_column", 5), STEP)
	assert_eq(service.queued_count(), 4)
	_advance(STEP)
	assert_eq(service.queued_count(), 3)
	var playing: int = service.voice_count()
	service.play_events([_event(&"draw")] as Array[Dictionary], STEP)
	assert_eq(service.queued_count(), 0, "the old call's waiting sounds are gone")
	assert_true(service.voice_count() >= playing, "sounds already playing finish")
	assert_eq(service.voice_count(&"flip"), 1, "the new action is heard at once")
	# An empty call drops them too.
	service.play_events(_events(&"to_column", 3), STEP)
	service.play_events([] as Array[Dictionary], STEP)
	assert_eq(service.queued_count(), 0)


func test_play_drops_nothing() -> void:
	service.play_events(_events(&"to_column", 3), STEP)
	service.play(&"win")
	assert_eq(service.queued_count(), 2)
	assert_eq(service.voice_count(&"win"), 1)


func test_a_won_event_adds_no_win_sound() -> void:
	var last: Dictionary = _event(&"to_foundation")
	last["won"] = true
	service.play_events([last] as Array[Dictionary], STEP)
	assert_eq(service.voice_count(&"win"), 0, "the play screen plays the win")
	assert_eq(service.voice_count(&"place"), 1, "the move itself still sounds")


func test_malformed_events_are_ignored() -> void:
	var hostile: Array[Dictionary] = [{}, {"kind": 5}, {"kind": null}, {"flipped": true}, {"kind": Vector2i(1, 2)}]
	service.play_events(hostile, STEP)
	assert_eq(service.voice_count(), 0)
	assert_eq(service.queued_count(), 0)
	# A kind this table does not know is still a card moving.
	service.play_events([{"kind": "something_new"}] as Array[Dictionary], STEP)
	assert_eq(service.voice_count(&"place"), 1)
	# A flipped value that is not a bool adds nothing.
	service._clock += 1000
	service.play_events([{"kind": &"to_column", "flipped": 1}] as Array[Dictionary], STEP)
	assert_eq(service.queued_count(), 0)


func test_a_long_finish_is_queued_but_never_without_limit() -> void:
	service.play_events(_events(&"to_foundation", 5000), 20)
	assert_true(service.queued_count() <= AudioService.MAX_QUEUE)
	assert_true(service.queued_count() >= 52, "a whole Finish fits")
	# Played out, they never pile up past the caps.
	for step: int in 400:
		_advance(40)
		assert_true(service.voice_count() <= AudioService.VOICES)
		assert_true(service.voice_count(&"place") <= AudioService.MAX_SAME)
	assert_eq(service.queued_count(), 0)


# Voice caps and the mix.

func test_fifty_of_one_sound_in_one_moment_make_one_voice() -> void:
	for sound: StringName in SoundSynth.SOUNDS:
		var fresh: AudioService = AudioService.new(false)
		fresh.set_style(&"lamplight")
		fresh._clock = 10000
		for i: int in 50:
			fresh.play(sound)
		assert_eq(fresh.voice_count(sound), 1, "%s: the gap should hold" % sound)
		fresh.free()


func test_the_voice_caps_hold_over_time() -> void:
	var most_total: int = 0
	var most_place: int = 0
	var all: Array[StringName] = [&"place", &"flip", &"deal", &"invalid", &"win"]
	for step: int in 200:
		service._clock += 31
		for sound: StringName in all:
			# The win is asked for as often as its gap allows, the others at every step.
			service.play(sound)
		most_total = maxi(most_total, service.voice_count())
		most_place = maxi(most_place, service.voice_count(&"place"))
		for sound: StringName in all:
			assert_true(service.voice_count(sound) <= AudioService.MAX_SAME, "%s: %d voices" % [sound, service.voice_count(sound)])
		assert_true(service.voice_count() <= AudioService.VOICES, "%d voices in all" % service.voice_count())
	assert_eq(most_total, AudioService.VOICES, "the total cap was never reached, so the test proved nothing")
	assert_true(most_place >= 2)


func test_one_sound_alone_reaches_the_same_sound_cap_and_stops_there() -> void:
	var most: int = 0
	for step: int in 100:
		service._clock += 31
		service.play(&"place")
		most = maxi(most, service.voice_count(&"place"))
		assert_true(service.voice_count(&"place") <= AudioService.MAX_SAME)
	assert_eq(most, AudioService.MAX_SAME, "the same-sound cap was never reached")


func test_the_win_still_plays_when_the_voices_are_full_of_card_sounds() -> void:
	_fill_the_voices()
	service.play(&"win")
	assert_eq(service.voice_count(&"win"), 1)
	assert_eq(service.voice_count(), AudioService.VOICES)


func test_at_a_cap_the_oldest_copy_of_the_same_sound_is_replaced() -> void:
	# Three places fill the same sound cap. The fourth takes the oldest one's voice.
	for i: int in 3:
		service.play(&"place")
		service._clock += 31
	assert_eq(service.voice_count(&"place"), 3)
	var oldest: int = service._voice_sound.find(&"place")
	var start_of_oldest: int = service._voice_end[oldest]
	service.play(&"place")
	assert_eq(service.voice_count(&"place"), 3, "still three voices")
	assert_true(service._voice_end[oldest] > start_of_oldest, "the oldest copy's voice was reused")


func _fill_the_voices() -> void:
	for step: int in 60:
		service._clock += 31
		service.play(&"place")
		service.play(&"flip")
		service.play(&"deal")
		service.play(&"invalid")
	assert_eq(service.voice_count(), AudioService.VOICES, "the voices are full")


func test_with_every_voice_busy_a_sound_with_no_copy_playing_takes_the_oldest_voice() -> void:
	_fill_the_voices()
	assert_eq(service.voice_count(&"win"), 0)
	var oldest: int = 0
	for i: int in 8:
		if service._voice_end[i] < service._voice_end[oldest]:
			oldest = i
	service.play(&"win")
	assert_eq(service._voice_sound[oldest], &"win", "the oldest voice was taken")
	assert_eq(service.voice_count(), 8)


func test_with_every_voice_busy_a_sound_with_a_copy_playing_takes_the_oldest_copy() -> void:
	_fill_the_voices()
	var sound: StringName = &"flip"
	for candidate: StringName in [&"deal", &"invalid", &"flip", &"place"]:
		if service.voice_count(candidate) > 0:
			sound = candidate
			break
	service._clock += 130
	var counts: Dictionary[StringName, int] = {}
	for other: StringName in SoundSynth.SOUNDS:
		counts[other] = service.voice_count(other)
	var oldest_copy: int = -1
	for i: int in 8:
		if service._voice_sound[i] == sound and service._voice_end[i] > service._clock:
			if oldest_copy < 0 or service._voice_end[i] < service._voice_end[oldest_copy]:
				oldest_copy = i
	var full_before: bool = service.voice_count() == 8
	service.play(sound)
	if full_before:
		assert_true(service._voice_end[oldest_copy] > service._clock, "the oldest copy's voice was reused")
		for other: StringName in SoundSynth.SOUNDS:
			assert_eq(service.voice_count(other), counts[other], "%s was disturbed" % other)


func test_the_newest_action_is_always_heard_when_the_voices_are_full() -> void:
	_fill_the_voices()
	service._clock += 31
	service.play(&"place")
	var newest: int = service._clock + int(service._set[&"place"].get_length() * 1000.0) + 20
	assert_true(service._voice_end.has(newest), "the newest place is playing")
	assert_true(service.voice_count() <= AudioService.VOICES)
	service._clock += 31
	service.play(&"win")
	assert_eq(service.voice_count(&"win"), 1)


func test_the_win_is_the_loudest_sound_and_nothing_is_above_full_scale() -> void:
	var win: float = AudioService.GAIN_DB[&"win"]
	for sound: StringName in AudioService.GAIN_DB:
		assert_true(AudioService.GAIN_DB[sound] <= 0.0, "%s is above 0 dB" % sound)
		if sound != &"win":
			assert_true(win >= AudioService.GAIN_DB[sound] + 5.0, "the win should sit well above %s" % sound)
	for sound: StringName in SoundSynth.SOUNDS:
		assert_true(AudioService.GAIN_DB.has(sound), "%s has no gain" % sound)
		assert_true(AudioService.GAP_MS.has(sound), "%s has no gap" % sound)
	assert_true(AudioService.AMBIENT_DB < AudioService.GAIN_DB[&"place"], "the ambient track sits under the sounds")


func test_a_fast_run_of_card_sounds_stays_under_full_scale_before_the_limiter() -> void:
	# Mix it offline with the service's own gaps and caps: a place, a flip, a
	# deal and an invalid sound every 40 ms for two seconds, and the win on top.
	var synth: SoundSynth = SoundSynth.new()
	var data: Dictionary[StringName, PackedFloat32Array] = {}
	for sound: StringName in SoundSynth.SOUNDS:
		data[sound] = synth.samples(&"lamplight", sound)
	var mix: PackedFloat32Array = PackedFloat32Array()
	mix.resize(SoundSynth.RATE * 4)
	var rates: Array[StringName] = [&"place", &"flip", &"deal", &"invalid"]
	var last: Dictionary[StringName, int] = {}
	var live: Array = []  # [sound, start sample]
	for step: int in 50:
		var now: int = step * 40
		for sound: StringName in rates:
			if now - int(last.get(sound, -100000)) < int(AudioService.GAP_MS[sound]):
				continue
			var same: int = 0
			for voice: Array in live:
				if voice[0] == sound and int(voice[1]) + data[sound].size() > now * SoundSynth.RATE / 1000:
					same += 1
			if same >= AudioService.MAX_SAME:
				continue
			last[sound] = now
			live.append([sound, now * SoundSynth.RATE / 1000])
	live.append([&"win", 1000 * SoundSynth.RATE / 1000])
	for voice: Array in live:
		var sound: StringName = voice[0]
		var gain: float = pow(10.0, float(AudioService.GAIN_DB[sound]) / 20.0)
		var samples: PackedFloat32Array = data[sound]
		var start: int = voice[1]
		for i: int in samples.size():
			if start + i < mix.size():
				mix[start + i] += samples[i] * gain
	var peak: float = 0.0
	for value: float in mix:
		peak = maxf(peak, absf(value))
	assert_true(peak < 1.0, "the mix peaks at %f before the limiter" % peak)
	assert_true(peak > 0.2, "the mix is not silent")


func test_the_buses_exist_and_the_sfx_bus_has_a_limiter() -> void:
	var sfx: int = AudioServer.get_bus_index(AudioService.SFX_BUS)
	assert_true(sfx >= 0)
	assert_true(AudioServer.get_bus_index(AudioService.AMBIENT_BUS) >= 0)
	assert_true(AudioServer.get_bus_effect(sfx, 0) is AudioEffectLimiter)
	assert_eq(AudioServer.get_bus_effect_count(sfx), 1, "a second service added a second limiter")


# Ambient.

func test_ambient_is_off_by_default() -> void:
	assert_false(service.is_ambient_playing())
	assert_false(service.is_ambient_building(), "nothing is made until it is switched on")
	service.wait_for_ambient()
	assert_false(service.is_ambient_playing())


func test_ambient_is_made_when_first_switched_on_and_plays() -> void:
	service.set_ambient(true)
	service.wait_for_ambient()
	assert_false(service.is_ambient_building())
	assert_true(service.is_ambient_playing())
	var stream: AudioStreamWAV = service._ambient_stream
	assert_not_null(stream)
	assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	assert_eq(stream.data, SoundSynth.new().build_ambient().data)
	service.set_ambient(false)
	assert_false(service.is_ambient_playing())
	service.set_ambient(true)
	assert_true(service.is_ambient_playing(), "the second time needs no new build")
	assert_false(service.is_ambient_building())


func test_ambient_is_heard_only_while_sound_is_on() -> void:
	service.set_enabled(false)
	service.set_ambient(true)
	service.wait_for_ambient()
	assert_false(service.is_ambient_playing())
	service.set_enabled(true)
	assert_true(service.is_ambient_playing())
	service.set_enabled(false)
	assert_false(service.is_ambient_playing())
	assert_eq(_playing_players(), 0)
	service.set_enabled(true)
	assert_true(service.is_ambient_playing(), "Sound back on brings the wanted ambient track back")
	service.set_ambient(false)
	service.set_enabled(false)
	service.set_enabled(true)
	assert_false(service.is_ambient_playing())


func test_a_style_switch_leaves_the_ambient_track_alone() -> void:
	service.set_ambient(true)
	service.wait_for_ambient()
	var stream: AudioStreamWAV = service._ambient_stream
	service.set_style(&"modern")
	assert_true(service.is_ambient_playing())
	assert_true(service._ambient_stream == stream)
	service.set_style(&"classic")
	assert_true(service.is_ambient_playing())


func test_ambient_switched_on_then_off_before_it_is_ready_stays_off() -> void:
	service.set_ambient(true)
	service.set_ambient(false)
	service.wait_for_ambient()
	assert_false(service.is_ambient_playing())


# Foreground only.

func _gated_service() -> AudioService:
	var phone: AudioService = AudioService.new(true)
	phone.set_style(&"lamplight")
	phone._clock = 10000
	return phone


func test_a_phone_service_starts_silent_until_the_app_is_in_front() -> void:
	var phone: AudioService = _gated_service()
	assert_false(phone.is_in_front())
	phone.play(&"place")
	phone.play_events(_events(&"to_column", 1), STEP)
	phone.set_ambient(true)
	phone.wait_for_ambient()
	assert_eq(phone.voice_count(), 0)
	assert_false(phone.is_ambient_playing())
	phone._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	assert_true(phone.is_in_front())
	assert_true(phone.is_ambient_playing(), "the wanted ambient track starts when the app comes to the front")
	phone.play(&"place")
	assert_eq(phone.voice_count(&"place"), 1)
	phone.free()


func test_leaving_the_front_stops_every_voice_and_the_ambient_track() -> void:
	for leave: int in [Node.NOTIFICATION_APPLICATION_PAUSED, Node.NOTIFICATION_APPLICATION_FOCUS_OUT]:
		var phone: AudioService = _gated_service()
		phone._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		phone.set_ambient(true)
		phone.wait_for_ambient()
		phone.play(&"win")
		phone.play_events(_events(&"to_column", 3), STEP)
		assert_true(phone.is_ambient_playing())
		assert_true(phone.voice_count() > 0)
		phone._notification(leave)
		assert_false(phone.is_in_front())
		assert_false(phone.is_ambient_playing())
		assert_eq(phone.voice_count(), 0)
		assert_eq(phone.queued_count(), 0)
		for child: Node in phone.get_children():
			if child is AudioStreamPlayer:
				assert_false((child as AudioStreamPlayer).playing, "a player kept playing")
		phone.play(&"place")
		assert_eq(phone.voice_count(), 0)
		phone._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		assert_true(phone.is_ambient_playing())
		phone._clock += 100
		phone.play(&"place")
		assert_eq(phone.voice_count(&"place"), 1)
		phone.free()


func test_the_frame_fallback_brings_a_phone_service_to_the_front() -> void:
	var phone: AudioService = _gated_service()
	phone._process(0.016)
	assert_false(phone.is_in_front(), "one frame is too early")
	phone._process(0.016)
	assert_true(phone.is_in_front())
	phone.free()


func test_the_frame_fallback_never_overrides_a_leave() -> void:
	var phone: AudioService = _gated_service()
	phone._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	for i: int in 10:
		phone._process(0.016)
	assert_false(phone.is_in_front())
	phone.free()


func test_a_desktop_service_ignores_focus_changes() -> void:
	assert_true(service.is_in_front())
	service._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_true(service.is_in_front())
	service.play(&"place")
	assert_eq(service.voice_count(&"place"), 1)


func test_releasing_playback_lets_go_of_every_stream() -> void:
	service.set_ambient(true)
	service.wait_for_ambient()
	service.play(&"place")
	service._release_playback()
	assert_null(service._ambient.stream)
	for player: AudioStreamPlayer in service._voices:
		assert_null(player.stream)
	assert_false(service.is_ambient_playing())


func test_freeing_a_service_that_is_still_making_the_ambient_track_is_safe() -> void:
	var early: AudioService = AudioService.new(false)
	early.set_ambient(true)
	early.free()
	assert_true(true)
