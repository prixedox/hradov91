extends GutTest

var _layout: EstateLayout
var _player: Player
var _cam: FollowCamera
var _arsenal: Arsenal
var _sfx: Sfx


func before_each() -> void:
	_layout = EstateDruzba.build()
	_layout.parked.clear()
	add_child_autofree(WorldBuilder.build(_layout))
	_sfx = Sfx.new()
	add_child_autofree(_sfx)
	_sfx.setup(func(pos: Vector3) -> StringName: return GroundBuilder.footing(_layout, pos))
	_cam = FollowCamera.new()
	add_child_autofree(_cam)
	_player = Player.new()
	_player.camera_yaw_source = _cam.yaw_pivot
	add_child_autofree(_player)
	_player.global_position = Vector3(250, 0.05, 230)
	_cam.follow(_player)
	_cam.camera.make_current()
	_arsenal = Arsenal.new()
	_player.add_child(_arsenal)
	_arsenal.setup(_player, _cam)
	await wait_physics_frames(5)


func after_each() -> void:
	for a: String in ["fire", "reload", "move_forward"]:
		Input.action_release(a)
	Engine.time_scale = 1.0


func test_a_shot_sounds_at_the_muzzle_and_where_it_lands() -> void:
	_arsenal.give(&"pistol", 12)
	_arsenal.select(&"pistol")
	Input.action_press("fire")
	await wait_physics_frames(2)
	Input.action_release("fire")
	assert_has(_sfx.sounding(), &"shot_pistol")


func test_impacts_sound_by_what_was_hit() -> void:
	var at := _player.global_position + Vector3(2, 0, 0)
	ImpactFx.hit(self, at, Vector3.UP, null)
	assert_has(_sfx.sounding(), &"impact_dust")
	var car := CarBuilder.build(&"hranatka", 1)
	add_child_autofree(car)
	ImpactFx.hit(self, at, Vector3.UP, car)
	assert_has(_sfx.sounding(), &"impact_metal")
	ImpactFx.hit(self, at, Vector3.UP, _player)
	assert_has(_sfx.sounding(), &"impact_flesh")


func test_reload_clicks() -> void:
	_arsenal.give(&"vosa", 40)
	_arsenal.select(&"vosa")
	Input.action_press("fire")
	await wait_physics_frames(4)
	Input.action_release("fire")
	Input.action_press("reload")
	await wait_physics_frames(2)
	assert_has(_sfx.sounding(), &"reload_vosa")
	assert_has(_sfx.sounding(), &"shot_vosa")


func test_switching_weapons_cuts_the_reload_short() -> void:
	_arsenal.give(&"vosa", 40)
	_arsenal.select(&"vosa")
	Input.action_press("fire")
	await wait_physics_frames(4)
	Input.action_release("fire")
	Input.action_press("reload")
	await wait_physics_frames(2)
	Input.action_release("reload")
	assert_has(_sfx.sounding(), &"reload_vosa")
	_arsenal.select(&"fists")
	assert_does_not_have(_sfx.sounding(), &"reload_vosa")


func test_swinging_the_bat_whooshes() -> void:
	_arsenal.give(&"bat")
	_arsenal.select(&"bat")
	Input.action_press("fire")
	await wait_physics_frames(2)
	assert_has(_sfx.sounding(), &"swing_bat")


func test_walking_makes_footsteps() -> void:
	Input.action_press("move_forward")
	# A step sounds for a fraction of a second, so listen through the walk, not at one instant.
	var steps := 0
	for i in 60:
		await wait_physics_frames(1)
		steps += _sfx.sounding().filter(func(s: StringName) -> bool: return String(s).begins_with("step_")).size()
	assert_gt(steps, 0, "steps while walking")


func test_only_the_nearest_engines_run() -> void:
	var cars: Array[Car] = []
	for i in CarAudio.MAX_ENGINES + 3:
		var car := CarBuilder.build(&"lidovka", i)
		add_child_autofree(car)
		car.global_position = _player.global_position + Vector3(4.0 + i * 5.0, 0.5, 6.0)
		car.occupied = true
		cars.append(car)
	await wait_physics_frames(5)
	assert_eq(CarAudio.running_count(), CarAudio.MAX_ENGINES)
	for i in cars.size():
		var audio: CarAudio = cars[i].get_node("Audio")
		assert_eq(audio.is_engine_on(), i < CarAudio.MAX_ENGINES, "car %d, %.0f m away" % [i, 4.0 + i * 5.0])
	cars[0].occupied = false
	await wait_physics_frames(2)
	assert_true((cars[CarAudio.MAX_ENGINES].get_node("Audio") as CarAudio).is_engine_on(), "the next nearest takes the free slot")


func test_engine_pitch_climbs_as_the_car_speeds_up() -> void:
	var car := CarBuilder.build(&"dvoutaktka", 1)
	add_child_autofree(car)
	car.global_position = Vector3(20, 0.3, 360)
	car.occupied = true
	_cam.follow(car)
	await wait_physics_frames(30)
	var engine: AudioStreamPlayer3D = car.get_node("Audio")._engine
	var idle := engine.pitch_scale
	car.set_controls(1.0, 0.0, 0.0, false)
	await wait_seconds(1.5)
	assert_gt(engine.pitch_scale, idle * 1.4, "revs rise on the throttle")
	assert_gt(car.forward_speed(), 3.0)


func test_siren_crash_and_doors() -> void:
	var car := CarBuilder.build_police(1)
	add_child_autofree(car)
	car.global_position = _player.global_position + Vector3(5, 0.5, 0)
	await wait_physics_frames(2)
	var audio: CarAudio = car.get_node("Audio")
	car.siren = true
	await wait_physics_frames(2)
	assert_true(audio.is_siren_on())
	car.siren = false
	await wait_physics_frames(2)
	assert_false(audio.is_siren_on())
	car.crashed.emit(15.0)
	car.crashed.emit(15.0)
	assert_eq(_sfx.sounding().count(&"crash_heavy"), 1, "one knock, one thump")
	car.swing_door(Car.LEFT)
	assert_has(_sfx.sounding(), &"door_open")
	await wait_seconds(1.2)
	assert_has(_sfx.sounding(), &"door_close")


func test_slow_motion_dulls_the_world() -> void:
	var sfx_bus := AudioServer.get_bus_index(AudioBuses.SFX)
	Engine.time_scale = FateScreen.SLOW_MOTION
	await wait_process_frames(2)
	assert_true(AudioServer.is_bus_effect_enabled(sfx_bus, AudioBuses.LOWPASS))
	assert_lt((AudioServer.get_bus_effect(sfx_bus, AudioBuses.PITCH) as AudioEffectPitchShift).pitch_scale, 1.0)
	Engine.time_scale = 1.0
	await wait_process_frames(2)
	assert_false(AudioServer.is_bus_effect_enabled(sfx_bus, AudioBuses.LOWPASS), "off again at full speed")
