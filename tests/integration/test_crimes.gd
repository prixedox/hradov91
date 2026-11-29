extends GutTest

const MAIN := preload("res://scenes/main.tscn")


func after_each() -> void:
	Input.action_release("fire")


func _boot() -> Node:
	var main := MAIN.instantiate()
	add_child_autofree(main)
	await wait_seconds(1.0)
	return main


func _fire_once(main: Node) -> void:
	Input.action_press("fire")
	await wait_physics_frames(2)
	Input.action_release("fire")
	await wait_physics_frames(2)


func test_gunfire_gives_one_star() -> void:
	var main: Node = await _boot()
	main.arsenal.give(&"pistol", 12)
	main.arsenal.select(&"pistol")
	main.camera.pitch = deg_to_rad(30)
	await _fire_once(main)
	assert_eq(main.wanted.stars, 1)


func test_punching_a_townsperson_gives_one_star() -> void:
	var main: Node = await _boot()
	var ped: Pedestrian = main.population.pedestrians[0]
	ped.take_damage(8.0, main.player)
	assert_eq(main.wanted.stars, 0, "the victim runs to call the police first")
	assert_true(main.witnesses.is_calling(ped))
	await wait_seconds(Witnesses.WITNESS_S + 0.5)
	assert_eq(main.wanted.stars, 1)


func test_killing_gives_two_stars() -> void:
	var main: Node = await _boot()
	var ped: Pedestrian = main.population.pedestrians[0]
	# Someone a few steps away, facing the victim, sees it happen.
	var witness: Pedestrian = main.population.pedestrians[1]
	witness.hold = true
	main.player.global_position = ped.global_position + Vector3(1.0, 0.1, 0)
	witness.global_position = ped.global_position + Vector3(6.0, 0.1, 0)
	witness.face(PI / 2.0)
	await wait_physics_frames(2)
	ped.take_damage(500.0, main.player)
	assert_true(main.witnesses.is_calling(witness), "seen")
	await wait_seconds(Witnesses.WITNESS_S + 0.5)
	assert_eq(main.wanted.stars, 2)


func test_carjack_gives_one_star() -> void:
	var main: Node = await _boot()
	var car: Car = main.population.traffic[0]
	car.get_node("TrafficDriver").set_physics_process(false)
	car.set_controls(0, 0, 0, true)
	await wait_seconds(3.0)
	main.player.teleport(car.door_point(Car.LEFT) + Vector3.UP * 0.1)
	await wait_physics_frames(5)
	main.seat.use()
	assert_same(main.seat.car, car)
	await wait_seconds(Witnesses.WITNESS_S + 0.5)
	assert_eq(main.wanted.stars, 1, "the driver called it in")


func test_taking_a_parked_car_is_not_a_crime() -> void:
	var main: Node = await _boot()
	var car: Car = main.get_node("World/Cars").get_child(0)
	main.player.teleport(car.door_point(Car.LEFT) + Vector3.UP * 0.1)
	await wait_physics_frames(5)
	main.seat.use()
	assert_same(main.seat.car, car)
	assert_eq(main.wanted.stars, 0)
