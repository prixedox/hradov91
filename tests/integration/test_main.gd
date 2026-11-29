extends GutTest

const MAIN := preload("res://scenes/main.tscn")
const MOVES := ["move_forward", "move_back", "move_left", "move_right", "sprint", "jump"]


func after_each() -> void:
	get_tree().paused = false
	for a: String in MOVES:
		Input.action_release(a)


func _boot() -> Node:
	var main := MAIN.instantiate()
	add_child_autofree(main)
	await wait_seconds(1.0)
	return main


func test_main_boots() -> void:
	var main: Node = await _boot()
	assert_not_null(main.player)
	assert_not_null(main.camera)
	assert_lt(main.player.global_position.distance_to(main.layout.spawn), 0.5)
	assert_same(main.player.camera_yaw_source, main.camera.yaw_pivot)
	assert_true(main.camera.camera.current)


func test_focus_loss_pauses() -> void:
	var main: Node = await _boot()
	main.pause_menu.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_true(get_tree().paused)
	assert_true(main.pause_menu.is_open())
	var before: Vector3 = main.player.global_position
	Input.action_press("move_forward")
	await get_tree().create_timer(1.0, true, true).timeout
	Input.action_release("move_forward")
	assert_eq(main.player.global_position, before, "a paused player must not move")


func test_resume_unpauses() -> void:
	var main: Node = await _boot()
	main.pause_menu.open()
	main.pause_menu.close()
	assert_false(get_tree().paused)
	assert_false(main.pause_menu.is_open())


func test_soak_walk() -> void:
	var main: Node = await _boot()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1990
	var size: Vector2 = main.layout.size
	Input.action_press("move_forward")
	for second in 120:
		main.camera.yaw = rng.randf() * TAU
		if rng.randf() < 0.5:
			Input.action_press("sprint")
		else:
			Input.action_release("sprint")
		for f in 60:
			if f == 10 and rng.randf() < 0.25:
				Input.action_press("jump")
			elif f == 12:
				Input.action_release("jump")
			await wait_physics_frames(1)
			var p: Vector3 = main.player.global_position
			if p.y < -0.5 or p.x < 0.0 or p.z < 0.0 or p.x > size.x or p.z > size.y:
				fail_test("player left the estate at %s after %d s" % [p, second])
				return
	pass_test("120 s wander stayed on the estate")


func _enter_first_car(main: Node) -> Car:
	var car: Car = main.get_node("World/Cars").get_child(0)
	main.player.global_position = car.door_point(Car.LEFT) + Vector3.UP * 0.1
	await wait_physics_frames(5)
	main.seat.use()
	return car


func test_main_has_cars_and_seat() -> void:
	var main: Node = await _boot()
	assert_eq(main.get_node("World/Cars").get_child_count(), main.layout.parked.size() + Population.TRAFFIC + 1, "parked cars, traffic and the patrol car outside the police station")
	assert_not_null(main.seat)
	var car := await _enter_first_car(main)
	assert_same(main.seat.car, car)


func _press(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await wait_physics_frames(2)


func test_the_car_radio_plays_at_the_wheel_and_q_turns_the_dial() -> void:
	var main: Node = await _boot()
	assert_eq(main.music.current(), &"", "on foot the city is left to its ambience")
	await _enter_first_car(main)
	await wait_physics_frames(5)
	assert_eq(main.music.current(), &"radio_pop", "getting in turns the radio on")
	await _press("radio")
	assert_eq(main.music.current(), &"radio_brass")
	assert_eq(main.hud.message_text(), "Dechovka Hradov", "the station is named on screen")
	await _press("radio")
	assert_eq(main.music.current(), &"", "switched off")
	await _press("radio")
	main.seat.use()
	await wait_physics_frames(10)
	assert_false(main.player.is_driving())
	assert_eq(main.music.current(), &"", "the radio stays in the car")


func test_pause_while_driving() -> void:
	var main: Node = await _boot()
	var car := await _enter_first_car(main)
	Input.action_press("move_forward")
	await wait_seconds(1.0)
	main.pause_menu.open()
	var before := car.global_position
	await get_tree().create_timer(1.0, true, true).timeout
	assert_eq(car.global_position, before, "a paused car must not move")
	main.pause_menu.close()
	await wait_seconds(1.0)
	Input.action_release("move_forward")
	assert_gt(before.distance_to(car.global_position), 1.0, "driving resumes")


func test_main_populated() -> void:
	var main: Node = await _boot()
	assert_eq(main.population.pedestrians.size(), Population.PEDESTRIANS)
	assert_eq(main.population.traffic.size(), Population.TRAFFIC)
	for p in main.population.pedestrians:
		assert_gt(p.global_position.distance_to(main.layout.spawn), Population.CLEAR_OF_SPAWN - 1.0)
	for car in main.population.traffic:
		assert_eq(car.get_parent(), main.get_node("World/Cars"), "traffic can be carjacked")


func test_traffic_keeps_clear_of_player() -> void:
	var main: Node = await _boot()
	for car in main.population.traffic:
		assert_same(car.get_node("TrafficDriver").keep_clear_of, main.player)


func test_main_combat_wired() -> void:
	var main: Node = await _boot()
	assert_not_null(main.arsenal)
	assert_not_null(main.wallet)
	assert_not_null(main.hud)
	assert_eq(main.get_node("World/Pickups").get_child_count(), main.layout.pickups.size())


func test_shooting_in_main_scatters_people() -> void:
	var main: Node = await _boot()
	var ped: Pedestrian = main.population.pedestrians[0]
	main.player.teleport(ped.global_position + Vector3(3, 0.2, 0))
	await wait_physics_frames(5)
	main.arsenal.give(&"pistol", 12)
	main.arsenal.select(&"pistol")
	main.camera.pitch = deg_to_rad(30)
	Input.action_press("fire")
	await wait_physics_frames(2)
	Input.action_release("fire")
	await wait_physics_frames(2)
	var calm: Array = main.population.pedestrians.filter(func(p: Pedestrian) -> bool:
		return p.global_position.distance_to(main.player.global_position) < Arsenal.GUNSHOT_RADIUS and not p.tough and not p.brain.is_fleeing())
	assert_eq(calm.size(), 0, "everyone nearby who is not tough runs")


func test_market_sellers_stay_put_until_a_shot() -> void:
	var main: Node = await _boot()
	var sellers: Array[Pedestrian] = main.population.stallholders
	assert_eq(sellers.size(), main.layout.props.filter(func(p: Dictionary) -> bool: return p.kind == &"market_stall").size(), "one seller a stall")
	var seller := sellers[0]
	var spot := seller.global_position
	main.player.teleport(spot + Vector3(0, 0.2, 5))
	await wait_seconds(2.0)
	assert_lt(seller.global_position.distance_to(spot), 0.3, "minds the stall")
	main.population.hear(spot, 10.0)
	assert_false(seller.hold, "a shot ends the trading")


func test_pause_slider_changes_camera() -> void:
	var main: Node = await _boot()
	main.pause_menu.open()
	main.pause_menu.sensitivity_slider().value = 2.0
	assert_almost_eq(main.camera.sensitivity, 2.0, 0.001)
	main.pause_menu.close()
	var reread := Settings.new()
	assert_eq(reread.load(main.settings_path), OK)
	assert_almost_eq(reread.mouse_sensitivity, 2.0, 0.001, "saved when the menu closes")


func test_volume_slider_sets_the_mixer_and_is_saved() -> void:
	var main: Node = await _boot()
	main.pause_menu.open()
	main.pause_menu.volume_slider().value = 0.25
	assert_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(0)), 0.25, 0.001)
	main.pause_menu.close()
	var reread := Settings.new()
	assert_eq(reread.load(main.settings_path), OK)
	assert_almost_eq(reread.master_volume, 0.25, 0.001, "saved when the menu closes")
	main.pause_menu.open()
	main.pause_menu.volume_slider().value = 0.8
	main.pause_menu.close()


func test_music_slider_sets_the_music_bus_and_is_saved() -> void:
	var main: Node = await _boot()
	var bus := AudioServer.get_bus_index(AudioBuses.MUSIC)
	main.pause_menu.open()
	main.pause_menu.music_slider().value = 0.3
	assert_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(bus)), 0.3, 0.001)
	assert_almost_eq(db_to_linear(AudioServer.get_bus_volume_db(0)), main.settings.master_volume, 0.001, "the master volume is left alone")
	main.pause_menu.close()
	var reread := Settings.new()
	assert_eq(reread.load(main.settings_path), OK)
	assert_almost_eq(reread.music_volume, 0.3, 0.001, "saved when the menu closes")
	main.pause_menu.open()
	main.pause_menu.music_slider().value = 0.7
	main.pause_menu.close()


func test_fullscreen_toggle_is_saved() -> void:
	var main: Node = await _boot()
	main.pause_menu.open()
	main.pause_menu.fullscreen_toggle().button_pressed = true
	assert_true(main.settings.fullscreen)
	main.pause_menu.close()
	var reread := Settings.new()
	assert_eq(reread.load(main.settings_path), OK)
	assert_true(reread.fullscreen, "saved when the menu closes")
	main.pause_menu.open()
	main.pause_menu.fullscreen_toggle().button_pressed = false
	main.pause_menu.close()


func test_quality_list_sets_the_renderer_and_is_saved() -> void:
	var main: Node = await _boot()
	assert_eq(main.pause_menu.quality_list().selected, main.settings.quality, "the list shows the loaded quality")
	main.pause_menu.open()
	main.pause_menu.quality_list().select(Settings.Quality.LOW)
	main.pause_menu.quality_list().item_selected.emit(Settings.Quality.LOW)
	assert_eq(main.settings.quality, Settings.Quality.LOW)
	assert_false(main.sun.shadow_enabled, "LOW drops the sun's shadows")
	assert_false(main.environment.environment.glow_enabled, "LOW drops the bloom")
	assert_almost_eq(main.get_viewport().scaling_3d_scale, 0.7, 0.001)
	main.pause_menu.close()
	var reread := Settings.new()
	assert_eq(reread.load(main.settings_path), OK)
	assert_eq(reread.quality, Settings.Quality.LOW, "saved when the menu closes")
	main.pause_menu.open()
	main.pause_menu.quality_list().item_selected.emit(Settings.Quality.HIGH)
	assert_true(main.sun.shadow_enabled)
	assert_true(main.environment.environment.glow_enabled)
	assert_true(main.environment.environment.ssao_enabled, "HIGH turns on SSAO")
	main.pause_menu.quality_list().item_selected.emit(Settings.Quality.MEDIUM)
	main.pause_menu.close()


func test_first_boot_measures_and_picks_the_quality() -> void:
	DirAccess.remove_absolute(OS.get_environment("HRADOV91_SETTINGS_PATH"))
	var main := MAIN.instantiate()
	main.probe_quality_on_first_boot = true
	add_child_autofree(main)
	await wait_seconds(1.0)
	assert_eq(main.settings.quality, Settings.Quality.HIGH, "measured at HIGH")
	assert_not_null(main.get_node_or_null("QualityProbe"))
	main.settle_quality(12.0)
	assert_eq(main.settings.quality, Settings.Quality.LOW, "a slow machine gets LOW")
	assert_eq(main.pause_menu.quality_list().selected, Settings.Quality.LOW)
	assert_false(main.sun.shadow_enabled)
	var reread := Settings.new()
	assert_eq(reread.load(main.settings_path), OK, "saved, so the probe never runs again")
	assert_eq(reread.quality, Settings.Quality.LOW)
	main.get_node("QualityProbe").queue_free()
	main.settings.quality = Settings.Quality.MEDIUM
	assert_eq(main.settings.save(main.settings_path), OK, "leave the usual file for the other tests")


func test_bad_settings_are_reported_and_defaults_kept() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "mouse_sensitivity", "fast")
	assert_eq(cfg.save(OS.get_environment("HRADOV91_SETTINGS_PATH")), OK)
	var main: Node = await _boot()
	assert_almost_eq(main.settings.mouse_sensitivity, Settings.new().mouse_sensitivity, 0.001, "the default is kept")
	assert_eq(main.settings.problems.size(), 1)
	assert_string_contains(main.hud.message_text(), "neplatné")
	assert_eq(main.settings.save(main.settings_path), OK, "leave a good file for the other tests")


func test_night_brings_out_the_crickets() -> void:
	var main: Node = await _boot()
	assert_gt(main.ambience.gain(&"traffic"), 0.0, "the city hums by day")
	var day_traffic: float = main.ambience.gain(&"traffic")
	main.clock.minutes = 23 * 60.0
	await wait_seconds(2.5)
	assert_gt(main.ambience.gain(&"crickets"), 0.9)
	assert_lt(main.ambience.gain(&"traffic"), day_traffic)


func test_clock_pauses() -> void:
	var main: Node = await _boot()
	main.pause_menu.open()
	var before: float = main.clock.minutes
	await get_tree().create_timer(5.0, true, true).timeout
	assert_eq(main.clock.minutes, before, "time stands still while paused")
	main.pause_menu.close()
	await wait_seconds(2.0)
	assert_gt(main.clock.minutes, before)


func test_main_has_polish_parts() -> void:
	var main: Node = await _boot()
	assert_not_null(main.day_cycle)
	assert_not_null(main.minimap)
	assert_not_null(main.save_point)
	assert_true(main.clock.hhmm().begins_with("16:0"), "a new game starts at four in the afternoon")


func test_main_streams() -> void:
	var main: Node = await _boot()
	var spawn := Vector2(main.layout.spawn.x, main.layout.spawn.z)
	assert_true(main.streamer.is_loaded(WorldCells.cell_of(spawn)))
	assert_eq(main.world.get_node("Far").get_child_count(), main.layout.blocks.size())
	assert_gt(main.world.get_node("Cells").get_child_count(), 0)
	assert_not_null(main.car_sleeper, "far empty cars must sleep or a bigger world drowns in physics")


func test_respawn_loads_home_first() -> void:
	var main: Node = await _boot()
	# Stand in for a player far from home: nothing loaded and nothing streaming on its own.
	main.streamer.set_physics_process(false)
	main.streamer.unload_all()
	main.player.take_damage(500.0, null)
	var home: Vector3 = main.layout.spawn
	for i in int((Main.RESPAWN_DELAY + 1.0) * 60):
		await get_tree().physics_frame
		if main.player.global_position.distance_to(home) < 1.0 and not main.player.health.is_dead():
			break
	assert_lt(main.player.global_position.distance_to(home), 1.0, "back home")
	assert_true(main.streamer.is_loaded(WorldCells.cell_of(Vector2(home.x, home.z))), "home is built before the player lands in it")
	main.streamer.set_physics_process(true)
	# The landing's teleport still waits two physics frames to turn the player solid again.
	await wait_physics_frames(3)


func test_far_townspeople_come_back_behind_the_camera() -> void:
	var main: Node = await _boot()
	# The recycling itself, without the density deciding the street is already full.
	main.population.density = Callable()
	var ped: Pedestrian = main.population.pedestrians[0]
	ped.global_position = main.player.global_position + Vector3(600, 0, 0)
	for p: Pedestrian in main.population.pedestrians:
		if p != ped and p.global_position.distance_to(main.player.global_position) > Population.RECYCLE_FAR:
			p.global_position = main.player.global_position + Vector3(10, 0, 0)
	assert_true(main.population.recycle_one())
	var d := Vector2(ped.global_position.x - main.player.global_position.x, ped.global_position.z - main.player.global_position.z)
	assert_between(d.length(), Population.RECYCLE_TO.x - 1.0, Population.RECYCLE_TO.y + 1.0, "back near the player")
	var cam := main.get_viewport().get_camera_3d()
	var look := -cam.global_basis.z
	assert_lte(d.dot(Vector2(look.x, look.z)), 0.1, "behind the camera, not popping in ahead")


func test_far_traffic_comes_back_behind_the_camera() -> void:
	var main: Node = await _boot()
	var here := Vector2(main.player.global_position.x, main.player.global_position.z)
	# The pool starts round the player, so send one car off across the city first.
	var about: Array = main.population.traffic.filter(func(c: Car) -> bool: return not Population.is_parked(c))
	var car: Car = about[0]
	car.global_position = Vector3(here.x + Population.TRAFFIC_FAR + 200.0, car.global_position.y, here.y)
	# A pool of this one car: with the rest still about, the density is met and it would be
	# parked out of the world instead.
	for c: Car in main.population.traffic:
		if c != car:
			c.get_node("TrafficDriver").queue_free()
	await wait_physics_frames(2)
	assert_true(main.population.recycle_car())
	var d := Vector2(car.global_position.x, car.global_position.z) - here
	assert_between(d.length(), Population.TRAFFIC_TO.x - 1.0, Population.TRAFFIC_TO.y + 1.0, "back on a lane near the player")


func test_no_one_is_moved_in_around_a_chase() -> void:
	var main: Node = await _boot()
	main.wanted.report(Wanted.Crime.GUNFIRE)
	var ped: Pedestrian = main.population.pedestrians[0]
	var far: Vector3 = main.player.global_position + Vector3(600, 0, 0)
	ped.global_position = far
	await wait_seconds(Population.RECYCLE_EVERY_S + 1.0)
	assert_lt(ped.global_position.distance_to(far), 20.0, "the streets stay as they are while the police come")


func test_money_changes_show_under_the_total_then_fade() -> void:
	var main: Node = await _boot()
	await wait_frames(3)
	assert_eq(main.hud.money_change_text(), "", "the starting purse is not news")
	main.wallet.earn(150)
	await wait_frames(2)
	assert_eq(main.hud.money_change_text(), "+150 Kčs")
	main.wallet.pay(40)
	await wait_frames(2)
	assert_eq(main.hud.money_change_text(), "−40 Kčs")
	await wait_seconds(Hud.MONEY_DELTA_S + 0.5)
	assert_eq(main.hud.money_change_text(), "")


func test_a_teleport_fills_the_streets_there_at_once() -> void:
	var main: Node = await _boot()
	var to := Vector3(1000, 0, Hradov.AVENUE_Z + 8.0)
	main.streamer.load_now(Vector2(to.x, to.z))
	main.player.teleport(to)
	await wait_physics_frames(3)
	var near: int = main.population.pedestrians.filter(func(p: Pedestrian) -> bool:
		return not Population.is_parked(p) and p.global_position.distance_to(to) <= Population.SETTLE_TO.y + 5.0).size()
	assert_gt(near, Population.PEDESTRIANS / 4, "people about straight after the jump, not a few a round")
	await wait_physics_frames(1)
