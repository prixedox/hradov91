class_name LaneRoute
extends RefCounted
## Shortest-in-lanes route over a LaneGraph (breadth-first search).


## Lanes from `from_lane` to the lane passing closest to `to`, both included.
static func find(graph: LaneGraph, from_lane: int, to: Vector2) -> PackedInt32Array:
	var goal := graph.nearest_lane(to)
	var came_from := {from_lane: -1}
	var queue: Array[int] = [from_lane]
	while not queue.is_empty():
		var lane: int = queue.pop_front()
		if lane == goal:
			break
		for n in graph.next[lane]:
			if not came_from.has(n):
				came_from[n] = lane
				queue.append(n)
	if not came_from.has(goal):
		push_error("LaneRoute.find: no route from lane %d to lane %d near %s; the lane graph is not strongly connected" % [from_lane, goal, to])
		return PackedInt32Array([from_lane])
	var route := PackedInt32Array()
	var at := goal
	while at != -1:
		route.insert(0, at)
		at = came_from[at]
	return route
