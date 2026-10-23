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
	assert_eq(main.wanted.stars, 1)


func test_killing_gives_two_stars() -> void:
	var main: Node = await _boot()
	var ped: Pedestrian = main.population.pedestrians[0]
	ped.take_damage(500.0, main.player)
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
	assert_eq(main.wanted.stars, 1)


func test_taking_a_parked_car_is_not_a_crime() -> void:
	var main: Node = await _boot()
	var car: Car = main.get_node("World/Cars").get_child(0)
	main.player.teleport(car.door_point(Car.LEFT) + Vector3.UP * 0.1)
	await wait_physics_frames(5)
	main.seat.use()
	assert_same(main.seat.car, car)
	assert_eq(main.wanted.stars, 0)
