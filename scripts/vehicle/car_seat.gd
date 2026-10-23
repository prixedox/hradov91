class_name CarSeat
extends Node
## Getting into and out of cars. On foot, `use` takes the nearest standing car
## within reach of a door; driving, `use` gets out on the first free side.

signal entered(car: Car)
signal exited(car: Car)

const ENTER_REACH := 2.0
const MAX_ENTER_SPEED := 2.0
const CHASE_HEIGHT := 1.4
const CHASE_ARM := 6.5

## The car being driven, or null on foot.
var car: Car

var _player: Player
var _camera: FollowCamera
var _cars: Node3D


func setup(player: Player, camera: FollowCamera, cars: Node3D) -> void:
	_player = player
	_camera = camera
	_cars = cars


func use() -> void:
	if car:
		_try_exit()
	else:
		_try_enter()


func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("use"):
		use()
	if car == null:
		return
	car.set_controls(
		Input.get_action_strength("move_forward"),
		Input.get_action_strength("move_back"),
		Input.get_action_strength("move_left") - Input.get_action_strength("move_right"),
		Input.is_action_pressed("handbrake"))
	_player.global_position = car.global_position


func _try_enter() -> void:
	var best: Car = null
	var best_d := ENTER_REACH
	for c: Car in _cars.get_children():
		if c.is_wrecked() or c.linear_velocity.length() > MAX_ENTER_SPEED:
			continue
		for side: int in [Car.LEFT, Car.RIGHT]:
			var d := _flat_distance(_player.global_position, c.door_point(side))
			if d <= best_d:
				best = c
				best_d = d
	if best == null:
		return
	car = best
	car.occupied = true
	_player.set_driving(true)
	_camera.follow(car)
	_camera.set_profile(CHASE_HEIGHT, CHASE_ARM)
	_camera.auto_align = true
	entered.emit(car)


func _try_exit() -> void:
	if car.linear_velocity.length() > MAX_ENTER_SPEED:
		return
	for side: int in [Car.LEFT, Car.RIGHT]:
		var door := car.door_point(side)
		if _is_free(door):
			var left := car
			car.set_controls(0, 0, 0, false)
			car.occupied = false
			car = null
			_player.global_position = door + Vector3.UP * 0.1
			_player.set_driving(false)
			_camera.follow(_player)
			_camera.set_profile(FollowCamera.TARGET_HEIGHT, FollowCamera.ARM_LENGTH)
			_camera.auto_align = false
			exited.emit(left)
			return


## True when a standing player fits at `door` without touching the world or another car.
func _is_free(door: Vector3) -> bool:
	var capsule := CapsuleShape3D.new()
	capsule.height = Player.HEIGHT
	capsule.radius = Player.RADIUS
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = capsule
	q.transform = Transform3D(Basis.IDENTITY, Vector3(door.x, door.y + 0.15 + Player.HEIGHT / 2.0, door.z))
	q.collision_mask = Layers.WORLD | Layers.VEHICLES
	q.exclude = [car.get_rid()]
	return _player.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
