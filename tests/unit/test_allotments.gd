extends GutTest
## The garden colony between Jih and the works' ground: hedged rows of plots with huts, gravel
## paths people walk through, and the streets that close the block round it.

var _city: EstateLayout


func before_all() -> void:
	_city = Hradov.build()


func test_rows_of_plots_with_huts_and_hedges() -> void:
	var huts := _city.buildings.filter(func(b: Dictionary) -> bool:
		return b.kind == &"hut" and Allotments.COLONY.has_point(b.rect.get_center()))
	assert_gte(huts.size(), 40, "a colony, not a couple of sheds")
	var hedges := _city.hedges.filter(func(h: Dictionary) -> bool: return Allotments.COLONY.grow(1.0).has_point(h.points[0]))
	assert_gte(hedges.size(), 4, "hedges between the rows")


func test_people_walk_through_the_colony() -> void:
	var walk := WalkGraph.from_layout(_city)
	var gate: Dictionary = _city.places[&"allotments_gate"]
	var from := Vector2(gate.pos.x, gate.pos.z)
	var route := walk.path(from, Vector2(Allotments.MAIN_PATH_X, Allotments.SOUTH_Z - 10.0))
	assert_gt(route.size(), 1)
	assert_gt(route[route.size() - 1].y, Allotments.SOUTH_Z - 20.0, "down the main path to the south street")
	var middle := walk.nearest(Vector2(Allotments.MAIN_PATH_X, 600))
	assert_lt(walk.points[middle].distance_to(Vector2(Allotments.MAIN_PATH_X, 600)), 6.0, "the gravel path is walkable")


func test_the_streets_round_it_join_the_city() -> void:
	var lanes := LaneGraph.from_layout(_city)
	assert_true(lanes.is_strongly_connected())
	var east := lanes.nearest_lane(Vector2(IndustrialZone.EAST, 700))
	assert_almost_eq(lanes.lanes[east].points[0].x, IndustrialZone.EAST, 4.0, "a street down the stadium ground's east side")


func test_quieter_than_the_estate_and_the_ground_still_empty() -> void:
	var colony := Hradov.density(Vector2(700, 600))
	assert_lt(colony, Hradov.density(Vector2(270, 600)))
	assert_gt(colony, 0.1)
	assert_lt(Hradov.density(Allotments.STADIUM_GROUND.get_center()), 0.1)
