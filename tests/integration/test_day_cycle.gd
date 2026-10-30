extends GutTest

var _env: Environment
var _sun: DirectionalLight3D
var _clock: GameClock
var _cycle: DayCycle


func before_each() -> void:
	NightLights.clear()
	add_child_autofree(WorldBuilder.build(EstateDruzba.build()))
	_env = Environment.new()
	_env.sky = Sky.new()
	_env.sky.sky_material = ProceduralSkyMaterial.new()
	_sun = DirectionalLight3D.new()
	add_child_autofree(_sun)
	_clock = GameClock.new(12 * 60)
	_cycle = DayCycle.new()
	add_child_autofree(_cycle)
	_cycle.setup(_clock, _env, _sun)


func _at(minutes: float) -> void:
	_clock.minutes = minutes
	await wait_physics_frames(2)


func test_noon_bright_midnight_dark() -> void:
	await _at(12 * 60)
	var noon_sun := _sun.light_energy
	var noon_ambient := _env.ambient_light_energy
	await _at(0)
	assert_gt(noon_sun, 0.8)
	assert_almost_eq(noon_ambient, 1.0, 0.01)
	assert_almost_eq(_sun.light_energy, DayCycle.MOON_ENERGY, 0.01, "only moonlight at midnight")
	assert_lt(_sun.light_energy, noon_sun * 0.5, "far dimmer than the noon sun")
	assert_almost_eq(_env.ambient_light_energy, DayCycle.NIGHT_AMBIENT, 0.01)


func test_moon_replaces_the_sun_after_dark() -> void:
	await _at(0)
	assert_gt(-_sun.rotation_degrees.x, 20.0, "a dim light parked on the horizon draws a dark disc in the sky")
	assert_gt(_sun.light_color.b, _sun.light_color.r, "moonlight is cold")
	assert_gt(_sun.light_energy, 0.0, "the night is blue, not black")
	await _at(12 * 60)
	assert_gt(_sun.light_color.r, _sun.light_color.b, "sunlight is warm")


func test_lamps_glow_at_night_only() -> void:
	await _at(12 * 60)
	assert_eq(PropBuilder.lamp_glow().emission_energy_multiplier, 0.0)
	await _at(23 * 60)
	assert_gt(PropBuilder.lamp_glow().emission_energy_multiplier, 0.5)


func test_windows_registered_and_lit_at_night() -> void:
	await _at(23 * 60)
	assert_gt(NightLights.count(), 5, "facades, lamps and car lamps register")
	assert_true(NightLights.all_at_least(0.5))


func test_facade_glows_only_through_window_mask() -> void:
	var block := BuildingBuilder.block(EstateDruzba.build().blocks[0])
	autofree(block)
	var mesh: ArrayMesh = (block.get_node("Body") as MeshInstance3D).mesh
	var lit := 0
	for s in mesh.get_surface_count():
		var mat := mesh.surface_get_material(s) as StandardMaterial3D
		if mat.emission_texture:
			lit += 1
			assert_eq(mat.emission_operator, BaseMaterial3D.EMISSION_OP_MULTIPLY, "an added emission colour lights the whole wall")
			assert_true(mat.emission_on_uv2, "the lit mask spans more windows than the facade tile")
			assert_ne(mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_TEX_UV2, 0, "the mask needs a second UV set")
			# One facade tile (UV) is 2 x 2 windows, one mask (UV2) is LIT_CELLS x LIT_CELLS.
			var arrays := mesh.surface_get_arrays(s)
			var uv: Vector2 = arrays[Mesh.ARRAY_TEX_UV][2]
			var uv2: Vector2 = arrays[Mesh.ARRAY_TEX_UV2][2]
			assert_true(uv2.is_equal_approx(uv * 2.0 / TexGen.LIT_CELLS), "UV2 %s against UV %s" % [uv2, uv])
	assert_eq(lit, 1, "only the facade carries lit windows")


func test_ground_below_horizon_darkens() -> void:
	await _at(23 * 60)
	var sky := _env.sky.sky_material as ProceduralSkyMaterial
	assert_true(sky.ground_bottom_color.is_equal_approx(DayCycle.NIGHT_FOG), "a day-bright ground lights the walls from below")


func test_sky_and_sun_move_in_steps_not_every_tick() -> void:
	await _at(10 * 60)
	var sun := _sun.rotation
	var sky := (_env.sky.sky_material as ProceduralSkyMaterial).sky_top_color
	_clock.minutes += DayCycle.APPLY_STEP_MINUTES * 0.5
	await wait_physics_frames(2)
	assert_eq(_sun.rotation, sun, "a moving sun re-renders the sky and shadows every frame")
	assert_eq((_env.sky.sky_material as ProceduralSkyMaterial).sky_top_color, sky)
	_clock.minutes += DayCycle.APPLY_STEP_MINUTES
	await wait_physics_frames(2)
	assert_ne(_sun.rotation, sun, "the sun catches up once a step has passed")

