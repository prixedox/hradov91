extends GutTest
## Plays the story missions through with teleports, the way a player would, to prove
## every step can be reached and finished.

const MAIN := preload("res://scenes/main.tscn")
const PATH := "user://test_story.json"


func _boot() -> Node:
	var main := MAIN.instantiate()
	main.save_path = PATH
	add_child_autofree(main)
	await wait_seconds(1.0)
	return main


func after_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


## Skips talk steps by ending their cutscene; returns when the step index moves on.
func _finish_talk(main: Node) -> void:
	var cut: Cutscene = main.get_node("UI/Cutscene") if main.has_node("UI/Cutscene") else main.find_child("Cutscene", true, false)
	while main.missions.current_step().get("type") == &"talk":
		Input.action_press("use")
		await wait_physics_frames(1)
		Input.action_release("use")
		await wait_physics_frames(1)
	assert_false(cut.is_playing())


func _drive_to(main: Node, at: Vector3) -> void:
	var car: Car = main.seat.car
	car.global_position = at + Vector3.UP * 0.5
	car.linear_velocity = Vector3.ZERO
	await wait_physics_frames(20)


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


## Walks up to `id` and presses E.
func _meet(main: Node, id: StringName) -> void:
	var p: Pedestrian = main.missions.actors().person(id)
	main.player.global_position = p.global_position + Vector3(0, 0.2, 1.2)
	await wait_physics_frames(2)
	Input.action_press("use")
	await wait_physics_frames(1)
	Input.action_release("use")
	await wait_physics_frames(2)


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


## Gets into the car of `kind` nearest the current step's beacon.
func _take_car(main: Node, kind: StringName) -> void:
	var at: Vector3 = main.missions.current_step().at
	var best: Car = null
	for c: Car in main.find_children("*", "Car", true, false):
		if c.kind == kind and (best == null or c.global_position.distance_to(at) < best.global_position.distance_to(at)):
			best = c
	main.player.global_position = best.door_point(Car.LEFT)
	main.seat.use()
	await wait_physics_frames(5)
	assert_eq(main.seat.car, best, "in the %s" % kind)


func _park_and_leave(main: Node) -> void:
	await _drive_to(main, main.missions.current_step().at)
	# A teleported car bounces on its springs a while; nobody gets out of a moving car.
	await wait_physics_frames(60)
	main.seat.use()
	await wait_physics_frames(5)
	assert_null(main.seat.car, "out of the car")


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
	await _meet(main, &"uklizecka")
	await _finish_talk(main)
	main.wanted.clear()
	await wait_physics_frames(3)
	await _meet(main, &"brko")
	await _finish_talk(main)
	assert_false(main.missions.is_running())
	assert_eq(main.campaign.progress, 5)


## Gets in the car, picks `id` up, drives to the step's goal and lets them out.
func _ride(main: Node, id: StringName) -> void:
	if not main.missions.actors().is_aboard(id):
		var p: Pedestrian = main.missions.actors().person(id)
		var car: Car = main.seat.car
		car.global_position = p.global_position + Vector3(4, 0.5, 0)
		car.linear_velocity = Vector3.ZERO
		await wait_physics_frames(60)
	assert_true(main.missions.actors().is_aboard(id), "%s aboard" % id)
	await _drive_to(main, main.missions.current_step().at)
	await wait_physics_frames(60)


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
