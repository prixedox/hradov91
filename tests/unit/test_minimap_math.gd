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
