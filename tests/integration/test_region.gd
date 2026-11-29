extends GutTest
## The first piece of the region: the city stays flat on its pad, the ridge rises, the
## country road climbs it gently, and a traffic car drives it over the ridge.

var _layout: EstateLayout


func before_all() -> void:
	_layout = Region.build()


func test_the_region_is_valid_and_the_city_is_flat() -> void:
	assert_eq(_layout.validate(), "")
	for xz: Vector2 in [Vector2(_layout.spawn.x, _layout.spawn.z), Vector2(600, 200), Vector2(1000, 100)]:
		assert_almost_eq(_layout.height_at(xz), 0.0, 0.01, "the city at %s stays at 0" % xz)


func test_the_village_stands_on_its_pad() -> void:
	var houses := _layout.buildings.filter(func(b: Dictionary) -> bool:
		return b.kind in [&"house", &"semi_house"] and Region.FAR_PAD.has_point(b.rect.get_center()))
	assert_gte(houses.size(), 10, "a village, not a farmstead")
	for b: Dictionary in houses:
		assert_almost_eq(_layout.height_at(b.rect.get_center()), Region.FAR_PAD_HEIGHT, 0.01, "level on the pad")


func test_the_countryside_cells_keep_to_the_budget() -> void:
	var index := WorldCells.index(_layout)
	for cell: Vector2i in [WorldCells.cell_of(Vector2(Region.RIDGE_X, 300)), WorldCells.cell_of(Vector2(1400, 300))]:
		var node := Node3D.new()
		for chunk: Vector2i in index[cell].countryside:
			node.add_child(Countryside.build(_layout, chunk))
		var cost := FrameBudget.measure(node)
		node.free()
		assert_gt(cost.surfaces, 0, "cell %s has trees or hedges" % cell)
		assert_lte(cost.surfaces, FrameBudget.CELL_SURFACES, "cell %s" % cell)
		assert_lte(cost.triangles, FrameBudget.CELL_TRIANGLES, "cell %s" % cell)


func test_the_ridge_rises_and_the_river_cuts_below() -> void:
	var off_road := Vector2(Region.RIDGE_X, 500)
	assert_gt(_layout.height_at(off_road), 20.0, "a ridge, not a bump")
	assert_lt(_layout.height_at(Vector2(700, Region.RIVER_Z + 30.0)), 0.0, "the river bed is below the fields")


func test_the_country_road_never_climbs_steeper_than_the_grade() -> void:
	var z := Hradov.avenue_z()
	var worst := 0.0
	var x := IndustrialZone.EAST
	var top := 0.0
	while x < Region.ROAD_END_X - 4.0:
		var a := _layout.height_at(Vector2(x, z))
		var b := _layout.height_at(Vector2(x + 4.0, z))
		worst = maxf(worst, absf(b - a) / 4.0)
		top = maxf(top, a)
		x += 4.0
	assert_lte(worst, TerrainShape.ROAD_GRADE + 0.005, "graded")
	assert_gt(top, 10.0, "the road does climb over the ridge")


func test_a_traffic_car_drives_the_country_road_over_the_ridge() -> void:
	var main: Node = preload("res://scenes/main.tscn").instantiate()
	main.layout_factory = Region.build
	add_child_autofree(main)
	await wait_seconds(1.0)
	var z := Hradov.avenue_z()
	var start := Vector2(Region.RIDGE_X - 260.0, z)
	var lane := -1
	for side: float in [-1.75, 1.75]:
		var l: int = main.lane_graph.nearest_lane(start + Vector2(0, side))
		if main.lane_graph.lanes[l].dir.x > 0.5:
			lane = l
	assert_gt(lane, -1, "an eastbound lane on the country road")
	var car := CarBuilder.build(&"hranatka", 5)
	main.get_node("World/Cars").add_child(car)
	car.global_position = Vector3(start.x, main.layout.height_at(start) + 0.4, start.y + 1.75)
	car.rotation.y = -PI / 2.0
	TrafficDriver.attach(car, main.lane_graph, lane, 7, main.population.junction_locks)
	var target_x := Region.RIDGE_X + 260.0
	var worst_off := 0.0
	for i in 90:
		# The streamer loads round the player, so he rides along above the car.
		main.player.global_position = car.global_position + Vector3(0, 30, 0)
		await wait_seconds(1.0)
		var xz := Vector2(car.global_position.x, car.global_position.z)
		worst_off = maxf(worst_off, absf(car.global_position.y - main.layout.height_at(xz)))
		assert_gt(car.global_basis.y.dot(Vector3.UP), 0.8, "upright at %s" % xz)
		if car.global_position.x >= target_x:
			break
	assert_gte(car.global_position.x, target_x, "over the ridge")
	assert_lt(worst_off, 2.0, "on the road surface all the way")
