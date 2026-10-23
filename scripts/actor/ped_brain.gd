class_name PedBrain
extends RefCounted
## Where a pedestrian walks next on the WalkGraph. The pedestrian is always on the
## edge from `previous` (the last node reached) to `target`.

const TURN_BACK_AFTER := 3.0
const FLEE_TIME := 8.0

var graph: WalkGraph
var target: int
var previous: int
var fleeing_s := 0.0

var _rng := RandomNumberGenerator.new()
var _blocked_s := 0.0
var _threat := Vector2.ZERO


func _init(walk_graph: WalkGraph, start: int, seed: int) -> void:
	graph = walk_graph
	_rng.seed = seed
	previous = start
	target = start
	arrive()


func is_fleeing() -> bool:
	return fleeing_s > 0.0


## Called when the pedestrian reaches `target`: choose the next edge.
func arrive() -> void:
	var at := target
	var options := Array(graph.neighbours[at])
	if is_fleeing():
		target = _farthest_from_threat(options)
	else:
		var forward := options.filter(func(n: int) -> bool: return n != previous)
		if forward.is_empty():
			target = previous
		else:
			target = forward[_rng.randi() % forward.size()]
	previous = at
	_blocked_s = 0.0


func blocked(dt: float) -> void:
	_blocked_s += dt
	if _blocked_s >= TURN_BACK_AFTER:
		var t := target
		target = previous
		previous = t
		_blocked_s = 0.0


func clear() -> void:
	_blocked_s = 0.0


func flee_from(threat: Vector2) -> void:
	_threat = threat
	fleeing_s = FLEE_TIME
	var options := Array(graph.neighbours[previous])
	target = _farthest_from_threat(options)


func tick(dt: float) -> void:
	fleeing_s = maxf(fleeing_s - dt, 0.0)


func _farthest_from_threat(options: Array) -> int:
	var best: int = options[0]
	for n: int in options:
		if graph.points[n].distance_to(_threat) > graph.points[best].distance_to(_threat):
			best = n
	return best
