class_name DayCycle
extends Node
## Moves the sun, sky, fog, ambient light and night lights with the clock.
## Ticks in physics, so the day stands still while the game is paused.

const DAY_TOP := Color("5f8cc0")
const DAY_HORIZON := Color("cfd2c8")
const NIGHT_TOP := Color("121c30")
const NIGHT_HORIZON := Color("2c3650")
const DAY_FOG := Color("aab0aa")
const NIGHT_FOG := Color("1c2230")
const NIGHT_AMBIENT := 0.8
## A dark sky gives almost no ambient light, so at night a fixed blue fill takes over
## and walls facing away from the moon stay readable.
const NIGHT_FILL := Color("3c4c78")
const NIGHT_SKY_SHARE := 0.35
## Warm white at noon, deep orange with the sun low: the golden-hour look.
const SUN_HIGH := Color("fff0d8")
const SUN_LOW := Color("ff9a4e")
## Sky band and haze at sunset and sunrise.
const DUSK_HORIZON := Color("e8925a")
const DUSK_FOG := Color("b98a6c")
## Below this elevation the sunlight is fully SUN_LOW.
const SUN_WARM_BELOW_DEG := 30.0
## After sunset the same light plays a cold, dim moon high in the opposite sky, so the
## night reads blue rather than black and the sky draws a moon instead of a dark sun.
const MOON := Color("8fa6e0")
const MOON_ENERGY := 0.18
const MOON_ELEVATION_DEG := 40.0
const SUN_AZIMUTH_DEG := 40.0
## Above this elevation the sun is at full strength.
const SUN_FULL_AT_DEG := 15.0
## Any change to the sun or sky makes the GPU redraw the sky's lighting and the
## shadows, which halves the frame rate on integrated graphics if done every tick.
## One game minute moves the sun about 0.1 degrees, too little to see jump.
const APPLY_STEP_MINUTES := 1.0

var clock: GameClock

var _env: Environment
var _sun: DirectionalLight3D
var _applied_at := 0.0


func setup(game_clock: GameClock, env: Environment, sun: DirectionalLight3D) -> void:
	clock = game_clock
	_env = env
	_sun = sun
	_apply()


func _physics_process(delta: float) -> void:
	clock.tick(delta)
	# Wrapped distance, so a jump or the midnight wrap still counts as a change.
	var since := absf(clock.minutes - _applied_at)
	if minf(since, GameClock.DAY - since) >= APPLY_STEP_MINUTES:
		_apply()


func _apply() -> void:
	_applied_at = clock.minutes
	var night := clock.night_factor()
	var elevation := clock.sun_elevation_deg()
	if elevation > 0.0:
		_sun.rotation_degrees = Vector3(-maxf(elevation, 1.0), SUN_AZIMUTH_DEG, 0)
		_sun.light_energy = clampf(elevation / SUN_FULL_AT_DEG, 0.0, 1.0)
		_sun.light_color = SUN_LOW.lerp(SUN_HIGH, clampf(elevation / SUN_WARM_BELOW_DEG, 0.0, 1.0))
	else:
		_sun.rotation_degrees = Vector3(-MOON_ELEVATION_DEG, SUN_AZIMUTH_DEG + 180.0, 0)
		_sun.light_energy = MOON_ENERGY * night
		_sun.light_color = MOON
	var dusk := clock.dusk_factor()
	_env.ambient_light_energy = lerpf(1.0, NIGHT_AMBIENT, night)
	_env.ambient_light_color = NIGHT_FILL
	_env.ambient_light_sky_contribution = lerpf(1.0, NIGHT_SKY_SHARE, night)
	_env.fog_light_color = DAY_FOG.lerp(NIGHT_FOG, night).lerp(DUSK_FOG, dusk * 0.7)
	var sky := _env.sky.sky_material as ProceduralSkyMaterial
	if sky:
		sky.sky_top_color = DAY_TOP.lerp(NIGHT_TOP, night)
		sky.sky_horizon_color = DAY_HORIZON.lerp(NIGHT_HORIZON, night).lerp(DUSK_HORIZON, dusk * 0.8)
		sky.ground_horizon_color = sky.sky_horizon_color
		sky.ground_bottom_color = _env.fog_light_color
	NightLights.apply(night)
