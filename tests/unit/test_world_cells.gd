extends GutTest


func test_cell_of_and_rect() -> void:
	assert_eq(WorldCells.cell_of(Vector2(255.9, 0)), Vector2i(0, 0))
	assert_eq(WorldCells.cell_of(Vector2(256, 0)), Vector2i(1, 0))
	assert_eq(WorldCells.cell_rect(Vector2i(1, 2)), Rect2(256, 512, 256, 256))


func test_distance_to_cell() -> void:
	assert_eq(WorldCells.distance_to_cell(Vector2(100, 100), Vector2i(0, 0)), 0.0)
	assert_almost_eq(WorldCells.distance_to_cell(Vector2(300, 100), Vector2i(0, 0)), 44.0, 0.001)
	assert_almost_eq(WorldCells.distance_to_cell(Vector2(300, 300), Vector2i(0, 0)), Vector2(44, 44).length(), 0.001)


func test_cells_within_clamped_to_layout() -> void:
	var cells := WorldCells.cells_within(Vector2(10, 10), 300.0, Vector2(400, 400))
	cells.sort()
	assert_eq(cells, [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0)] as Array[Vector2i], "the far corner of (1, 1) is 348 m away")
	var near := WorldCells.cells_within(Vector2(10, 10), 100.0, Vector2(1200, 1200))
	assert_eq(near, [Vector2i(0, 0)] as Array[Vector2i], "no negative cells, nothing out of range")


func test_index_covers_every_item_once() -> void:
	var layout := EstateDruzba.build()
	var index := WorldCells.index(layout)
	for key: String in ["blocks", "buildings", "props"]:
		var seen: Array[int] = []
		for cell: Vector2i in index:
			seen.append_array(index[cell][key])
		seen.sort()
		var all: Array[int] = []
		for i in (layout.get(key) as Array).size():
			all.append(i)
		assert_eq(seen, all, key)
	assert_true(1 in index[Vector2i(1, 0)].blocks, "block 1 is centred at (290, 67)")


func test_tiled_estate_validates() -> void:
	var tiled := TiledEstate.build(3)
	assert_eq(tiled.validate(), "")
	assert_eq(tiled.blocks.size(), 9 * EstateDruzba.build().blocks.size())
	assert_eq(tiled.size, Vector2(1200, 1200))
