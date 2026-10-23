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
