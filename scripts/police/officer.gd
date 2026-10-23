class_name Officer
extends CharacterBody3D
## A police officer. Rides in a police car until told to get out, then chases the
## player: arrests at one star, shoots at two. Walks back and boards when stood down.

signal arrested(player: Player)
signal died

enum State { IN_CAR, CHASE, RETURN, DEAD }

const SIGHT_RANGE := 60.0
const SIGHT_HALF_ANGLE_DEG := 80.0
const EYE := Vector3(0, 1.6, 0)
const ARREST_REACH := 1.2
const ARREST_HOLD_S := 1.0
const SHOOT_RANGE := 30.0
const SHOOT_KEEP := 20.0
const SHOT_DAMAGE := 12.0
const SHOT_EVERY := 1.1
const BOARD_REACH := 2.5
const CORPSE_TIME := 30.0

var state := State.IN_CAR
var health := Health.new()
## Shots taken so far (tests check no officer shoots from inside a car).
var shots_fired := 0
var car: Car

var _player: Player
var _crime_log: CrimeLog
var _wanted: Wanted
var _body: BodyMesh
var _shape: CollisionShape3D
var _rng := RandomNumberGenerator.new()
var _arrest_s := 0.0
var _shot_s := 0.0


static func spawn(seed: int, crime_log: CrimeLog, wanted: Wanted) -> Officer:
	var o := Officer.new()
	o._crime_log = crime_log
	o._wanted = wanted
	o._rng.seed = seed
	o._body = BodyMesh.build_officer(seed)
	o.add_child(o._body)
	return o


func _init() -> void:
	name = "Officer"
	floor_snap_length = 0.3
	_shape = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = Player.HEIGHT
	capsule.radius = Player.RADIUS
	_shape.shape = capsule
	_shape.position.y = Player.HEIGHT / 2.0
	add_child(_shape)
	_ride()


## Steps out at `at` (beside the car), solid and visible.
func get_out(at: Vector3) -> void:
	visible = true
	collision_layer = Layers.BODIES
	collision_mask = Layers.WORLD | Layers.BODIES | Layers.VEHICLES
	global_position = at
	reset_physics_interpolation()
	velocity = Vector3.ZERO
	state = State.RETURN if _player == null else State.CHASE
	_arrest_s = 0.0


func chase(player: Player) -> void:
	_player = player
	if state != State.IN_CAR and state != State.DEAD:
		state = State.CHASE


## Stop chasing and walk back to the car.
func stand_down() -> void:
	_player = null
	if state == State.CHASE:
		state = State.RETURN


func is_in_car() -> bool:
	return state == State.IN_CAR


func is_dead() -> bool:
	return state == State.DEAD


func face(point: Vector3) -> void:
	var to := (point - global_position) * Vector3(1, 0, 1)
	if to.length() > 0.01:
		_body.rotation.y = atan2(-to.x, -to.z)


## In range, in front, and nothing solid between the eyes and the player's chest.
func sees(player: Player) -> bool:
	if state == State.IN_CAR or state == State.DEAD:
		return false
	var eye := global_position + EYE
	var to := player.chest() - eye
	if to.length() > SIGHT_RANGE:
		return false
	var fwd := -_body.global_basis.z
	var flat := Vector3(to.x, 0, to.z).normalized()
	if rad_to_deg(fwd.angle_to(flat)) > SIGHT_HALF_ANGLE_DEG:
		return false
	return clear_line(get_world_3d(), eye, player.chest())


static func clear_line(world: World3D, from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
	return world.direct_space_state.intersect_ray(q).is_empty()


func take_damage(amount: float, from: Node3D) -> void:
	if state == State.DEAD:
		return
	health.damage(amount)
	if _crime_log and from is Player:
		_crime_log.report(Wanted.Crime.ASSAULT_OFFICER, global_position)
	if health.is_dead():
		_die()


func _ride() -> void:
	visible = false
	collision_layer = 0
	collision_mask = 0
	state = State.IN_CAR


func _die() -> void:
	state = State.DEAD
	collision_layer = 0
	collision_mask = Layers.WORLD
	_body.rotation.x = -PI / 2.0
	_body.position.y = 0.2
	_body.set_speed(0.0)
	died.emit()
	get_tree().create_timer(CORPSE_TIME, false, true).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	_shot_s = maxf(_shot_s - delta, 0.0)
	match state:
		State.CHASE:
			_chase(delta)
		State.RETURN:
			_return(delta)
		_:
			return


func _chase(delta: float) -> void:
	if _player == null or not is_instance_valid(_player) or _player.health.is_dead() or _player.is_driving():
		stand_down()
		return
	var to := (_player.global_position - global_position) * Vector3(1, 0, 1)
	var dist := to.length()
	face(_player.global_position)
	if _wanted.stars >= 2:
		var can_shoot := dist <= SHOOT_RANGE and sees(_player)
		_move(to.normalized() if dist > SHOOT_KEEP or not can_shoot else Vector3.ZERO, delta)
		if can_shoot and _shot_s <= 0.0:
			_shoot(dist)
		return
	_move(to.normalized() if dist > ARREST_REACH else Vector3.ZERO, delta)
	if dist <= ARREST_REACH:
		_arrest_s += delta
		if _arrest_s >= ARREST_HOLD_S:
			_arrest_s = 0.0
			arrested.emit(_player)
	else:
		_arrest_s = 0.0


func _shoot(dist: float) -> void:
	_shot_s = SHOT_EVERY
	shots_fired += 1
	var muzzle := global_position + _body.global_basis * Player.MUZZLE_OFFSET
	var aim := _player.chest()
	if _rng.randf() < 0.6 - dist / 100.0:
		_player.take_damage(SHOT_DAMAGE, self)
	else:
		aim += Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-0.5, 0.8), _rng.randf_range(-1, 1))
	WeaponMeshes.flash(get_parent(), muzzle, Arsenal.FLASH_S)
	WeaponMeshes.tracer(get_parent(), muzzle, aim, Arsenal.TRACER_S)


func _return(delta: float) -> void:
	if car == null or not is_instance_valid(car):
		_move(Vector3.ZERO, delta)
		return
	var to := (car.global_position - global_position) * Vector3(1, 0, 1)
	if to.length() <= BOARD_REACH:
		_ride()
		return
	face(car.global_position)
	_move(to.normalized(), delta)


func _move(wish: Vector3, delta: float) -> void:
	velocity = FootMotor.step(velocity, wish, FootMotor.Gait.RUN, is_on_floor(), false, delta)
	StepUp.apply(self, delta, Player.RADIUS, Player.STEP_HEIGHT)
	move_and_slide()
	_body.set_speed(Vector2(velocity.x, velocity.z).length())
