class_name Player
extends CharacterBody3D
## The player on foot. Movement is relative to `camera_yaw_source`'s yaw.

const HEIGHT := 1.8
const RADIUS := 0.35
const TURN_RATE := 12.0

@export var camera_yaw_source: Node3D

var _input_enabled := true
var _body: BodyMesh


func _init() -> void:
	name = "Player"
	collision_layer = Layers.BODIES
	collision_mask = Layers.WORLD
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50.0)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = HEIGHT
	capsule.radius = RADIUS
	shape.shape = capsule
	shape.position.y = HEIGHT / 2.0
	add_child(shape)
	_body = BodyMesh.build(0)
	add_child(_body)


func set_input_enabled(on: bool) -> void:
	_input_enabled = on


func _physics_process(delta: float) -> void:
	var wish := _wish_dir()
	var gait := FootMotor.Gait.RUN
	if _input_enabled and Input.is_action_pressed("sprint"):
		gait = FootMotor.Gait.SPRINT
	elif _input_enabled and Input.is_action_pressed("walk"):
		gait = FootMotor.Gait.WALK
	var jump := _input_enabled and Input.is_action_just_pressed("jump")
	velocity = FootMotor.step(velocity, wish, gait, is_on_floor(), jump, delta)
	move_and_slide()
	var flat := Vector3(velocity.x, 0, velocity.z)
	_body.set_speed(flat.length() if is_on_floor() else 0.0)
	if wish != Vector3.ZERO:
		var target := atan2(-wish.x, -wish.z)
		_body.rotation.y = lerp_angle(_body.rotation.y, target, 1.0 - exp(-TURN_RATE * delta))


func _wish_dir() -> Vector3:
	if not _input_enabled:
		return Vector3.ZERO
	var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var yaw := camera_yaw_source.global_rotation.y if camera_yaw_source else 0.0
	var dir := Vector3(v.x, 0, v.y).rotated(Vector3.UP, yaw)
	return dir.normalized() if dir.length() > 1.0 else dir

