extends GutTest

static var _cues: Dictionary = {}


## Each cue takes a second to make, so the tests share one take.
func _cue(name: StringName) -> PackedFloat32Array:
	if not _cues.has(name):
		_cues[name] = MusicGen.make(name)
	return _cues[name]


func _rms(samples: PackedFloat32Array) -> float:
	var sum := 0.0
	for v in samples:
		sum += v * v
	return sqrt(sum / samples.size())


## The period (in samples, to a fraction) where `samples` best matches itself shifted,
## searched within 10 % of `expect`.
func _period(samples: PackedFloat32Array, expect: float) -> float:
	var score := func(lag: int) -> float:
		var acc := 0.0
		for i in samples.size() - lag:
			acc += samples[i] * samples[i + lag]
		return acc
	var best := int(expect)
	for lag in range(int(expect * 0.9), int(expect * 1.1) + 1):
		if score.call(lag) > score.call(best):
			best = lag
	var a: float = score.call(best - 1)
	var b: float = score.call(best)
	var c: float = score.call(best + 1)
	return best + 0.5 * (a - c) / (a - 2.0 * b + c)


func test_same_cue_same_samples_and_exact_length() -> void:
	for name in MusicGen.NAMES:
		assert_eq(MusicGen.make(name), _cue(name), "cue %s" % name)
		assert_eq(fmod(Synth.RATE * 60.0 / MusicGen.TEMPO[name], 1.0), 0.0, "cue %s: a whole number of samples per beat" % name)
		assert_eq(_cue(name).size(), MusicGen.beat_frames(name) * 4 * MusicGen.BARS, "cue %s: eight bars exactly" % name)
		assert_between(_cue(name).size() / float(Synth.RATE), 15.0, 40.0, "cue %s length in seconds" % name)


func test_cues_never_go_silent_and_never_clip() -> void:
	for name in MusicGen.NAMES:
		var s := _cue(name)
		var peak := 0.0
		for v in s:
			peak = maxf(peak, absf(v))
		assert_between(peak, 0.5, 0.96, "cue %s peak" % name)
		var window := Synth.frames(2.0)
		for at in range(0, s.size() - window + 1, window):
			assert_gt(_rms(s.slice(at, at + window)), 0.03, "cue %s is playing at %.0f s" % [name, at / float(Synth.RATE)])


func test_loop_point_is_as_smooth_as_the_music() -> void:
	for name in MusicGen.NAMES:
		var s := _cue(name)
		var steps := PackedFloat32Array()
		steps.resize(s.size() - 1)
		for i in steps.size():
			steps[i] = absf(s[i + 1] - s[i])
		steps.sort()
		var seam := absf(s[0] - s[s.size() - 1])
		assert_lt(seam, steps[int(steps.size() * 0.99)], "cue %s: the jump from the last sample to the first is an ordinary one" % name)


func test_plucked_notes_are_in_tune() -> void:
	var rng := RandomNumberGenerator.new()
	for midi in [57, 69, 81, 82]:
		var want := MusicGen.hz(midi)
		var s := MusicGen._pluck(want, 0.5, 0.9985, rng).slice(2000, 6000)
		var got := Synth.RATE / _period(s, Synth.RATE / want)
		assert_almost_eq(1200.0 * log(got / want) / log(2.0), 0.0, 5.0, "MIDI %d, cents off" % midi)


func test_unknown_cue_is_an_error() -> void:
	assert_eq(MusicGen.make(&"polka").size(), 0)
	assert_push_error("unknown cue 'polka'")


func test_cue_follows_the_title_and_the_mission() -> void:
	assert_eq(Music.cue_for(true, false), &"theme")
	assert_eq(Music.cue_for(false, true), &"tension")
	assert_eq(Music.cue_for(false, false), &"", "free roam leaves the city to its ambience")
