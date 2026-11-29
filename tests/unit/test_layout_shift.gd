extends GutTest
## Moving a layout moves every position in it, and no layout field is left unknown.


func test_every_layout_field_is_known() -> void:
	var known: Array = LayoutShift.MOVED + LayoutShift.UNMOVED
	for prop: Dictionary in EstateLayout.new().get_property_list():
		if prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			assert_true(StringName(prop.name) in known, "LayoutShift does not know EstateLayout.%s; move it in move_by or list it in UNMOVED" % prop.name)


func test_move_by_moves_each_kind_of_position() -> void:
	var l := EstateLayout.new()
	var by := Vector2(100, 200)
	l.blocks.append({rect = Rect2(1, 2, 3, 4)})
	l.roads.append({from = Vector2(0, 0), to = Vector2(10, 0), width = 5.0})
	l.parking.append(Rect2(5, 5, 2, 2))
	l.props.append({kind = &"bench", pos = Vector2(7, 8), rot = 0.0, seed = 0})
	l.tram_track = {from = Vector2(1, 1), to = Vector2(9, 1)}
	l.places[&"x"] = {pos = Vector3(1, 0, 2), facing = 0.0}
	l.spawn = Vector3(3, 0, 4)
	l.forests.append({rect = Rect2(10, 10, 5, 5), density = 1.0, seed = 1})
	l.hedges.append({points = PackedVector2Array([Vector2(0, 0), Vector2(5, 0)]), kind = &"hedge"})
	LayoutShift.move_by(l, by)
	assert_eq(l.forests[0].rect.position, Vector2(110, 210))
	assert_eq(l.hedges[0].points[1], Vector2(105, 200))
	assert_eq(l.blocks[0].rect.position, Vector2(101, 202))
	assert_eq(l.roads[0].to, Vector2(110, 200))
	assert_eq(l.parking[0].position, Vector2(105, 205))
	assert_eq(l.props[0].pos, Vector2(107, 208))
	assert_eq(l.tram_track.from, Vector2(101, 201))
	assert_eq(l.places[&"x"].pos, Vector3(101, 0, 202))
	assert_eq(l.spawn, Vector3(103, 0, 204))


func test_a_layout_with_terrain_is_not_moved() -> void:
	var l := EstateLayout.new()
	l.spawn = Vector3(3, 0, 4)
	l.terrain = TerrainShape.new(1)
	LayoutShift.move_by(l, Vector2(100, 100))
	assert_push_error("place the towns first")
	assert_eq(l.spawn, Vector3(3, 0, 4), "left where it was")
