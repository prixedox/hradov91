extends "res://tests/support/story_test.gd"
## A crime nobody sees goes unreported; a witness calls it in after a delay unless stopped.


## Sends every townsperson far off, then brings `count` back to stand `metres` from Pavel,
## facing him.
func _alone_but(main: Node, count: int, metres: float) -> Array[Pedestrian]:
	var near: Array[Pedestrian] = []
	var here: Vector3 = main.player.global_position
	main.population.density = Callable()
	main.population.set_physics_process(false)
	for p: Pedestrian in main.population.pedestrians:
		p.hold = true
		p.global_position = here + Vector3(400, 0, 0)
	for i in count:
		var p: Pedestrian = main.population.pedestrians[i]
		var away := Vector3(metres, 0.1, i * 2.0)
		p.global_position = here + away
		# Facing back towards Pavel, who stands at -away from them.
		p.face(atan2(away.x, away.z))
		near.append(p)
	await wait_physics_frames(2)
	return near


func test_an_unseen_assault_goes_unreported() -> void:
	var main: Node = await _boot()
	await _alone_but(main, 0, 0.0)
	main.crime_log.report(Wanted.Crime.ASSAULT, main.player.global_position)
	await wait_seconds(Witnesses.WITNESS_S + 0.5)
	assert_eq(main.wanted.stars, 0, "nobody saw it")


func test_a_witness_calls_it_in_after_a_while() -> void:
	var main: Node = await _boot()
	var w: Array[Pedestrian] = await _alone_but(main, 1, 10.0)
	main.crime_log.report(Wanted.Crime.ASSAULT, main.player.global_position)
	assert_eq(main.wanted.stars, 0, "not at once")
	assert_true(main.witnesses.is_calling(w[0]))
	assert_has(main.minimap.alerts.call(), w[0].global_position, "the witness shows on the radar")
	await wait_seconds(Witnesses.WITNESS_S + 0.5)
	assert_eq(main.wanted.stars, Wanted.STARS[Wanted.Crime.ASSAULT], "the call got through")


func test_knocking_the_witness_down_stops_the_call() -> void:
	var main: Node = await _boot()
	var w: Array[Pedestrian] = await _alone_but(main, 1, 10.0)
	main.crime_log.report(Wanted.Crime.ASSAULT, main.player.global_position)
	w[0].knock_down()
	await wait_seconds(Witnesses.WITNESS_S + 0.5)
	assert_eq(main.wanted.stars, 0)


func test_gunfire_is_heard_at_once_when_anyone_is_near() -> void:
	var main: Node = await _boot()
	await _alone_but(main, 1, 50.0)
	main.crime_log.report(Wanted.Crime.GUNFIRE, main.player.global_position)
	assert_eq(main.wanted.stars, 1)


func test_once_wanted_everything_counts_at_once() -> void:
	var main: Node = await _boot()
	await _alone_but(main, 0, 0.0)
	main.wanted.report(Wanted.Crime.GUNFIRE)
	main.crime_log.report(Wanted.Crime.MURDER, main.player.global_position)
	assert_eq(main.wanted.stars, Wanted.MAX_STARS)
