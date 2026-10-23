extends GutTest

var layout: EstateLayout
var graph: LaneGraph


func before_all() -> void:
	layout = EstateDruzba.build()
	graph = LaneGraph.from_layout(layout)


func test_lanes_come_in_opposite_pairs() -> void:
	var per_piece := {}
	for lane: Dictionary in graph.lanes:
		per_piece[lane.piece] = per_piece.get(lane.piece, []) + [lane.dir]
	for piece: int in per_piece:
		var dirs: Array = per_piece[piece]
		assert_eq(dirs.size(), 2, "piece %d has two lanes" % piece)
		assert_almost_eq((dirs[0] as Vector2).dot(dirs[1]), -1.0, 0.001, "piece %d lanes run opposite ways" % piece)
	for i in layout.roads.size():
		assert_true(graph.lanes.any(func(l: Dictionary) -> bool: return l.road == i), "road %d has lanes" % i)


func test_right_hand_traffic() -> void:
	for lane: Dictionary in graph.lanes:
		var road: Dictionary = layout.roads[lane.road]
		var p: Vector2 = lane.points[lane.points.size() / 2]
		var centre := Geometry2D.get_closest_point_to_segment(p, road.from, road.to)
		assert_gt((lane.dir as Vector2).cross(p - centre), 0.0, "lane on road %d drives on the right" % lane.road)


func test_every_lane_has_a_successor() -> void:
	for i in graph.lanes.size():
		assert_gt(graph.next[i].size(), 0, "lane %d continues somewhere" % i)


func test_no_u_turn_links() -> void:
	for i in graph.lanes.size():
		for j in graph.next[i]:
			assert_ne(graph.lanes[i].piece, graph.lanes[j].piece, "lane %d does not U-turn into lane %d" % [i, j])


func test_druzba_lanes_strongly_connected() -> void:
	assert_true(graph.is_strongly_connected())


func test_lane_points_on_road() -> void:
	for lane: Dictionary in graph.lanes:
		var rect := EstateLayout.segment_rect(layout.roads[lane.road])
		for p: Vector2 in lane.points:
			assert_true(rect.has_point(p), "lane point %s on road %d" % [p, lane.road])


func test_point_spacing() -> void:
	for lane: Dictionary in graph.lanes:
		for k in range(1, lane.points.size()):
			assert_lte((lane.points[k] as Vector2).distance_to(lane.points[k - 1]), LaneGraph.POINT_SPACING + 0.01)


func test_junction_ids_cluster_lane_ends() -> void:
	var at_t := {}
	for i in graph.lanes.size():
		var pts: PackedVector2Array = graph.lanes[i].points
		if pts[pts.size() - 1].distance_to(Vector2(200, 200)) < 8.0:
			at_t[graph.junction_of(i)] = true
	assert_eq(at_t.size(), 1, "all lanes ending at the T share one junction")
	var centre := graph.junction_centre(at_t.keys()[0])
	assert_lt(centre.distance_to(Vector2(200, 200)), 5.0)


func test_junction_locks_one_holder() -> void:
	var locks := JunctionLocks.new()
	var a := RefCounted.new()
	var b := RefCounted.new()
	assert_true(locks.claim(3, a))
	assert_true(locks.claim(3, a), "claiming again is fine for the holder")
	assert_false(locks.claim(3, b))
	assert_true(locks.claim(4, b), "other junctions are independent")
	locks.release(3, b)
	assert_false(locks.claim(3, b), "only the holder can release")
	locks.release(3, a)
	assert_true(locks.claim(3, b))
