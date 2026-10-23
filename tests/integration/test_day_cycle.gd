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
	assert_eq(_sun.light_energy, 0.0)
	assert_almost_eq(_env.ambient_light_energy, DayCycle.NIGHT_AMBIENT, 0.01)


func test_lamps_glow_at_night_only() -> void:
	await _at(12 * 60)
	assert_eq(PropBuilder.lamp_glow().emission_energy_multiplier, 0.0)
	await _at(23 * 60)
	assert_gt(PropBuilder.lamp_glow().emission_energy_multiplier, 0.5)


func test_windows_registered_and_lit_at_night() -> void:
	await _at(23 * 60)
	assert_gt(NightLights.count(), 5, "facades, lamps and car lamps register")
	assert_true(NightLights.all_at_least(0.5))
