extends GutTest

var _layout: EstateLayout
var _lanes: LaneGraph
var _player: Player


func before_each() -> void:
	_layout = EstateDruzba.build()
	_layout.parked.clear()
	add_child_autofree(WorldBuilder.build(_layout))
	_lanes = LaneGraph.from_layout(_layout)
	_player = Player.new()
	add_child_autofree(_player)
	_player.set_input_enabled(false)


func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _police_at(p: Vector2) -> Car:
	var lane := LaneRoute.best_start(_lanes, p, _flat(_player.global_position))
	var info: Dictionary = _lanes.lanes[lane]
	var at: Vector2 = info.points[0]
	for q: Vector2 in info.points:
		if q.distance_to(p) < at.distance_to(p):
			at = q
	var car := CarBuilder.build_police(1)
	add_child_autofree(car)
	car.global_position = Vector3(at.x, 0.3, at.y)
	car.rotation.y = atan2(-info.dir.x, -info.dir.y)
	PoliceDriver.attach(car, _lanes, lane, _player)
	return car


func test_drives_route_to_distant_player() -> void:
	_player.global_position = Vector3(26, 0.2, 200)
	# About 270 m by road: west along the south ring, then north up the west ring.
	var car := _police_at(Vector2(110, 378))
	var closest := INF
	for half in 80:
		await wait_seconds(0.5)
		closest = minf(closest, _flat(car.global_position).distance_to(_flat(_player.global_position)))
	assert_lt(closest, 15.0, "reached the player across the estate")


func test_stops_short_of_player_on_foot() -> void:
	_player.global_position = Vector3(20 + 2.25, 0.05, 200)
	var car := _police_at(Vector2(22, 330))
	var driver: PoliceDriver = car.get_node("PoliceDriver")
	var closest := INF
	for tick in 60 * 25:
		await wait_physics_frames(1)
		closest = minf(closest, _flat(car.global_position).distance_to(_flat(_player.global_position)))
		if driver.arrived:
			break
	assert_true(driver.arrived, "arrived")
	var d := _flat(car.global_position).distance_to(_flat(_player.global_position))
	assert_between(d, 6.0, 12.0)
	assert_gt(closest, 3.0, "never ran the player over")


func test_police_car_rams_player_car() -> void:
	var target := CarBuilder.build(&"hranatka", 2)
	add_child_autofree(target)
	target.global_position = Vector3(250, 0.3, 230)
	target.occupied = true
	_player.set_driving(true)
	_player.global_position = target.global_position
	await wait_physics_frames(30)
	var car := _police_at(Vector2(150, 200))
	var touched := false
	for tick in 60 * 20:
		await wait_physics_frames(1)
		_player.global_position = target.global_position
		if target.damage.health < 100.0 or _flat(car.global_position).distance_to(_flat(target.global_position)) < 3.6:
			touched = true
			break
	assert_true(touched, "the police car went for the player's car")


func test_leave_drives_away() -> void:
	_player.global_position = Vector3(20 + 2.25, 0.05, 200)
	var car := _police_at(Vector2(22, 330))
	var driver: PoliceDriver = car.get_node("PoliceDriver")
	for tick in 60 * 25:
		await wait_physics_frames(1)
		if driver.arrived:
			break
	driver.leave()
	await wait_seconds(12.0)
	assert_gt(_flat(car.global_position).distance_to(_flat(_player.global_position)), 40.0)
	assert_false(car.siren)
