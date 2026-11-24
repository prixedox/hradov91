extends GutTest

const MAIN := preload("res://scenes/main.tscn")
const PATH := "user://test_mission_actors.json"


func _boot() -> Node:
	var main := MAIN.instantiate()
	main.save_path = PATH
	add_child_autofree(main)
	await wait_seconds(1.0)
	return main


func after_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func test_beaten_enemies_finish_a_defeat_step() -> void:
	var main: Node = await _boot()
	var p: Vector3 = main.player.global_position
	main.missions.start({id = &"t", title = "T", start = Vector3.ZERO, steps = [
		{type = &"spawn", id = &"a", who = &"thug", at = p + Vector3(3, 0, 0), tag = &"thugs"},
		{type = &"spawn", id = &"b", who = &"thug2", at = p + Vector3(-3, 0, 0), tag = &"thugs"},
		{type = &"defeat", tag = &"thugs", text = "Zbij je."},
		{type = &"wait", seconds = 99.0},
	]})
	assert_eq(main.missions.step_index, 2, "spawns are instant")
	var actors: MissionActors = main.missions.actors()
	assert_eq(actors.standing(&"thugs"), 2)
	assert_true(actors.person(&"a").is_fighting(), "they come for the player")
	actors.person(&"a").take_damage(60.0, main.player)
	actors.person(&"b").take_damage(500.0, main.player)
	await wait_physics_frames(3)
	assert_eq(actors.standing(&"thugs"), 0)
	assert_eq(main.missions.step_index, 3)
	assert_true(actors.person(&"a").brain.is_fleeing(), "a beaten man runs")


func test_an_ally_rides_along_and_gets_out() -> void:
	var main: Node = await _boot()
	var p: Vector3 = main.player.global_position
	var spot := p + Vector3(6, 0, 0)
	main.missions.start({id = &"t", title = "T", start = Vector3.ZERO, steps = [
		{type = &"spawn_car", id = &"car", kind = &"lidovka", at = spot},
		{type = &"spawn", id = &"brko", who = &"brko", at = spot + Vector3(0, 0, 4)},
		{type = &"board", id = &"brko"},
		{type = &"wait", seconds = 99.0},
	]})
	var actors: MissionActors = main.missions.actors()
	var car: Car = actors.car(&"car")
	await wait_physics_frames(30)
	main.player.global_position = car.door_point(Car.LEFT)
	main.seat.use()
	await wait_physics_frames(10)
	assert_eq(main.seat.car, car)
	assert_eq(main.missions.step_index, 3, "boarded")
	assert_not_null(car.seated(Car.RIGHT), "Brko sits beside the driver")
	assert_false(actors.person(&"brko").is_inside_tree())
	assert_true(actors.try_leave(&"brko"), "a standing car lets him out")
	assert_true(actors.person(&"brko").is_inside_tree())
	assert_null(car.seated(Car.RIGHT))
	# His seated body is only queued for freeing; let it go before the test ends.
	await wait_physics_frames(1)


func test_a_protected_character_dying_fails_the_mission() -> void:
	var main: Node = await _boot()
	var p: Vector3 = main.player.global_position
	watch_signals(main.missions)
	main.missions.start({id = &"t", title = "T", start = Vector3.ZERO, steps = [
		{type = &"spawn", id = &"lenka", who = &"lenka", at = p + Vector3(3, 0, 0)},
		{type = &"protect", id = &"lenka"},
		{type = &"wait", seconds = 99.0},
	]})
	main.missions.actors().person(&"lenka").take_damage(500.0, null)
	await wait_physics_frames(2)
	assert_signal_emitted_with_parameters(main.missions, "failed", [&"t", "Lenka je po smrti."])


func test_a_followed_car_drives_to_its_goal() -> void:
	var main: Node = await _boot()
	main.missions.start({id = &"t", title = "T", start = Vector3.ZERO, steps = [
		{type = &"spawn_car", id = &"lead", kind = &"hranatka", at = Vector3(100, 0, 20), yaw = -PI / 2.0},
		{type = &"drive", id = &"lead", to = Vector3(300, 0, 20), who = &"mares"},
		{type = &"follow", id = &"lead", text = "Sleduj ho."},
		{type = &"wait", seconds = 99.0},
	]})
	var car: Car = main.missions.actors().car(&"lead")
	assert_not_null(car.seated(Car.LEFT), "Mareš at the wheel")
	var start := car.global_position
	for i in 60 * 40:
		main.player.global_position = car.global_position + Vector3(0, 0.2, 12)
		await wait_physics_frames(1)
		if main.missions.step_index == 3:
			break
	assert_eq(main.missions.step_index, 3, "it got there, and the player kept up")
	assert_gt(car.global_position.distance_to(start), 150.0)


func test_losing_the_car_fails_and_a_fleeing_car_can_be_caught() -> void:
	var main: Node = await _boot()
	watch_signals(main.missions)
	main.missions.start({id = &"lost", title = "T", start = Vector3.ZERO, steps = [
		{type = &"spawn_car", id = &"lead", kind = &"hranatka", at = Vector3(100, 0, 20), yaw = -PI / 2.0},
		{type = &"drive", id = &"lead", to = Vector3(300, 0, 20)},
		{type = &"follow", id = &"lead"},
	]})
	main.player.global_position = Vector3(200, 0.2, 300)
	await wait_seconds(MissionStep.FOLLOW_LOST_S + 0.5)
	assert_signal_emitted_with_parameters(main.missions, "failed", [&"lost", "Ztratil jsi ho z očí."])
	main.missions.start({id = &"chase", title = "T", start = Vector3.ZERO, steps = [
		{type = &"spawn_car", id = &"limo", kind = &"lidovka", at = Vector3(380, 0, 100), yaw = 0.0},
		{type = &"flee", id = &"limo", who = &"bures"},
		{type = &"stop_car", id = &"limo"},
		{type = &"wait", seconds = 99.0},
	]})
	var limo: Car = main.missions.actors().car(&"limo")
	main.player.global_position = limo.global_position + Vector3(0, 0.2, 15)
	await wait_seconds(3.0)
	assert_gt(limo.global_position.distance_to(Vector3(380, 0, 100)), 10.0, "it runs")
	assert_eq(main.missions.step_index, 2)
	limo.damage.wreck()
	await wait_physics_frames(3)
	assert_eq(main.missions.step_index, 3, "a wreck is caught")


func test_e_by_a_car_talks_to_the_person_waiting_there() -> void:
	var main: Node = await _boot()
	var spot: Vector3 = main.player.global_position + Vector3(8, 0, 0)
	main.missions.start({id = &"t", title = "T", start = Vector3.ZERO, steps = [
		{type = &"spawn_car", id = &"car", kind = &"hranatka", at = spot},
		{type = &"spawn", id = &"sustr", who = &"sustr", at = spot + Vector3(2.6, 0, 0)},
		{type = &"meet", id = &"sustr"},
		{type = &"wait", seconds = 99.0},
	]})
	await wait_physics_frames(30)
	main.player.global_position = spot + Vector3(2.6, 0.2, 1.2)
	await wait_physics_frames(2)
	Input.action_press("use")
	await wait_physics_frames(1)
	Input.action_release("use")
	await wait_physics_frames(3)
	assert_null(main.seat.car, "did not take the car")
	assert_eq(main.missions.step_index, 3, "talked to Šustr")
