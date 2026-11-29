extends GutTest
## The region round Hradov: the city flat at its regional place, roads to the other town sites
## and through the villages that any car can drive end to end, graded over the ridge.

var _layout: EstateLayout
var _origin_was: Vector2


func before_all() -> void:
	_origin_was = Hradov.origin
	Hradov.origin = Region.HRADOV_AT
	_layout = Region.build()


func after_all() -> void:
	Hradov.origin = _origin_was


func test_the_region_refuses_a_city_left_elsewhere() -> void:
	Hradov.origin = Vector2.ZERO
	assert_null(Region.build(), "the region needs the city at HRADOV_AT")
	assert_push_error("set it before building the region")
	Hradov.origin = Region.HRADOV_AT


func test_the_region_is_valid_and_the_city_is_flat() -> void:
	assert_eq(_layout.validate(), "")
	assert_eq(_layout.size, Region.SIZE)
	for city: Vector2 in [Vector2(200, 200), Vector2(600, 200), Vector2(1000, 100)]:
		assert_almost_eq(_layout.height_at(Hradov.xz(city)), 0.0, 0.01, "the city at %s stays at 0" % city)


func test_every_road_reaches_every_other() -> void:
	assert_true(LaneGraph.from_layout(_layout).is_strongly_connected(), "one network, no stranded roads")


func test_the_network_is_over_twenty_km() -> void:
	var metres := 0.0
	for road: Dictionary in Region.network():
		for i in road.points.size() - 1:
			metres += (road.points[i] as Vector2).distance_to(road.points[i + 1])
	assert_gt(metres, 20000.0)


func test_no_road_climbs_steeper_than_the_grade() -> void:
	var top := 0.0
	for road: Dictionary in Region.network():
		for i in road.points.size() - 1:
			var a: Vector2 = road.points[i]
			var b: Vector2 = road.points[i + 1]
			var steps := int(a.distance_to(b) / 4.0)
			for s in steps:
				var p := a.lerp(b, float(s) / steps)
				var q := a.lerp(b, float(s + 1) / steps)
				var grade := absf(_layout.height_at(q) - _layout.height_at(p)) / p.distance_to(q)
				top = maxf(top, _layout.height_at(p))
				# Heights read back between the terrain's grid posts cut corners at kinks, bends
				# and pad edges by up to the engine's stated slack.
				if grade > TerrainShape.ROAD_GRADE + TerrainShape.GRADE_READ_SLACK:
					fail_test("%.3f grade at %s on the road %s" % [grade, p, road.points])
					return
	assert_gt(top, Region.KAMENEC_HEIGHT + 5.0, "the roads do climb over the ridge")


func test_the_towns_and_villages_stand_on_their_pads() -> void:
	assert_almost_eq(_layout.height_at(Region.KAMENEC_PAD.get_center()), Region.KAMENEC_HEIGHT, 0.01)
	assert_almost_eq(_layout.height_at(Region.HRANICNA_PAD.get_center()), Region.HRANICNA_HEIGHT, 0.01)
	for v: Array in [[Region.DOLNI_LHOTA, Region.DOLNI_LHOTA_HEIGHT], [Region.DOLANY, Region.DOLANY_HEIGHT]]:
		var pad := Region.village_pad(v[0])
		var houses := _layout.buildings.filter(func(b: Dictionary) -> bool:
			return b.kind in [&"house", &"semi_house"] and pad.has_point(b.rect.get_center()))
		assert_gte(houses.size(), 10, "a village at %s, not a farmstead" % v[0])
		for b: Dictionary in houses:
			assert_almost_eq(_layout.height_at(b.rect.get_center()), v[1], 0.01, "level on the pad")


func test_the_countryside_cells_keep_to_the_budget() -> void:
	var index := WorldCells.index(_layout)
	for cell: Vector2i in [WorldCells.cell_of(Vector2(2200, 1700)), WorldCells.cell_of(Vector2(1300, 4050))]:
		var node := Node3D.new()
		for chunk: Vector2i in index[cell].countryside:
			node.add_child(Countryside.build(_layout, chunk))
		var cost := FrameBudget.measure(node)
		node.free()
		assert_gt(cost.surfaces, 0, "cell %s has trees or crops" % cell)
		assert_lte(cost.surfaces, FrameBudget.CELL_SURFACES, "cell %s" % cell)
		assert_lte(cost.triangles, FrameBudget.CELL_TRIANGLES, "cell %s" % cell)


func test_the_ridge_rises_and_the_river_cuts_below() -> void:
	assert_gt(_layout.height_at(Vector2(2600, 1650)), 30.0, "a ridge, not a bump")
	assert_lt(_layout.height_at(Vector2(900, 3900)), 0.0, "the river bed is below the fields")


func test_a_traffic_car_drives_the_serpentine_up_the_ridge() -> void:
	var main: Node = preload("res://scenes/main.tscn").instantiate()
	main.layout_factory = Region.build
	add_child_autofree(main)
	await wait_seconds(1.0)
	# The serpentine's first bend, climbing north-east from the foot of the ridge.
	var start := Vector2(1600, 2500).lerp(Vector2(1850, 2300), 0.3)
	var lane := -1
	for side: float in [-1.75, 1.75]:
		var l: int = main.lane_graph.nearest_lane(start + Vector2(side, 0))
		if main.lane_graph.lanes[l].dir.y < -0.5:
			lane = l
	assert_gt(lane, -1, "a northbound lane on state road 2")
	var dir: Vector2 = main.lane_graph.lanes[lane].dir
	var at: Vector2 = main.lane_graph.lanes[lane].points[1]
	var car := CarBuilder.build(&"hranatka", 5)
	main.get_node("World/Cars").add_child(car)
	car.global_position = Vector3(at.x, main.layout.height_at(at) + 0.4, at.y)
	car.rotation.y = atan2(-dir.x, -dir.y)
	TrafficDriver.attach(car, main.lane_graph, lane, 7, main.population.junction_locks)
	var target_z := 1700.0
	var worst_off := 0.0
	for i in 240:
		# The streamer loads round the player, so he rides along above the car.
		main.player.global_position = car.global_position + Vector3(0, 30, 0)
		await wait_seconds(1.0)
		var xz := Vector2(car.global_position.x, car.global_position.z)
		worst_off = maxf(worst_off, absf(car.global_position.y - main.layout.height_at(xz)))
		assert_gt(car.global_basis.y.dot(Vector3.UP), 0.8, "upright at %s" % xz)
		if car.global_position.z <= target_z:
			break
	assert_lte(car.global_position.z, target_z, "up the hairpins")
	assert_lt(worst_off, 2.0, "on the road surface all the way")
