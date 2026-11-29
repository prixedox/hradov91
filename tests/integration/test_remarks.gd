extends "res://tests/support/story_test.gd"
## Townspeople speak up when Pavel bumps them, aims at them or stands staring.


func _someone(main: Node) -> Pedestrian:
	for p: Pedestrian in main.population.pedestrians:
		if not p.tough and not p.hold:
			return p
	return null


func _said(p: Pedestrian) -> String:
	var label: Label3D = p.get_node_or_null("Remark")
	return label.text if label else ""


func test_staring_at_someone_gets_a_word_out_of_them() -> void:
	var main: Node = await _boot()
	var p := _someone(main)
	p.hold = true
	main.player.global_position = p.global_position + Vector3(1.5, 0.1, 0)
	await wait_seconds(Remarks.STARE_S + 0.5)
	assert_has(Remarks.LINES[Remarks.Cause.STARE], _said(p), "a line over their head")
	await wait_seconds(Remarks.SHOW_S)
	assert_eq(_said(p), "", "and it fades")


func test_aiming_a_gun_at_someone_makes_them_beg() -> void:
	var main: Node = await _boot()
	var p := _someone(main)
	p.hold = true
	main.player.global_position = p.global_position + Vector3(6, 0.1, 0)
	main.arsenal.give(&"pistol", 12)
	main.arsenal.select(&"pistol")
	Input.action_press("aim")
	for i in 20:
		var dir: Vector3 = (p.global_position + Vector3.UP * 1.2 - main.camera.camera.global_position).normalized()
		main.camera.yaw = atan2(-dir.x, -dir.z)
		main.camera.pitch = asin(dir.y)
		await wait_physics_frames(3)
	Input.action_release("aim")
	assert_has(Remarks.LINES[Remarks.Cause.GUN], _said(p))


func test_one_person_does_not_keep_talking() -> void:
	var main: Node = await _boot()
	var p := _someone(main)
	assert_true(main.remarks.speak(p, Remarks.Cause.BUMP))
	await wait_seconds(Remarks.TOWN_QUIET_S + 0.2)
	assert_false(main.remarks.speak(p, Remarks.Cause.BUMP), "quiet for a while after speaking")
	var other: Pedestrian = main.population.pedestrians[1] if main.population.pedestrians[0] == p else main.population.pedestrians[0]
	assert_true(main.remarks.speak(other, Remarks.Cause.BUMP), "while others may speak")


func test_two_passers_by_stop_for_a_chat_and_walk_on() -> void:
	var main: Node = await _boot()
	var free: Array = main.population.pedestrians.filter(func(p: Pedestrian) -> bool: return not p.hold and not p.tough)
	var a: Pedestrian = free[0]
	var b: Pedestrian = free[1]
	b.global_position = a.global_position + Vector3(1.5, 0, 0)
	main.player.global_position = a.global_position + Vector3(0, 0.1, 8)
	for p: Pedestrian in main.population.pedestrians:
		if p != a and p != b:
			p.global_position.y -= 500.0
	assert_true(main.remarks.start_chat(), "a pair close by stops to chat")
	assert_true(a.hold and b.hold, "both stand")
	assert_eq(a.onlooked, b, "looking at each other")
	await wait_seconds(1.0)
	var first := _said(a) + _said(b)
	assert_true(Remarks.CHATS.any(func(c: Array) -> bool: return c[0] == first), "one opens with a chat's first line")
	await wait_seconds(Remarks.SHOW_S)
	assert_ne(_said(a) + _said(b), first, "and the other answers")
	await wait_seconds(Remarks.SHOW_S * 3)
	assert_false(main.remarks.is_chatting(), "the chat is over")
	assert_false(a.hold or b.hold, "and they walk on")
	assert_eq(a.onlooked, main.player)


func test_a_second_line_replaces_the_first_and_both_fade_cleanly() -> void:
	var main: Node = await _boot()
	var p := _someone(main)
	main.remarks.say(p, "První.")
	await wait_seconds(0.5)
	main.remarks.say(p, "Druhá.")
	assert_eq(_said(p), "Druhá.", "the new line shows")
	assert_eq(p.get_children().filter(func(c: Node) -> bool: return c is Label3D).size(), 1, "one line at a time")
	# The first line's timer runs out after its label is gone: it must not trip over it.
	await wait_seconds(Remarks.SHOW_S + 0.5)
	assert_eq(_said(p), "", "and it fades")
	assert_engine_error_count(0, "no timer calls into a freed line")
