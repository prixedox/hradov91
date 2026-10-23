class_name FollowCamera
extends Node3D
## Third-person orbit camera: yaw pivot -> pitch pivot -> spring arm -> camera.
## The spring arm shortens against world geometry so walls never hide the player.

const TARGET_HEIGHT := 1.6
const ARM_LENGTH := 4.5
const ARM_MARGIN := 0.25
const PITCH_MIN_DEG := -60.0
const PITCH_MAX_DEG := 35.0
const MOUSE_RADIANS_PER_PIXEL := 0.0025
const FOLLOW_RATE := 12.0
const FOV_DEG := 70.0

var sensitivity := 1.0
var yaw := 0.0:
	set(v):
		yaw = wrapf(v, -PI, PI)
		if yaw_pivot:
			yaw_pivot.rotation.y = yaw
var pitch := deg_to_rad(-15.0):
	set(v):
		pitch = clampf(v, deg_to_rad(PITCH_MIN_DEG), deg_to_rad(PITCH_MAX_DEG))
		if _pitch_pivot:
			_pitch_pivot.rotation.x = pitch

var yaw_pivot: Node3D
var camera: Camera3D
var _pitch_pivot: Node3D
var _arm: SpringArm3D
var _target: Node3D


func _init() -> void:
	name = "FollowCamera"
	top_level = true
	yaw_pivot = Node3D.new()
	yaw_pivot.name = "Yaw"
	add_child(yaw_pivot)
	_pitch_pivot = Node3D.new()
	_pitch_pivot.name = "Pitch"
	yaw_pivot.add_child(_pitch_pivot)
	_arm = SpringArm3D.new()
	_arm.name = "Arm"
	_arm.spring_length = ARM_LENGTH
	_arm.collision_mask = Layers.WORLD
	_arm.margin = ARM_MARGIN
	var sphere := SphereShape3D.new()
	sphere.radius = ARM_MARGIN
	_arm.shape = sphere
	_pitch_pivot.add_child(_arm)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = FOV_DEG
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_arm.add_child(camera)
	yaw = yaw
	pitch = pitch


func follow(target: Node3D) -> void:
	_target = target
	global_position = target.global_position + Vector3.UP * TARGET_HEIGHT


## Mouse motion in pixels: right turns right, down looks down.
func look(relative: Vector2) -> void:
	yaw -= relative.x * MOUSE_RADIANS_PER_PIXEL * sensitivity
	pitch -= relative.y * MOUSE_RADIANS_PER_PIXEL * sensitivity


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative)


func _physics_process(delta: float) -> void:
	if _target == null:
		return
	var goal := _target.global_position + Vector3.UP * TARGET_HEIGHT
	global_position = global_position.lerp(goal, 1.0 - exp(-FOLLOW_RATE * delta))
