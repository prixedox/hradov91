class_name Car
extends VehicleBody3D
## A drivable car. Controls come from set_controls(); an empty car holds its
## handbrake. Sudden speed changes beyond what the car could do itself damage it.

const LEFT := -1
const RIGHT := 1
const BURNT := Color("2a2622")
## Tipped past ~72 degrees (on its side or roof) for this long, the car is a wreck.
const TIPPED_UP_Y := 0.3
const TIPPED_WRECK_S := 3.0

var kind: StringName
var spec: Dictionary
var damage := CarDamage.new()
var occupied := false
var wheels: Array[VehicleWheel3D] = []
## Set by CarBuilder: the painted body mesh and the smoke emitter at the engine.
var body_mesh: MeshInstance3D
var smoke: CPUParticles3D
## Police light bar boxes (empty on ordinary cars) and whether they flash.
var lights: Array[MeshInstance3D] = []
var siren := false

var _throttle := 0.0
var _brake := 0.0
var _steer := 0.0
var _handbrake := false
var _prev_velocity := Vector3.ZERO
var _tipped_s := 0.0
var _shown_state := CarDamage.State.OK


func set_controls(throttle: float, brake_input: float, steer_input: float, handbrake: bool) -> void:
	_throttle = clampf(throttle, 0.0, 1.0)
	_brake = clampf(brake_input, 0.0, 1.0)
	_steer = clampf(steer_input, -1.0, 1.0)
	_handbrake = handbrake


## Sets the velocity without it counting as a crash (spawning, tests, scripted pushes).
func launch(velocity: Vector3) -> void:
	linear_velocity = velocity
	_prev_velocity = velocity


## A 25-damage pistol round costs a car 4 health.
const BULLET_SHARE := 0.16


func take_damage(amount: float, _from: Node3D) -> void:
	damage.hit(amount * BULLET_SHARE)


func forward_speed() -> float:
	return linear_velocity.dot(-global_basis.z)


func is_wrecked() -> bool:
	return damage.state() == CarDamage.State.WRECKED


## Where a person stands to get in on `side` (LEFT or RIGHT), in world space.
func door_point(side: int) -> Vector3:
	var local := Vector3(side * (spec.body.x / 2.0 + 0.5), 0.0, spec.cabin_offset - 0.3)
	return global_transform * local


const SIREN_HALF_PERIOD := 0.25

var _siren_s := 0.0


func _process(delta: float) -> void:
	if lights.is_empty():
		return
	_siren_s = fmod(_siren_s + delta, SIREN_HALF_PERIOD * 2.0) if siren else 0.0
	var first := _siren_s < SIREN_HALF_PERIOD
	lights[0].visible = siren and first
	lights[1].visible = siren and not first


func _physics_process(delta: float) -> void:
	_track_damage(delta)
	var driving := occupied and not is_wrecked()
	var cmd := CarDrive.command(
		spec,
		_throttle if driving else 0.0,
		_brake if driving else 0.0,
		_steer if driving else 0.0,
		_handbrake or not driving,
		forward_speed(), steering, delta)
	# VehicleBody3D pushes toward +Z; the game's forward is -Z like every other node.
	engine_force = -cmd.engine_force
	steering = cmd.steering
	for w in wheels:
		w.brake = cmd.front_brake if w.use_as_steering else cmd.rear_brake
	_show_state()


func _track_damage(delta: float) -> void:
	# Engine and brakes change speed by well under 1 m/s per tick; anything sharper is a hit.
	damage.impact((linear_velocity - _prev_velocity).length())
	_prev_velocity = linear_velocity
	if global_basis.y.y < TIPPED_UP_Y and linear_velocity.length() < 2.0:
		_tipped_s += delta
		if _tipped_s >= TIPPED_WRECK_S:
			damage.wreck()
	else:
		_tipped_s = 0.0


func _show_state() -> void:
	var state := damage.state()
	if state == _shown_state:
		return
	_shown_state = state
	smoke.emitting = state != CarDamage.State.OK
	if state == CarDamage.State.WRECKED:
		smoke.color = Color("1e1e1e")
		body_mesh.material_override = MeshKit.flat(BURNT)
