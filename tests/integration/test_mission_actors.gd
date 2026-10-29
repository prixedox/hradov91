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
