extends "res://tests/support/story_test.gd"
## Act III played through in the city.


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


func _press_at(main: Node, at: Vector3) -> void:
	main.player.global_position = at + Vector3.UP * 0.2
	await wait_physics_frames(2)
	Input.action_press("use")
	await wait_physics_frames(1)
	Input.action_release("use")
	await wait_physics_frames(2)


func test_prosperita_sneaks_through_unseen() -> void:
	var main: Node = await _boot()
	await _start(main, &"prosperita")
	await _finish_talk(main)
	var guard: Pedestrian = main.missions.actors().person(&"hlidac")
	var posted := guard.global_position
	await wait_seconds(2.0)
	assert_gt(guard.global_position.distance_to(posted), 1.0, "the watchman walks his beat")
	# Wait for the watchman to walk his beat away from the boot before going in.
	var boot: Vector3 = main.missions.current_step().at
	for i in 60 * 20:
		if guard.global_position.distance_to(boot) > MissionStep.SIGHT_REACH + 4.0:
			break
		await wait_physics_frames(1)
	await _press_at(main, boot)
	await _finish_talk(main)
	main.player.global_position = main.missions.current_step().at + Vector3.UP * 0.2
	await wait_physics_frames(3)
	await _finish_talk(main)
	assert_false(main.missions.is_running())
	assert_eq(main.campaign.missions[main.campaign.progress - 1].id, &"prosperita")


func test_being_seen_by_the_watchman_fails() -> void:
	var main: Node = await _boot()
	watch_signals(main.missions)
	await _start(main, &"prosperita")
	await _finish_talk(main)
	var guard: Pedestrian = main.missions.actors().person(&"hlidac")
	for i in 60 * 10:
		# Six metres ahead of where he is walking: square in his sight.
		var ahead := guard.velocity * Vector3(1, 0, 1)
		main.player.global_position = guard.global_position + (ahead.normalized() if ahead.length() > 0.1 else Vector3.FORWARD) * 6.0 + Vector3.UP * 0.2
		await wait_physics_frames(1)
		if not main.missions.is_running():
			break
	assert_signal_emitted_with_parameters(main.missions, "failed", [&"prosperita", "Viděli tě."])


func test_the_settling_tank_stands_on_open_ground() -> void:
	var main: Node = await _boot()
	var at := ActThree.tank_at(main.layout)
	var h := SetPieces.TANK_SIZE / 2.0 + Vector3(2, 0, 2)
	for corner: Vector2 in [Vector2(-h.x, -h.z), Vector2(h.x, -h.z), Vector2(-h.x, h.z), Vector2(h.x, h.z), Vector2.ZERO]:
		assert_true(main.layout.is_walkable(Vector2(at.x, at.z) + corner), "tank ground %s is open" % corner)


func test_wolf_hollow_plays_through() -> void:
	var main: Node = await _boot()
	await _start(main, &"wolf_hollow")
	await _finish_talk(main)
	assert_not_null(main.find_child("SludgeTank", true, false))
	await _take_car(main, &"lidovka")
	var van: Car = main.missions.actors().car(&"van")
	for i in 60 * 150:
		if main.missions.current_step().type != &"follow":
			break
		main.seat.car.global_position = van.global_position + van.global_basis.z * 20.0 + Vector3.UP * 0.5
		main.seat.car.linear_velocity = Vector3.ZERO
		await wait_physics_frames(1)
	assert_ne(main.missions.current_step().type, &"follow", "the van reached the tank")
	await _finish_talk(main)
	for id: StringName in [&"exfizl", &"bratr", &"bratr2"]:
		main.missions.actors().person(id).take_damage(500.0, main.player)
	await wait_physics_frames(3)
	if main.seat.car:
		await wait_physics_frames(60)
		main.seat.use()
		await wait_physics_frames(5)
	await _press_at(main, main.missions.current_step().at)
	await _finish_talk(main)
	main.wanted.clear()
	await wait_physics_frames(3)
	assert_false(main.missions.is_running())
	assert_eq(main.campaign.missions[main.campaign.progress - 1].id, &"wolf_hollow")
	assert_null(main.find_child("SludgeTank", true, false), "the tank goes with the mission")


func test_the_old_man_plays_through() -> void:
	var main: Node = await _boot()
	await _start(main, &"the_old_man")
	await _finish_talk(main)
	main.player.global_position = main.missions.current_step().at + Vector3.UP * 0.2
	await wait_physics_frames(3)
	await _finish_talk(main)
	for id: StringName in [&"b1", &"b2", &"b3"]:
		main.missions.actors().person(id).take_damage(500.0, main.player)
	await wait_physics_frames(3)
	assert_eq(main.missions.current_step().type, &"stop_car", "Šustr runs")
	main.missions.actors().car(&"sustr_car").damage.wreck()
	await wait_physics_frames(3)
	await _finish_talk(main)
	main.wanted.clear()
	await wait_physics_frames(3)
	assert_false(main.missions.is_running())
	assert_eq(main.campaign.missions[main.campaign.progress - 1].id, &"the_old_man")


func test_the_witness_plays_through() -> void:
	var main: Node = await _boot()
	await _start(main, &"the_witness")
	await _finish_talk(main)
	await _take_car(main, &"lidovka")
	await _drive_to(main, main.missions.current_step().at)
	await _finish_talk(main)
	for id: StringName in [&"v1", &"v2", &"v3"]:
		main.missions.actors().person(id).take_damage(500.0, main.player)
	await wait_physics_frames(3)
	await _ride(main, &"marie")
	await _finish_talk(main)
	assert_false(main.missions.is_running())
	assert_eq(main.campaign.missions[main.campaign.progress - 1].id, &"the_witness")


func test_the_buffet_ends_the_story() -> void:
	var main: Node = await _boot()
	main.campaign.choices = {&"cleaner": &"left", &"witness": &"spared"}
	await _start(main, &"the_buffet")
	var said := await _skip_lines(main)
	assert_true(said.any(func(t: String) -> bool: return t.contains("svědčila")), "the cleaner left in the fire is remembered")
	assert_true(said.any(func(t: String) -> bool: return t.contains("Vídně")), "so is the witness let go")
	assert_false(said.any(func(t: String) -> bool: return t.contains("Vánoce") or t.contains("ocelárnou")), "and not the choices not made")
	main.player.global_position = main.missions.current_step().at + Vector3.UP * 0.2
	await wait_physics_frames(3)
	await _finish_talk(main)
	await wait_seconds(3.5)
	assert_false(main.missions.is_running())
	assert_true(main.campaign.is_finished(), "the whole story is told")
	assert_string_contains(main.get_node("UI/Cutscene").announcement() if main.has_node("UI/Cutscene") else main.find_child("Cutscene", true, false).announcement(), "KONEC")
	var cut: Cutscene = main.find_child("Cutscene", true, false)
	await wait_seconds(Cutscene.ANNOUNCE_S + 1.0)
	assert_eq(cut.announcement(), Campaign.CREDITS[0], "the closing cards follow the end")


## Skips the running talk line by line; returns the text of every line said.
func _skip_lines(main: Node) -> Array[String]:
	var cut: Cutscene = main.find_child("Cutscene", true, false)
	var said: Array[String] = []
	while main.missions.current_step().get("type") == &"talk":
		var line := cut.current_line()
		if not line.is_empty() and (said.is_empty() or said[-1] != line[1]):
			said.append(line[1])
		Input.action_press("use")
		await wait_physics_frames(1)
		Input.action_release("use")
		await wait_physics_frames(1)
	return said
