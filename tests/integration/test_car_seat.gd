extends GutTest

const MOVES := ["move_forward", "move_back", "move_left", "move_right", "handbrake"]

var _player: Player
var _cam: FollowCamera
var _cars: Node3D
var _seat: CarSeat


func before_each() -> void:
	add_child_autofree(WorldBuilder.build(EstateDruzba.build()))
	_cam = FollowCamera.new()
	add_child_autofree(_cam)
	_player = Player.new()
	_player.camera_yaw_source = _cam.yaw_pivot
	add_child_autofree(_player)
	_cam.follow(_player)
	_cars = Node3D.new()
	add_child_autofree(_cars)
	_seat = CarSeat.new()
	add_child_autofree(_seat)
	_seat.setup(_player, _cam, _cars)


func after_each() -> void:
	for a: String in MOVES:
		Input.action_release(a)


func _park(pos: Vector3, yaw := 0.0) -> Car:
	var car := CarBuilder.build(&"hranatka", 2)
	_cars.add_child(car)
	car.global_position = pos
	car.rotation.y = yaw
	await wait_physics_frames(40)
	return car


func _stand_at(point: Vector3) -> void:
	_player.global_position = Vector3(point.x, 0.1, point.z)
	await wait_physics_frames(5)


func test_enter_from_driver_side() -> void:
	var car := await _park(Vector3(200, 0.3, 230))
	await _stand_at(car.door_point(Car.LEFT))
	_seat.use()
	assert_same(_seat.car, car)
	assert_true(car.occupied)
	assert_false(_player.visible, "player hidden while driving")


func test_enter_from_passenger_side() -> void:
	var car := await _park(Vector3(200, 0.3, 230))
	await _stand_at(car.door_point(Car.RIGHT))
	_seat.use()
	assert_same(_seat.car, car)


func test_too_far_does_nothing() -> void:
	var car := await _park(Vector3(200, 0.3, 230))
	await _stand_at(car.door_point(Car.LEFT) + Vector3(-3, 0, 0))
	_seat.use()
	assert_null(_seat.car)
	assert_false(car.occupied)


func test_cannot_enter_moving_car() -> void:
	var car := await _park(Vector3(200, 0.3, 230))
	car.launch(-car.global_basis.z * 6.0)
	await wait_physics_frames(1)
	await _stand_at(car.door_point(Car.LEFT))
	assert_gt(car.linear_velocity.length(), CarSeat.MAX_ENTER_SPEED)
	_seat.use()
	assert_null(_seat.car)


func test_cannot_enter_wrecked_car() -> void:
	var car := await _park(Vector3(200, 0.3, 230))
	car.damage.wreck()
	await _stand_at(car.door_point(Car.LEFT))
	_seat.use()
	assert_null(_seat.car)


func test_exit_puts_player_left() -> void:
	var car := await _park(Vector3(200, 0.3, 230))
	await _stand_at(car.door_point(Car.LEFT))
	_seat.use()
	assert_not_null(car.seated(Car.LEFT), "the player sits at the wheel")
	await wait_physics_frames(10)
	assert_lt(car.doors[0].rotation.y, -0.3, "the driver's door swung open to get in")
	_seat.use()
	assert_null(_seat.car)
	assert_false(car.occupied)
	assert_true(_player.visible)
	await wait_physics_frames(1)
	assert_null(car.seated(Car.LEFT), "nobody left at the wheel")
	var door := car.door_point(Car.LEFT)
	assert_lt(Vector2(_player.global_position.x, _player.global_position.z).distance_to(Vector2(door.x, door.z)), 0.3)
	# Getting out teleports, which waits two physics frames to make the player solid again.
	await wait_physics_frames(2)


func test_exit_blocked_left_uses_right() -> void:
	# Facing east 0.5 m from block 0's south wall (z = 74): the driver's door is against it.
	var car := await _park(Vector3(100, 0.3, 74.0 + 0.5 + 0.81), -PI / 2.0)
	await _stand_at(car.door_point(Car.RIGHT))
	_seat.use()
	await wait_physics_frames(10)
	_seat.use()
	assert_null(_seat.car, "got out")
	var door := car.door_point(Car.RIGHT)
	assert_lt(Vector2(_player.global_position.x, _player.global_position.z).distance_to(Vector2(door.x, door.z)), 0.3)
	assert_gt(_player.global_position.z, 74.0)


func test_boxed_in_car_exits_front_or_back() -> void:
	# A wall on the left and another car on the right: get out over the bonnet or boot.
	var car := await _park(Vector3(100, 0.3, 74.0 + 0.5 + 0.81), -PI / 2.0)
	await _stand_at(car.door_point(Car.RIGHT))
	_seat.use()
	await wait_physics_frames(5)
	await _park(Vector3(100, 0.3, 74.0 + 0.5 + 0.81 + 1.62 + 0.4), -PI / 2.0)
	_seat.use()
	assert_null(_seat.car, "got out")
	assert_gt(_player.global_position.z, 74.0, "not inside the block")
	assert_gt(Vector2(_player.global_position.x - 100, 0).length(), 1.5, "out past the bonnet or boot")


func test_wrecked_boxed_in_car_still_lets_player_out() -> void:
	var car := await _park(Vector3(100, 0.3, 74.0 + 0.5 + 0.81), -PI / 2.0)
	await _stand_at(car.door_point(Car.RIGHT))
	_seat.use()
	await wait_physics_frames(5)
	await _park(Vector3(100, 0.3, 74.0 + 0.5 + 0.81 + 1.62 + 0.4), -PI / 2.0)
	car.damage.wreck()
	await wait_physics_frames(2)
	_seat.use()
	assert_null(_seat.car, "a wreck never traps the player")


func test_exit_onto_kerb() -> void:
	# Facing north on the west ring road, right wheels against the inner pavement,
	# with another car alongside on the left: the only door is onto the kerb.
	var kerb_x := 20.0 + EstateDruzba.RING_WIDTH / 2.0
	var car := await _park(Vector3(kerb_x - 0.81 - 0.3, 0.3, 300))
	await _park(Vector3(kerb_x - 0.81 - 0.3 - 1.62 - 0.4, 0.3, 300))
	await _stand_at(car.door_point(Car.RIGHT) + Vector3(-0.3, 0, 0))
	_seat.use()
	assert_same(_seat.car, car)
	await wait_physics_frames(5)
	_seat.use()
	assert_null(_seat.car, "got out onto the pavement")
	assert_gt(_player.global_position.x, kerb_x, "on the kerb side")
	await wait_physics_frames(30)
	assert_gte(_player.global_position.y, GroundBuilder.KERB_HEIGHT - 0.05, "standing on the pavement, not in it")


func test_drive_with_keys() -> void:
	var car := await _park(Vector3(20, 0.3, 360))
	await _stand_at(car.door_point(Car.RIGHT))
	_seat.use()
	var start := car.global_position
	Input.action_press("move_forward")
	await wait_seconds(3.0)
	Input.action_release("move_forward")
	assert_gt(start.distance_to(car.global_position), 15.0)
	assert_lt(_player.global_position.distance_to(car.global_position), 1.0, "player rides along")


func test_camera_aligns_behind_car() -> void:
	var car := await _park(Vector3(20, 0.3, 360))
	await _stand_at(car.door_point(Car.RIGHT))
	_seat.use()
	_cam.yaw = car.global_rotation.y + PI / 2.0
	Input.action_press("move_forward")
	await wait_seconds(4.0)
	Input.action_release("move_forward")
	assert_lt(absf(angle_difference(_cam.yaw, car.global_rotation.y)), 0.2)


func test_diving_out_of_a_moving_car_hurts_and_floors_the_player_while_the_car_runs_on() -> void:
	var car := await _park(Vector3(20, 0.3, 360))
	await _stand_at(car.door_point(Car.RIGHT))
	_seat.use()
	Input.action_press("move_forward")
	await wait_seconds(2.5)
	Input.action_release("move_forward")
	var speed := car.linear_velocity.length()
	assert_gt(speed, 8.0, "the car is going fast enough to make it a dive")
	_seat.use()
	assert_null(_seat.car, "out at speed")
	assert_false(car.occupied)
	assert_true(_player.is_tumbling())
	assert_lt(_player.health.hp, 100.0, "the road hurts")
	assert_gt(_player.health.hp, 50.0, "but a dive at town speed does not come close to killing")
	var left_at := car.global_position
	await wait_seconds(0.5)
	assert_gt(car.global_position.distance_to(left_at), 2.0, "the empty car rolls on")
	await wait_seconds(Player.TUMBLE_DOWN_S + BodyMesh.GET_UP_S)
	assert_false(_player.is_tumbling(), "back on their feet")
	assert_gt(_player.global_position.distance_to(car.global_position), 2.0, "not run over by their own car")
