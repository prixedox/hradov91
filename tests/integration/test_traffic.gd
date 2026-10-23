extends GutTest

var _layout: EstateLayout
var _lanes: LaneGraph
var _locks: JunctionLocks


func before_each() -> void:
	_layout = EstateDruzba.build()
	# The estate without its parked cars: these tests place their own.
	_layout.parked.clear()
	add_child_autofree(WorldBuilder.build(_layout))
	_lanes = LaneGraph.from_layout(_layout)
	_locks = JunctionLocks.new()


func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


## A traffic car at `back` metres before the end of `lane`, facing along it.
func _traffic(lane: int, back: float, seed := 1) -> Car:
	var info: Dictionary = _lanes.lanes[lane]
	var pts: PackedVector2Array = info.points
	var at: Vector2 = pts[pts.size() - 1] - info.dir * back
	var car := CarBuilder.build(&"hranatka", seed)
	add_child_autofree(car)
	car.global_position = Vector3(at.x, 0.3, at.y)
	car.rotation.y = atan2(-info.dir.x, -info.dir.y)
	TrafficDriver.attach(car, _lanes, lane, seed, _locks)
	return car


func _on_some_road(p: Vector2, grow: float) -> bool:
	for road: Dictionary in _layout.roads:
		if EstateLayout.segment_rect(road).grow(grow).has_point(p):
			return true
	return false


## The longest lane, so tests have room before the first junction.
func _long_lane() -> int:
	var best := 0
	for i in _lanes.lanes.size():
		if _lanes.lanes[i].points.size() > _lanes.lanes[best].points.size():
			best = i
	return best


func test_follows_lanes_for_two_minutes() -> void:
	var lane := _long_lane()
	var car := _traffic(lane, 150.0)
	var driver: TrafficDriver = car.get_node("TrafficDriver")
	var lanes_seen := {lane: true}
	for half_second in 240:
		await wait_seconds(0.5)
		assert_true(_on_some_road(_flat(car.global_position), 1.5), "on the road at %s" % car.global_position)
		lanes_seen[driver.brain.lane] = true
	assert_gte(lanes_seen.size(), 3, "passed at least 2 junctions")
	assert_gt(car.damage.health, 80.0)


func test_stops_for_player_then_goes() -> void:
	var lane := _long_lane()
	var car := _traffic(lane, 150.0)
	var info: Dictionary = _lanes.lanes[lane]
	var stand: Vector2 = info.points[info.points.size() - 1] - info.dir * 100.0
	var player := Player.new()
	add_child_autofree(player)
	player.global_position = Vector3(stand.x, 0.05, stand.y)
	var half_len: float = car.spec.body.z / 2.0
	var closest := INF
	for tick in 60 * 12:
		await wait_physics_frames(1)
		closest = minf(closest, _flat(car.global_position).distance_to(stand) - half_len)
	assert_gte(closest, 2.0, "stopped at least 2 m short of the player")
	assert_lt(car.linear_velocity.length(), 0.5, "and is waiting")
	player.global_position = Vector3(stand.x, 0.05, stand.y) + Vector3(LaneGraph.right_of(info.dir).x, 0, LaneGraph.right_of(info.dir).y) * 12.0
	await wait_seconds(4.0)
	assert_gt(car.linear_velocity.length(), 3.0, "drives on once the player steps away")


func test_slows_at_junction() -> void:
	var lane := _long_lane()
	var car := _traffic(lane, 60.0)
	var driver: TrafficDriver = car.get_node("TrafficDriver")
	var end: Vector2 = _lanes.lanes[lane].points[_lanes.lanes[lane].points.size() - 1]
	var fastest_near := 0.0
	for tick in 60 * 15:
		await wait_physics_frames(1)
		# Only the approach: once on the next lane the car may speed up again.
		if driver.brain.lane == lane and _flat(car.global_position).distance_to(end) < 5.0:
			fastest_near = maxf(fastest_near, car.linear_velocity.length())
	assert_gt(fastest_near, 0.0, "reached the junction")
	assert_lte(fastest_near, TrafficBrain.JUNCTION + 1.5)


func test_four_way_standoff_clears() -> void:
	var junction := Vector2(200, 200)
	var incoming: Array[int] = []
	for i in _lanes.lanes.size():
		var pts: PackedVector2Array = _lanes.lanes[i].points
		if pts[pts.size() - 1].distance_to(junction) < 8.0:
			incoming.append(i)
	assert_gte(incoming.size(), 3, "lanes meet at the junction")
	var cars: Array[Car] = []
	for k in incoming.size():
		cars.append(_traffic(incoming[k], 20.0, k + 1))
	cars.append(_traffic(incoming[0], 34.0, 9))
	var starts: Array[Vector3] = []
	for c in cars:
		starts.append(c.global_position)
	await wait_seconds(30.0)
	for k in cars.size():
		assert_gt(starts[k].distance_to(cars[k].global_position), 35.0, "car %d got through the junction" % k)


## An empty car standing in `lane`, `ahead` metres past `back`-from-the-end, optionally facing the traffic.
func _abandoned(lane: int, back: float, facing_traffic: bool) -> Car:
	var info: Dictionary = _lanes.lanes[lane]
	var pts: PackedVector2Array = info.points
	var at: Vector2 = pts[pts.size() - 1] - info.dir * back
	var car := CarBuilder.build(&"dvoutaktka", 7)
	add_child_autofree(car)
	car.global_position = Vector3(at.x, 0.3, at.y)
	var d: Vector2 = -info.dir if facing_traffic else info.dir
	car.rotation.y = atan2(-d.x, -d.y)
	return car


func _passes(facing: bool) -> void:
	var lane := _long_lane()
	var info: Dictionary = _lanes.lanes[lane]
	var traffic := _traffic(lane, 150.0)
	var empty := _abandoned(lane, 110.0, facing)
	await wait_seconds(1.0)
	var parked_at := empty.global_position
	await wait_seconds(30.0)
	var past: float = (_flat(traffic.global_position) - _flat(parked_at)).dot(info.dir)
	var pushed := parked_at.distance_to(empty.global_position)
	assert_lt(pushed, 1.0, "traffic did not shove the empty car (moved %.1f m)" % pushed)
	assert_gt(past, 10.0, "traffic got past the empty car")


func test_passes_abandoned_car() -> void:
	await _passes(false)


func test_does_not_ram_car_facing_it() -> void:
	await _passes(true)


func test_wrecked_lock_holder_does_not_freeze_junction() -> void:
	var junction := Vector2(200, 200)
	var incoming: Array[int] = []
	for i in _lanes.lanes.size():
		var pts: PackedVector2Array = _lanes.lanes[i].points
		if pts[pts.size() - 1].distance_to(junction) < 8.0:
			incoming.append(i)
	var cars: Array[Car] = []
	for k in incoming.size():
		cars.append(_traffic(incoming[k], 20.0, k + 1))
	var holder: Car = null
	for tick in 60 * 15:
		await wait_physics_frames(1)
		for c in cars:
			var d: TrafficDriver = c.get_node("TrafficDriver")
			if d.holding >= 0 and _flat(c.global_position).distance_to(junction) < 6.0:
				holder = c
		if holder:
			break
	assert_not_null(holder, "someone entered the junction")
	if holder == null:
		return
	holder.damage.wreck()
	var starts: Array[Vector3] = []
	for c in cars:
		starts.append(c.global_position)
	await wait_seconds(40.0)
	for k in cars.size():
		if cars[k] != holder:
			assert_gt(starts[k].distance_to(cars[k].global_position), 25.0, "car %d got through past the wreck" % k)


func _crate_ahead(lane: int, back: float) -> void:
	var info: Dictionary = _lanes.lanes[lane]
	var pts: PackedVector2Array = info.points
	var at: Vector2 = pts[pts.size() - 1] - info.dir * back
	var crate := CharacterBody3D.new()
	crate.collision_layer = Layers.BODIES
	MeshKit.add_box_shape(crate, Vector3(2.5, 1.2, 1.5), Vector3.ZERO)
	add_child_autofree(crate)
	crate.global_position = Vector3(at.x, 0.0, at.y)


func test_stuck_traffic_respawns_away_from_player() -> void:
	var lane := _long_lane()
	var car := _traffic(lane, 150.0)
	_crate_ahead(lane, 120.0)
	var watcher := Node3D.new()
	add_child_autofree(watcher)
	watcher.global_position = Vector3(0, 0, 0)
	car.get_node("TrafficDriver").keep_clear_of = watcher
	await wait_seconds(8.0)
	var stuck_at := car.global_position
	await wait_seconds(TrafficDriver.RESPAWN_AFTER + 5.0)
	assert_gt(stuck_at.distance_to(car.global_position), 30.0, "moved on to another lane")
	assert_gt(car.global_position.distance_to(watcher.global_position), TrafficDriver.RESPAWN_CLEAR_OF)
	assert_lt(car.global_basis.y.angle_to(Vector3.UP), 0.2, "upright after the move")


func test_stuck_traffic_near_player_stays() -> void:
	var lane := _long_lane()
	var car := _traffic(lane, 150.0)
	_crate_ahead(lane, 120.0)
	var watcher := Node3D.new()
	add_child_autofree(watcher)
	car.get_node("TrafficDriver").keep_clear_of = watcher
	await wait_seconds(8.0)
	var stuck_at := car.global_position
	watcher.global_position = stuck_at + Vector3(10, 0, 0)
	await wait_seconds(TrafficDriver.RESPAWN_AFTER + 5.0)
	assert_lt(stuck_at.distance_to(car.global_position), 3.0, "no teleporting in front of the player")


func test_traffic_pulls_over_for_a_siren() -> void:
	var lane := _long_lane()
	var info: Dictionary = _lanes.lanes[lane]
	var traffic := _traffic(lane, 150.0)
	await wait_seconds(3.0)
	var police := CarBuilder.build_police(3)
	add_child_autofree(police)
	# A police car on a chase: it has a driver (frozen here so the test places it).
	var pursuer := PoliceDriver.attach(police, _lanes, lane, null)
	pursuer.set_physics_process(false)
	var lane_point: Vector2 = _flat(traffic.global_position)
	police.rotation.y = traffic.rotation.y
	police.siren = true
	# The police car keeps 15 m behind, as it would when following.
	for tick in 60 * 4:
		var behind: Vector3 = traffic.global_position - Vector3(info.dir.x, 0, info.dir.y) * 15.0
		police.global_position = Vector3(behind.x, 0.3, behind.z)
		police.launch(Vector3.ZERO)
		await wait_physics_frames(1)
	assert_lt(traffic.linear_velocity.length(), 0.5, "stopped for the siren")
	var lateral: float = (_flat(traffic.global_position) - lane_point).dot(LaneGraph.right_of(info.dir))
	assert_gt(lateral, 0.3, "and moved over to the right")
