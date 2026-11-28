extends "res://tests/support/story_test.gd"
## M opens the whole map; a click there sets a waypoint the radar shows, cleared on arrival.


func after_each() -> void:
	get_tree().paused = false


func test_m_opens_the_map_and_pauses() -> void:
	var main: Node = await _boot()
	var press := InputEventAction.new()
	press.action = "map"
	press.pressed = true
	Input.parse_input_event(press)
	await wait_physics_frames(2)
	assert_true(main.world_map.is_open())
	assert_true(get_tree().paused)
	main.world_map.close()
	assert_false(get_tree().paused)


func test_a_click_sets_a_waypoint_on_the_radar_and_arriving_clears_it() -> void:
	var main: Node = await _boot()
	var map: WorldMap = main.world_map
	map.open()
	var target := Vector2(main.layout.spawn.x + 150.0, main.layout.spawn.z)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = WorldMap.world_to_screen(target, main.layout.size, map.size)
	map._gui_input(click)
	assert_not_null(map.waypoint)
	assert_almost_eq(Vector2(map.waypoint.x, map.waypoint.z).distance_to(target), 0.0, 0.5)
	assert_eq(main.minimap.waypoint.call(), map.waypoint, "the radar shows it")
	map.close()
	main.player.global_position = map.waypoint + Vector3.UP
	await wait_physics_frames(2)
	assert_null(map.waypoint, "reached, so cleared")


func test_screen_and_world_round_trip() -> void:
	var world := Vector2(1200, 400)
	var screen := Vector2(1600, 900)
	for xz: Vector2 in [Vector2.ZERO, Vector2(600, 200), world]:
		var back := WorldMap.screen_to_world(WorldMap.world_to_screen(xz, world, screen), world, screen)
		assert_almost_eq(back.distance_to(xz), 0.0, 0.01)
	var centre := WorldMap.world_to_screen(world / 2.0, world, screen)
	assert_almost_eq(centre.distance_to(screen / 2.0), 0.0, 0.01, "the map is centred")
