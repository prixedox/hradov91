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
