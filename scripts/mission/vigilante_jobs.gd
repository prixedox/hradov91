class_name VigilanteJobs
extends Node
## Side work in a stolen police car: once the police have lost the player, the radio
## sends a car thief fleeing somewhere nearby. Wreck the car or stop it with the patrol
## car beside it before time runs out. Each catch pays more, a miss starts the run again,
## and the next call comes for as long as the player stays at the wheel.

const ID := &"vigilante"
## The radio waits this long once the player sits in a police car with no stars.
const CALL_DELAY_S := 3.0
## The thief starts on a lane this far from the patrol car, clear of other cars.
const SPAWN_RANGE := Vector2(90.0, 220.0)
const CLEAR_M := 9.0
const LIMIT_S := 120.0
const PAY_PER_LEVEL := 150
const THIEVES: Array[StringName] = [&"thug", &"thug2", &"vypalnik", &"vypalnik2"]

## Catches in a row in this run; the next one pays (level + 1) × PAY_PER_LEVEL.
var level := 0
var _main: Main
var _cars: Node3D
var _waiting_s := 0.0
var _rng := RandomNumberGenerator.new()


## `cars` holds every car in the world; the parked patrol car joins it.
func setup(main: Main, cars: Node3D) -> void:
	name = "VigilanteJobs"
	_main = main
	_cars = cars
	_rng.seed = 1993
	_main.missions.completed.connect(_on_completed)
	_main.missions.failed.connect(_on_failed)


## A patrol car left at the kerb, there to be taken; returns it.
func park_patrol_car(at: Vector3, yaw: float) -> Car:
	var car := CarBuilder.build_police(0)
	_cars.add_child(car)
	car.global_transform = Transform3D(Basis(Vector3.UP, yaw), at + Vector3.UP * 0.3)
	return car


func _physics_process(delta: float) -> void:
	var car := _main.seat.car
	if car == null or not car.has_meta("police") or _main.wanted.stars > 0 or _main.missions.is_running():
		_waiting_s = 0.0
		if car == null:
			level = 0
		return
	_waiting_s += delta
	if _waiting_s >= CALL_DELAY_S:
		_waiting_s = 0.0
		var job := job_near(car.global_position)
		if not job.is_empty():
			_main.missions.start(job)


## A chase starting near `from`: a mission Dictionary for the runner, or {} when no lane
## in range is clear (the radio tries again a moment later).
func job_near(from: Vector3) -> Dictionary:
	var graph := _main.lane_graph
	var taken: Array[Vector3] = []
	for c in _cars.get_children():
		if c is Car:
			taken.append(c.global_position)
	var spots: Array[Vector3] = []
	var yaws: Array[float] = []
	for info: Dictionary in graph.lanes:
		var pts: PackedVector2Array = info.points
		for i in range(2, pts.size() - 2):
			var at := Vector3(pts[i].x, 0, pts[i].y)
			var d := Vector2(at.x - from.x, at.z - from.z).length()
			if d >= SPAWN_RANGE.x and d <= SPAWN_RANGE.y and _clear(at, taken):
				spots.append(at)
				yaws.append(atan2(-info.dir.x, -info.dir.y))
	if spots.is_empty():
		return {}
	var k := _rng.randi() % spots.size()
	var pay := (level + 1) * PAY_PER_LEVEL
	return {id = ID, title = "", start = spots[k], steps = [
		{type = &"spawn_car", id = &"thief", kind = CarSpecs.KINDS[_rng.randi() % CarSpecs.KINDS.size()], paint = _rng.randi() % 6, at = spots[k], yaw = yaws[k]},
		{type = &"flee", id = &"thief", who = THIEVES[_rng.randi() % THIEVES.size()]},
		{type = &"stop_car", id = &"thief", limit = LIMIT_S, text = "Hlídka %d: zastav ukradené auto, nebo ho rozbij." % (level + 1)},
		{type = &"pay", amount = pay},
	]}


func _clear(at: Vector3, taken: Array[Vector3]) -> bool:
	for p in taken:
		if Vector2(p.x - at.x, p.z - at.z).length() < CLEAR_M:
			return false
	return true


func _on_completed(id: StringName, _choices: Dictionary) -> void:
	if id != ID:
		return
	level += 1
	_main.hud.flash_message("Chycen! +%d Kčs" % (level * PAY_PER_LEVEL), 3.0)
	Sfx.ui(&"till")


func _on_failed(id: StringName, why: String) -> void:
	if id != ID:
		return
	level = 0
	_main.hud.flash_message("Hlídka: " + why, 3.0)
