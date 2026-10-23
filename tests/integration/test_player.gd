extends GutTest

const ACTIONS := ["move_forward", "move_back", "move_left", "move_right", "sprint", "walk", "jump"]

var _layout: EstateLayout
var _yaw: Node3D
var _player: Player


func before_each() -> void:
	_layout = EstateDruzba.build()
	add_child_autofree(WorldBuilder.build(_layout))
	_yaw = Node3D.new()
	add_child_autofree(_yaw)
	_player = Player.new()
	_player.camera_yaw_source = _yaw
	add_child_autofree(_player)


func after_each() -> void:
	for a: String in ACTIONS:
		Input.action_release(a)


func _place(pos: Vector3, yaw: float) -> void:
	_player.global_position = pos
	_yaw.rotation.y = yaw
	await wait_physics_frames(5)


func _hold(action: String, seconds: float) -> void:
	Input.action_press(action)
	await wait_seconds(seconds)
	Input.action_release(action)


func test_walks_forward() -> void:
	await _place(_layout.spawn + Vector3.UP * 0.1, PI)
	var start := _player.global_position
	await _hold("move_forward", 2.0)
	assert_gte(start.distance_to(_player.global_position), 7.0)


func test_walks_up_kerb() -> void:
	# On the north ring road, 1 m short of the inner pavement, facing south (+Z).
	var kerb_z := 20.0 + EstateDruzba.RING_WIDTH / 2.0
	await _place(Vector3(100, 0.05, kerb_z - 1.0), PI)
	var start_z := _player.global_position.z
	var max_y := 0.0
	Input.action_press("move_forward")
	for i in 90:
		await wait_physics_frames(1)
		max_y = maxf(max_y, _player.global_position.y)
	Input.action_release("move_forward")
	assert_gte(max_y, 0.1, "climbed onto the pavement")
	assert_gte(_player.global_position.z - start_z, 2.0, "kept moving past the kerb")


func test_cannot_enter_block() -> void:
	# South of block 0 (rect ends at z = 74), walking north into its wall.
	await _place(Vector3(100, 0.1, 80), 0.0)
	await _hold("move_forward", 3.0)
	assert_gte(_player.global_position.z, 74.0)


func test_stays_on_ground() -> void:
	await _place(_layout.spawn + Vector3.UP * 0.1, 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var min_y := 0.0
	Input.action_press("move_forward")
	for second in 60:
		_yaw.rotation.y = rng.randf() * TAU
		if rng.randf() < 0.5:
			Input.action_press("sprint")
		else:
			Input.action_release("sprint")
		for f in 60:
			if f == 30 and rng.randf() < 0.3:
				Input.action_press("jump")
			elif f == 32:
				Input.action_release("jump")
			await wait_physics_frames(1)
			min_y = minf(min_y, _player.global_position.y)
	Input.action_release("move_forward")
	assert_gt(min_y, -0.5)


func test_input_disabled_stands_still() -> void:
	await _place(_layout.spawn + Vector3.UP * 0.1, PI)
	_player.set_input_enabled(false)
	var start := _player.global_position
	await _hold("move_forward", 1.0)
	assert_lt(Vector2(start.x, start.z).distance_to(Vector2(_player.global_position.x, _player.global_position.z)), 0.05)


func test_walks_onto_tram_bed() -> void:
	# The tram bed (top 0.15 m) is taller than a kerb: the capsule alone sticks on it.
	var bed_z: float = _layout.tram_track.from.y - GroundBuilder.TRAM_BED.x / 2.0
	await _place(Vector3(150, 0.05, bed_z - 1.5), PI)
	var start_z := _player.global_position.z
	var max_y := 0.0
	Input.action_press("move_forward")
	for i in 60:
		await wait_physics_frames(1)
		max_y = maxf(max_y, _player.global_position.y)
	Input.action_release("move_forward")
	assert_gte(max_y, GroundBuilder.TRAM_BED.y - 0.01, "climbed onto the tram bed")
	assert_gte(_player.global_position.z - start_z, 3.0, "kept walking across it")
