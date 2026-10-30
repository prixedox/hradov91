extends GutTest

const FOUR := CarAudio.FOUR_STROKE
const TWO := CarAudio.TWO_STROKE


func test_engine_pitch_rises_with_speed_within_each_gear() -> void:
	for engine: Dictionary in [FOUR, TWO]:
		var low := 0.0
		for high in CarAudio.GEAR_TOPS:
			var last := 0.0
			for k in 10:
				var p := CarAudio.pitch_for(engine, lerpf(low + 0.001, high, k / 9.0), 1.0 if low > 0.0 else 0.0)
				assert_gt(p, last, "%s: pitch climbs through the gear ending at %.2f" % [engine.sound, high])
				last = p
			low = high


func test_engine_idles_low_and_revs_high() -> void:
	for engine: Dictionary in [FOUR, TWO]:
		var idle := CarAudio.pitch_for(engine, 0.0, 0.0)
		assert_almost_eq(CarAudio.rpm(engine, 0.0, 0.0), engine.idle, 0.01)
		assert_gt(CarAudio.pitch_for(engine, 0.0, 1.0), idle * 1.5, "%s revs with the throttle held at a standstill" % engine.sound)
		assert_gt(CarAudio.pitch_for(engine, 1.0, 1.0), idle * 3.0, "%s screams at top speed" % engine.sound)
		assert_eq(CarAudio.pitch_for(engine, -0.2, 0.5), CarAudio.pitch_for(engine, 0.2, 0.5), "reverse sounds like forward")


func test_upshift_drops_the_revs() -> void:
	var top_of_first := CarAudio.rpm(FOUR, CarAudio.GEAR_TOPS[0], 1.0)
	var into_second := CarAudio.rpm(FOUR, CarAudio.GEAR_TOPS[0] + 0.01, 1.0)
	assert_lt(into_second, top_of_first)


func test_ambience_follows_night_and_rain() -> void:
	var day := Ambience.mix(0.0, 0.0)
	var night := Ambience.mix(1.0, 0.0)
	var wet := Ambience.mix(0.0, 1.0)
	assert_gt(day.birds, 0.9, "birds sing by day")
	assert_eq(day.crickets, 0.0)
	assert_eq(night.birds, 0.0, "no birds at night")
	assert_gt(night.crickets, 0.9, "crickets at night")
	assert_gt(night.dogs, day.dogs)
	assert_lt(night.traffic, day.traffic, "the city quietens at night")
	assert_eq(day.rain, 0.0)
	assert_eq(wet.rain, 1.0, "rain hiss with the rain")
	assert_eq(wet.birds, 0.0, "birds shelter from the rain")
	assert_eq(Ambience.mix(1.0, 1.0).crickets, 0.0, "crickets fall silent in the rain")


func test_slow_motion_lowers_pitch_and_cutoff() -> void:
	var full := AudioBuses.slow_motion(1.0)
	var slow := AudioBuses.slow_motion(FateScreen.SLOW_MOTION)
	assert_eq(full.pitch, 1.0)
	assert_almost_eq(full.cutoff_hz, AudioBuses.OPEN_HZ, 1.0)
	assert_lt(slow.pitch, full.pitch)
	assert_lt(slow.cutoff_hz, 3000.0)
	assert_lt(AudioBuses.slow_motion(0.1).cutoff_hz, slow.cutoff_hz, "slower still is duller still")


func test_footing_reads_the_layout() -> void:
	var l := EstateLayout.new()
	l.roads.append({from = Vector2(0, 50), to = Vector2(100, 50), width = 7.0})
	l.paths.append({from = Vector2(20, 0), to = Vector2(20, 30), width = 2.0})
	l.areas.append({rect = Rect2(60, 0, 20, 20), surface = &"cobble"})
	assert_eq(GroundBuilder.footing(l, Vector3(50, 0, 50)), &"asphalt")
	assert_eq(GroundBuilder.footing(l, Vector3(50, 0.12, 55)), &"pavement", "the kerb strip beside the road")
	assert_eq(GroundBuilder.footing(l, Vector3(20, 0, 10)), &"pavement", "a footpath")
	assert_eq(GroundBuilder.footing(l, Vector3(70, 0, 10)), &"pavement", "a cobbled square")
	assert_eq(GroundBuilder.footing(l, Vector3(40, 0, 10)), &"grass")
	assert_eq(GroundBuilder.footing(l, Vector3(40, 3.0, 10)), &"pavement", "up on stairs or a platform")
