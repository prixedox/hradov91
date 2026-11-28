class_name StuntJumps
extends Node
## Plank ramps round town. Fly off one fast enough and time slows while the car is in the
## air; land far enough and in one piece, and the first good jump off each ramp pays.

## Each ramp, in city coordinates: where it stands and its yaw (it rises towards that yaw's forward, yaw 0
## being -Z). Placed on open grass and yards with a clear run-up and landing.
const RAMPS: Array[Dictionary] = [
	{pos = Vector2(160, 240), yaw = PI / 2.0},
	{pos = Vector2(100, 360), yaw = PI * 1.5},
	{pos = Vector2(580, 80), yaw = PI / 2.0},
	{pos = Vector2(860, 300), yaw = PI / 2.0},
]
## Run-up and landing kept clear, in metres behind and ahead of a ramp's centre.
const RUN_UP := 35.0
const LANDING := 50.0
## Leaving the ground this close to a lip, at least this fast along the ramp, is a jump.
const TAKEOFF_REACH := 4.5
const MIN_SPEED := 11.0
const SLOW_MOTION := 0.45
## Shorter than this from the lip is a hop, not a jump.
const MIN_DISTANCE := 12.0
## Air time past this means something went wrong (a car stuck on its roof on the ramp).
const MAX_AIR_S := 6.0
const PAY := 300

## Ramps already paid for, by index into RAMPS; kept in the save.
var done: Array[int] = []
var _main: Main
var _ramp := -1
var _lip := Vector3.ZERO
var _air_s := 0.0


## The ramps as layout props, so they stream and collide like the rest of the city.
static func add_ramps(l: EstateLayout) -> void:
	for r: Dictionary in RAMPS:
		l.props.append({kind = &"ramp", pos = r.pos, rot = r.yaw, seed = 0})


## Where the car leaves ramp `i`: the middle of its top edge, on the ground plane.
static func lip(i: int) -> Vector3:
	var r: Dictionary = RAMPS[i]
	var ahead := Vector3(-sin(r.yaw), 0, -cos(r.yaw))
	return Hradov.at(Vector3(r.pos.x, 0, r.pos.y)) + ahead * PropBuilder.RAMP_LENGTH / 2.0 * cos(PropBuilder.RAMP_ANGLE)


static func forward(i: int) -> Vector3:
	var yaw: float = RAMPS[i].yaw
	return Vector3(-sin(yaw), 0, -cos(yaw))


func setup(main: Main) -> void:
	name = "StuntJumps"
	_main = main


func is_flying() -> bool:
	return _ramp != -1


func _physics_process(delta: float) -> void:
	var car := _main.seat.car
	if is_flying():
		_air_s += delta
		if car == null or _air_s > MAX_AIR_S:
			_end_flight()
		elif _air_s > 0.15 and _touching(car):
			_land(car)
		return
	if car == null or _touching(car):
		return
	for i in RAMPS.size():
		var at := lip(i)
		var off := Vector2(car.global_position.x - at.x, car.global_position.z - at.z)
		if off.length() <= TAKEOFF_REACH and car.linear_velocity.dot(forward(i)) >= MIN_SPEED:
			_ramp = i
			_lip = at
			_air_s = 0.0
			Engine.time_scale = SLOW_MOTION
			return


func _land(car: Car) -> void:
	var i := _ramp
	var flown := Vector2(car.global_position.x - _lip.x, car.global_position.z - _lip.z).length()
	_end_flight()
	if car.is_wrecked() or flown < MIN_DISTANCE:
		return
	if i in done:
		_main.hud.flash_message("Skok: %d m" % roundi(flown), 2.5)
		return
	done.append(i)
	_main.wallet.earn(PAY)
	Sfx.ui(&"till")
	_main.hud.flash_message("Skok: %d m! +%d Kčs (%d/%d)" % [roundi(flown), PAY, done.size(), RAMPS.size()], 3.0)


func _end_flight() -> void:
	_ramp = -1
	# Only undo our own slow motion: the death screen sets its own.
	if is_equal_approx(Engine.time_scale, SLOW_MOTION):
		Engine.time_scale = 1.0


static func _touching(car: Car) -> bool:
	for w in car.wheels:
		if w.is_in_contact():
			return true
	return false
