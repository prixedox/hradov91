extends GutTest

var _layout: EstateLayout
var _lanes: LaneGraph
var _world: Node3D
var _player: Player
var _wanted: Wanted
var _log: CrimeLog
var _dispatch: PoliceDispatch


func before_each() -> void:
	_layout = EstateDruzba.build()
	_layout.parked.clear()
	_world = WorldBuilder.build(_layout)
	add_child_autofree(_world)
	_lanes = LaneGraph.from_layout(_layout)
	_player = Player.new()
	add_child_autofree(_player)
	_player.set_input_enabled(false)
	_player.global_position = Vector3(200, 0.2, 206)
	_wanted = Wanted.new()
	_log = CrimeLog.new()
	add_child_autofree(_log)
	_dispatch = PoliceDispatch.new()
	add_child_autofree(_dispatch)
	_dispatch.setup(_world.get_node("Cars"), _lanes, _player, _wanted, _log)
	await wait_physics_frames(5)


func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _nearest_police_distance() -> float:
	var best := INF
	for unit: Dictionary in _dispatch.units:
		best = minf(best, _flat(unit.car.global_position).distance_to(_flat(_player.global_position)))
		for o: Officer in unit.officers:
			if is_instance_valid(o) and o.visible:
				best = minf(best, _flat(o.global_position).distance_to(_flat(_player.global_position)))
	return best


func test_one_star_dispatches_one_unit() -> void:
	_wanted.report(Wanted.Crime.GUNFIRE)
	await wait_physics_frames(3)
	assert_eq(_dispatch.active_units(), 1)
	assert_eq(_dispatch.units[0].officers.size(), 2)
	assert_true(_dispatch.units[0].car.has_meta("police"))


func test_two_stars_two_units() -> void:
	_wanted.report(Wanted.Crime.MURDER)
	await wait_physics_frames(3)
	assert_eq(_dispatch.active_units(), 2)


func test_units_spawn_clear() -> void:
	_wanted.report(Wanted.Crime.MURDER)
	await wait_physics_frames(3)
	for unit: Dictionary in _dispatch.units:
		assert_gte(_flat(unit.car.global_position).distance_to(_flat(_player.global_position)), PoliceDispatch.SPAWN_MIN_DISTANCE - 0.5)
	var a: Vector3 = _dispatch.units[0].car.global_position
	var b: Vector3 = _dispatch.units[1].car.global_position
	assert_gt(a.distance_to(b), 6.0, "two units never spawn on top of each other")


func test_officers_get_out_and_chase() -> void:
	_wanted.report(Wanted.Crime.GUNFIRE)
	var reached := false
	for half in 120:
		await wait_seconds(0.5)
		for o: Officer in _dispatch.units[0].officers:
			if o.visible and _flat(o.global_position).distance_to(_flat(_player.global_position)) < 3.0:
				reached = true
		if reached:
			break
	assert_true(reached, "an officer got out and ran to the player")


func test_arrest_at_one_star() -> void:
	watch_signals(_dispatch)
	_wanted.report(Wanted.Crime.GUNFIRE)
	for half in 140:
		await wait_seconds(0.5)
		if get_signal_emit_count(_dispatch, "busted") > 0:
			break
	assert_signal_emitted(_dispatch, "busted")
	assert_eq(_player.health.hp, 100.0, "one star: arrested, not shot")


func test_officers_shoot_at_two_stars() -> void:
	_wanted.report(Wanted.Crime.MURDER)
	var shot_from_car := false
	for half in 140:
		await wait_seconds(0.5)
		for unit: Dictionary in _dispatch.units:
			for o: Officer in unit.officers:
				if is_instance_valid(o) and o.shots_fired > 0 and not o.visible:
					shot_from_car = true
		if _player.health.hp < 100.0:
			break
	assert_lt(_player.health.hp, 100.0, "two stars: officers open fire")
	assert_false(shot_from_car, "never from inside a car")


func test_block_hides_player() -> void:
	var o := Officer.spawn(5, _log, _wanted)
	add_child_autofree(o)
	o.get_out(Vector3(100, 0.2, 50))
	_player.teleport(Vector3(100, 0.2, 85))
	await wait_physics_frames(5)
	o.face(Vector3(100, 0, 85))
	await wait_physics_frames(2)
	assert_false(o.sees(_player), "block 0 stands between them")
	_player.teleport(Vector3(50, 0.2, 50))
	await wait_physics_frames(5)
	o.face(Vector3(50, 0, 50))
	await wait_physics_frames(2)
	assert_true(o.sees(_player), "in the open, 50 m away, in front: seen")


func test_wrecked_unit_is_replaced() -> void:
	_wanted.report(Wanted.Crime.GUNFIRE)
	await wait_physics_frames(3)
	var first: Car = _dispatch.units[0].car
	first.damage.wreck()
	await wait_physics_frames(3)
	assert_eq(_dispatch.active_units(), 1)
	var cars := _dispatch.units.filter(func(u: Dictionary) -> bool: return not u.car.is_wrecked())
	assert_eq(cars.size(), 1)
	assert_ne(cars[0].car, first)


func test_zero_stars_units_leave() -> void:
	_wanted.report(Wanted.Crime.GUNFIRE)
	await wait_seconds(5.0)
	_wanted.clear()
	await wait_seconds(45.0)
	assert_eq(_dispatch.units.size(), 0, "all units gone once out of the player's way")


func test_two_units_do_not_crash_into_each_other() -> void:
	_wanted.report(Wanted.Crime.MURDER)
	await wait_seconds(45.0)
	for unit: Dictionary in _dispatch.units:
		assert_gt(unit.car.damage.health, 60.0, "%s arrived in one piece" % unit.car.name)
		assert_gt(unit.car.global_basis.y.y, 0.8, "%s is on its wheels" % unit.car.name)


func test_dead_officer_corpse_does_not_break_dispatch() -> void:
	_wanted.report(Wanted.Crime.GUNFIRE)
	await wait_physics_frames(3)
	var unit: Dictionary = _dispatch.units[0]
	unit.officers[0].take_damage(500.0, null)
	await wait_seconds(Officer.CORPSE_TIME + 5.0)
	assert_eq(_dispatch.active_units(), 1)
	assert_eq(_dispatch.units.size(), 1, "the unit with one officer left is still the only one")


func test_crewless_unit_leaves() -> void:
	_wanted.report(Wanted.Crime.GUNFIRE)
	await wait_physics_frames(3)
	var unit: Dictionary = _dispatch.units[0]
	for o: Officer in unit.officers:
		o.take_damage(500.0, null)
	await wait_seconds(1.0)
	assert_true(unit.leaving, "an empty car goes off duty")
	# Far from the player it may already be gone; if not, its siren is off.
	if is_instance_valid(unit.car):
		assert_false(unit.car.siren)
	assert_eq(_dispatch.active_units(), 1, "and a replacement comes")


func test_wrecked_unit_officers_stand_down() -> void:
	_wanted.report(Wanted.Crime.GUNFIRE)
	await wait_physics_frames(3)
	var unit: Dictionary = _dispatch.units[0]
	unit.car.damage.wreck()
	await wait_seconds(3.0)
	assert_true(unit.leaving)
	for o: Officer in unit.officers:
		if is_instance_valid(o):
			assert_ne(o.state, Officer.State.CHASE, "a wrecked unit's officers do not chase")


func test_escaping_police_clears_a_star() -> void:
	_wanted.report(Wanted.Crime.GUNFIRE)
	# Wait until the unit is close enough to be searching, then get away for good.
	for half in 120:
		await wait_seconds(0.5)
		if _dispatch.units[0].car.global_position.distance_to(_player.global_position) < PoliceDispatch.SEARCH_RANGE:
			break
	for unit: Dictionary in _dispatch.units:
		unit.driver.set_physics_process(false)
		unit.car.set_controls(0, 0, 0, true)
	_player.teleport(Vector3(380, 0.2, 395))
	await wait_seconds(Wanted.DECAY_S + 2.0)
	assert_eq(_wanted.stars, 0, "out of reach for thirty seconds")
