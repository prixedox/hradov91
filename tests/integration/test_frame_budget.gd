extends GutTest
## Every cell of the city stays within the renderer budget, so the map can grow without
## the frame rate falling: the streamer keeps the same number of cells loaded.


func test_every_city_cell_is_within_budget() -> void:
	var layout: EstateLayout = Hradov.build()
	var index := WorldCells.index(layout)
	assert_gt(index.size(), 0)
	for cell: Vector2i in index:
		var node := Node3D.new()
		for i: int in index[cell].blocks:
			node.add_child(WorldBuilder.block_node(layout, i))
		for i: int in index[cell].buildings:
			node.add_child(WorldBuilder.building_node(layout, i))
		for i: int in index[cell].props:
			node.add_child(WorldBuilder.prop_node(layout, i))
		for chunk: Vector2i in index[cell].detail:
			node.add_child(WorldBuilder.detail_node(layout, chunk))
		for chunk: Vector2i in index[cell].countryside:
			node.add_child(Countryside.build(layout, chunk))
		var cost := FrameBudget.measure(node)
		node.free()
		assert_lte(cost.surfaces, FrameBudget.CELL_SURFACES, "cell %s builds %d surfaces" % [cell, cost.surfaces])
		assert_lte(cost.triangles, FrameBudget.CELL_TRIANGLES, "cell %s builds %d triangles" % [cell, cost.triangles])


func test_measure_counts_a_multimesh_per_instance() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = BoxMesh.new()
	mm.instance_count = 3
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	var cost := FrameBudget.measure(node)
	node.free()
	assert_eq(cost.surfaces, 1)
	assert_eq(cost.triangles, 12 * 3, "a box is 12 triangles, three of them")
