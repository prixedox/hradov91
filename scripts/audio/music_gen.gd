class_name MusicGen
extends RefCounted
## The score, written as note lists and played by Synth parts: a slow D minor theme for
## the title (pad, bass and a plucked string) and a pulsing cue under a running mission.
## Every note is mixed in modulo the cue's length, so tails ring over the loop point
## into the first bar and each cue loops without a seam.

const NAMES: Array[StringName] = [&"theme", &"tension"]
## Beats per minute and bars of four beats. Both tempos give a whole number of samples
## per beat at Synth.RATE, so the loop length is exact.
const TEMPO := {&"theme": 72.0, &"tension": 105.0}
const BARS := 8
const SEED := 1991

## Theme, one chord per bar: [bass MIDI note, pad voicing]. Dm Bb Gm A | Dm F Gm A.
const THEME_CHORDS := [
	[38, [57, 62, 65]], [34, [58, 62, 65]], [43, [58, 62, 67]], [33, [57, 61, 64]],
	[38, [57, 62, 65]], [41, [57, 60, 65]], [43, [58, 62, 67]], [33, [57, 61, 64]],
]
## Theme melody: [beat from the top, MIDI note].
const THEME_TUNE := [
	[0.0, 69], [1.0, 74], [2.0, 77], [3.5, 76],
	[4.0, 74], [6.5, 72], [7.0, 70],
	[8.0, 70], [9.0, 74], [10.0, 74], [11.0, 70],
	[12.0, 73], [13.0, 76], [14.0, 69],
	[16.0, 69], [17.0, 74], [18.0, 77], [19.0, 81],
	[20.0, 79], [21.0, 77], [22.0, 72],
	[24.0, 70], [25.5, 69], [26.0, 67], [27.0, 70],
	[28.0, 69], [31.0, 73],
]
## Tension: the bass root of each bar, with a flat second (Eb) for menace in bar seven.
const TENSION_ROOTS := [38, 38, 34, 36, 38, 38, 39, 38]
## Accent of each eighth of the bass pulse: hard on one and on the "and" of two.
const PULSE := [1.0, 0.45, 0.6, 0.9, 0.5, 0.6, 0.75, 0.45]
## Tension's high, cold motif: [beat from the top, MIDI note].
const TENSION_TUNE := [[6.5, 81], [14.5, 82], [22.5, 81], [30.5, 75]]


static func beat_frames(name: StringName) -> int:
	return int(Synth.RATE * 60.0 / TEMPO[name])


## Samples in one pass of the loop.
static func length(name: StringName) -> int:
	return beat_frames(name) * 4 * BARS


static func make(name: StringName) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	match name:
		&"theme": return _theme(rng)
		&"tension": return _tension(rng)
	push_error("MusicGen.make: unknown cue '%s', expected one of %s" % [name, NAMES])
	return PackedFloat32Array()


static func hz(midi: int) -> float:
	return 440.0 * pow(2.0, (midi - 69) / 12.0)


static func _theme(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var beat := beat_frames(&"theme")
	var beat_s := float(beat) / Synth.RATE
	var out := PackedFloat32Array()
	out.resize(length(&"theme"))
	# Each chord, bass note and plucked note is rendered once and reused: boot time.
	var made := {}
	for bar in BARS:
		var chord: Array = THEME_CHORDS[bar]
		var key := "pad%s" % [chord[1]]
		if not made.has(key):
			made[key] = _pad(chord[1], beat_s * 4.0 + 1.2, 0.5, 1.2, 1100.0)
		_wrap_add(out, made[key], 0.55, bar * beat * 4)
		for half in 2:
			# Root, then the fifth on beat three every other bar for a little walk.
			var note: int = chord[0] + (7 if half == 1 and bar % 2 == 1 else 0)
			if not made.has(note):
				made[note] = _bass(hz(note), beat_s * 2.2, 0.9)
			_wrap_add(out, made[note], 0.35, (bar * 4 + half * 2) * beat)
	for n: Array in THEME_TUNE:
		var key := "pluck%d" % n[1]
		if not made.has(key):
			made[key] = Synth.echo(_pluck(hz(n[1]), 2.8, 0.9985, rng), beat_s * 0.75, 0.35, 0.3)
		_wrap_add(out, made[key], 0.42, int(n[0] * beat))
	return Synth.normalize(out, 0.8)


static func _tension(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var beat := beat_frames(&"tension")
	var beat_s := float(beat) / Synth.RATE
	var eighth := beat / 2
	var out := PackedFloat32Array()
	out.resize(length(&"tension"))
	var drone := _pad([50, 57], beat_s * 4.0 + 0.6, 0.6, 0.6, 800.0)
	var kick := _kick(rng)
	var hat := Synth.envelope(Synth.highpass(Synth.noise(0.08, rng), 5000.0), 0.0005, 0.02)
	var tom := Synth.mix(Synth.envelope(Synth.sine(Synth.glide(0.5, 150.0, 95.0, 0.2)), 0.002, 0.14), Synth.envelope(Synth.lowpass(Synth.noise(0.12, rng), 700.0), 0.001, 0.03), 0.4)
	var pulses := {}
	for bar in BARS:
		var start := bar * beat * 4
		_wrap_add(out, drone, 0.35, start)
		var root: int = TENSION_ROOTS[bar]
		if not pulses.has(root):
			pulses[root] = _pulse(hz(root), beat_s * 0.5)
		for e in 8:
			_wrap_add(out, pulses[root], 0.55 * PULSE[e], start + e * eighth)
			if e % 2 == 1:
				_wrap_add(out, hat, 0.2 if e == 7 else 0.13, start + e * eighth)
		_wrap_add(out, kick, 0.8, start)
		_wrap_add(out, kick, 0.65, start + beat * 2)
		if bar % 4 == 3:
			_wrap_add(out, kick, 0.5, start + beat * 2 + beat + eighth)
		if bar % 2 == 1:
			_wrap_add(out, tom, 0.45, start + beat * 3)
			_wrap_add(out, tom, 0.3, start + beat * 3 + eighth)
	for n: Array in TENSION_TUNE:
		var pluck := Synth.echo(_pluck(hz(n[1]), 3.0, 0.999, rng), beat_s * 0.75, 0.45, 0.4)
		_wrap_add(out, pluck, 0.14, int(n[0] * beat))
	return Synth.normalize(out, 0.8)


## Adds `src` times `gain` into `out` from frame `at`, wrapping past the end to the start.
static func _wrap_add(out: PackedFloat32Array, src: PackedFloat32Array, gain: float, at: int) -> void:
	var n := out.size()
	for i in src.size():
		var j := (at + i) % n
		out[j] += src[i] * gain


## Rises over `attack_s`, holds, and falls to nothing over the last `release_s`.
static func _hold(src: PackedFloat32Array, attack_s: float, release_s: float) -> PackedFloat32Array:
	var out := src.duplicate()
	var a := maxi(Synth.frames(attack_s), 1)
	var r := maxi(Synth.frames(release_s), 1)
	var n := out.size()
	for i in n:
		out[i] *= minf(minf(float(i) / a, float(n - i) / r), 1.0)
	return out


## A string-machine pad: two slightly detuned saws per note, darkened below `cutoff`.
static func _pad(notes: Array, seconds: float, attack_s: float, release_s: float, cutoff: float) -> PackedFloat32Array:
	var out := Synth.silence(seconds)
	for m: int in notes:
		for detune: float in [0.997, 1.003]:
			_wrap_add(out, Synth.saw(Synth.steady(seconds, hz(m) * detune)), 0.5 / notes.size(), 0)
	return _hold(Synth.lowpass(Synth.lowpass(out, cutoff), cutoff), attack_s, release_s)


## A round bass note: a sine with a little saw for edge, dying away slowly.
static func _bass(freq: float, seconds: float, tau_s: float) -> PackedFloat32Array:
	var tone := Synth.mix(Synth.sine(Synth.steady(seconds, freq)), Synth.lowpass(Synth.saw(Synth.steady(seconds, freq)), 400.0), 0.35)
	return _hold(Synth.envelope(tone, 0.01, tau_s), 0.0, 0.15)


## One eighth of the tension bass: a short, gritty saw thump with a clean end.
static func _pulse(freq: float, seconds: float) -> PackedFloat32Array:
	var tone := Synth.lowpass(Synth.lowpass(Synth.saw(Synth.steady(seconds, freq)), 800.0), 800.0)
	return _hold(Synth.drive(Synth.envelope(tone, 0.004, 0.12), 1.8), 0.0, 0.03)


## A low, soft kick drum: a falling sine and a short knock.
static func _kick(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var body := Synth.envelope(Synth.sine(Synth.glide(0.5, 110.0, 42.0, 0.08)), 0.001, 0.16)
	return Synth.mix(body, Synth.envelope(Synth.lowpass(Synth.noise(0.03, rng), 1500.0), 0.0005, 0.006), 0.3)


## A plucked string (Karplus-Strong): a burst of soft noise circulating in a delay line
## one period long, averaged each pass so it mellows as it dies. An allpass makes up the
## fraction of a sample the whole-sample line misses, so high notes stay in tune.
## `damp` is the loss per pass: closer to 1 rings longer.
static func _pluck(freq: float, seconds: float, damp: float, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var period := Synth.RATE / freq
	var n := int(period - 1.0)
	var frac := period - 0.5 - n
	var c := (1.0 - frac) / (1.0 + frac)
	var line := PackedFloat32Array()
	line.resize(n)
	var soft := 0.0
	var mean := 0.0
	for i in n:
		soft += 0.5 * ((rng.randf() * 2.0 - 1.0) - soft)
		line[i] = soft
		mean += soft / n
	# The loop keeps any DC in the burst for the whole note, so the burst starts at zero mean.
	for i in n:
		line[i] -= mean
	var out := Synth.silence(seconds)
	var idx := 0
	var last := 0.0
	var ap_in := 0.0
	var ap_out := 0.0
	for i in out.size():
		var x := line[idx]
		out[i] = x
		var avg := 0.5 * (x + last)
		last = x
		ap_out = c * avg + ap_in - c * ap_out
		ap_in = avg
		line[idx] = ap_out * damp
		idx += 1
		if idx == n:
			idx = 0
	# A short fade at the end, so a note cut off by its buffer does not click.
	return _hold(out, 0.0, 0.3)
