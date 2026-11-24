extends GutTest

var _layout: EstateLayout
var _parent: Node3D
var _target: Node3D
var _streamer: WorldStreamer


func before_all() -> void:
	# Generate every texture once, so frame budgets below measure building, not first-time texture work.
	var layout := TiledEstate.build(3)
	var index := WorldCells.index(layout)
	for cell: Vector2i in index:
		WorldBuilder.build_cell(layout, cell, index).free()


func before_each() -> void:
	_layout = TiledEstate.build(3)
	_parent = Node3D.new()
	add_child_autofree(_parent)
	_target = Node3D.new()
	add_child_autofree(_target)
	_streamer = WorldStreamer.new()
	add_child_autofree(_streamer)
	_streamer.setup(_layout, _parent, _target)


func _put(xz: Vector2) -> void:
	_target.position = Vector3(xz.x, 0, xz.y)


func _all_cells() -> Array[Vector2i]:
	return WorldCells.cells_within(_layout.size / 2.0, 2000.0, _layout.size)


func _wait_settled(max_frames: int) -> void:
	for i in max_frames:
		var xz := Vector2(_target.position.x, _target.position.z)
		if WorldCells.cells_within(xz, WorldStreamer.LOAD_RADIUS, _layout.size).all(_streamer.is_loaded):
			return
		await get_tree().physics_frame


func test_load_now_loads_wanted_cells_only() -> void:
	var xz := Vector2(600, 600)
	_put(xz)
	_streamer.load_now(xz)
	for cell in _all_cells():
		var d := WorldCells.distance_to_cell(xz, cell)
		if d <= WorldStreamer.LOAD_RADIUS:
			assert_true(_streamer.is_loaded(cell), "%s at %.0f m is loaded" % [cell, d])
		elif d > WorldStreamer.UNLOAD_RADIUS:
			assert_false(_streamer.is_loaded(cell), "%s at %.0f m is not" % [cell, d])
			assert_false(_parent.has_node(WorldBuilder.cell_name(cell)))


func test_moving_away_unloads() -> void:
	_put(Vector2(100, 100))
	_streamer.load_now(Vector2(100, 100))
	_put(Vector2(900, 900))
	await _wait_settled(600)
	assert_false(_streamer.is_loaded(Vector2i(0, 0)))
	assert_false(_parent.has_node(WorldBuilder.cell_name(Vector2i(0, 0))))
	assert_true(_streamer.is_loaded(WorldCells.cell_of(Vector2(900, 900))))


func test_build_is_spread_over_frames() -> void:
	_put(Vector2(100, 100))
	_streamer.load_now(Vector2(100, 100))
	_put(Vector2(1000, 1000))
	await get_tree().physics_frame
	var wanted := WorldCells.cells_within(Vector2(1000, 1000), WorldStreamer.LOAD_RADIUS, _layout.size)
	assert_false(wanted.all(_streamer.is_loaded), "one frame must not build every wanted cell")
	await _wait_settled(600)
	assert_true(wanted.all(_streamer.is_loaded))


func test_fast_drive_never_shows_a_hole() -> void:
	var xz := Vector2(20, 600)
	_put(xz)
	_streamer.load_now(xz)
	var reach := BuildingBuilder.DETAIL_RANGE + MeshKit.FADE_MARGIN
	var holes := 0
	while xz.x < 1180.0:
		xz.x += 40.0 / 60.0
		_put(xz)
		await get_tree().physics_frame
		for b: Dictionary in _layout.blocks:
			var anchor: Vector2 = b.rect.get_center()
			if anchor.distance_to(xz) <= reach and not _streamer.is_loaded(WorldCells.cell_of(anchor)):
				holes += 1
	assert_eq(holes, 0, "block-frames drawn neither in detail nor as an impostor")


func test_border_does_not_thrash() -> void:
	var xz := Vector2(WorldCells.SIZE * 2.0, 600)
	_put(xz)
	_streamer.load_now(xz)
	watch_signals(_streamer)
	for i in 300:
		_put(xz + Vector2(2.0 if i % 2 == 0 else -2.0, 0))
		await get_tree().physics_frame
	assert_signal_not_emitted(_streamer, "cell_unloaded")


func test_leaving_mid_build_cancels_queue() -> void:
	_put(Vector2(100, 100))
	_streamer.load_now(Vector2(100, 100))
	_put(Vector2(1100, 1100))
	await get_tree().physics_frame
	_put(Vector2(100, 100))
	await _wait_settled(600)
	for i in 60:
		await get_tree().physics_frame
	var names := {}
	for child: Node in _parent.get_children():
		assert_false(names.has(child.name), "%s twice" % child.name)
		names[child.name] = true
		var cell: Vector2i
		for c in _all_cells():
			if WorldBuilder.cell_name(c) == String(child.name):
				cell = c
		assert_lte(WorldCells.distance_to_cell(Vector2(100, 100), cell), WorldStreamer.UNLOAD_RADIUS, String(child.name))


func test_unload_then_reload_same_nodes() -> void:
	var xz := Vector2(600, 600)
	_put(xz)
	_streamer.load_now(xz)
	var cell_name := WorldBuilder.cell_name(WorldCells.cell_of(xz))
	var before := _parent.get_node(cell_name).get_children().map(func(n: Node) -> String: return n.name)
	var lights := NightLights.count()
	_streamer.unload_all()
	assert_eq(_parent.get_child_count(), 0)
	assert_eq(_streamer.loaded_cells().size(), 0)
	_streamer.load_now(xz)
	var after := _parent.get_node(cell_name).get_children().map(func(n: Node) -> String: return n.name)
	assert_eq(after, before)
	assert_eq(NightLights.count(), lights)
	# The unloaded cells are only queued for freeing; let them go before the test ends.
	await wait_physics_frames(1)


func test_far_idle_cars_sleep_and_wake() -> void:
	var cars := Node3D.new()
	add_child_autofree(cars)
	var far_idle := CarBuilder.build(&"lidovka", 1)
	var far_driven := CarBuilder.build(&"lidovka", 2)
	var near_idle := CarBuilder.build(&"lidovka", 3)
	far_driven.occupied = true
	for c: Car in [far_idle, far_driven, near_idle]:
		cars.add_child(c)
	far_idle.position = Vector3(600, 0.3, 100)
	far_driven.position = Vector3(600, 0.3, 120)
	near_idle.position = Vector3(150, 0.3, 100)
	var sleeper := CarSleeper.new()
	add_child_autofree(sleeper)
	sleeper.setup(cars, _target)
	_put(Vector2(100, 100))
	await wait_physics_frames(2)
	assert_eq(far_idle.process_mode, Node.PROCESS_MODE_DISABLED)
	assert_false(far_idle.visible)
	assert_eq(far_driven.process_mode, Node.PROCESS_MODE_INHERIT, "a driven car keeps driving out there")
	assert_true(far_driven.visible)
	assert_eq(near_idle.process_mode, Node.PROCESS_MODE_INHERIT)
	_put(Vector2(500, 100))
	await wait_physics_frames(2)
	assert_eq(far_idle.process_mode, Node.PROCESS_MODE_INHERIT, "woken when the player comes near")
	assert_true(far_idle.visible)
