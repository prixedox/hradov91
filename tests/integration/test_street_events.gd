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


func test_a_patrol_car_chases_a_stolen_car_and_wrecking_it_pays() -> void:
	var main: Node = await _boot()
	assert_true(main.street_events.start_police_chase(), "a lane is clear for the chase")
	var thief: Car = main.street_events.thief_car
	var police: Car = main.street_events.police_car
	assert_true(police.siren, "siren on")
	assert_not_null(thief.get_node_or_null("StoryDriver"), "the thief drives himself")
	assert_not_null(police.get_node_or_null("StoryDriver"), "and the police after him")
	var start := thief.global_position
	await wait_seconds(3.0)
	assert_gt(thief.global_position.distance_to(start), 10.0, "the thief is off")
	assert_gt(police.linear_velocity.length(), 3.0, "the police follow")
	assert_eq(main.minimap.alerts.call().size(), 1, "the stolen car is on the radar")
	var money: int = main.wallet.money
	thief.damage.wreck()
	await wait_physics_frames(2)
	assert_eq(main.wallet.money, money + StreetEvents.CHASE_REWARD, "the police pay a reward")
	assert_false(main.street_events.is_busy(), "the event is over")
	assert_false(police.siren)


func test_a_chase_out_of_sight_is_cleared_away() -> void:
	var main: Node = await _boot()
	assert_true(main.street_events.start_police_chase())
	var thief: Car = main.street_events.thief_car
	main.player.global_position = thief.global_position + Vector3(StreetEvents.CHASE_GONE_M + 30.0, 0.2, 0)
	await wait_physics_frames(3)
	assert_false(is_instance_valid(thief) and not thief.is_queued_for_deletion(), "both cars go")
	assert_false(main.street_events.is_busy())
