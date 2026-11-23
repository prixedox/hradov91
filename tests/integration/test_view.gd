extends "res://tests/support/story_test.gd"
## V switches the on-foot view; a drive is always from behind and the chosen view comes back after.


func test_v_looks_through_pavels_eyes_and_back() -> void:
	var main: Node = await _boot()
	main.toggle_view()
	await wait_physics_frames(2)
	assert_true(main.camera.is_first_person())
	assert_true(main.camera.global_position.distance_to(main.player.eye_position()) < 0.3, "the camera at his eyes")
	main.toggle_view()
	await wait_physics_frames(2)
	assert_false(main.camera.is_first_person())


func test_driving_is_from_behind_and_first_person_returns_after() -> void:
	var main: Node = await _boot()
	var car := CarBuilder.build(&"lidovka", 7)
	main.get_node("World/Cars").add_child(car)
	car.global_position = main.player.global_position + Vector3(4, 0.3, 0)
	await wait_physics_frames(5)
	main.toggle_view()
	main.player.global_position = car.door_point(Car.LEFT)
	main.seat.use()
	await wait_physics_frames(5)
	assert_eq(main.seat.car, car, "in the car")
	assert_false(main.camera.is_first_person(), "the car is seen from behind")
	assert_false(main.player.first_person)
	main.seat.use()
	await wait_physics_frames(5)
	assert_null(main.seat.car)
	assert_true(main.camera.is_first_person(), "back to his eyes on foot")
