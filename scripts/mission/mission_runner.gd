class_name MissionRunner
extends Node
## Plays one mission at a time: shows the current step's objective and marker, moves on
## when the step is done, and fails the mission if the player dies or is arrested.

signal completed(id: StringName)
signal failed(id: StringName, why: String)
## The objective line changed ("" when no mission is running).
signal objective_changed(text: String)

var mission: Dictionary = {}
var step_index := -1

var _player: Player
var _seat: CarSeat
var _wanted: Wanted
var _world: Node3D
var _cutscene: Cutscene
var _actors: MissionActors
var _arsenal: Arsenal
var _wallet: Wallet
var _marker: MissionMarker
var _step_s := 0.0


## `seat`, `wanted`, `cutscene`, `walk`, `arsenal` and `wallet` may be null where a test has
## no use for them; story characters need `walk`, give steps `arsenal`, pay steps `wallet`.
func setup(player: Player, seat: CarSeat, wanted: Wanted, world: Node3D, cutscene: Cutscene = null, walk: WalkGraph = null, arsenal: Arsenal = null, wallet: Wallet = null) -> void:
	_arsenal = arsenal
	_wallet = wallet
	_player = player
	_seat = seat
	_wanted = wanted
	_world = world
	_cutscene = cutscene
	_actors = MissionActors.new()
	_actors.name = "MissionActors"
	add_child(_actors)
	_actors.setup(player, seat, walk, world)
	_player.died.connect(func() -> void: fail("Konvička je mrtvý."))


func is_running() -> bool:
	return not mission.is_empty()


## `m` is {id: StringName, title: String, steps: Array[Dictionary]}; returns false after a
## push_error when a step is malformed, and starts nothing.
func start(m: Dictionary) -> bool:
	for step: Dictionary in m.steps:
		var problem := MissionStep.validate(step)
		if problem != "":
			push_error("MissionRunner.start: mission '%s': %s" % [m.id, problem])
			return false
	mission = m
	step_index = -1
	_advance()
	return true


func current_step() -> Dictionary:
	return mission.steps[step_index] if is_running() else {}


## Ends the running mission as a failure, e.g. arrested or a key character killed.
func fail(why: String) -> void:
	if not is_running():
		return
	var id: StringName = mission.id
	_stop()
	failed.emit(id, why)


func _physics_process(delta: float) -> void:
	if not is_running():
		return
	_step_s += delta
	if MissionStep.is_done(current_step(), _state()):
		_advance()


func _state() -> Dictionary:
	var car := _seat.car if _seat else null
	return {
		pos = car.global_position if car else _player.global_position,
		car_kind = car.kind if car else &"",
		stars = _wanted.stars if _wanted else 0,
		step_s = _step_s,
		talking = _cutscene != null and _cutscene.is_playing(),
		standing = _actors.standing,
		boarded = _actors.try_board,
		left = _actors.try_leave,
		met = _actors.try_meet,
	}


## The story characters and cars of the running mission.
func actors() -> MissionActors:
	return _actors


func _advance() -> void:
	step_index += 1
	_step_s = 0.0
	if step_index >= mission.steps.size():
		var id: StringName = mission.id
		_stop()
		completed.emit(id)
		return
	var step := current_step()
	objective_changed.emit(step.get("text", ""))
	_place_marker(MissionStep.marker_at(step))
	match StringName(step.type):
		&"talk":
			if _cutscene:
				_cutscene.play(step.lines, step.get("shot", {}))
		&"spawn":
			_actors.spawn_person(step.id, step.who, step.at, step.get("facing", 0.0), step.get("tag", &""))
		&"spawn_car":
			_actors.spawn_car(step.id, step.kind, step.get("paint", 0), step.at, step.get("yaw", 0.0))
		&"defeat":
			_actors.turn_on_player(step.tag)
		&"give":
			_arsenal.give(step.weapon, step.get("ammo", 0))
			_arsenal.select(step.weapon)
		&"pay":
			if step.amount >= 0:
				_wallet.earn(step.amount)
			else:
				_wallet.penalise(-step.amount)
		&"wanted":
			_wanted.report(step.crime)
	# Instant steps chain straight on, so a mission can set its stage in one tick.
	if step.type in MissionStep.INSTANT:
		_advance()


func _place_marker(at: Variant) -> void:
	if at == null:
		if _marker:
			_marker.queue_free()
			_marker = null
		return
	if _marker == null:
		_marker = MissionMarker.new()
		_world.add_child(_marker)
	_marker.global_position = at


## Where the current objective is, for the radar; null without one.
func marker_position() -> Variant:
	return _marker.global_position if _marker else null


func _stop() -> void:
	_actors.release()
	mission = {}
	step_index = -1
	_place_marker(null)
	objective_changed.emit("")
