class_name TrafficDriver
extends Node
## Drives one Car along LaneGraph lanes through Car.set_controls, like a player
## would: steers at a point ahead, holds the brain's target speed, and stops for
## anything in a box ahead of the bonnet.

const LOOKAHEAD := 8.0
## Long enough to stop from cruise speed before the bumper reaches what it saw.
const SENSE_SIZE := Vector3(2.0, 1.2, 10.0)
const RESUME_AFTER := 0.5
## Cars blocking each other in a loop this long: the lowest instance id in the loop pushes on.
const DEADLOCK_AFTER := 3.0
const MAX_CHAIN := 8
const IGNORE_FOR := 2.0
const STUCK_SPEED := 0.5
const ONCOMING_DOT := -0.5
## Wait here for the junction to be free, and let it go once this far past its centre.
const STOP_LINE := 9.0
const CLEAR_OF_JUNCTION := 12.0

var brain: TrafficBrain
var car: Car
## Seconds spent crawling with nothing in the way (the soak watches this).
var stuck_s := 0.0
var blocked_by: Object

var locks: JunctionLocks
## The junction this car holds, or -1.
var holding := -1

var _clear_s := 0.0
var _mutual_s := 0.0
var _ignore_s := 0.0
var _probe := PhysicsShapeQueryParameters3D.new()


static func attach(target: Car, graph: LaneGraph, lane: int, seed: int, junction_locks: JunctionLocks) -> TrafficDriver:
	var d := TrafficDriver.new()
	d.name = "TrafficDriver"
	d.car = target
	d.locks = junction_locks
	d.brain = TrafficBrain.new(graph, lane, seed)
	target.occupied = true
	target.set_meta("traffic", true)
	target.add_child(d)
	return d


func _init() -> void:
	var box := BoxShape3D.new()
	box.size = SENSE_SIZE
	_probe.shape = box
	_probe.collision_mask = Layers.VEHICLES | Layers.BODIES


func _ready() -> void:
	_probe.exclude = [car.get_rid()]


func _physics_process(delta: float) -> void:
	if car.is_wrecked():
		return
	var pos := Vector2(car.global_position.x, car.global_position.z)
	var target := brain.steer_point(pos, LOOKAHEAD)
	var fwd := -car.global_basis.z
	var to := Vector3(target.x, 0, target.y) - car.global_position
	# Vector2.angle_to is clockwise-positive in map XZ; Godot's left steer is positive.
	var steer := clampf(-Vector2(fwd.x, fwd.z).angle_to(Vector2(to.x, to.z)) * 2.0, -1.0, 1.0)
	var want := brain.target_speed(pos)
	var waiting_turn := not _right_of_way(pos)
	if waiting_turn:
		want = 0.0
	blocked_by = _sense()
	_ignore_s = maxf(_ignore_s - delta, 0.0)
	if blocked_by and _ignore_s <= 0.0:
		_clear_s = 0.0
		_watch_deadlock(delta)
		if _ignore_s <= 0.0:
			want = 0.0
	else:
		_mutual_s = 0.0
		_clear_s += delta
		if _clear_s < RESUME_AFTER:
			want = 0.0
	var speed := car.forward_speed()
	var throttle := 1.0 if speed < want - 0.5 else 0.0
	var brake := 0.0
	if want == 0.0 and speed > 0.3:
		brake = 1.0
	elif speed > want + 1.0:
		brake = 1.0
	# Holding the pedal at a standstill would reverse; a waiting car holds the handbrake instead.
	car.set_controls(throttle, brake, steer, want == 0.0 and speed <= 0.3)
	if speed < STUCK_SPEED and blocked_by == null and not waiting_turn and _clear_s >= RESUME_AFTER:
		stuck_s += delta
	else:
		stuck_s = 0.0


## Claims the junction ahead near the stop line and lets go of the one behind;
## false while another car holds the junction this car must cross.
func _right_of_way(pos: Vector2) -> bool:
	var graph := brain.graph
	if holding >= 0 and pos.distance_to(graph.junction_centre(holding)) > CLEAR_OF_JUNCTION and graph.junction_of(brain.lane) != holding:
		locks.release(holding, self)
		holding = -1
	var pts: PackedVector2Array = graph.lanes[brain.lane].points
	if pos.distance_to(pts[pts.size() - 1]) > STOP_LINE:
		return true
	var ahead := graph.junction_of(brain.lane)
	if holding >= 0 and holding != ahead:
		# Still clearing the last junction; take the next one when free of it.
		return locks.claim(ahead, self) and _swap_hold(ahead)
	if locks.claim(ahead, self):
		holding = ahead
		return true
	return false


func _swap_hold(junction: int) -> bool:
	locks.release(holding, self)
	holding = junction
	return true


func _exit_tree() -> void:
	if holding >= 0:
		locks.release(holding, self)
		holding = -1


func _sense() -> Object:
	var half_len: float = car.spec.body.z / 2.0
	var local := Vector3(0, CarBuilder.CLEARANCE + SENSE_SIZE.y / 2.0, -half_len - SENSE_SIZE.z / 2.0)
	_probe.transform = car.global_transform * Transform3D(Basis.IDENTITY, local)
	var fwd := -car.global_basis.z
	for hit in car.get_world_3d().direct_space_state.intersect_shape(_probe, 4):
		var other := hit.collider as Car
		# Oncoming cars keep to their own lane; only people and same-way traffic block.
		if other and (-other.global_basis.z).dot(fwd) < ONCOMING_DOT:
			continue
		return hit.collider
	return null


func _watch_deadlock(delta: float) -> void:
	var loop := _blocking_loop()
	if loop.is_empty():
		_mutual_s = 0.0
		return
	_mutual_s += delta
	if _mutual_s < DEADLOCK_AFTER:
		return
	if _should_push(loop):
		_ignore_s = IGNORE_FOR
	_mutual_s = 0.0


## The car holding a junction goes first; with no holder in the loop, the lowest id does.
func _should_push(loop: Array[Car]) -> bool:
	if holding >= 0:
		return true
	var lowest := car.get_instance_id()
	for c in loop:
		var d: TrafficDriver = c.get_node("TrafficDriver")
		if d.holding >= 0:
			return false
		lowest = mini(lowest, c.get_instance_id())
	return lowest == car.get_instance_id()


## The traffic cars in a waiting loop that comes back to this car, or [] if none.
func _blocking_loop() -> Array[Car]:
	var loop: Array[Car] = []
	var current: Object = blocked_by
	for i in MAX_CHAIN:
		var other := current as Car
		if other == null:
			return []
		if other == car:
			return loop
		var driver: TrafficDriver = other.get_node_or_null("TrafficDriver")
		if driver == null:
			return []
		loop.append(other)
		current = driver.blocked_by
	return []
