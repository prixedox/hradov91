class_name TrafficBrain
extends RefCounted
## Follows LaneGraph lanes: hands out a steering point ahead of the car and a
## target speed, and picks a random onward lane at each lane end.

const CRUISE := 9.0
const JUNCTION := 4.0
## Far enough out to brake from cruise to junction speed before the lane ends.
const SLOW_WITHIN := 20.0
## A lane point counts as passed once the car is this close or beyond it.
const PASS_RADIUS := 4.0

var graph: LaneGraph
var lane: int
## Cruise speed on open road; police drive faster than traffic.
var cruise := CRUISE
var junction_speed := JUNCTION

var _index := 1
var _rng := RandomNumberGenerator.new()
## Lanes still to drive, in order, before random turns resume.
var _route := PackedInt32Array()


func _init(lane_graph: LaneGraph, start_lane: int, seed: int) -> void:
	graph = lane_graph
	lane = start_lane
	_rng.seed = seed


func steer_point(pos: Vector2, lookahead: float) -> Vector2:
	_advance(pos)
	var pts: PackedVector2Array = graph.lanes[lane].points
	var i := _index
	while i < pts.size() - 1 and pts[i].distance_to(pos) < lookahead:
		i += 1
	return pts[i]


func target_speed(pos: Vector2) -> float:
	var pts: PackedVector2Array = graph.lanes[lane].points
	return junction_speed if pos.distance_to(pts[pts.size() - 1]) < SLOW_WITHIN else cruise


## Follow `lanes` (starting with the current lane) instead of turning at random.
func set_route(lanes: PackedInt32Array) -> void:
	_route = lanes.slice(1) if not lanes.is_empty() and lanes[0] == lane else lanes


func _advance(pos: Vector2) -> void:
	var pts: PackedVector2Array = graph.lanes[lane].points
	var dir: Vector2 = graph.lanes[lane].dir
	while _index < pts.size() and (pts[_index].distance_to(pos) < PASS_RADIUS or (pts[_index] - pos).dot(dir) < 0.0):
		_index += 1
	if _index >= pts.size():
		var options: PackedInt32Array = graph.next[lane]
		if not _route.is_empty() and _route[0] in options:
			lane = _route[0]
			_route = _route.slice(1)
		else:
			_route = PackedInt32Array()
			lane = options[_rng.randi() % options.size()]
		_index = 1
