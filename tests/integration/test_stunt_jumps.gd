extends "res://tests/support/story_test.gd"
## Plank ramps: fly off one in a car, time slows, a good first jump pays.


func _launch_at_ramp(main: Node, i: int, speed: float) -> Car:
	var car: Car = null
	for c in main.world.get_node("Cars").get_children():
		if c is Car and not c.has_meta("police"):
			car = c
			break
	main.player.global_position = car.door_point(Car.LEFT)
	main.seat.use()
	await wait_physics_frames(5)
	var ahead := StuntJumps.forward(i)
	var start := StuntJumps.lip(i) - ahead * 20.0
	car.global_transform = Transform3D(Basis(Vector3.UP, StuntJumps.RAMPS[i].yaw), start + Vector3.UP * 0.4)
	await wait_physics_frames(10)
	car.launch(ahead * speed)
	return car


func test_a_fast_jump_slows_time_and_pays_once() -> void:
	var main: Node = await _boot()
	var money: int = main.wallet.money
	await _launch_at_ramp(main, 0, 22.0)
	var flew := false
	for k in 60 * 6:
		await wait_physics_frames(1)
		if main.stunt_jumps.is_flying():
			flew = true
			assert_almost_eq(Engine.time_scale, StuntJumps.SLOW_MOTION, 0.01, "time slows in the air")
		elif flew:
			break
	assert_true(flew, "the car left the ramp")
	assert_eq(Engine.time_scale, 1.0, "full speed again on landing")
	assert_eq(main.stunt_jumps.done, [0] as Array[int], "ramp 0 counts as jumped")
	assert_eq(main.wallet.money, money + StuntJumps.PAY)
	await _launch_at_ramp(main, 0, 22.0)
	await wait_seconds(4.0)
	assert_eq(main.wallet.money, money + StuntJumps.PAY, "a ramp pays only once")


func test_every_ramp_has_a_clear_run_up_and_landing() -> void:
	var l := Hradov.build()
	for i in StuntJumps.RAMPS.size():
		var r: Dictionary = StuntJumps.RAMPS[i]
		var ahead := StuntJumps.forward(i)
		for s in range(-int(StuntJumps.RUN_UP), int(StuntJumps.LANDING), 3):
			var p := Vector2(r.pos.x + ahead.x * s, r.pos.y + ahead.z * s)
			assert_true(l.is_point_free(p, 3.0), "ramp %d: %s, %d m along, is not open ground" % [i, p, s])
			for pr: Dictionary in l.props:
				if pr.kind != &"ramp" and pr.pos.distance_to(p) < 4.0:
					assert_true(false, "ramp %d: a %s stands in the way at %s" % [i, pr.kind, pr.pos])


func test_every_ramp_can_be_driven_to_from_a_road() -> void:
	var l := Hradov.build()
	for i in StuntJumps.RAMPS.size():
		var r: Dictionary = StuntJumps.RAMPS[i]
		var start := Vector2(r.pos.x, r.pos.y) - Vector2(StuntJumps.forward(i).x, StuntJumps.forward(i).z) * StuntJumps.RUN_UP
		assert_true(_reaches_road(l, start), "ramp %d: its run-up at %s is shut in, with no way from a road" % [i, start])


## Walks a 3 m grid over open ground from `from` until it touches a road.
func _reaches_road(l: EstateLayout, from: Vector2) -> bool:
	var step := 3.0
	var seen := {}
	var todo: Array[Vector2i] = [Vector2i(roundi(from.x / step), roundi(from.y / step))]
	while not todo.is_empty() and seen.size() < 20000:
		var c: Vector2i = todo.pop_back()
		if seen.has(c):
			continue
		seen[c] = true
		var p := Vector2(c) * step
		for k in l.roads.size():
			if l.road_rect(k).has_point(p):
				return true
		if not l.is_point_free(p, 1.2):
			continue
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			todo.append(c + d)
	return false
