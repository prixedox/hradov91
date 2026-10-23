class_name PoliceDriver
extends Node
## Drives a police car to the player: along a lane route from afar, straight at
## them up close. Stops short of a player on foot; rams a player in a car.

signal arrived_at_target

const CRUISE := 14.0
const JUNCTION := 8.0
const LOOKAHEAD := 8.0
const PURSUIT_RANGE := 60.0
const STOP_AT := 9.0
const ARRIVED_WITHIN := 10.0
## Stopped this long within GOOD_ENOUGH (a lamp post, a parked car in the way): the
## officers get out and run the rest.
const STALLED_S := 1.0
const GOOD_ENOUGH := 25.0
const REROUTE_S := 3.0

var brain: TrafficBrain
var car: Car
var target: Player
## True once the car has stopped close to a player on foot.
var arrived := false

var _reroute_s := 0.0
var _stalled_s := 0.0


static func attach(police_car: Car, graph: LaneGraph, lane: int, player: Player) -> PoliceDriver:
	var d := PoliceDriver.new()
	d.name = "PoliceDriver"
	d.car = police_car
	d.target = player
	d.brain = TrafficBrain.new(graph, lane, police_car.get_instance_id())
	d.brain.cruise = CRUISE
	d.brain.junction_speed = JUNCTION
	police_car.occupied = true
	police_car.siren = true
	police_car.add_child(d)
	return d


## Give up the chase: lights off, back to wandering the lanes.
func leave() -> void:
	target = null
	arrived = false
	car.siren = false
	brain.cruise = TrafficBrain.CRUISE
	brain.junction_speed = TrafficBrain.JUNCTION
	brain.set_route(PackedInt32Array())


func _physics_process(delta: float) -> void:
	if car.is_wrecked():
		set_physics_process(false)
		return
	var pos := Vector2(car.global_position.x, car.global_position.z)
	var aim := brain.steer_point(pos, LOOKAHEAD)
	var want := brain.target_speed(pos)
	if target and is_instance_valid(target):
		var goal := Vector2(target.global_position.x, target.global_position.z)
		var dist := pos.distance_to(goal)
		if dist <= PURSUIT_RANGE:
			aim = goal
			# Brake early enough to stop STOP_AT short (about 5 m/s² of braking).
			want = CRUISE if target.is_driving() else clampf(sqrt(maxf(dist - STOP_AT, 0.0) * 6.0), 0.0, CRUISE)
		else:
			_reroute_s -= delta
			if _reroute_s <= 0.0:
				_reroute_s = REROUTE_S
				brain.set_route(LaneRoute.find(brain.graph, brain.lane, goal))
		var speed := absf(car.forward_speed())
		_stalled_s = _stalled_s + delta if speed < 0.5 and dist <= GOOD_ENOUGH else 0.0
		var close_and_still := dist <= ARRIVED_WITHIN and speed < 0.5
		if not arrived and not target.is_driving() and (close_and_still or _stalled_s >= STALLED_S):
			arrived = true
			arrived_at_target.emit()
	_drive(aim, want)


func _drive(aim: Vector2, want: float) -> void:
	var fwd := -car.global_basis.z
	var to := Vector3(aim.x, 0, aim.y) - car.global_position
	# Vector2.angle_to is clockwise-positive in map XZ; Godot's left steer is positive.
	var steer := clampf(-Vector2(fwd.x, fwd.z).angle_to(Vector2(to.x, to.z)) * 2.0, -1.0, 1.0)
	var speed := car.forward_speed()
	var throttle := 1.0 if speed < want - 0.5 else 0.0
	var brake := 1.0 if speed > want + 1.0 and speed > 0.3 else 0.0
	car.set_controls(throttle, brake, steer, want == 0.0 and speed <= 0.3)
