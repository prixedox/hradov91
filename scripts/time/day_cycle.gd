class_name DayCycle
extends Node
## Moves the sun, sky, fog, ambient light and night lights with the clock.
## Ticks in physics, so the day stands still while the game is paused.

const DAY_TOP := Color("7d93a8")
const DAY_HORIZON := Color("c9c2b0")
const NIGHT_TOP := Color("0e1420")
const NIGHT_HORIZON := Color("2a2e3a")
const DAY_FOG := Color("a39d8f")
const NIGHT_FOG := Color("1c1f26")
const NIGHT_AMBIENT := 0.25
const SUN_AZIMUTH_DEG := 40.0
## Above this elevation the sun is at full strength.
const SUN_FULL_AT_DEG := 15.0

var clock: GameClock

var _env: Environment
var _sun: DirectionalLight3D


func setup(game_clock: GameClock, env: Environment, sun: DirectionalLight3D) -> void:
	clock = game_clock
	_env = env
	_sun = sun
	_apply()


func _physics_process(delta: float) -> void:
	clock.tick(delta)
	_apply()


func _apply() -> void:
	var night := clock.night_factor()
	var elevation := clock.sun_elevation_deg()
	_sun.rotation_degrees = Vector3(-maxf(elevation, 1.0), SUN_AZIMUTH_DEG, 0)
	_sun.light_energy = clampf(elevation / SUN_FULL_AT_DEG, 0.0, 1.0)
	_env.ambient_light_energy = lerpf(1.0, NIGHT_AMBIENT, night)
	_env.fog_light_color = DAY_FOG.lerp(NIGHT_FOG, night)
	var sky := _env.sky.sky_material as ProceduralSkyMaterial
	if sky:
		sky.sky_top_color = DAY_TOP.lerp(NIGHT_TOP, night)
		sky.sky_horizon_color = DAY_HORIZON.lerp(NIGHT_HORIZON, night)
		sky.ground_horizon_color = sky.sky_horizon_color
		sky.ground_bottom_color = _env.fog_light_color
	NightLights.apply(night)
