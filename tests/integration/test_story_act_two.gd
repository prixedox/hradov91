extends "res://tests/support/story_test.gd"
## Act II's town chapters, played through in the city.


func _start(main: Node, id: StringName) -> Dictionary:
	for i in main.campaign.missions.size():
		if main.campaign.missions[i].id == id:
			main.campaign.set_progress(i)
	var m: Dictionary = main.campaign.next_mission()
	assert_eq(m.id, id)
	main.player.global_position = m.start + Vector3.UP * 0.2
	await wait_physics_frames(3)
	assert_true(main.missions.is_running(), "%s starts at its beacon" % id)
	return m


func _done(main: Node, id: StringName) -> void:
	assert_false(main.missions.is_running(), "%s is over" % id)
	assert_eq(main.campaign.missions[main.campaign.progress - 1].id, id, "%s counted as won" % id)


func _defeat(main: Node, ids: Array) -> void:
	for id: StringName in ids:
		main.missions.actors().person(id).take_damage(500.0, main.player)
	await wait_physics_frames(3)


func test_money_changer_plays_through() -> void:
	var main: Node = await _boot()
	await _start(main, &"money_changer")
	await _finish_talk(main)
	assert_gt(main.hud.countdown_text().length(), 0, "the bank is about to shut")
	await _take_car(main, &"lidovka")
	await _drive_to(main, main.missions.current_step().at)
	await _finish_talk(main)
	await _defeat(main, [&"lupic", &"lupic2"])
	if main.seat.car:
		await wait_physics_frames(60)
		main.seat.use()
		await wait_physics_frames(5)
	await _meet(main, &"reditel")
	await _finish_talk(main)
	_done(main, &"money_changer")


func test_the_captain_lets_the_witness_go() -> void:
	var main: Node = await _captain_at_the_choice()
	var money: int = main.wallet.money
	await _meet(main, &"svedek")
	await _finish_talk(main)
	_done(main, &"the_captain")
	assert_eq(main.campaign.choices.get(&"witness"), &"spared")
	assert_eq(main.wallet.money, money - 2000, "the witness got his train fare")


func test_the_captain_can_do_what_mares_wants() -> void:
	var main: Node = await _captain_at_the_choice()
	var money: int = main.wallet.money
	main.missions.actors().person(&"svedek").take_damage(500.0, main.player)
	await wait_physics_frames(3)
	await _finish_talk(main)
	_done(main, &"the_captain")
	assert_eq(main.campaign.choices.get(&"witness"), &"killed")
	assert_eq(main.wallet.money, money, "no fare paid")


## Plays the captain up to the witness standing at the works, waiting on Pavel's choice.
func _captain_at_the_choice() -> Node:
	var main: Node = await _boot()
	await _start(main, &"the_captain")
	await _finish_talk(main)
	var actors: MissionActors = main.missions.actors()
	await _take_car(main, &"lidovka")
	var lead: Car = actors.car(&"mares_car")
	for i in 60 * 120:
		if main.missions.current_step().type != &"follow":
			break
		main.seat.car.global_position = lead.global_position + lead.global_basis.z * 14.0 + Vector3.UP * 0.5
		main.seat.car.linear_velocity = Vector3.ZERO
		await wait_physics_frames(1)
	assert_ne(main.missions.current_step().type, &"follow", "Mareš got to the rail yard")
	await _finish_talk(main)
	await _ride(main, &"svedek")
	await _finish_talk(main)
	assert_eq(main.missions.current_step().type, &"either", "Pavel decides what happens to him")
	await wait_physics_frames(60)
	main.seat.use()
	await wait_physics_frames(5)
	assert_null(main.seat.car, "out of the car to face him")
	main.wallet.money = 5000
	return main


func test_spa_brigade_plays_through() -> void:
	var main: Node = await _boot()
	await _start(main, &"spa_brigade")
	await _finish_talk(main)
	assert_true(main.arsenal.owned().has(&"vosa"), "Brko hands over the Vosa")
	main.player.global_position = main.missions.current_step().at + Vector3.UP * 0.2
	await wait_physics_frames(3)
	await _defeat(main, [&"b1", &"b2", &"b3"])
	await _finish_talk(main)
	main.missions.actors().car(&"doktor_car").damage.wreck()
	await wait_physics_frames(3)
	await _finish_talk(main)
	main.wanted.clear()
	await wait_physics_frames(3)
	_done(main, &"spa_brigade")


func test_wedding_plays_through() -> void:
	var main: Node = await _boot()
	await _start(main, &"wedding")
	await _finish_talk(main)
	assert_eq(main.wanted.stars, 2, "Brko hit a policeman")
	await _take_car(main, &"lidovka")
	await wait_physics_frames(3)
	if main.missions.current_step().type == &"board":
		var brko: Pedestrian = main.missions.actors().person(&"brko")
		main.seat.car.global_position = brko.global_position + Vector3(4, 0.5, 0)
		main.seat.car.linear_velocity = Vector3.ZERO
		await wait_physics_frames(60)
	assert_true(main.missions.actors().is_aboard(&"brko"))
	main.wanted.clear()
	await wait_physics_frames(3)
	await _drive_to(main, main.missions.current_step().at)
	await wait_physics_frames(60)
	await _finish_talk(main)
	_done(main, &"wedding")
