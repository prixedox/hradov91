extends "res://tests/support/story_test.gd"
## People Pavel hit or threatened remember him: meeting him again, they say so and react.


func _someone(main: Node, tough: bool) -> Pedestrian:
	for p: Pedestrian in main.population.pedestrians:
		if not p.hold:
			p.tough = tough
			return p
	return null


func _said(p: Pedestrian) -> String:
	var label: Label3D = p.get_node_or_null("Remark")
	return label.text if label else ""


## Puts Pavel `metres` in front of `p`, who stands still facing him.
func _face_off(main: Node, p: Pedestrian, metres: float) -> void:
	p.hold = true
	var away := Vector3(metres, 0.1, 0)
	main.player.global_position = p.global_position + away
	p.face(atan2(-away.x, -away.z))
	await wait_seconds(Grudges.CHECK_EVERY_S * 3)


func test_a_hit_is_remembered_and_answered_with_a_call() -> void:
	var main: Node = await _boot()
	var p := _someone(main, false)
	main.arsenal.fired.emit(&"fists", {hit = p})
	assert_true(main.grudges.holds(p), "a punch is remembered")
	await _face_off(main, p, 30.0)
	assert_eq(_said(p), "", "too far off to notice")
	await _face_off(main, p, 6.0)
	assert_has(Grudges.LINES[&"hit"], _said(p), "recognised")
	assert_true(main.witnesses.is_calling(p), "and off to call the police")
	await wait_seconds(Witnesses.WITNESS_S + 0.5)
	assert_eq(main.wanted.stars, Wanted.STARS[Wanted.Crime.ASSAULT], "who come")
	assert_false(main.grudges.holds(p), "one reaction per grudge")


func test_a_tough_one_comes_at_him() -> void:
	var main: Node = await _boot()
	var p := _someone(main, true)
	main.grudges.hold(p, &"hit")
	await _face_off(main, p, 6.0)
	assert_true(p.is_fighting(), "goes for Pavel")
	assert_eq(main.wanted.stars, 0, "and calls nobody")


func test_a_grudge_fades() -> void:
	var main: Node = await _boot()
	var p := _someone(main, false)
	main.grudges.hold(p, &"threatened")
	main.grudges._physics_process(Grudges.LAST_S + 1.0)
	assert_false(main.grudges.holds(p), "forgotten after five game hours")
	await _face_off(main, p, 6.0)
	assert_eq(_said(p), "")


func test_aiming_at_someone_is_remembered() -> void:
	var main: Node = await _boot()
	var p := _someone(main, false)
	main.remarks.spoke.emit(p, Remarks.Cause.GUN)
	assert_true(main.grudges.holds(p))
	await _face_off(main, p, 6.0)
	assert_has(Grudges.LINES[&"threatened"], _said(p))
	assert_eq(main.wanted.stars, 0, "a threat alone brings no call")
