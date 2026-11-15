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


## Pitch in Hz from the upward zero crossings of `samples`, placed to a fraction of a sample.
func _pitch(samples: PackedFloat32Array) -> float:
	var first := -1.0
	var last := -1.0
	var count := 0
	for i in range(1, samples.size()):
		if samples[i - 1] < 0.0 and samples[i] >= 0.0:
			last = i - 1 + samples[i - 1] / (samples[i - 1] - samples[i])
			if first < 0.0:
				first = last
			count += 1
	return (count - 1) / ((last - first) / Synth.RATE)


func test_same_cue_same_samples_and_exact_length() -> void:
	for name in MusicGen.NAMES:
		assert_eq(MusicGen.make(name), _cue(name), "cue %s" % name)
		assert_eq(fmod(Synth.RATE * 60.0 / MusicGen.TEMPO[name], 1.0), 0.0, "cue %s: a whole number of samples per beat" % name)
		assert_eq(_cue(name).size(), MusicGen.beat_frames(name) * 4 * MusicGen.BARS[name], "cue %s: whole bars exactly" % name)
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


func test_plucked_notes_are_in_tune_and_centred() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# The melody's top notes, where a whole-sample delay line would be furthest out.
	for midi in [69, 81, 82]:
		var want := MusicGen.hz(midi)
		var pluck := MusicGen._pluck(want, 1.0, 0.9985, rng)
		# Late in the note, where the fundamental has outlived the harmonics.
		var got := _pitch(pluck.slice(Synth.frames(0.4), Synth.frames(0.9)))
		assert_almost_eq(1200.0 * log(got / want) / log(2.0), 0.0, 5.0, "MIDI %d, cents off" % midi)
		var mean := 0.0
		for v in pluck:
			mean += v / pluck.size()
		assert_almost_eq(mean, 0.0, 0.002, "MIDI %d carries no DC offset" % midi)


func test_unknown_cue_is_an_error() -> void:
	assert_eq(MusicGen.make(&"polka").size(), 0)
	assert_push_error("unknown cue 'polka'")


func test_cue_follows_the_title_and_the_mission() -> void:
	assert_eq(Music.cue_for(true, false), &"theme")
	assert_eq(Music.cue_for(false, true), &"tension")
	assert_eq(Music.cue_for(false, false), &"", "free roam leaves the city to its ambience")
	assert_eq(Music.cue_for(false, true, &"radio_brass"), &"radio_brass", "the car radio drowns out the score")
	assert_eq(Music.cue_for(true, false, &"radio_pop"), &"theme", "but not the title")


func test_the_radio_dial_turns_through_the_stations_and_off() -> void:
	var r := CarRadio.new()
	assert_eq(r.station(), &"radio_pop", "a car starts on the dance station")
	assert_eq(r.next(), "Dechovka Hradov")
	assert_eq(r.next(), "Rádio vypnuto")
	assert_eq(r.station(), &"")
	r.next()
	assert_eq(r.station(), &"radio_pop", "and round again")
