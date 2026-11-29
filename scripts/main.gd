class_name Main
extends Node3D
## Builds Hradov (sídliště Družba, the old town and the industrial zone) and drops the
## player at the door of their block.

const SKY_TOP := Color("7d93a8")
const SKY_HORIZON := Color("c9c2b0")
const FOG := Color("a39d8f")
const SUN_ELEVATION_DEG := 35.0
const SUN_AZIMUTH_DEG := 40.0
## How far west of the police station's door the takeable patrol car is parked.
const PATROL_PARK_X := 18.0
const RESPAWN_DELAY := 3.0
const DEATH_PENALTY := 100
const SETTINGS_PROBLEM_S := 6.0
const TELEPORT_M := 60.0
## The pool of townspeople and traffic round the player; the density decides how many of
## them are out at once.
const PEDESTRIANS := 80
const TRAFFIC := 30
## The lock-up past the west end of the Družba garage row.
const GUN_DEALER_AT := Vector3(55, 0.02, 33.5)
const GUN_SHAKE := 0.3
const MELEE_SHAKE := 0.15
const CRASH_FULL_SHAKE := 20.0

var layout: EstateLayout
## Builds the layout at boot: the whole city; tests and the bench may swap in another.
var layout_factory: Callable = Hradov.build
var world: Node3D
var streamer: WorldStreamer
var car_sleeper: CarSleeper
var player: Player
var camera: FollowCamera
var pause_menu: PauseMenu
var seat: CarSeat
var walk_graph: WalkGraph
var lane_graph: LaneGraph
var population: Population
var wallet := Wallet.new()
var arsenal: Arsenal
var hud: Hud
var fate_screen: FateScreen
var missions: MissionRunner
var campaign: Campaign
var crime_log := CrimeLog.new()
var wanted := Wanted.new()
var police: PoliceDispatch
var clock := GameClock.new()
var weather := Weather.new()
var day_cycle: DayCycle
var environment: WorldEnvironment
var sun: DirectionalLight3D
var save_point: SavePoint
## Bureš's paint shop; null in a city without the industrial zone.
var respray: Respray
var gun_dealer: GunDealer
var snack_counter: SnackCounter
var taxi_fares: TaxiFares
var turf_fights: TurfFights
var vigilante: VigilanteJobs
var stunt_jumps: StuntJumps
var street_events: StreetEvents
var businesses: Businesses
var traffic_stops: TrafficStops
var remarks: Remarks
var grudges: Grudges
var witnesses: Witnesses
var minimap: Minimap
var world_map: WorldMap
var sfx: Sfx
var ambience: Ambience
var music: Music
var radio := CarRadio.new()
## True while the title screen holds the game behind its menu.
var on_title := false
## Where the game is saved. HRADOV91_SAVE_PATH (set by tools/test.sh) keeps test runs
## away from the player's real save; tests may also set this before _ready.
var save_path := OS.get_environment("HRADOV91_SAVE_PATH") if OS.has_environment("HRADOV91_SAVE_PATH") else "user://save.json"
var settings_path := OS.get_environment("HRADOV91_SETTINGS_PATH") if OS.has_environment("HRADOV91_SETTINGS_PATH") else "user://settings.cfg"
var settings := Settings.new()
## Picks up the saved game at boot. The title screen turns this off and loads the save
## itself, only once the player chooses to continue.
var resume_save := true
var _going_home := false
## Pavel's chosen on-foot view, restored after each drive since the car is always seen from behind.
var _first_person_wanted := false
## Where the player stood last physics frame, to notice a teleport.
var _last_xz := Vector2.INF
## The headless test runner's dummy renderer has no real frame rate to measure.
var probe_quality_on_first_boot := DisplayServer.get_name() != "headless"
var _shots := 0


func _ready() -> void:
	InputBindings.register({"map": [InputBindings.key(KEY_M)]})
	CarCatalogue.register_all()
	WeaponCatalogue.register_all()
	NightLights.clear()
	Wetness.clear()
	AudioBuses.ensure()
	# Sounds (~0.7 s) and music (~1.5 s) synthesise on workers while the city builds; nothing plays before the waits.
	var sounds := WorkerThreadPool.add_task(SoundBank.warm)
	var score := WorkerThreadPool.add_task(SoundBank.warm_music)
	layout = layout_factory.call()
	world = WorldBuilder.build_streamed(layout)
	WorkerThreadPool.wait_for_task_completion(sounds)
	WorkerThreadPool.wait_for_task_completion(score)
	if world == null:
		push_error("main: the estate layout did not build; see the WorldBuilder error above")
		return
	var env := _environment()
	add_child(env)
	environment = env
	sun = _sun()
	add_child(sun)
	day_cycle = DayCycle.new()
	add_child(day_cycle)
	day_cycle.setup(clock, env.environment, sun, weather)
	var sky_layers := SkyLayers.new()
	sky_layers.name = "SkyLayers"
	add_child(sky_layers)
	sky_layers.setup(clock, sun, weather)
	var rain := Rain.new()
	add_child(rain)
	rain.setup(weather)
	add_child(world)
	world.add_child(SkidMarks.new())
	sfx = Sfx.new()
	add_child(sfx)
	sfx.setup(func(pos: Vector3) -> StringName: return GroundBuilder.footing(layout, pos))
	ambience = Ambience.new()
	add_child(ambience)
	ambience.setup(clock, weather, layout)
	music = Music.new()
	add_child(music)
	camera = FollowCamera.new()
	add_child(camera)
	streamer = WorldStreamer.new()
	add_child(streamer)
	# The camera follows the player on foot and the car while driving.
	streamer.setup(layout, world.get_node("Cells"), camera)
	streamer.load_now(Vector2(layout.spawn.x, layout.spawn.z))
	car_sleeper = CarSleeper.new()
	add_child(car_sleeper)
	car_sleeper.setup(world.get_node("Cars"), camera)
	player = Player.new()
	player.camera_yaw_source = camera.yaw_pivot
	add_child(player)
	player.global_position = layout.spawn
	# Spawn faces away from the home block, out over the estate.
	camera.yaw = PI
	camera.follow(player)
	camera.camera.make_current()
	walk_graph = WalkGraph.from_layout(layout)
	lane_graph = LaneGraph.from_layout(layout)
	add_child(crime_log)
	population = Population.spawn(layout, walk_graph, lane_graph, 1991, world.get_node("Cars"), player, crime_log,
		PEDESTRIANS, TRAFFIC, Hradov.density, CarCatalogue.pick)
	add_child(population)
	population.wanted = wanted
	seat = CarSeat.new()
	add_child(seat)
	seat.setup(player, camera, world.get_node("Cars"), walk_graph, crime_log)
	arsenal = Arsenal.new()
	player.add_child(arsenal)
	arsenal.setup(player, camera, crime_log)
	player.died.connect(_on_player_died)
	police = PoliceDispatch.new()
	add_child(police)
	police.setup(world.get_node("Cars"), lane_graph, player, wanted, crime_log, walk_graph)
	police.busted.connect(_on_busted)
	arsenal.noise.connect(population.hear)
	arsenal.fired.connect(_on_fired)
	seat.entered.connect(func(car: Car) -> void: car.crashed.connect(_on_crashed))
	seat.exited.connect(func(car: Car) -> void: car.crashed.disconnect(_on_crashed))
	seat.entered.connect(_drive_view)
	seat.exited.connect(_foot_view)
	var ui := CanvasLayer.new()
	add_child(ui)
	hud = Hud.new()
	ui.add_child(hud)
	hud.setup(player, arsenal, wallet, wanted, clock)
	fate_screen = FateScreen.new()
	ui.add_child(fate_screen)
	fate_screen.setup(env.environment)
	minimap = Minimap.new()
	ui.add_child(minimap)
	minimap.setup(layout, player, camera, police, world.get_node("Pickups"), wanted)
	world_map = WorldMap.new()
	var cutscene := Cutscene.new()
	ui.add_child(cutscene)
	cutscene.setup(player, seat, arsenal, camera.camera)
	# Story scenes play clean, as in the genre: no radar, money or bars over them.
	cutscene.started.connect(func() -> void:
		hud.visible = false
		minimap.visible = false
		music.duck(true))
	cutscene.finished.connect(func() -> void:
		hud.visible = true
		minimap.visible = true
		music.duck(false))
	missions = MissionRunner.new()
	add_child(missions)
	var ctx := MissionContext.new(player, world)
	ctx.seat = seat
	ctx.wanted = wanted
	ctx.cutscene = cutscene
	ctx.walk = walk_graph
	ctx.arsenal = arsenal
	ctx.wallet = wallet
	ctx.clock = clock
	ctx.lanes = lane_graph
	missions.setup(ctx)
	police.busted.connect(func() -> void: missions.fail("Zatčen."))
	missions.objective_changed.connect(hud.set_objective)
	missions.countdown_changed.connect(hud.set_countdown)
	campaign = Campaign.new()
	add_child(campaign)
	campaign.setup(missions, player, world, Story.missions(layout))
	campaign.announced.connect(cutscene.announce)
	campaign.announced.connect(_sting)
	campaign.advanced.connect(func(_progress: int) -> void: autosave())
	campaign.retry_offered.connect(func(seconds: float) -> void: hud.flash_message("[E] Zkusit misi znovu", seconds))
	seat.e_claimed = func() -> bool: return missions.claims_use() or campaign.retry_pending() or gun_dealer.claims_use() or snack_counter.claims_use() or businesses.claims_use()
	music.choose = func() -> StringName: return Music.cue_for(on_title, missions.is_running(), radio.station() if player.is_driving() else &"")
	minimap.mission_target = func() -> Variant: return missions.marker_position() if missions.is_running() else campaign.start_position()
	save_point = SavePoint.build(self, layout.spawn)
	add_child(save_point)
	gun_dealer = GunDealer.build(self, Hradov.at(GUN_DEALER_AT))
	add_child(gun_dealer)
	# Left of the shop's centre: the door, where the story meets people, is right of it.
	var grocer := ActOne.building(layout, &"shop")
	snack_counter = SnackCounter.build(self, Vector3(grocer.get_center().x - grocer.size.x * 0.3, 0.02, grocer.end.y + 1.6))
	add_child(snack_counter)
	minimap.shops = [gun_dealer.global_position, snack_counter.global_position]
	minimap.speed = func() -> float: return seat.car.linear_velocity.length() if seat.car else 0.0
	businesses = Businesses.new()
	add_child(businesses)
	businesses.setup(self, Businesses.offers_for(layout))
	minimap.for_sale = businesses.for_sale
	if layout.places.has(&"station_square"):
		taxi_fares = TaxiFares.new()
		taxi_fares.setup(self, Hradov.rect(OldTown.STATION_PARKING))
		add_child(taxi_fares)
		var rank := Hradov.rect(OldTown.STATION_PARKING).get_center()
		minimap.shops.append(Vector3(rank.x, 0, rank.y))
	if layout.places.has(&"rail_yard"):
		turf_fights = TurfFights.new()
		add_child(turf_fights)
		turf_fights.setup(self, turf_sites(layout))
		minimap.turf = turf_fights.waiting
	traffic_stops = TrafficStops.new()
	add_child(traffic_stops)
	traffic_stops.setup(self, population.traffic[Population.PATROL])
	street_events = StreetEvents.new()
	add_child(street_events)
	street_events.setup(self)
	remarks = Remarks.new()
	add_child(remarks)
	remarks.setup(self)
	grudges = Grudges.new()
	add_child(grudges)
	grudges.setup(self)
	witnesses = Witnesses.new()
	add_child(witnesses)
	witnesses.setup(self)
	minimap.alerts = func() -> Array[Vector3]:
		var spots: Array[Vector3] = street_events.alerts()
		spots.append_array(witnesses.spots())
		return spots
	stunt_jumps = StuntJumps.new()
	add_child(stunt_jumps)
	stunt_jumps.setup(self)
	if layout.places.has(&"police_hq"):
		vigilante = VigilanteJobs.new()
		add_child(vigilante)
		vigilante.setup(self, world.get_node("Cars"))
		# At the avenue kerb, clear of the story's cars there (x - 8 to x + 8 from the door):
		# parked on Mareš's spot, his car landed on its roof and never drove off.
		var hq: Vector3 = layout.places[&"police_hq"].pos
		vigilante.park_patrol_car(Vector3(hq.x - PATROL_PARK_X, 0, Hradov.avenue_z() + 2.5), PI / 2.0)
	if layout.places.has(&"chop_shop"):
		var shop: Dictionary = layout.places[&"chop_shop"]
		respray = Respray.build(self, shop.pos + Vector3(0, GroundBuilder.AREA_TOP, 0), shop.facing)
		add_child(respray)
		minimap.respray_at = respray.global_position
	if resume_save:
		continue_saved()
	pause_menu = PauseMenu.new()
	ui.add_child(pause_menu)
	# After the pause menu, so an open map takes Esc first.
	ui.add_child(world_map)
	world_map.setup(layout, minimap.index(), player)
	world_map.mission_target = minimap.mission_target
	world_map.shops = minimap.shops
	minimap.waypoint = func() -> Variant: return world_map.waypoint
	# A settings file older than the quality option starts at MEDIUM: the engine default
	# (HIGH) adds SSAO and SSIL, too costly on the integrated GPUs we target.
	settings.quality = Settings.Quality.MEDIUM
	var settings_err := settings.load(settings_path)
	# A first boot measures the machine at HIGH and settles on what it can hold.
	var probe := settings_err == ERR_FILE_NOT_FOUND and probe_quality_on_first_boot
	if probe:
		settings.quality = Settings.Quality.HIGH
	if settings_err != OK and settings_err != ERR_FILE_NOT_FOUND:
		push_error("main: could not read settings %s (%s); using defaults" % [settings_path, error_string(settings_err)])
	# Settings.load already warns each bad value with its key; the player gets one line.
	if not settings.problems.is_empty():
		hud.flash_message("Nastavení: některé hodnoty byly neplatné, použity výchozí.", SETTINGS_PROBLEM_S)
	camera.sensitivity = settings.mouse_sensitivity
	AudioBuses.set_master_volume(settings.master_volume)
	AudioBuses.set_music_volume(settings.music_volume)
	PauseMenu.apply_fullscreen(settings.fullscreen)
	apply_quality(settings.quality)
	pause_menu.setup(settings, settings_path, camera, apply_quality)
	if probe:
		var quality_probe := QualityProbe.new()
		quality_probe.measured.connect(settle_quality)
		add_child(quality_probe)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Where racketeer crews wait for a fight, from the easy estate crew to the rail yard's;
## kept off the story's own places.
static func turf_sites(l: EstateLayout) -> Array[Dictionary]:
	var boiler := ActOne.building(l, &"boiler_house")
	return [
		{at = Vector3(boiler.get_center().x, 0, boiler.end.y + 17.0), crew = 3, weapons = [&"pistol"], pay = 400},
		{at = ActTwo.near(l, &"steelworks_gate", Vector3(0, 0, -20)), crew = 3, weapons = [&"pistol", &"shotgun"], pay = 600},
		{at = ActTwo.near(l, &"rail_yard", Vector3(-20, 0, 0)), crew = 4, weapons = [&"vosa", &"shotgun", &"pistol"], pay = 900},
	]


## Saves after a won mission, as the genre does between chapters. Stars are never saved,
## so being wanted does not block it the way it blocks saving at home.
func autosave() -> void:
	if SaveGame.write(save_path, SaveGame.capture(self)) != OK:
		hud.flash_message("Automatické uložení selhalo")


## Loads the save game, if there is one; true when one was applied.
func continue_saved() -> bool:
	var saved := SaveGame.read(save_path)
	if saved.is_empty():
		return false
	SaveGame.apply(saved, self)
	return true


## A musical sting under each big announcement: a chapter title, a win, a failure.
func _sting(text: String) -> void:
	if text.begins_with(Campaign.FAILED):
		Sfx.ui(&"sting_failed")
	elif text == Campaign.WON or text == Campaign.THE_END:
		Sfx.ui(&"sting_won")
	else:
		Sfx.ui(&"sting_title")


## Guns kick the view; a fist or bat only jolts it when it connects.
func _on_fired(id: StringName, result: Dictionary) -> void:
	if WeaponSpecs.get_spec(id).kind != &"melee":
		camera.shake(WeaponSpecs.get_spec(id).get("kick", GUN_SHAKE))
	elif result.hit != null:
		camera.shake(MELEE_SHAKE)


## The harder the hit, the harder the jolt; a 20 m/s smash is a full one.
func _on_crashed(delta_v: float) -> void:
	camera.shake(clampf(delta_v / CRASH_FULL_SHAKE, 0.2, 1.0))


## Lights out for a moment, then home healed: poorer, unarmed, on foot, not wanted.
func _on_player_died() -> void:
	await _send_home(true)


## Arrested: the same trip home, minus the healing.
func _on_busted() -> void:
	await _send_home(false)


func _send_home(heal: bool) -> void:
	if _going_home:
		return
	_going_home = true
	player.set_input_enabled(false)
	arsenal.set_enabled(false)
	fate_screen.show_fate(heal)
	# Real seconds, not the slowed game clock.
	await get_tree().create_timer(RESPAWN_DELAY, false, false, true).timeout
	fate_screen.clear()
	streamer.load_now(Vector2(layout.spawn.x, layout.spawn.z))
	seat.force_exit(layout.spawn)
	wallet.penalise(DEATH_PENALTY)
	arsenal.strip_to_fists()
	wanted.clear()
	# Killed while being taken away still counts as dying.
	if heal or player.health.is_dead():
		player.respawn_at(layout.spawn)
	else:
		player.teleport(layout.spawn)
		player.set_input_enabled(true)
	camera.set_aim(false)
	camera.follow(player)
	arsenal.set_enabled(true)
	_going_home = false


## V on foot: from Pavel's eyes or from behind him.
func toggle_view() -> void:
	_first_person_wanted = not camera.is_first_person()
	if _first_person_wanted:
		camera.first_person(player)
	else:
		camera.third_person()


## Driving is always from behind the car; the seat has already framed it, which third_person undoes.
func _drive_view(_car: Car) -> void:
	if not camera.is_first_person():
		return
	camera.third_person()
	camera.set_profile(CarSeat.CHASE_HEIGHT, CarSeat.CHASE_ARM)


func _foot_view(_car: Car) -> void:
	if _first_person_wanted:
		camera.first_person(player)


## Ends the first-boot probe: picks the level for `fps_at_high`, applies it and saves it, so
## the probe never runs again.
func settle_quality(fps_at_high: float) -> void:
	settings.quality = QualityProbe.pick(fps_at_high)
	apply_quality(settings.quality)
	pause_menu.quality_list().select(settings.quality)
	var err := settings.save(settings_path)
	if err != OK:
		push_error("main: could not save the picked quality to %s: %s" % [settings_path, error_string(err)])


## Sets the renderer to `quality`. Glow is Hradov's own call: the night look needs the bloom of
## lit windows and lamps, so only LOW, meant for the weakest GPUs, gives it up.
func apply_quality(quality: Settings.Quality) -> void:
	GraphicsQuality.apply(quality, get_viewport(), environment.environment, sun)
	environment.environment.glow_enabled = quality != Settings.Quality.LOW


func _environment() -> WorldEnvironment:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = SKY_TOP
	sky_mat.sky_horizon_color = SKY_HORIZON
	sky_mat.ground_horizon_color = SKY_HORIZON
	sky_mat.ground_bottom_color = FOG
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky_mat
	# The sky only feeds soft ambient light and blurry reflections; at the default
	# 256 px, refreshing it after each day-cycle step costs integrated GPUs ~8 ms a frame.
	env.sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	# Lit windows, lamps and car lights bloom after dark; daylight stays under the threshold.
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.0
	env.glow_intensity = 0.9
	env.glow_bloom = 0.02
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	# A touch more colour and punch than neutral, for the warm early-90s look.
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.06
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	# Thin haze everywhere plus a thicker layer hugging the ground: streets keep their depth
	# while aerial shots and views from high ground stay clear.
	env.fog_density = 0.0025
	env.fog_height = 15.0
	env.fog_height_density = 0.002
	env.fog_light_color = FOG
	env.fog_sky_affect = 0.3
	var we := WorldEnvironment.new()
	we.name = "Environment"
	we.environment = env
	return we


func _sun() -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-SUN_ELEVATION_DEG, SUN_AZIMUTH_DEG, 0)
	sun.light_color = Color("fff1dc")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	return sun


## A jump further than any car goes in a frame is a teleport (a respawn, a retry, a loaded
## save, a chapter replay): the streets there are filled at once instead of a few at a time.
func _physics_process(_delta: float) -> void:
	if player == null or population == null:
		return
	var xz := Vector2(player.global_position.x, player.global_position.z)
	if _last_xz != Vector2.INF and xz.distance_to(_last_xz) > TELEPORT_M:
		population.refill_around(xz)
	_last_xz = xz


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event.is_action_pressed("toggle_view") and not player.is_driving() and not on_title:
		toggle_view()
	if event.is_action_pressed("map") and not on_title and not get_tree().paused:
		world_map.open()
		get_viewport().set_input_as_handled()
	if event.is_action_pressed("radio") and player.is_driving() and not on_title:
		hud.flash_message(radio.next())
	if event.is_action_pressed("screenshot"):
		_shots += 1
		var path := "user://shot_%d.png" % _shots
		var err := get_viewport().get_texture().get_image().save_png(path)
		if err != OK:
			push_error("main: could not save screenshot to %s: %s" % [path, error_string(err)])
