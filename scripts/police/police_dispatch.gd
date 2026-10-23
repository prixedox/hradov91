class_name PoliceDispatch
extends Node3D
## Keeps one police unit (car + two officers) per wanted star on the player's tail,
## tells the wanted level whether the police can see the player, and sends units
## away once the stars are gone.

signal busted

const SPAWN_MIN_DISTANCE := 80.0
## Prefer spawn points this close; farther ones are only a fallback.
const SPAWN_PREFER_WITHIN := 200.0
const SPAWN_TRIES := 40
## Of this many free spawn points, the one with the shortest drive to the player wins.
const SPAWN_CANDIDATES := 6
const CAR_SIGHT_RANGE := 60.0
const REMOVE_BEYOND := 80.0
const DOOR_GAP := 1.6
## A unit this close is searching for the player; farther ones are still driving in.
const SEARCH_RANGE := 120.0

## {car: Car, driver: PoliceDriver, officers: Array[Officer], leaving: bool}
var units: Array[Dictionary] = []

var _cars: Node3D
var _lanes: LaneGraph
var _walk: WalkGraph
var _player: Player
var _wanted: Wanted
var _crime_log: CrimeLog
var _rng := RandomNumberGenerator.new()
var _spawned := 0


func _init() -> void:
	name = "PoliceDispatch"


## `walk` lets officers run round buildings; without it they run straight at the player.
func setup(world_cars: Node3D, lanes: LaneGraph, player: Player, wanted: Wanted, crime_log: CrimeLog, walk: WalkGraph = null) -> void:
	_cars = world_cars
	_lanes = lanes
	_walk = walk
	_player = player
	_wanted = wanted
	_crime_log = crime_log
	_rng.seed = 1990


## Units still able to chase: car not wrecked, not sent away, someone alive.
func active_units() -> int:
	return units.filter(_is_active).size()


func _is_active(unit: Dictionary) -> bool:
	if unit.leaving or not is_instance_valid(unit.car) or unit.car.is_wrecked():
		return false
	return unit.officers.any(func(o: Officer) -> bool: return is_instance_valid(o) and not o.is_dead())


func _physics_process(delta: float) -> void:
	_wanted.tick(delta, _police_see_player(), _police_searching())
	var active := units.filter(_is_active)
	while active.size() > _wanted.stars:
		_send_away(active.pop_back())
	while active.size() < _wanted.stars:
		var unit := _spawn_unit()
		if unit.is_empty():
			break
		active.append(unit)
	for unit in units.duplicate():
		_run(unit)


func _police_searching() -> bool:
	for unit in units:
		if not unit.leaving and is_instance_valid(unit.car) and unit.car.global_position.distance_to(_player.global_position) <= SEARCH_RANGE:
			return true
	return false


func _police_see_player() -> bool:
	if _player.health.is_dead():
		return false
	for unit in units:
		if unit.leaving:
			continue
		for o: Officer in unit.officers:
			if is_instance_valid(o) and o.sees(_player):
				return true
		var car: Car = unit.car
		if is_instance_valid(car) and not car.is_wrecked():
			var eye := car.global_position + Vector3.UP * 1.4
			if eye.distance_to(_player.chest()) <= CAR_SIGHT_RANGE and Officer.clear_line(get_world_3d(), eye, _player.chest()):
				return true
	return false


func _run(unit: Dictionary) -> void:
	var car: Car = unit.car
	if unit.leaving:
		for o: Officer in unit.officers:
			if is_instance_valid(o):
				o.stand_down()
		var all_aboard: bool = unit.officers.all(func(o: Officer) -> bool: return not is_instance_valid(o) or o.is_in_car() or o.is_dead())
		var gone := not is_instance_valid(car) or car.global_position.distance_to(_player.global_position) > REMOVE_BEYOND
		if gone and all_aboard:
			_remove(unit)
		return
	if not is_instance_valid(car) or car.is_wrecked():
		# Officers of a wrecked car keep chasing on foot; a replacement car is on its way.
		for o: Officer in unit.officers:
			if is_instance_valid(o) and o.is_in_car():
				_step_out(o, car, Car.LEFT if o == unit.officers[0] else Car.RIGHT)
		return
	var driver: PoliceDriver = unit.driver
	var on_foot := not _player.is_driving()
	if driver.arrived and on_foot:
		for k in unit.officers.size():
			var o: Officer = unit.officers[k]
			if is_instance_valid(o) and o.is_in_car():
				_step_out(o, car, Car.LEFT if k == 0 else Car.RIGHT)
	elif not on_foot:
		# The player drove off: everyone back in, the car gives chase again.
		for o: Officer in unit.officers:
			if is_instance_valid(o):
				o.stand_down()
		var aboard: bool = unit.officers.all(func(o: Officer) -> bool: return not is_instance_valid(o) or o.is_in_car() or o.is_dead())
		if aboard:
			driver.arrived = false


func _step_out(o: Officer, car: Car, side: int) -> void:
	o.car = car
	o.get_out(car.door_point(side) + Vector3.UP * 0.1)
	o.chase(_player)


func _send_away(unit: Dictionary) -> void:
	unit.leaving = true
	if is_instance_valid(unit.driver):
		unit.driver.leave()


func _remove(unit: Dictionary) -> void:
	for o: Officer in unit.officers:
		if is_instance_valid(o) and not o.is_dead():
			o.queue_free()
	if is_instance_valid(unit.car) and not unit.car.is_wrecked():
		unit.car.queue_free()
	units.erase(unit)


## A police car on a free lane point SPAWN_MIN_DISTANCE or more from the player,
## pointed along the lane with the shorter route to them; {} if none is free.
func _spawn_unit() -> Dictionary:
	var target := Vector2(_player.global_position.x, _player.global_position.z)
	var best_at := Vector2.INF
	var best_lane := -1
	var best_len := INF
	var found := 0
	for attempt in SPAWN_TRIES:
		if found == SPAWN_CANDIDATES:
			break
		var lane := _rng.randi() % _lanes.lanes.size()
		var pts: PackedVector2Array = _lanes.lanes[lane].points
		var at := pts[_rng.randi() % pts.size()]
		if at.distance_to(target) < SPAWN_MIN_DISTANCE or not _free(at):
			continue
		found += 1
		var start := LaneRoute.best_start(_lanes, at, target, 4.0)
		var length := LaneRoute.route_length(_lanes, LaneRoute.find(_lanes, start, target), at)
		if at.distance_to(target) > SPAWN_PREFER_WITHIN:
			length += 10000.0
		if length < best_len:
			best_at = at
			best_lane = start
			best_len = length
	if best_lane >= 0:
		var at := best_at
		var start := best_lane
		var info: Dictionary = _lanes.lanes[start]
		var car := CarBuilder.build_police(_spawned)
		car.name = "Police%d" % _spawned
		car.position = Vector3(at.x, WorldBuilder.PARKED_DROP, at.y)
		car.rotation.y = atan2(-info.dir.x, -info.dir.y)
		_cars.add_child(car)
		var driver := PoliceDriver.attach(car, _lanes, start, _player)
		var officers: Array[Officer] = []
		for k in 2:
			var o := Officer.spawn(_spawned * 2 + k, _crime_log, _wanted)
			o.car = car
			o.walk = _walk
			add_child(o)
			o.global_position = car.global_position
			o.arrested.connect(func(_p: Player) -> void: busted.emit())
			officers.append(o)
		_spawned += 1
		var unit := {car = car, driver = driver, officers = officers, leaving = false}
		units.append(unit)
		return unit
	return {}


func _free(at: Vector2) -> bool:
	var box := BoxShape3D.new()
	box.size = Vector3(4, 2, 6)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = Layers.VEHICLES | Layers.BODIES
	q.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 1.0, at.y))
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _process(_delta: float) -> void:
	# Officers riding along stay with their car.
	for unit in units:
		for o: Officer in unit.officers:
			if is_instance_valid(o) and o.is_in_car() and is_instance_valid(unit.car):
				o.global_position = unit.car.global_position
