extends GutTest


func _flock() -> PigeonFlock:
	var flock := PigeonFlock.new()
	autofree(flock)
	flock.setup(7, 3)
	return flock


func _run(flock: PigeonFlock, seconds: float, threats: Array[Vector3]) -> void:
	for i in roundi(seconds * 60.0):
		flock.step(1.0 / 60.0, threats)


func test_undisturbed_birds_stay_on_the_ground_near_home() -> void:
	var flock := _flock()
	_run(flock, 20.0, [])
	assert_eq(flock.state, PigeonFlock.State.GROUNDED)
	for p in flock.positions:
		assert_eq(p.y, 0.0, "walking, not flying")
		assert_lte(Vector2(p.x, p.z).length(), PigeonFlock.WANDER_RADIUS + 0.01)


func test_someone_close_scares_them_up_and_away() -> void:
	var flock := _flock()
	var threat: Array[Vector3] = [Vector3(3, 0, 0)]
	_run(flock, 1.0, threat)
	assert_eq(flock.state, PigeonFlock.State.FLEEING)
	var mean := Vector3.ZERO
	for p in flock.positions:
		assert_gt(p.y, 1.0, "airborne")
		mean += p / flock.positions.size()
	assert_lt(mean.x, -2.0, "flying away from whoever came close")
	assert_true(flock.is_airborne())


func test_they_circle_while_someone_lingers_then_land_again() -> void:
	var flock := _flock()
	var near: Array[Vector3] = [Vector3(3, 0, 0)]
	var lingering: Array[Vector3] = [Vector3(8, 0, 0)]
	_run(flock, 0.5, near)
	_run(flock, PigeonFlock.FLEE_TIME + PigeonFlock.CIRCLE_TIME.y + 1.0, lingering)
	assert_eq(flock.state, PigeonFlock.State.CIRCLING, "nobody lands next to a person")
	for p in flock.positions:
		assert_gt(p.y, PigeonFlock.CIRCLE_HEIGHT * 0.5, "circling overhead")
	_run(flock, 20.0, [])
	assert_eq(flock.state, PigeonFlock.State.GROUNDED, "back down once the coast is clear")
	for p in flock.positions:
		assert_lte(Vector2(p.x, p.z).length(), PigeonFlock.WANDER_RADIUS + 0.01)


func test_flocks_live_only_near_the_viewer() -> void:
	var layout := EstateDruzba.build()
	var spots := Pigeons.spots(layout)
	assert_gte(spots.size(), 5, "benches, stops, the kiosk, bins and shops")
	var pigeons := Pigeons.new()
	autofree(pigeons)
	pigeons.setup(layout)
	pigeons.update_flocks(spots[0])
	var near := pigeons.flock_count()
	assert_gt(near, 0)
	assert_lt(near, spots.size(), "only the flocks near the viewer exist")
	pigeons.update_flocks(spots[0] + Vector3(5000, 0, 0))
	assert_eq(pigeons.flock_count(), 0, "all freed when the viewer is far away")
