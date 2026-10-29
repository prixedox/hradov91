extends GutTest

var _layout: EstateLayout
var _lanes: LaneGraph
var _walk: WalkGraph
var _world: Node3D
var _player: Player
var _cam: FollowCamera
var _seat: CarSeat


func before_each() -> void:
	_layout = EstateDruzba.build()
	_layout.parked.clear()
	_world = WorldBuilder.build(_layout)
	add_child_autofree(_world)
	_lanes = LaneGraph.from_layout(_layout)
	_walk = WalkGraph.from_layout(_layout)
	_cam = FollowCamera.new()
	add_child_autofree(_cam)
	_player = Player.new()
	_player.camera_yaw_source = _cam.yaw_pivot
	add_child_autofree(_player)
	_player.global_position = Vector3(300, 0.1, 300)
	_cam.follow(_player)
	_seat = CarSeat.new()
	add_child_autofree(_seat)
	_seat.setup(_player, _cam, _world.get_node("Cars"), _walk)


## A traffic car on the longest lane, with a crate in the road 30 m ahead so it stops.
func _stopped_traffic() -> Car:
	var lane := 0
	for i in _lanes.lanes.size():
		if _lanes.lanes[i].points.size() > _lanes.lanes[lane].points.size():
			lane = i
	var info: Dictionary = _lanes.lanes[lane]
	var at: Vector2 = info.points[2]
	var car := CarBuilder.build(&"lidovka", 4)
	_world.get_node("Cars").add_child(car)
	car.global_position = Vector3(at.x, 0.3, at.y)
	car.rotation.y = atan2(-info.dir.x, -info.dir.y)
	TrafficDriver.attach(car, _lanes, lane, 4, JunctionLocks.new())
	var crate := CharacterBody3D.new()
	crate.collision_layer = Layers.BODIES
	MeshKit.add_box_shape(crate, Vector3(1.5, 1.2, 1.5), Vector3.ZERO)
	add_child_autofree(crate)
	var block: Vector2 = at + info.dir * 30.0
	crate.global_position = Vector3(block.x, 0.0, block.y)
	await wait_seconds(8.0)
	return car


func _pedestrians() -> Array:
	return _world.get_children().filter(func(n: Node) -> bool: return n is Pedestrian)


func test_carjack_stopped_traffic() -> void:
	var car := await _stopped_traffic()
	assert_lt(car.linear_velocity.length(), 0.5, "traffic stopped for the crate")
	var traffic_driver := car.seated(Car.LEFT)
	assert_not_null(traffic_driver, "a driver sits at the wheel")
	_player.global_position = car.door_point(Car.LEFT) + Vector3.UP * 0.1
	await wait_physics_frames(3)
	_seat.use()
	assert_same(_seat.car, car, "player took the car")
	await wait_physics_frames(2)
	assert_false(is_instance_valid(traffic_driver), "the driver's seated body is gone")
	assert_not_null(car.seated(Car.LEFT), "the player sits in their place")
	assert_null(car.get_node_or_null("TrafficDriver"), "the AI driver is gone")
	assert_false(car.has_meta("traffic"))
	var peds := _pedestrians()
	assert_eq(peds.size(), 1, "the driver got out")
	if peds.size() == 1:
		assert_lt(peds[0].global_position.distance_to(car.global_position), 3.5)


func test_cannot_carjack_moving_traffic() -> void:
	var lane := 0
	var info: Dictionary = _lanes.lanes[lane]
	var at: Vector2 = info.points[0]
	var car := CarBuilder.build(&"lidovka", 4)
	_world.get_node("Cars").add_child(car)
	car.global_position = Vector3(at.x, 0.3, at.y)
	car.rotation.y = atan2(-info.dir.x, -info.dir.y)
	TrafficDriver.attach(car, _lanes, lane, 4, JunctionLocks.new())
	await wait_seconds(3.0)
	assert_gt(car.linear_velocity.length(), CarSeat.MAX_ENTER_SPEED)
	_player.global_position = car.door_point(Car.LEFT) + Vector3.UP * 0.1
	await wait_physics_frames(1)
	_seat.use()
	assert_null(_seat.car)
	assert_not_null(car.get_node_or_null("TrafficDriver"))


func test_ejected_driver_is_clear() -> void:
	var car := await _stopped_traffic()
	_player.global_position = car.door_point(Car.LEFT) + Vector3.UP * 0.1
	await wait_physics_frames(3)
	_seat.use()
	await wait_physics_frames(2)
	var peds := _pedestrians()
	assert_eq(peds.size(), 1)
	if peds.size() != 1:
		return
	var ped: Pedestrian = peds[0]
	var q := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = Player.HEIGHT
	capsule.radius = Player.RADIUS - 0.05
	q.shape = capsule
	q.transform = Transform3D(Basis.IDENTITY, ped.global_position + Vector3.UP * (Player.HEIGHT / 2.0 + 0.05))
	q.collision_mask = Layers.WORLD | Layers.VEHICLES
	assert_true(get_tree().root.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty(), "driver stands clear of the car and walls")
	assert_true(ped.brain.is_fleeing())
	await wait_seconds(3.0)
	assert_gt(ped.global_position.distance_to(car.global_position), 6.0, "and runs off")
