class_name LaneRoute
extends RefCounted
## Shortest-distance route over a LaneGraph (Dijkstra, a lane costs its length).


## Lanes from `from_lane` to the lane passing closest to `to`, both included.
static func find(graph: LaneGraph, from_lane: int, to: Vector2) -> PackedInt32Array:
	var goal := graph.nearest_lane(to)
	var dist := {from_lane: 0.0}
	var came_from := {from_lane: -1}
	var open: Array[int] = [from_lane]
	while not open.is_empty():
		var best := 0
		for k in open.size():
			if dist[open[k]] < dist[open[best]]:
				best = k
		var lane: int = open.pop_at(best)
		if lane == goal:
			break
		for n in graph.next[lane]:
			var cost: float = dist[lane] + _length(graph, n)
			if not dist.has(n) or cost < dist[n]:
				dist[n] = cost
				came_from[n] = lane
				if not n in open:
					open.append(n)
	if not came_from.has(goal):
		push_error("LaneRoute.find: no route from lane %d to lane %d near %s; the lane graph is not strongly connected" % [from_lane, goal, to])
		return PackedInt32Array([from_lane])
	var route := PackedInt32Array()
	var at := goal
	while at != -1:
		route.insert(0, at)
		at = came_from[at]
	return route


## Of the lanes passing within `radius` of `near`, the one with the shortest route to `to`.
static func best_start(graph: LaneGraph, near: Vector2, to: Vector2, radius := 8.0) -> int:
	var best := graph.nearest_lane(near)
	var best_len := INF
	for i in graph.lanes.size():
		var close := false
		for q: Vector2 in graph.lanes[i].points:
			if q.distance_to(near) <= radius:
				close = true
				break
		if close:
			var length := route_length(graph, find(graph, i, to))
			if length < best_len:
				best = i
				best_len = length
	return best


static func route_length(graph: LaneGraph, route: PackedInt32Array) -> float:
	var total := 0.0
	for lane in route:
		total += _length(graph, lane)
	return total


static func _length(graph: LaneGraph, lane: int) -> float:
	var pts: PackedVector2Array = graph.lanes[lane].points
	return pts[0].distance_to(pts[pts.size() - 1])
