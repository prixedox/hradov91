extends GutTest

var graph: LaneGraph


func before_all() -> void:
	graph = LaneGraph.from_layout(EstateDruzba.build())


func test_steer_point_advances() -> void:
	var b := TrafficBrain.new(graph, 0, 1)
	var lane: Dictionary = graph.lanes[0]
	var start: Vector2 = lane.points[0]
	var p1 := b.steer_point(start, 8.0)
	var further: Vector2 = start + lane.dir * 25.0
	var p2 := b.steer_point(further, 8.0)
	assert_gt((p2 - start).dot(lane.dir), (p1 - start).dot(lane.dir), "the steer point moves along the lane")
	assert_gt((p2 - further).dot(lane.dir), 0.0, "and stays ahead of the car")


func test_lane_change_at_end() -> void:
	var b := TrafficBrain.new(graph, 0, 1)
	var lane: Dictionary = graph.lanes[0]
	var pts: PackedVector2Array = lane.points
	for p in pts:
		b.steer_point(p, 8.0)
	b.steer_point(pts[pts.size() - 1], 8.0)
	assert_true(b.lane in graph.next[0], "moved onto a successor lane")


func test_slows_near_junction() -> void:
	var b := TrafficBrain.new(graph, 0, 1)
	var pts: PackedVector2Array = graph.lanes[0].points
	assert_eq(b.target_speed(pts[0]), TrafficBrain.CRUISE)
	var near_end: Vector2 = pts[pts.size() - 1] - graph.lanes[0].dir * 5.0
	assert_eq(b.target_speed(near_end), TrafficBrain.JUNCTION)
