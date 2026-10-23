extends GutTest

const MAIN := preload("res://scenes/main.tscn")


func after_each() -> void:
	get_tree().paused = false
	Input.action_release("aim")


func _boot() -> Node:
	var main := MAIN.instantiate()
	add_child_autofree(main)
	await wait_seconds(1.0)
	return main


func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func test_die_on_foot_respawns_home() -> void:
	var main: Node = await _boot()
	main.player.global_position = Vector3(300, 0.2, 300)
	await wait_physics_frames(5)
	main.player.take_damage(500.0, null)
	await wait_seconds(Main.RESPAWN_DELAY + 0.5)
	assert_lt(_flat(main.player.global_position).distance_to(_flat(main.layout.spawn)), 0.5)
	assert_eq(main.player.health.hp, 100.0)


func test_die_while_driving_respawns_on_foot() -> void:
	var main: Node = await _boot()
	var car: Car = main.get_node("World/Cars").get_child(0)
	main.player.global_position = car.door_point(Car.LEFT) + Vector3.UP * 0.1
	await wait_physics_frames(5)
	main.seat.use()
	assert_same(main.seat.car, car)
	var car_at := car.global_position
	main.player.take_damage(500.0, null)
	await wait_seconds(Main.RESPAWN_DELAY + 0.5)
	assert_null(main.seat.car)
	assert_false(main.player.is_driving())
	assert_true(main.player.visible)
	assert_false(car.occupied)
	assert_almost_eq(main.camera.target_height, FollowCamera.TARGET_HEIGHT, 0.001)
	assert_lt(car_at.distance_to(car.global_position), 0.5, "the car stays where it was")
	assert_lt(_flat(main.player.global_position).distance_to(_flat(main.layout.spawn)), 0.5)


func test_respawn_clean_state() -> void:
	var main: Node = await _boot()
	main.arsenal.give(&"pistol", 24)
	main.arsenal.select(&"pistol")
	main.player.health.add_armour(50)
	Input.action_press("aim")
	await wait_physics_frames(5)
	main.player.take_damage(500.0, null)
	Input.action_release("aim")
	await wait_seconds(Main.RESPAWN_DELAY + 0.5)
	assert_eq(main.player.health.hp, 100.0)
	assert_eq(main.player.health.armour, 0.0)
	assert_eq(main.arsenal.owned(), [&"fists"] as Array[StringName])
	assert_eq(main.arsenal.current, &"fists")
	assert_false(main.arsenal.aiming)
	assert_eq(main.wallet.money, 400)


func test_money_never_negative() -> void:
	var main: Node = await _boot()
	main.wallet.money = 50
	main.player.take_damage(500.0, null)
	await wait_seconds(Main.RESPAWN_DELAY + 0.5)
	assert_eq(main.wallet.money, 0)


func test_dead_player_cannot_move() -> void:
	var main: Node = await _boot()
	main.player.take_damage(500.0, null)
	var at: Vector3 = main.player.global_position
	Input.action_press("move_forward")
	await wait_seconds(1.0)
	Input.action_release("move_forward")
	assert_lt(_flat(at).distance_to(_flat(main.player.global_position)), 0.1)
