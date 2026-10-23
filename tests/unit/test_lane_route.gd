extends GutTest

var graph: LaneGraph


func before_all() -> void:
	graph = LaneGraph.from_layout(EstateDruzba.build())


func _closest_distance(lane: int, p: Vector2) -> float:
	var best := INF
	for q: Vector2 in graph.lanes[lane].points:
		best = minf(best, q.distance_to(p))
	return best


func test_nearest_lane() -> void:
	var p: Vector2 = graph.lanes[5].points[1]
	assert_eq(graph.nearest_lane(p), 5)


func test_route_reaches_target_lane() -> void:
	var target := Vector2(380, 200)
	var route := LaneRoute.find(graph, 0, target)
	assert_gt(route.size(), 0)
	assert_eq(route[-1], graph.nearest_lane(target))


func test_route_follows_links() -> void:
	var route := LaneRoute.find(graph, 0, Vector2(200, 100))
	for k in range(1, route.size()):
		assert_true(route[k] in graph.next[route[k - 1]], "lane %d follows %d" % [route[k], route[k - 1]])


func test_route_to_own_lane_is_single() -> void:
	var p: Vector2 = graph.lanes[3].points[1]
	assert_eq(LaneRoute.find(graph, 3, p), PackedInt32Array([3]))


func test_every_lane_reaches_every_point() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for k in 20:
		var from := rng.randi() % graph.lanes.size()
		var to := Vector2(rng.randf_range(20, 380), rng.randf_range(20, 380))
		var route := LaneRoute.find(graph, from, to)
		assert_eq(route[0], from)
		assert_eq(route[-1], graph.nearest_lane(to))


func test_route_takes_the_short_way() -> void:
	# From the north ring heading east, to a point just west along the north ring:
	# going round the whole estate is far longer than any route via the junctions.
	var start := graph.nearest_lane(Vector2(300, 22.25))
	var route := LaneRoute.find(graph, start, Vector2(380, 380))
	var total := 0.0
	for lane in route:
		var pts: PackedVector2Array = graph.lanes[lane].points
		total += pts[0].distance_to(pts[pts.size() - 1])
	assert_lt(total, 900.0, "no detour round the whole ring")
