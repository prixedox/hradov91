extends "res://tests/support/story_test.gd"
## Muggings: a thug jumps a passer-by near the player and runs; stop him for the wallet.


## Puts the player 40 m from some townsperson, so a victim is in range.
func _near_someone(main: Node) -> void:
	var p: Pedestrian = main.population.pedestrians[0]
	main.player.global_position = p.global_position + Vector3(40, 0.2, 0)
	await wait_physics_frames(3)


func test_stopping_a_mugger_pays_the_wallet() -> void:
	var main: Node = await _boot()
	await _near_someone(main)
	assert_true(main.street_events.start_mugging(), "someone is near enough to be mugged")
	var m: Pedestrian = main.street_events.mugger
	assert_true(m.is_fighting(), "he goes for his victim")
	assert_eq(main.minimap.alerts.call().size(), 1, "he is on the radar")
	await wait_seconds(StreetEvents.ATTACK_S + 0.5)
	assert_false(m.is_fighting(), "then he runs")
	assert_true(m.brain.is_fleeing())
	var money: int = main.wallet.money
	var stars: int = main.wanted.stars
	m.take_damage(50.0, main.player)
	await wait_physics_frames(2)
	assert_gt(main.wallet.money, money, "the wallet is Pavel's")
	assert_null(main.street_events.mugger, "the event is over")
	assert_eq(main.wanted.stars, stars, "stopping a thief is no crime")
	assert_true(m.is_down(), "he goes down")


func test_a_mugger_left_alone_gets_away() -> void:
	var main: Node = await _boot()
	await _near_someone(main)
	assert_true(main.street_events.start_mugging())
	var m: Pedestrian = main.street_events.mugger
	main.player.global_position = m.global_position + Vector3(StreetEvents.ESCAPE_M + 20.0, 0.2, 0)
	await wait_physics_frames(3)
	assert_null(main.street_events.mugger, "out of reach, he is gone")
	assert_eq(main.minimap.alerts.call().size(), 0)
