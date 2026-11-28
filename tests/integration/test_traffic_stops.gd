extends "res://tests/support/story_test.gd"
## Speeding past the patrol car in traffic: stop for a fine, or drive off and be wanted.


## Puts Pavel in a car of his own on the patrol's lane behind it, going well over the limit.
## Behind on its own lane, not beside it: beside a lane can be a kerb, a parked car or a ditch.
func _speed_past_patrol(main: Node) -> Car:
	var patrol: Car = main.traffic_stops.patrol
	var car := CarBuilder.build(&"lidovka", 7)
	main.get_node("World/Cars").add_child(car)
	car.global_transform = patrol.global_transform.translated_local(Vector3(0, 0.3, 10.0))
	main.player.global_position = car.door_point(Car.LEFT)
	main.seat.use()
	await wait_physics_frames(5)
	assert_eq(main.seat.car, car, "in the car")
	car.linear_velocity = -car.global_basis.z * (TrafficStops.LIMIT + 8.0)
	await wait_physics_frames(2)
	return car


func test_the_patrol_drives_in_the_traffic() -> void:
	var main: Node = await _boot()
	var patrol: Car = main.traffic_stops.patrol
	assert_true(patrol.has_meta("police"), "a police car")
	assert_true(patrol in main.population.traffic, "on its rounds with the traffic")
	assert_not_null(patrol.get_node_or_null("TrafficDriver"))


func test_stopping_for_the_patrol_costs_a_fine() -> void:
	var main: Node = await _boot()
	var car := await _speed_past_patrol(main)
	assert_true(main.traffic_stops.is_pulling_over(), "speeding near the patrol is noticed")
	assert_true(main.traffic_stops.patrol.siren, "siren on")
	main.wallet.earn(500)
	var money: int = main.wallet.money
	car.linear_velocity = Vector3.ZERO
	await wait_physics_frames(2)
	assert_eq(main.wallet.money, money - TrafficStops.FINE, "fined on the spot")
	assert_eq(main.wanted.stars, 0, "and no more than that")
	assert_false(main.traffic_stops.patrol.siren)


func test_running_from_the_patrol_makes_you_wanted() -> void:
	var main: Node = await _boot()
	await _speed_past_patrol(main)
	assert_true(main.traffic_stops.is_pulling_over())
	var money: int = main.wallet.money
	# Out of the car and away on foot counts as running.
	main.seat.use()
	await wait_physics_frames(5)
	assert_eq(main.wanted.stars, Wanted.STARS[Wanted.Crime.EVADING], "the police want you")
	assert_eq(main.wallet.money, money, "no fine")
	assert_false(main.traffic_stops.is_pulling_over())
