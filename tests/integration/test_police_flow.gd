extends GutTest

const MAIN := preload("res://scenes/main.tscn")


func after_each() -> void:
	get_tree().paused = false


func _boot() -> Node:
	var main := MAIN.instantiate()
	add_child_autofree(main)
	await wait_seconds(1.0)
	return main


func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func test_busted_sends_home_poorer() -> void:
	var main: Node = await _boot()
	main.player.teleport(Vector3(300, 0.2, 300))
	main.arsenal.give(&"pistol", 12)
	main.wanted.report(Wanted.Crime.GUNFIRE)
	main.player.health.damage(30)
	main.police.busted.emit()
	await wait_seconds(Main.RESPAWN_DELAY + 0.5)
	assert_lt(_flat(main.player.global_position).distance_to(_flat(main.layout.spawn)), 0.5)
	assert_eq(main.wallet.money, 400)
	assert_eq(main.arsenal.owned(), [&"fists"] as Array[StringName])
	assert_eq(main.wanted.stars, 0)
	assert_almost_eq(main.player.health.hp, 70.0, 0.01, "an arrest does not heal")


func test_busted_clears_and_units_leave() -> void:
	var main: Node = await _boot()
	main.wanted.report(Wanted.Crime.MURDER)
	await wait_seconds(1.0)
	assert_eq(main.police.active_units(), 2)
	main.police.busted.emit()
	await wait_seconds(Main.RESPAWN_DELAY + 0.5)
	assert_eq(main.police.active_units(), 0)
	for unit: Dictionary in main.police.units:
		assert_true(unit.leaving)
		for o: Officer in unit.officers:
			if is_instance_valid(o):
				assert_ne(o.state, Officer.State.CHASE, "nobody chases the player home")


func test_death_clears_stars() -> void:
	var main: Node = await _boot()
	main.wanted.report(Wanted.Crime.MURDER)
	main.player.take_damage(500.0, null)
	await wait_seconds(Main.RESPAWN_DELAY + 0.5)
	assert_eq(main.wanted.stars, 0)


func test_pause_freezes_wanted() -> void:
	var main: Node = await _boot()
	main.player.teleport(Vector3(60, 0.2, 250))
	main.wanted.report(Wanted.Crime.GUNFIRE)
	main.pause_menu.open()
	await get_tree().create_timer(Wanted.DECAY_S + 5.0, true, true).timeout
	assert_eq(main.wanted.stars, 1, "no decay while paused")


func test_hud_shows_stars() -> void:
	var main: Node = await _boot()
	main.wanted.report(Wanted.Crime.MURDER)
	await wait_physics_frames(2)
	assert_string_contains(main.hud.status_text(), "★★")


func test_killed_during_busted_fade_still_respawns() -> void:
	var main: Node = await _boot()
	main.wanted.report(Wanted.Crime.GUNFIRE)
	main.police.busted.emit()
	await wait_seconds(1.0)
	main.player.take_damage(500.0, null)
	await wait_seconds(Main.RESPAWN_DELAY + 1.0)
	assert_false(main.player.health.is_dead())
	assert_eq(main.player.health.hp, 100.0)


func test_stealing_a_police_car() -> void:
	var main: Node = await _boot()
	main.player.teleport(Vector3(150, 0.2, 206))
	main.wanted.report(Wanted.Crime.GUNFIRE)
	var unit: Dictionary = {}
	for half in 120:
		await wait_seconds(0.5)
		unit = main.police.units[0]
		if unit.driver.arrived:
			break
	var car: Car = unit.car
	main.player.teleport(car.door_point(Car.LEFT) + Vector3.UP * 0.1)
	await wait_physics_frames(5)
	main.seat.use()
	assert_same(main.seat.car, car, "took the police car")
	await wait_physics_frames(2)
	assert_eq(main.wanted.stars, 2, "stealing a police car is a serious crime")
	assert_null(car.get_node_or_null("PoliceDriver"))
	assert_false(car.siren)
	assert_true(unit.leaving, "the unit is off duty without its car")
	main.seat.use()
	await wait_seconds(60.0)
	assert_true(is_instance_valid(car), "the abandoned police car stays in the world")


func test_traffic_ignores_a_parked_police_car() -> void:
	var main: Node = await _boot()
	var traffic: Car = main.population.traffic[0]
	await wait_seconds(2.0)
	var police := CarBuilder.build_police(9)
	main.get_node("World/Cars").add_child(police)
	police.global_position = traffic.global_position + traffic.global_basis.z * 12.0 + Vector3.UP * 0.3
	police.rotation.y = traffic.rotation.y
	police.siren = true
	await wait_seconds(4.0)
	assert_gt(traffic.linear_velocity.length(), 2.0, "a stationary siren does not stop traffic")
