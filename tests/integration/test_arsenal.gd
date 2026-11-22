extends GutTest

var _layout: EstateLayout
var _graph: WalkGraph
var _player: Player
var _cam: FollowCamera
var _arsenal: Arsenal


func before_each() -> void:
	_layout = EstateDruzba.build()
	_layout.parked.clear()
	add_child_autofree(WorldBuilder.build(_layout))
	_graph = WalkGraph.from_layout(_layout)
	_cam = FollowCamera.new()
	add_child_autofree(_cam)
	_player = Player.new()
	_player.camera_yaw_source = _cam.yaw_pivot
	add_child_autofree(_player)
	_player.global_position = Vector3(250, 0.05, 230)
	_cam.follow(_player)
	_arsenal = Arsenal.new()
	_player.add_child(_arsenal)
	_arsenal.setup(_player, _cam)
	await wait_physics_frames(5)


func after_each() -> void:
	for a: String in ["fire", "aim"]:
		Input.action_release(a)


func _dummy(pos: Vector3) -> Pedestrian:
	var p := Pedestrian.spawn(_graph, 0, 2)
	add_child_autofree(p)
	p.global_position = pos
	p.set_physics_process(false)
	await wait_physics_frames(2)
	return p


func _pull_trigger() -> void:
	Input.action_press("fire")
	await wait_physics_frames(2)
	Input.action_release("fire")
	await wait_physics_frames(2)


func _aim_camera_at(point: Vector3) -> void:
	Input.action_press("aim")
	await wait_physics_frames(40)
	var dir := (point - _cam.camera.global_position).normalized()
	_cam.yaw = atan2(-dir.x, -dir.z)
	_cam.pitch = asin(dir.y)
	await wait_physics_frames(20)
	dir = (point - _cam.camera.global_position).normalized()
	_cam.yaw = atan2(-dir.x, -dir.z)
	_cam.pitch = asin(dir.y)
	await wait_physics_frames(2)


func test_starts_with_fists_only() -> void:
	assert_eq(_arsenal.current, &"fists")
	assert_eq(_arsenal.owned(), [&"fists"] as Array[StringName])


func test_give_and_select() -> void:
	_arsenal.give(&"pistol", 24)
	_arsenal.select(&"pistol")
	assert_eq(_arsenal.current, &"pistol")
	assert_eq(_arsenal.states[&"pistol"].ammo_in_mag, 12)
	assert_eq(_arsenal.states[&"pistol"].reserve, 12)


func test_slot_keys_and_wheel_cycle_owned_only() -> void:
	_arsenal.select(&"bat")
	assert_eq(_arsenal.current, &"fists", "cannot select what you do not own")
	_arsenal.give(&"pistol", 12)
	_arsenal.cycle(1)
	assert_eq(_arsenal.current, &"pistol", "wheel skips the missing bat")
	_arsenal.cycle(1)
	assert_eq(_arsenal.current, &"fists")
	_arsenal.cycle(-1)
	assert_eq(_arsenal.current, &"pistol")


func test_number_keys_pick_a_group_and_step_through_it() -> void:
	_arsenal.give(&"bat")
	_arsenal.give(&"crowbar")
	_arsenal.give(&"bolt_rifle", 10)
	_arsenal.select_group(0)
	assert_eq(_arsenal.current, &"bat", "fists are in hand, so the next in the group")
	_arsenal.select_group(0)
	assert_eq(_arsenal.current, &"crowbar")
	_arsenal.select_group(0)
	assert_eq(_arsenal.current, &"fists", "round to the start")
	_arsenal.select_group(4)
	assert_eq(_arsenal.current, &"bolt_rifle", "the only rifle owned")
	_arsenal.select_group(1)
	assert_eq(_arsenal.current, &"bolt_rifle", "no pistol owned: nothing changes")


func test_crowbar_hits_harder_than_the_bat() -> void:
	_arsenal.give(&"crowbar")
	_arsenal.select(&"crowbar")
	var ped := await _dummy(Vector3(250, 0.05, 228.8))
	await _pull_trigger()
	assert_almost_eq(ped.health.hp, 100.0 - 30.0, 0.01)
	assert_true(_player._body.is_striking(), "the arm swings")


func test_bolt_rifle_drops_a_man_with_one_aimed_round_far_off() -> void:
	# Just past the playground climbing frame at z 149-151, whose rails would catch the round.
	var ped := await _dummy(Vector3(250, 0.05, 153))
	_arsenal.give(&"bolt_rifle", 10)
	_arsenal.select(&"bolt_rifle")
	await _aim_camera_at(ped.global_position + Vector3.UP * 1.2)
	await _pull_trigger()
	assert_true(ped.is_dead(), "one round at 77 m")
	assert_eq(_arsenal.states[&"bolt_rifle"].ammo_in_mag, 4)


func test_pistol_hits_pedestrian_in_crosshair() -> void:
	var ped := await _dummy(Vector3(250, 0.05, 215))
	_arsenal.give(&"pistol", 12)
	_arsenal.select(&"pistol")
	await _aim_camera_at(ped.global_position + Vector3.UP * 1.2)
	await _pull_trigger()
	assert_lt(ped.health.hp, 100.0, "the shot landed")
	assert_eq(_arsenal.states[&"pistol"].ammo_in_mag, 11)


func test_bat_hits_close_not_far() -> void:
	_arsenal.give(&"bat")
	_arsenal.select(&"bat")
	var near := await _dummy(Vector3(250, 0.05, 228.7))
	var far := await _dummy(Vector3(251, 0.05, 226.0))
	await _pull_trigger()
	assert_almost_eq(near.health.hp, 100.0 - 22.0, 0.01)
	assert_eq(far.health.hp, 100.0)


func test_attacks_play_on_the_body() -> void:
	await _pull_trigger()
	assert_true(_player._body.is_striking(), "a punch swings the arm")
	_arsenal.give(&"pistol", 12)
	_arsenal.select(&"pistol")
	assert_eq(_player._body.held, &"pistol", "the body knows what it holds")
	await wait_physics_frames(40)
	await _pull_trigger()
	assert_lt(_player._body._shot_t, BodyMesh.RECOIL_S, "a shot kicks")


func _hold_trigger(seconds: float) -> void:
	Input.action_press("fire")
	await wait_seconds(seconds)
	Input.action_release("fire")
	await wait_physics_frames(2)


func test_shotgun_blast_hits_with_several_pellets_and_floors_people_close_up() -> void:
	_arsenal.give(&"shotgun", 8)
	_arsenal.select(&"shotgun")
	var near := await _dummy(Vector3(250, 0.05, 226.5))
	await _aim_camera_at(near.global_position + Vector3.UP * 1.1)
	await _pull_trigger()
	var spec := WeaponSpecs.get_spec(&"shotgun")
	assert_lt(near.health.hp, 100.0 - spec.damage * 1.5, "more than one pellet landed")
	assert_true(near.is_down() or near.is_dead(), "and knocked him over")
	assert_eq(_arsenal.states[&"shotgun"].ammo_in_mag, 1, "one barrel spent")


func test_shotgun_hurts_less_far_away() -> void:
	_arsenal.give(&"shotgun", 8)
	_arsenal.select(&"shotgun")
	var far := await _dummy(Vector3(250, 0.05, 212))
	await _aim_camera_at(far.global_position + Vector3.UP * 1.1)
	await _pull_trigger()
	var spec := WeaponSpecs.get_spec(&"shotgun")
	assert_gt(far.health.hp, 100.0 - spec.damage * spec.pellets * 0.6, "pellets spread and weaken over 18 m")
	assert_false(far.is_down(), "too far to be knocked over")


func test_vosa_fires_while_held_and_its_spread_climbs() -> void:
	_arsenal.give(&"vosa", 40)
	_arsenal.select(&"vosa")
	await _hold_trigger(0.5)
	var vosa: WeaponState = _arsenal.states[&"vosa"]
	assert_lt(vosa.ammo_in_mag, 20 - 4, "a burst, not one shot")
	assert_gt(vosa.climb, 1.0, "the muzzle has climbed")
	await wait_seconds(1.0)
	assert_eq(vosa.climb, 0.0)


func test_knife_stabs_hard_but_only_up_close() -> void:
	_arsenal.give(&"knife")
	_arsenal.select(&"knife")
	var near := await _dummy(Vector3(250, 0.05, 229.0))
	var far := await _dummy(Vector3(251, 0.05, 227.6))
	await _pull_trigger()
	assert_almost_eq(near.health.hp, 100.0 - 30.0, 0.01)
	assert_eq(far.health.hp, 100.0, "out of a knife's reach, though a bat would get there")
	assert_true(_player._body.is_striking(), "the arm stabs")


func test_samopal_bursts_and_hits_at_range() -> void:
	var ped := await _dummy(Vector3(250, 0.05, 205))
	_arsenal.give(&"samopal", 30)
	_arsenal.select(&"samopal")
	assert_eq(_player._body.held, &"samopal")
	await _aim_camera_at(ped.global_position + Vector3.UP * 1.2)
	await _hold_trigger(0.25)
	assert_lt(ped.health.hp, 100.0, "a short burst lands at 25 m")
	assert_between(_arsenal.states[&"samopal"].ammo_in_mag, 25, 28, "a burst of a few rounds")


func test_a_thrown_grenade_floors_and_hurts_people_round_where_it_lands() -> void:
	var ped := await _dummy(Vector3(250, 0.05, 220))
	var bystander := await _dummy(Vector3(254, 0.05, 220))
	_arsenal.give(&"grenade", 2)
	_arsenal.select(&"grenade")
	var heard := []
	_arsenal.noise.connect(func(at: Vector3, _r: float) -> void: heard.append(at))
	await _aim_camera_at(ped.global_position)
	await _pull_trigger()
	assert_eq(_arsenal.states[&"grenade"].total(), 1, "one grenade gone")
	await wait_seconds(WeaponSpecs.get_spec(&"grenade").fuse + 0.5)
	assert_true(ped.is_dead() or ped.is_down(), "the target is floored")
	assert_lt(bystander.health.hp, 100.0, "the blast reaches 4 m")
	assert_eq(heard.size(), 1, "the bang is heard")


func test_a_molotov_sets_the_ground_alight_and_burns_whoever_stands_in_it() -> void:
	var ped := await _dummy(Vector3(250, 0.05, 222))
	_arsenal.give(&"molotov", 1)
	_arsenal.select(&"molotov")
	await _aim_camera_at(ped.global_position)
	await _pull_trigger()
	await wait_seconds(1.5)
	var patches := get_tree().root.find_children("BurningPatch", "", true, false)
	assert_eq(patches.size(), 1, "the bottle burst into a fire")
	if patches.is_empty():
		return
	assert_lt(patches[0].global_position.distance_to(ped.global_position), 2.5, "where it was thrown")
	await wait_seconds(1.5)
	assert_lt(ped.health.hp, 100.0, "the fire burns")
	await wait_seconds(WeaponSpecs.get_spec(&"molotov").burn_s)
	assert_false(is_instance_valid(patches[0]), "and dies out")


func test_pistol_fires_once_per_pull() -> void:
	_arsenal.give(&"pistol", 12)
	_arsenal.select(&"pistol")
	await _hold_trigger(0.8)
	assert_eq(_arsenal.states[&"pistol"].ammo_in_mag, 11)


func test_running_dry_plays_the_reload() -> void:
	_arsenal.give(&"shotgun", 8)
	_arsenal.select(&"shotgun")
	for i in 3:
		await _pull_trigger()
		await wait_seconds(0.35)
	assert_true(_arsenal.states[&"shotgun"].is_reloading())
	assert_true(_player._body.is_reloading(), "the body breaks the gun and loads shells")


func test_no_fire_while_driving_or_disabled() -> void:
	watch_signals(_arsenal)
	_arsenal.set_enabled(false)
	await _pull_trigger()
	assert_signal_not_emitted(_arsenal, "fired")
	_arsenal.set_enabled(true)
	_player.set_driving(true)
	await _pull_trigger()
	assert_signal_not_emitted(_arsenal, "fired")


func test_shot_emits_noise() -> void:
	watch_signals(_arsenal)
	_arsenal.give(&"pistol", 12)
	_arsenal.select(&"pistol")
	await _pull_trigger()
	assert_signal_emitted(_arsenal, "noise")
	assert_signal_emitted(_arsenal, "fired")


func test_aim_switches_camera_profile() -> void:
	Input.action_press("aim")
	await wait_physics_frames(3)
	assert_true(_arsenal.aiming)
	assert_almost_eq(_cam.target_height, FollowCamera.AIM_HEIGHT, 0.001)
	Input.action_release("aim")
	await wait_physics_frames(3)
	assert_false(_arsenal.aiming)
	assert_almost_eq(_cam.target_height, FollowCamera.TARGET_HEIGHT, 0.001)


func _wall(center: Vector3, size: Vector3) -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	MeshKit.add_box_shape(wall, size, Vector3(0, -size.y / 2.0, 0))
	add_child_autofree(wall)
	wall.global_position = center


func test_muzzle_follows_facing() -> void:
	_cam.yaw = PI
	Input.action_press("aim")
	await wait_physics_frames(5)
	assert_gt(_player.muzzle().z, _player.global_position.z, "facing south, the gun is south of the player")


func test_muzzle_inside_a_corner_does_not_shoot_through() -> void:
	var ped := await _dummy(Vector3(250, 0.05, 222))
	_arsenal.give(&"pistol", 12)
	_arsenal.select(&"pistol")
	await _aim_camera_at(ped.global_position + Vector3.UP * 1.2)
	_wall(_player.muzzle(), Vector3(0.5, 0.5, 0.5))
	await wait_physics_frames(2)
	await _pull_trigger()
	assert_eq(ped.health.hp, 100.0, "the box around the muzzle stops the shot")


func test_bat_does_not_hit_through_a_wall() -> void:
	_arsenal.give(&"bat")
	_arsenal.select(&"bat")
	var ped := await _dummy(Vector3(250, 0.05, 228.8))
	_wall(Vector3(250, 1.5, 229.45), Vector3(2, 3, 0.15))
	await wait_physics_frames(2)
	await _pull_trigger()
	assert_eq(ped.health.hp, 100.0)


func test_shot_never_goes_backwards_into_someone_behind() -> void:
	var behind := await _dummy(Vector3(250, 0.05, 231.3))
	var ahead := await _dummy(Vector3(250, 0.05, 215))
	_arsenal.give(&"pistol", 12)
	_arsenal.select(&"pistol")
	await _aim_camera_at(ahead.global_position + Vector3.UP * 1.2)
	behind.global_position = _cam.camera.global_position.lerp(_player.global_position, 0.5) * Vector3(1, 0, 1) + Vector3(0, 0.05, 0)
	await wait_physics_frames(2)
	await _pull_trigger()
	assert_eq(behind.health.hp, 100.0, "nobody behind the player is hit")
