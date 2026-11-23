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
