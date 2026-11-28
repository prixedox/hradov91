extends GutTest

const SIZE := Vector2(200, 200)
const SCALE := 200.0 / 160.0


func test_world_to_map_centre_and_rotation() -> void:
	var centre := Vector2(100, 100)
	assert_eq(Minimap.world_to_map(centre, centre, 0.0, SCALE, SIZE), SIZE / 2.0)
	# Camera yaw 0 looks along -Z: 10 m forward is straight up on the map.
	var ahead := Minimap.world_to_map(centre + Vector2(0, -10), centre, 0.0, SCALE, SIZE)
	assert_almost_eq(ahead.x, 100.0, 0.001)
	assert_almost_eq(ahead.y, 100.0 - 10.0 * SCALE, 0.001)
	# Turned left a quarter (yaw +90°, looking along -X): a point 10 m to -X is up.
	var left := Minimap.world_to_map(centre + Vector2(-10, 0), centre, PI / 2.0, SCALE, SIZE)
	assert_almost_eq(left.x, 100.0, 0.001)
	assert_almost_eq(left.y, 100.0 - 10.0 * SCALE, 0.001)
	# And 10 m to the camera's right (now -Z) lands right of centre.
	var right := Minimap.world_to_map(centre + Vector2(0, -10), centre, PI / 2.0, SCALE, SIZE)
	assert_almost_eq(right.x, 100.0 + 10.0 * SCALE, 0.001)


func test_far_points_sit_on_the_rim() -> void:
	var centre := Vector2(100, 100)
	assert_eq(Minimap.clamp_to_rim(Vector2(120, 100), centre, 50.0), Vector2(120, 100), "inside stays put")
	var far := Minimap.clamp_to_rim(Vector2(400, 100), centre, 50.0)
	assert_almost_eq(far.x, 150.0, 0.001)
	assert_almost_eq(far.y, 100.0, 0.001)


func test_radar_zooms_out_with_speed() -> void:
	assert_eq(Minimap.span_for_speed(0.0), Minimap.SPAN, "on foot")
	assert_eq(Minimap.span_for_speed(Minimap.FAST_SPAN_SPEED), Minimap.FAST_SPAN, "at speed")
	assert_eq(Minimap.span_for_speed(100.0), Minimap.FAST_SPAN, "no further than that")
	assert_between(Minimap.span_for_speed(Minimap.FAST_SPAN_SPEED / 2.0), Minimap.SPAN, Minimap.FAST_SPAN)


func test_map_index_hands_out_only_nearby_shapes_in_draw_order() -> void:
	var layout := EstateLayout.new()
	layout.size = Vector2(2048, 2048)
	layout.areas.append({rect = Rect2(10, 10, 30, 30)})
	layout.roads.append({from = Vector2(0, 20), to = Vector2(100, 20), width = 8.0})
	layout.roads.append({from = Vector2(1500, 1500), to = Vector2(1600, 1500), width = 8.0})
	var index := MapIndex.build(layout)
	var near := index.query(Rect2(0, 0, 50, 50))
	assert_eq(near.size(), 2, "the area and the near road, not the far road")
	assert_eq(near[0].color, Minimap.AREA, "areas under roads")
	assert_eq(near[1].color, Minimap.ROAD)
	var far := index.query(Rect2(1450, 1450, 100, 100))
	assert_eq(far.size(), 1)
