extends "res://tests/support/story_test.gd"
## Act I and the Družba chapters of Act II, played through.


func test_last_shift_plays_through() -> void:
	var main: Node = await _boot()
	var m: Dictionary = main.campaign.next_mission()
	assert_eq(m.id, &"last_shift")
	main.player.global_position = m.start + Vector3.UP * 0.2
	await wait_physics_frames(3)
	assert_true(main.missions.is_running(), "the start beacon starts it")
	await _finish_talk(main)
	var actors: MissionActors = main.missions.actors()
	var car: Car = actors.car(&"pavel_car")
	main.player.global_position = car.door_point(Car.LEFT)
	main.seat.use()
	await wait_physics_frames(5)
	assert_eq(main.seat.car, car)
	await _drive_to(main, main.missions.current_step().at)
	await _finish_talk(main)
	assert_eq(main.missions.current_step().type, &"defeat")
	for id: StringName in [&"thug", &"thug2"]:
		actors.person(id).take_damage(60.0, main.player)
	await wait_physics_frames(3)
	await _finish_talk(main)
	assert_true(main.missions.current_step().type in [&"enter_car", &"board"], "back to the car")
	await wait_physics_frames(3)
	var brko := actors.person(&"brko")
	if main.seat.car == null:
		main.player.global_position = car.door_point(Car.LEFT)
		main.seat.use()
		await wait_physics_frames(5)
	car.global_position = brko.global_position + Vector3(4, 0.5, 0)
	car.linear_velocity = Vector3.ZERO
	await wait_physics_frames(30)
	assert_true(actors.is_aboard(&"brko"), "Brko gets in")
	await _drive_to(main, main.missions.current_step().at)
	await wait_physics_frames(10)
	await _finish_talk(main)
	assert_false(main.missions.is_running())
	assert_eq(main.campaign.progress, 1, "mission 1 done")
	assert_eq(SaveGame.read(PATH).get("story"), 1.0, "won missions are saved at once")


func test_collector_plays_through() -> void:
	var main: Node = await _boot()
	main.campaign.set_progress(1)
	var m: Dictionary = main.campaign.next_mission()
	assert_eq(m.id, &"collector")
	var money: int = main.wallet.money
	main.player.global_position = m.start + Vector3.UP * 0.2
	await wait_physics_frames(3)
	await _finish_talk(main)
	assert_true(main.arsenal.owned().has(&"bat"), "Brko hands over the bat")
	await _meet(main, &"trafikant")
	await _finish_talk(main)
	await _meet(main, &"vedouci")
	await _finish_talk(main)
	main.player.global_position = main.missions.current_step().at + Vector3.UP * 0.2
	await wait_physics_frames(3)
	await _finish_talk(main)
	assert_eq(main.missions.current_step().type, &"defeat")
	for id: StringName in [&"hernik", &"vyhazovac"]:
		main.missions.actors().person(id).take_damage(60.0, main.player)
	await wait_physics_frames(3)
	await _finish_talk(main)
	assert_eq(main.wanted.stars, 1, "someone called the police")
	main.wanted.clear()
	await wait_physics_frames(3)
	await _meet(main, &"brko")
	await _finish_talk(main)
	assert_false(main.missions.is_running())
	assert_eq(main.campaign.progress, 2)
	assert_eq(main.wallet.money, money + 2000, "Pavel's share")


func test_foreign_order_plays_through() -> void:
	var main: Node = await _boot()
	main.campaign.set_progress(2)
	var m: Dictionary = main.campaign.next_mission()
	assert_eq(m.id, &"foreign_order")
	var money: int = main.wallet.money
	main.player.global_position = m.start + Vector3.UP * 0.2
	await wait_physics_frames(3)
	assert_almost_eq(main.clock.minutes, 23 * 60 + 30.0, 2.0, "it starts at midnight")
	await _finish_talk(main)
	await _take_car(main, &"hranatka")
	await _park_and_leave(main)
	await _take_car(main, &"dvoutaktka")
	await _park_and_leave(main)
	await _take_car(main, &"lidovka")
	await wait_physics_frames(2)
	assert_eq(main.wanted.stars, 1, "the patrol saw the last one")
	main.wanted.clear()
	await wait_physics_frames(3)
	await _park_and_leave(main)
	await _finish_talk(main)
	assert_false(main.missions.is_running())
	assert_eq(main.campaign.progress, 3)
	assert_eq(main.wallet.money, money + 3000)


func test_kettle_plays_through_and_its_gunmen_shoot_back() -> void:
	var main: Node = await _boot()
	main.campaign.set_progress(3)
	var m: Dictionary = main.campaign.next_mission()
	assert_eq(m.id, &"kettle")
	main.player.global_position = m.start + Vector3.UP * 0.2
	await wait_physics_frames(3)
	await _finish_talk(main)
	assert_true(main.arsenal.owned().has(&"pistol"), "Brko hands over the pistol")
	while main.missions.current_step().get("type") != &"defeat":
		await _finish_talk(main)
		await wait_physics_frames(5)
	var actors: MissionActors = main.missions.actors()
	assert_true(actors.person(&"b1").is_armed())
	var hp: float = main.player.health.hp
	await wait_seconds(6.0)
	assert_lt(main.player.health.hp, hp, "they shoot at Pavel")
	for id: StringName in [&"b1", &"b2", &"b3"]:
		actors.person(id).take_damage(500.0, main.player)
	await wait_physics_frames(3)
	main.wanted.clear()
	await wait_physics_frames(3)
	await _meet(main, &"lenka")
	await _finish_talk(main)
	assert_false(main.missions.is_running())
	assert_eq(main.campaign.progress, 4, "Act I done")


func test_stocktaking_plays_through() -> void:
	var main: Node = await _herna_burning()
	await _meet(main, &"uklizecka")
	await _finish_talk(main)
	main.wanted.clear()
	await wait_physics_frames(3)
	await _meet(main, &"brko")
	await _finish_talk(main)
	assert_false(main.missions.is_running())
	assert_eq(main.campaign.progress, 5)
	assert_eq(main.campaign.choices.get(&"cleaner"), &"saved")


func test_stocktaking_goes_on_if_the_cleaner_is_left() -> void:
	var main: Node = await _herna_burning()
	await wait_seconds(26.0)
	assert_true(main.missions.is_running(), "leaving her is a choice, not a failure")
	await _finish_talk(main)
	main.wanted.clear()
	await wait_physics_frames(3)
	await _meet(main, &"brko")
	await _finish_talk(main)
	assert_eq(main.campaign.progress, 5)
	assert_eq(main.campaign.choices.get(&"cleaner"), &"left")


## Plays Inventura up to the cleaner calling out of the fire.
func _herna_burning() -> Node:
	var main: Node = await _boot()
	main.campaign.set_progress(4)
	var m: Dictionary = main.campaign.next_mission()
	assert_eq(m.id, &"stocktaking")
	main.player.global_position = m.start + Vector3.UP * 0.2
	await wait_physics_frames(3)
	await _finish_talk(main)
	main.player.global_position = main.missions.current_step().at + Vector3.UP * 0.2
	await wait_physics_frames(3)
	var spot: Vector3 = main.missions.current_step().at
	main.player.global_position = spot + Vector3.UP * 0.2
	await wait_physics_frames(2)
	Input.action_press("use")
	await wait_physics_frames(1)
	Input.action_release("use")
	await wait_physics_frames(3)
	assert_not_null(main.find_child("Fire", true, false), "the herna burns")
	await wait_seconds(2.0)
	await _finish_talk(main)
	assert_eq(main.missions.current_step().type, &"meet", "the cleaner must be got out")
	assert_gt(main.hud.countdown_text().length(), 0, "against the clock")
	return main


func test_coupon_book_plays_through() -> void:
	var main: Node = await _boot()
	main.campaign.set_progress(5)
	var m: Dictionary = main.campaign.next_mission()
	assert_eq(m.id, &"coupon_book")
	main.player.global_position = m.start + Vector3.UP * 0.2
	await wait_physics_frames(3)
	await _finish_talk(main)
	await _meet(main, &"sustr")
	await _finish_talk(main)
	# Skipping the last line with E by the car may already have put Pavel in it.
	if main.seat.car == null:
		await _take_car(main, &"hranatka")
	var actors: MissionActors = main.missions.actors()
	await _ride(main, &"sustr")
	await _finish_talk(main)
	for id: StringName in [&"rvac", &"rvac2"]:
		actors.person(id).take_damage(60.0, main.player)
	await wait_physics_frames(3)
	await _ride(main, &"sustr")
	await _finish_talk(main)
	for id: StringName in [&"strelec", &"rvac3"]:
		actors.person(id).take_damage(500.0, main.player)
	await wait_physics_frames(3)
	await _ride(main, &"sustr")
	await _finish_talk(main)
	assert_false(main.missions.is_running())
	assert_eq(main.campaign.progress, 6)
