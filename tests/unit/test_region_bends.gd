extends GutTest
## Region.rounded turns a road's corners on arcs: same ends, no step sharper than BEND_STEP,
## and the arc meets both legs.


func _check(points: Array) -> void:
	var out := Region.rounded(points)
	assert_eq(out[0], points[0], "starts where the road starts")
	assert_eq(out[-1], points[-1], "ends where it ends")
	for i in range(1, out.size() - 1):
		var turn := absf((out[i] - out[i - 1]).angle_to(out[i + 1] - out[i]))
		assert_lte(turn, Region.BEND_STEP + 0.001, "a gentle step at %s" % out[i])


func test_a_right_angle_turns_on_an_arc() -> void:
	_check([Vector2(0, 0), Vector2(200, 0), Vector2(200, 200)])
	var out := Region.rounded([Vector2(0, 0), Vector2(200, 0), Vector2(200, 200)])
	var cut := Region.BEND_RADIUS
	assert_almost_eq(out[1], Vector2(200 - cut, 0), Vector2.ONE * 0.01, "leaves the first leg")
	assert_almost_eq(out[-2], Vector2(200, cut), Vector2.ONE * 0.01, "joins the second leg")


func test_turns_either_way_and_hairpins_stay_gentle() -> void:
	_check([Vector2(0, 0), Vector2(200, 0), Vector2(200, -200)])
	_check([Vector2(1700, 2800), Vector2(1600, 2500), Vector2(1850, 2300), Vector2(1650, 2100), Vector2(1900, 1900)])


func test_a_straight_road_is_left_alone() -> void:
	assert_eq(Region.rounded([Vector2(0, 0), Vector2(100, 0), Vector2(300, 5)]), [Vector2(0, 0), Vector2(100, 0), Vector2(300, 5)])
