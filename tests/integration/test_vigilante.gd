extends "res://tests/support/story_test.gd"
## Chasing car thieves in a stolen patrol car.


func _patrol_car(main: Node) -> Car:
	var hq: Vector3 = main.layout.places[&"police_hq"].pos
	for c in main.world.get_node("Cars").get_children():
		if c is Car and c.has_meta("police") and Vector2(c.global_position.x - hq.x, c.global_position.z - Hradov.AVENUE_Z).length() < 20.0:
			return c
	return null


func test_a_patrol_car_waits_and_the_radio_sends_thieves_once_the_police_lose_you() -> void:
	var main: Node = await _boot()
	var progress: int = main.campaign.progress
	var car := _patrol_car(main)
	assert_not_null(car, "a patrol car is parked outside the police station")
	main.player.global_position = car.door_point(Car.LEFT)
	main.seat.use()
	await wait_physics_frames(5)
	assert_eq(main.seat.car, car)
	assert_gt(main.wanted.stars, 0, "taking a police car is a crime")
	await wait_seconds(VigilanteJobs.CALL_DELAY_S + 0.5)
	assert_false(main.missions.is_running(), "no calls while the police are after you")
	main.wanted.clear()
	await wait_seconds(VigilanteJobs.CALL_DELAY_S + 0.5)
	assert_true(main.missions.is_running(), "the radio sends a thief")
	assert_eq(main.missions.mission.id, VigilanteJobs.ID)
	var thief: Car = main.missions.actors().car(&"thief")
	var d := Vector2(thief.global_position.x - car.global_position.x, thief.global_position.z - car.global_position.z).length()
	assert_between(d, VigilanteJobs.SPAWN_RANGE.x - 5.0, VigilanteJobs.SPAWN_RANGE.y + 5.0, "the thief starts a fair way off")
	var money: int = main.wallet.money
	thief.damage.wreck()
	await wait_physics_frames(3)
	assert_eq(main.wallet.money, money + VigilanteJobs.PAY_PER_LEVEL, "the first catch pays")
	assert_eq(main.vigilante.level, 1)
	assert_eq(main.campaign.progress, progress, "chases are not chapters")
	await wait_seconds(VigilanteJobs.CALL_DELAY_S + 0.5)
	assert_true(main.missions.is_running(), "the next call follows while Pavel keeps the wheel")
	main.missions.fail("test")
	await wait_physics_frames(2)
	assert_eq(main.vigilante.level, 0, "a miss starts the run again")


func test_the_parked_patrol_car_is_clear_of_every_story_car() -> void:
	var main: Node = await _boot()
	var car := _patrol_car(main)
	for m: Dictionary in main.campaign.missions:
		for step: Dictionary in m.steps:
			if step.type == &"spawn_car":
				var gap := Vector2(car.global_position.x - step.at.x, car.global_position.z - step.at.z).length()
				assert_gt(gap, 6.0, "%s's %s parks clear of the patrol car" % [m.id, step.id])
