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
	await wait_physics_frames(10)
	_seat.use()
	assert_null(_seat.car)
	assert_false(car.occupied)
	assert_true(_player.visible)
	var door := car.door_point(Car.LEFT)
	assert_lt(Vector2(_player.global_position.x, _player.global_position.z).distance_to(Vector2(door.x, door.z)), 0.3)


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


func test_exit_refused_when_both_sides_blocked() -> void:
	var car := await _park(Vector3(100, 0.3, 74.0 + 0.5 + 0.81), -PI / 2.0)
	await _stand_at(car.door_point(Car.RIGHT))
	_seat.use()
	await wait_physics_frames(5)
	await _park(Vector3(100, 0.3, 74.0 + 0.5 + 0.81 + 1.62 + 0.4), -PI / 2.0)
	_seat.use()
	assert_same(_seat.car, car, "still in the car")
	assert_false(_player.visible)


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
