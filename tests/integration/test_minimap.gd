extends GutTest

var _layout: EstateLayout
var _world: Node3D
var _player: Player
var _cam: FollowCamera
var _wanted: Wanted
var _police: PoliceDispatch
var _map: Minimap


func before_each() -> void:
	_layout = EstateDruzba.build()
	_layout.parked.clear()
	_world = WorldBuilder.build(_layout)
	add_child_autofree(_world)
	_cam = FollowCamera.new()
	add_child_autofree(_cam)
	_player = Player.new()
	_player.camera_yaw_source = _cam.yaw_pivot
	add_child_autofree(_player)
	_player.set_input_enabled(false)
	_cam.follow(_player)
	_wanted = Wanted.new()
	var log := CrimeLog.new()
	add_child_autofree(log)
	_police = PoliceDispatch.new()
	add_child_autofree(_police)
	_police.setup(_world.get_node("Cars"), LaneGraph.from_layout(_layout), _player, _wanted, log)
	var ui := CanvasLayer.new()
	add_child_autofree(ui)
	_map = Minimap.new()
	ui.add_child(_map)
	_map.setup(_layout, _player, _cam, _police, _world.get_node("Pickups"), _wanted)


func test_minimap_draws_without_errors_everywhere() -> void:
	for spot: Vector3 in [Vector3(5, 0.2, 5), Vector3(395, 0.2, 5), Vector3(5, 0.2, 395), Vector3(395, 0.2, 395), Vector3(200, 0.2, 230)]:
		_player.teleport(spot)
		_cam.yaw = randf() * TAU
		await wait_process_frames(5)
	pass_test("drew at every corner without errors")


func test_police_blips_listed() -> void:
	_player.teleport(Vector3(200, 0.2, 206))
	_wanted.report(Wanted.Crime.GUNFIRE)
	for half in 80:
		await wait_seconds(0.5)
		if _map.police_blips().size() > 0:
			break
	assert_gt(_map.police_blips().size(), 0, "the approaching police car shows up")
