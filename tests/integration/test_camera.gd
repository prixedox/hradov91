extends GutTest

var _player: Player
var _cam: FollowCamera


func before_each() -> void:
	add_child_autofree(WorldBuilder.build(EstateDruzba.build()))
	_cam = FollowCamera.new()
	add_child_autofree(_cam)
	_player = Player.new()
	_player.camera_yaw_source = _cam.yaw_pivot
	add_child_autofree(_player)
	_cam.follow(_player)


func after_each() -> void:
	Input.action_release("move_forward")


func _head() -> Vector3:
	return _player.global_position + Vector3.UP * FollowCamera.TARGET_HEIGHT


func test_camera_pulls_in_at_wall() -> void:
	# Block 0's south wall is at z = 74; the player stands just south of it and the
	# camera looks south, so its arm points north into the wall.
	_player.global_position = Vector3(100, 0.05, 75.0)
	_cam.yaw = PI
	await wait_physics_frames(60)
	var cam_pos := _cam.camera.global_position
	assert_lt(cam_pos.distance_to(_head()), 1.5)
	assert_gt(cam_pos.z, 74.0, "camera stays outside the block")


func test_full_arm_in_the_open() -> void:
	_player.global_position = Vector3(200, 0.05, 230)
	await wait_physics_frames(60)
	assert_almost_eq(_cam.camera.global_position.distance_to(_head()), FollowCamera.ARM_LENGTH, 0.3)


func test_pitch_clamped() -> void:
	_cam.look(Vector2(0, 1e6))
	assert_almost_eq(_cam.pitch, deg_to_rad(FollowCamera.PITCH_MIN_DEG), 0.0001)
	_cam.look(Vector2(0, -1e6))
	assert_almost_eq(_cam.pitch, deg_to_rad(FollowCamera.PITCH_MAX_DEG), 0.0001)


func test_move_relative_to_camera() -> void:
	_player.global_position = Vector3(200, 0.05, 230)
	_cam.yaw = PI / 2.0
	await wait_physics_frames(5)
	var start := _player.global_position
	Input.action_press("move_forward")
	await wait_seconds(1.0)
	Input.action_release("move_forward")
	var moved := (_player.global_position - start) * Vector3(1, 0, 1)
	var forward := -_cam.camera.global_basis.z * Vector3(1, 0, 1)
	assert_gt(moved.normalized().dot(forward.normalized()), 0.95)
	assert_gt(moved.length(), 3.0)
