extends GutTest

var _layout: EstateLayout
var _car: Car


func before_each() -> void:
	_layout = EstateDruzba.build()
	add_child_autofree(WorldBuilder.build(_layout))


## A Hranatka on the west ring road, facing north (-Z), occupied so it obeys controls.
func _spawn(pos := Vector3(20, 0.3, 360), yaw := 0.0, kind := &"hranatka") -> Car:
	_car = CarBuilder.build(kind, 1)
	add_child_autofree(_car)
	_car.global_position = pos
	_car.rotation.y = yaw
	_car.occupied = true
	await wait_physics_frames(30)
	return _car


func _speed() -> float:
	return _car.linear_velocity.length()


func _drive(throttle: float, brake: float, steer: float, seconds: float, handbrake := false) -> void:
	_car.set_controls(throttle, brake, steer, handbrake)
	await wait_seconds(seconds)
	_car.set_controls(0, 0, 0, false)


func test_settles_on_four_wheels() -> void:
	await _spawn()
	await wait_seconds(1.0)
	for w: VehicleWheel3D in _car.wheels:
		assert_true(w.is_in_contact(), "wheel %s on the ground" % w.name)
	assert_lt(rad_to_deg(_car.global_basis.y.angle_to(Vector3.UP)), 3.0)


func test_accelerates() -> void:
	await _spawn()
	await _drive(1, 0, 0, 6.0)
	assert_gt(_car.forward_speed(), 18.0)
	assert_lte(_car.forward_speed(), _car.spec.top_speed + 0.5)


func test_steers_left() -> void:
	await _spawn(Vector3(200, 0.3, 230))
	_car.launch(-_car.global_basis.z * 10.0)
	var yaw0 := _car.global_rotation.y
	await _drive(0.3, 0, 1, 1.0)
	assert_gt(angle_difference(yaw0, _car.global_rotation.y), 0.3)


func test_brakes_to_stop() -> void:
	await _spawn()
	_car.launch(-_car.global_basis.z * 15.0)
	# Holding the pedal reverses once stopped, so look for the stop on the way.
	_car.set_controls(0, 1, 0, false)
	var slowest := INF
	for i in 180:
		await wait_physics_frames(1)
		slowest = minf(slowest, _speed())
	assert_lt(slowest, 0.5)


func test_reverses() -> void:
	await _spawn()
	await _drive(0, 1, 0, 3.0)
	assert_between(_car.forward_speed(), -6.5, -3.0)


func test_wall_stops_car_at_top_speed() -> void:
	# Block 0's south wall is at z = 74; drive north into it.
	await _spawn(Vector3(130, 0.3, 100))
	_car.launch(Vector3(0, 0, -_car.spec.top_speed))
	_car.set_controls(1, 0, 0, false)
	var min_z := INF
	for i in 120:
		await wait_physics_frames(1)
		min_z = minf(min_z, _car.global_position.z)
	assert_gt(min_z, 74.0, "car centre never enters the block")
	assert_lt(_car.damage.health, 100.0)


func test_boundary_stops_car() -> void:
	await _spawn(Vector3(30, 0.3, 205), PI / 2.0)
	_car.launch(Vector3(-_car.spec.top_speed, 0, 0))
	_car.set_controls(1, 0, 0, false)
	await wait_seconds(3.0)
	assert_gte(_car.global_position.x, 0.0)


func test_drives_over_kerb() -> void:
	# East off the west ring road over its inner pavement onto the grass.
	var z := _clear_lane_z(20.0, 50.0)
	await _spawn(Vector3(17, 0.3, z), -PI / 2.0)
	_car.launch(Vector3(8, 0, 0))
	await _drive(0.25, 0, 0, 2.0)
	assert_gt(_car.global_position.x, 27.0, "crossed the pavement")
	assert_gt(_speed(), 5.0)
	for w: VehicleWheel3D in _car.wheels:
		assert_true(w.is_in_contact(), "wheel %s back on the ground" % w.name)


func test_parked_car_holds_still() -> void:
	await _spawn()
	_car.occupied = false
	await wait_seconds(0.5)
	var start := _car.global_position
	await wait_seconds(3.0)
	assert_lt(start.distance_to(_car.global_position), 0.05)


## A z on the west side where nothing stands between x0 and x1.
func _clear_lane_z(x0: float, x1: float) -> float:
	for z in range(220, 360, 5):
		var clear := true
		for p: Dictionary in _layout.props:
			if p.pos.x > x0 - 3 and p.pos.x < x1 + 3 and absf(p.pos.y - z) < 4.0:
				clear = false
		if clear:
			return z
	fail_test("no clear lane east of the west ring road")
	return 300.0


func test_repeated_crashes_smoke_then_wreck() -> void:
	await _spawn(Vector3(130, 0.3, 84))
	var saw_smoke := false
	for attempt in 6:
		# 8 m short of the wall at ~10 m/s: each hit costs about a third of the health,
		# so the smoking stage is reachable before the wreck.
		_car.global_position = Vector3(130, 0.3, 84)
		_car.rotation = Vector3.ZERO
		_car.launch(Vector3(0, 0, -10.0))
		_car.set_controls(0.3, 0, 0, false)
		await wait_seconds(2.5)
		_car.set_controls(0, 0, 0, false)
		if _car.damage.state() == CarDamage.State.SMOKING:
			saw_smoke = true
			assert_true(_car.smoke.emitting, "a smoking car emits smoke")
		if _car.is_wrecked():
			break
	assert_true(saw_smoke, "passed through SMOKING")
	assert_true(_car.is_wrecked(), "wrecked after repeated crashes")


func test_wrecked_car_ignores_throttle() -> void:
	await _spawn()
	_car.damage.wreck()
	await wait_physics_frames(2)
	var start := _car.global_position
	await _drive(1, 0, 0, 3.0)
	assert_lt(start.distance_to(_car.global_position), 0.5, "wrecked car stays put")
	assert_same(_car.body_mesh.get_surface_override_material(0), MeshKit.flat(Car.BURNT), "burnt paint: %s vs %s" % [_car.body_mesh.get_surface_override_material(0), MeshKit.flat(Car.BURNT)])


func test_upside_down_car_wrecks() -> void:
	await _spawn(Vector3(200, 2.0, 230))
	_car.global_position = Vector3(200, 2.5, 230)
	_car.rotation = Vector3(0, 0, PI)
	_car.launch(Vector3.ZERO)
	await wait_seconds(4.5)
	assert_true(_car.is_wrecked(), "a car left on its roof is wrecked")


## Signed distance along the ring road's centre line, driving anticlockwise on the
## map: north up the west side, east along the north, south down the east, west along the south.
func _ring_param(p: Vector2) -> float:
	var lo := EstateDruzba.RING_INSET
	var side := 400.0 - 2.0 * lo
	var hi := lo + side
	var d := [absf(p.x - lo), absf(p.y - lo), absf(p.x - hi), absf(p.y - hi)]
	var i: int = d.find(d.min())
	match i:
		0: return clampf(hi - p.y, 0, side)
		1: return side + clampf(p.x - lo, 0, side)
		2: return 2 * side + clampf(p.y - lo, 0, side)
	return 3 * side + clampf(hi - p.x, 0, side)


func _ring_point(t: float) -> Vector2:
	var lo := EstateDruzba.RING_INSET
	var side := 400.0 - 2.0 * lo
	var hi := lo + side
	t = fposmod(t, 4 * side)
	if t < side:
		return Vector2(lo, hi - t)
	if t < 2 * side:
		return Vector2(lo + t - side, lo)
	if t < 3 * side:
		return Vector2(hi, lo + t - 2 * side)
	return Vector2(hi - (t - 3 * side), hi)


func _ring_distance(p: Vector2) -> float:
	var lo := EstateDruzba.RING_INSET
	var hi := 400.0 - lo
	var inside := Rect2(lo, lo, hi - lo, hi - lo)
	if inside.has_point(p):
		return minf(minf(p.x - lo, hi - p.x), minf(p.y - lo, hi - p.y))
	var clamped := Vector2(clampf(p.x, lo, hi), clampf(p.y, lo, hi))
	return p.distance_to(clamped)


func test_lap_ring_road() -> void:
	await _spawn(Vector3(20, 0.3, 360))
	var side := 400.0 - 2.0 * EstateDruzba.RING_INSET
	var lap := 4.0 * side
	var last := _ring_param(Vector2(20, 360))
	var travelled := 0.0
	var worst := 0.0
	for tick in 160 * 60:
		var p := Vector2(_car.global_position.x, _car.global_position.z)
		var t := _ring_param(p)
		var step := t - last
		if step < -lap / 2.0:
			step += lap
		travelled += step
		last = t
		worst = maxf(worst, _ring_distance(p))
		if travelled >= lap:
			break
		var target := _ring_point(t + 12.0)
		var to := Vector3(target.x, 0, target.y) - _car.global_position
		var fwd := -_car.global_basis.z
		var angle := Vector2(fwd.x, fwd.z).angle_to(Vector2(to.x, to.z))
		# Screen-space angle_to is clockwise-positive in XZ; Godot's left steer is positive.
		var steer := clampf(-angle * 2.0, -1.0, 1.0)
		var to_corner := side - fposmod(t, side)
		var want := 9.0 if to_corner < 25.0 or fposmod(t, side) < 10.0 else 15.0
		var speed := _car.forward_speed()
		_car.set_controls(1.0 if speed < want else 0.0, 0.6 if speed > want + 2.0 else 0.0, steer, false)
		await wait_physics_frames(1)
	assert_gte(travelled, lap, "completed a lap in 160 s (travelled %.0f of %.0f m)" % [travelled, lap])
	assert_lte(worst, EstateDruzba.RING_WIDTH / 2.0 + 2.5, "stayed near the road")
	assert_gt(_car.damage.health, 60.0)


func _flat_pad() -> void:
	# A big empty slab well away from the estate's props, for handling tests.
	var pad := StaticBody3D.new()
	pad.collision_layer = Layers.WORLD
	MeshKit.add_box_shape(pad, Vector3(400, 1, 400), Vector3(0, -1, 0))
	pad.position = Vector3(1000, 0, 1000)
	add_child_autofree(pad)


func test_full_lock_stays_upright() -> void:
	_flat_pad()
	for kind: StringName in CarSpecs.KINDS:
		for speed: float in [12.0, 20.0]:
			await _spawn(Vector3(1000, 0.3, 1100), 0.0, kind)
			_car.launch(-_car.global_basis.z * speed)
			_car.set_controls(0, 0, 1, false)
			var lowest := 1.0
			for i in 90:
				await wait_physics_frames(1)
				lowest = minf(lowest, _car.global_basis.y.y)
			assert_gt(lowest, 0.5, "%s at %.0f m/s on full lock stays on its wheels" % [kind, speed])
			_car.queue_free()


func test_car_dropped_on_its_side_rights_itself() -> void:
	await _spawn(Vector3(200, 2.5, 230))
	_car.global_position = Vector3(200, 2.5, 230)
	_car.rotation = Vector3(0, 0, PI / 2.0)
	_car.launch(Vector3.ZERO)
	await wait_seconds(3.0)
	assert_gt(_car.global_basis.y.y, 0.9, "back on its wheels")
	assert_false(_car.is_wrecked())


func test_car_stuck_on_its_side_wrecks() -> void:
	await _spawn(Vector3(200, 2.5, 230))
	_car.global_position = Vector3(200, 1.0, 230)
	_car.rotation = Vector3(0, 0, PI / 2.0)
	# Pinned on its side, as if wedged against something.
	_car.axis_lock_angular_x = true
	_car.axis_lock_angular_z = true
	_car.launch(Vector3.ZERO)
	await wait_seconds(4.5)
	assert_true(_car.is_wrecked(), "a car left on its side is wrecked")


func _look(lamp: CarParts.Lamp) -> Material:
	return _car.lamps.get_surface_override_material(lamp)


func test_rear_lamps_follow_the_pedals() -> void:
	await _spawn()
	_car.set_controls(1, 0, 0, false)
	await wait_seconds(2.0)
	assert_same(_look(CarParts.Lamp.TAIL), CarParts.lens(CarParts.Lamp.TAIL, CarParts.Look.LIT), "tail lamps (dark by day), not brake lamps, on the throttle")
	_car.set_controls(0, 1, 0, false)
	await wait_physics_frames(2)
	assert_same(_look(CarParts.Lamp.TAIL), CarParts.lens(CarParts.Lamp.TAIL, CarParts.Look.BRAKE), "braking")
	assert_same(_look(CarParts.Lamp.REVERSE), CarParts.lens(CarParts.Lamp.REVERSE, CarParts.Look.DARK))
	await wait_seconds(3.0)
	assert_lt(_car.forward_speed(), -1.0, "now reversing")
	assert_same(_look(CarParts.Lamp.REVERSE), CarParts.lens(CarParts.Lamp.REVERSE, CarParts.Look.LIT), "reversing lamps")
	_car.occupied = false
	await wait_physics_frames(2)
	assert_same(_look(CarParts.Lamp.REVERSE), CarParts.lens(CarParts.Lamp.REVERSE, CarParts.Look.DARK), "dark once left")


func test_headlights_and_pool_after_dark() -> void:
	NightLights.apply(1.0)
	await _spawn()
	assert_same(_look(CarParts.Lamp.HEAD), CarParts.lens(CarParts.Lamp.HEAD, CarParts.Look.LIT))
	assert_true(_car.pool.visible, "a driven car lights the road at night")
	NightLights.apply(0.0)
	await wait_physics_frames(2)
	assert_false(_car.pool.visible, "and not by day")


func test_wheels_spin_and_the_front_ones_steer() -> void:
	await _spawn()
	var start: Array[Basis] = []
	for w in _car.wheels:
		start.append(w.transform.basis)
	_car.set_controls(0.5, 0, 1, false)
	await wait_seconds(1.0)
	for i in _car.wheels.size():
		var w := _car.wheels[i]
		var turned := start[i].z.angle_to(w.transform.basis.z)
		assert_gt(turned, 0.1, "%s has turned" % w.name)
		# Steering yaws the wheel about the car's up axis; spinning alone keeps its axle along X.
		var yaw := absf(w.transform.basis.x.angle_to(Vector3.RIGHT))
		if w.use_as_steering:
			assert_gt(yaw, 0.1, "%s steers" % w.name)
		else:
			assert_lt(yaw, 0.02, "%s keeps straight" % w.name)


func test_hard_handbrake_turn_smokes_and_marks_the_road() -> void:
	var marks := SkidMarks.new()
	add_child_autofree(marks)
	await _spawn(Vector3(200, 0.3, 230))
	_car.launch(-_car.global_basis.z * 15.0)
	_car.set_controls(0.6, 0, 1, true)
	var fx: CarFx = _car.get_node("Fx")
	var smoked := false
	for i in 60:
		await wait_physics_frames(1)
		smoked = smoked or fx.tyre_smoke.emitting
	assert_true(smoked, "tyre smoke")
	assert_gt(marks.count(), 3, "skid marks")
	assert_true(fx.exhaust.emitting, "a running engine puffs exhaust")


func test_door_swings_open_and_shut() -> void:
	await _spawn()
	var door := _car.doors[0]
	_car.swing_door(Car.LEFT)
	await wait_seconds(0.4)
	assert_lt(door.rotation.y, -0.8, "the driver's door swings out to the left")
	await wait_seconds(1.0)
	assert_almost_eq(door.rotation.y, 0.0, 0.001, "and shuts again")


func test_seated_driver_sits_behind_the_wheel() -> void:
	await _spawn()
	var body := BodyMesh.build(3)
	_car.seat(body, Car.LEFT)
	assert_same(_car.seated(Car.LEFT), body)
	assert_false(body.is_processing(), "the walk cycle is off")
	var head := body.skeleton.global_transform * body.skeleton.get_bone_global_pose(body.skeleton.find_bone("Head")).origin
	var local := _car.global_transform.affine_inverse() * head
	assert_lt(local.x, 0.0, "on the left")
	assert_between(local.y, CarBuilder.CLEARANCE + _car.spec.body.y, CarBuilder.CLEARANCE + _car.spec.body.y + _car.spec.cabin.y, "head in the greenhouse")
	_car.unseat(Car.LEFT)
	await wait_physics_frames(1)
	assert_null(_car.seated(Car.LEFT))
	assert_false(is_instance_valid(body))


func test_a_hard_hit_reports_a_crash_but_driving_does_not() -> void:
	var car: Car = await _spawn()
	watch_signals(car)
	car.set_controls(1.0, 0.0, 0.0, false)
	await wait_physics_frames(60)
	assert_signal_not_emitted(car, "crashed", "accelerating is not a crash")
	car.linear_velocity = Vector3(0, 0, -20)
	await wait_physics_frames(1)
	car.linear_velocity = Vector3.ZERO
	await wait_physics_frames(2)
	assert_signal_emitted(car, "crashed")
