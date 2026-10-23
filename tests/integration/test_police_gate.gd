extends GutTest

const MAIN := preload("res://scenes/main.tscn")
const SPOTS: Array[Vector3] = [
	Vector3(62, 0.2, 250), Vector3(300, 0.2, 150), Vector3(240, 0.2, 330),
	Vector3(120, 0.2, 45), Vector3(210, 0.2, 120),
]


func _boot() -> Node:
	var main := MAIN.instantiate()
	add_child_autofree(main)
	await wait_seconds(1.0)
	return main


func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _nearest_police(main: Node) -> float:
	var best := INF
	for unit: Dictionary in main.police.units:
		if unit.leaving:
			continue
		best = minf(best, _flat(unit.car.global_position).distance_to(_flat(main.player.global_position)))
		for o: Officer in unit.officers:
			if is_instance_valid(o) and o.visible:
				best = minf(best, _flat(o.global_position).distance_to(_flat(main.player.global_position)))
	return best


func test_police_reach_player_anywhere() -> void:
	var main: Node = await _boot()
	for spot in SPOTS:
		main.wanted.clear()
		# Let any arrest from the last spot finish its trip home before moving on.
		await wait_seconds(Main.RESPAWN_DELAY + 0.5)
		main.player.teleport(spot)
		await wait_seconds(1.0)
		main.wanted.report(Wanted.Crime.GUNFIRE)
		var took := INF
		for half in 120:
			await wait_seconds(0.5)
			if _nearest_police(main) < 15.0:
				took = half * 0.5
				break
		assert_lt(took, 60.0, "police reached the player at %s" % spot)


func test_hiding_clears_a_star() -> void:
	var main: Node = await _boot()
	main.player.teleport(Vector3(62, 0.2, 250))
	main.wanted.report(Wanted.Crime.MURDER)
	await wait_seconds(1.0)
	# Hold the units where they spawned, 80 m or more away and out of sight.
	for unit: Dictionary in main.police.units:
		unit.driver.set_physics_process(false)
		unit.car.set_controls(0, 0, 0, true)
	await wait_seconds(Wanted.DECAY_S + 2.0)
	assert_eq(main.wanted.stars, 1, "thirty seconds unseen took a star")
