extends GutTest

var layout: EstateLayout
var graph: WalkGraph


func before_all() -> void:
	layout = EstateDruzba.build()
	graph = WalkGraph.from_layout(layout)


func _walkable_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for i in layout.roads.size():
		for r in GroundBuilder.pavement_rects(layout, i):
			rects.append(r.grow(0.1))
	for p: Dictionary in layout.paths:
		rects.append(EstateLayout.segment_rect(p).grow(0.1))
	return rects


func test_druzba_graph_is_connected() -> void:
	var comps := graph.components()
	var largest := 0
	for c in comps:
		largest = maxi(largest, c.size())
	assert_gte(float(largest) / graph.points.size(), 0.95, "%d components, largest %d of %d" % [comps.size(), largest, graph.points.size()])


func test_nodes_are_walkable() -> void:
	var rects := _walkable_rects()
	for i in graph.points.size():
		var p := graph.points[i]
		assert_true(rects.any(func(r: Rect2) -> bool: return r.has_point(p)), "node %d at %s is on a pavement or path" % [i, p])
		for f: Dictionary in layout.footprints():
			assert_false(f.rect.has_point(p), "node %d inside %s" % [i, f.name])


func test_edges_avoid_buildings() -> void:
	for i in graph.points.size():
		for j in graph.neighbours[i]:
			for t: float in [0.25, 0.5, 0.75]:
				var p := graph.points[i].lerp(graph.points[j], t)
				for f: Dictionary in layout.footprints():
					assert_false(f.rect.has_point(p), "edge %d-%d crosses %s" % [i, j, f.name])


func test_spacing() -> void:
	for i in graph.points.size():
		for j in graph.neighbours[i]:
			assert_lte(graph.points[i].distance_to(graph.points[j]), WalkGraph.MAX_LINK + 0.01, "edge %d-%d" % [i, j])


func test_neighbours_symmetric() -> void:
	for i in graph.points.size():
		for j in graph.neighbours[i]:
			assert_true(i in graph.neighbours[j], "edge %d-%d both ways" % [i, j])


func test_nearest_and_distance() -> void:
	var n := graph.nearest(graph.points[5] + Vector2(0.3, 0))
	assert_eq(n, 5)
	assert_almost_eq(graph.distance_to_edges(graph.points[5]), 0.0, 0.001)
	assert_gt(graph.distance_to_edges(Vector2(120, 235)), 5.0)


func test_path_follows_edges() -> void:
	var biggest: PackedInt32Array = graph.components()[0]
	for c in graph.components():
		if c.size() > biggest.size():
			biggest = c
	var a := graph.points[biggest[0]]
	var b := graph.points[biggest[biggest.size() - 1]]
	var path := graph.path(a, b)
	assert_gt(path.size(), 1)
	assert_eq(path[0], a)
	assert_eq(path[path.size() - 1], b)
	for k in range(1, path.size()):
		var i := graph.nearest(path[k - 1])
		var j := graph.nearest(path[k])
		assert_true(j in graph.neighbours[i], "step %d follows an edge" % k)


func test_path_to_same_node() -> void:
	assert_eq(graph.path(graph.points[3], graph.points[3]), PackedVector2Array([graph.points[3]]))
