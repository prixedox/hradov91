class_name TaxiFares
extends Node
## Side work between chapters: take a car from the station's taxi rank and fares come one
## after another, each a small generated mission (pick up, drive across town, let out,
## get paid by the distance), for as long as the player stays at the wheel.

const ID := &"taxi"
const PASSENGERS: Array[StringName] = [&"pasazer", &"pasazerka", &"pasazer2"]
## Pickups lie this far from the car, and destinations this far from the pickup.
const PICKUP_RANGE := Vector2(80.0, 300.0)
const TRIP_RANGE := Vector2(200.0, 600.0)
## How near a road a passenger waits, so the car can pull up beside them.
const KERB_REACH := 5.0
const BASE_FARE := 60
const METRES_PER_KCS := 4.0

var _main: Main
var _rank: Rect2
var _rng := RandomNumberGenerator.new()
var _fare := 0


## `rank` is the parking area that counts as the taxi rank.
func setup(main: Main, rank: Rect2) -> void:
	_main = main
	_rank = rank
	name = "TaxiFares"
	_rng.seed = 1991
	_main.missions.completed.connect(_on_completed)
	_main.missions.failed.connect(func(id: StringName, why: String) -> void:
		if id == ID:
			_main.hud.flash_message("Taxi: " + why, 3.0))


func _physics_process(_delta: float) -> void:
	var car := _main.seat.car
	if car == null or _main.missions.is_running():
		return
	if _rank.has_point(Vector2(car.global_position.x, car.global_position.z)):
		_main.missions.start(fare_from(car.global_position))


func _on_completed(id: StringName, _choices: Dictionary) -> void:
	if id != ID:
		return
	_main.hud.flash_message("Jízdné: %d Kčs" % _fare, 3.0)
	Sfx.ui(&"till")
	if _main.seat.car != null:
		_main.missions.start.call_deferred(fare_from(_main.seat.car.global_position))


## A fare starting near `from`: a mission Dictionary for the runner.
func fare_from(from: Vector3) -> Dictionary:
	var pickup := _kerbside(Vector2(from.x, from.z), PICKUP_RANGE)
	var dest := _kerbside(pickup, TRIP_RANGE)
	var pay := BASE_FARE + roundi(pickup.distance_to(dest) / METRES_PER_KCS)
	_fare = pay
	var at := Vector3(pickup.x, 0, pickup.y)
	return {id = ID, title = "", start = at, steps = [
		{type = &"spawn", id = &"fare", who = PASSENGERS[_rng.randi() % PASSENGERS.size()], at = at, facing = _rng.randf() * TAU},
		{type = &"board", id = &"fare", at = at, text = "Taxi: zastav u cestujícího, ať nastoupí."},
		{type = &"drive_to", at = Vector3(dest.x, 0, dest.y), radius = 12.0, text = "Taxi: odvez cestujícího na místo."},
		{type = &"leave", id = &"fare", text = "Taxi: zastav, ať vystoupí."},
		{type = &"pay", amount = pay},
	]}


## A pavement point beside a road between `range` metres from `near`.
func _kerbside(near: Vector2, range: Vector2) -> Vector2:
	var points := _main.walk_graph.points
	var fits: Array[Vector2] = []
	for p: Vector2 in points:
		var d := p.distance_to(near)
		if d >= range.x and d <= range.y and _by_a_road(p):
			fits.append(p)
	if fits.is_empty():
		push_error("TaxiFares._kerbside: no kerbside point %s m from %s; the walk graph has %d points" % [range, near, points.size()])
		return near
	return fits[_rng.randi() % fits.size()]


func _by_a_road(p: Vector2) -> bool:
	for road: Dictionary in _main.layout.roads:
		var r := EstateLayout.segment_rect(road)
		if r.grow(KERB_REACH).has_point(p) and not r.has_point(p):
			return true
	return false
