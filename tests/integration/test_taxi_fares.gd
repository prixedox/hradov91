extends "res://tests/support/story_test.gd"
## Taxi fares from the station rank, played through with teleports.


func _at_the_rank(main: Node) -> Car:
	var rank := OldTown.STATION_PARKING
	var car: Car = null
	for c: Car in main.find_children("*", "Car", true, false):
		if rank.has_point(Vector2(c.global_position.x, c.global_position.z)):
			car = c
	assert_not_null(car, "a taxi waits at the rank")
	main.player.global_position = car.door_point(Car.LEFT)
	main.seat.use()
	await wait_physics_frames(5)
	return car


func test_a_fare_from_the_rank_pays_and_the_next_one_comes() -> void:
	var main: Node = await _boot()
	var progress: int = main.campaign.progress
	await _at_the_rank(main)
	assert_true(main.missions.is_running(), "a fare starts at the rank")
	var rank := OldTown.STATION_PARKING.get_center()
	assert_has(main.minimap.shops, Vector3(rank.x, 0, rank.y), "the rank is on the radar")
	assert_eq(main.missions.mission.id, TaxiFares.ID)
	var money: int = main.wallet.money
	await _ride(main, &"fare")
	assert_gt(main.wallet.money, money, "paid by the distance")
	await wait_physics_frames(3)
	assert_true(main.missions.is_running(), "the next fare follows while Pavel keeps the wheel")
	assert_eq(main.campaign.progress, progress, "fares are not chapters")


func test_fares_wait_by_a_road_a_fair_way_off() -> void:
	var main: Node = await _boot()
	var from := Vector3(650, 0, 80)
	for i in 5:
		var fare: Dictionary = main.taxi_fares.fare_from(from)
		var pickup: Vector3 = fare.steps[0].at
		var dest: Vector3 = fare.steps[2].at
		assert_between(Vector2(pickup.x, pickup.z).distance_to(Vector2(from.x, from.z)), TaxiFares.PICKUP_RANGE.x, TaxiFares.PICKUP_RANGE.y)
		assert_gte(Vector2(dest.x, dest.z).distance_to(Vector2(pickup.x, pickup.z)), TaxiFares.TRIP_RANGE.x)
		assert_eq(main.missions.start(fare), true, "a well-formed mission")
		main.missions.fail("test")
