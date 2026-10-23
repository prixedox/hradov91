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
## Auto-align: after this long without mouse input, ease back behind a moving target.
const ALIGN_IDLE_S := 1.5
const ALIGN_MIN_SPEED := 3.0
const ALIGN_RATE := 2.5

## Over-the-shoulder framing while aiming.
const AIM_HEIGHT := 1.55
const AIM_ARM := 2.2
const AIM_SHOULDER := 0.6

## Swing behind the target when it moves and the mouse is idle (used for driving).
var auto_align := false
var target_height := TARGET_HEIGHT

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
var _idle_s := 0.0
var _last_target_pos := Vector3.ZERO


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
	global_position = target.global_position + Vector3.UP * target_height
	_last_target_pos = target.global_position


func set_aim(on: bool) -> void:
	if on:
		set_profile(AIM_HEIGHT, AIM_ARM)
		_arm.position.x = AIM_SHOULDER
	else:
		set_profile(TARGET_HEIGHT, ARM_LENGTH)
		_arm.position.x = 0.0


## Camera framing: on foot (TARGET_HEIGHT, ARM_LENGTH) or behind a car.
func set_profile(height: float, arm_length: float) -> void:
	target_height = height
	_arm.spring_length = arm_length


## Mouse motion in pixels: right turns right, down looks down.
func look(relative: Vector2) -> void:
	_idle_s = 0.0
	yaw -= relative.x * MOUSE_RADIANS_PER_PIXEL * sensitivity
	pitch -= relative.y * MOUSE_RADIANS_PER_PIXEL * sensitivity


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative)


func _physics_process(delta: float) -> void:
	if _target == null:
		return
	var goal := _target.global_position + Vector3.UP * target_height
	global_position = global_position.lerp(goal, 1.0 - exp(-FOLLOW_RATE * delta))
	var speed := (_target.global_position - _last_target_pos).length() / delta
	_last_target_pos = _target.global_position
	_idle_s += delta
	if auto_align and _idle_s >= ALIGN_IDLE_S and speed > ALIGN_MIN_SPEED:
		var behind := _target.global_rotation.y
		yaw += clampf(angle_difference(yaw, behind), -ALIGN_RATE * delta, ALIGN_RATE * delta)
