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
