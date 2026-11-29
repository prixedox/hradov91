extends GutTest
## Sídliště Jih, the city's first growth south of the tram: its towers stand, its ring joins
## the city's streets, people can walk there from Družba, and it is as busy as Družba.
## (Every city cell's FrameBudget is in test_frame_budget; the whole city validates in test_hradov.)

var _city: EstateLayout


func before_all() -> void:
	_city = Hradov.build()


func test_four_towers_of_thirteen_floors() -> void:
	var towers := _city.blocks.filter(func(b: Dictionary) -> bool:
		return b.floors == EstateJih.TOWER_FLOORS and b.rect.position.y > Hradov.TRAM_Z)
	assert_eq(towers.size(), 4)


func test_the_estate_is_inside_the_city() -> void:
	assert_true(Rect2(Vector2.ZERO, Hradov.SIZE).encloses(Rect2(0, Hradov.TRAM_Z, EstateJih.EAST_X, EstateJih.SOUTH_Z - Hradov.TRAM_Z)))


func test_cars_reach_the_south_ring() -> void:
	var lanes := LaneGraph.from_layout(_city)
	assert_true(lanes.is_strongly_connected())
	var south := lanes.nearest_lane(Vector2(270, EstateJih.SOUTH_Z))
	assert_almost_eq(lanes.lanes[south].points[0].y, EstateJih.SOUTH_Z, 4.0, "a lane on the south ring")


func test_people_walk_from_the_druzba_tram_to_a_jih_tower() -> void:
	var walk := WalkGraph.from_layout(_city)
	var door: Vector2 = EstateDruzba.entrance_fronts(_city.blocks.filter(func(b: Dictionary) -> bool:
		return b.rect == EstateJih.TOWERS[3])[0], 2.0)[0]
	var route := walk.path(Vector2(200, 389), door)
	assert_gt(route.size(), 1, "a route exists")
	assert_lt(route[route.size() - 1].distance_to(door), 15.0, "it ends at the tower door")


func test_jih_is_as_busy_as_druzba() -> void:
	assert_eq(Hradov.density(Vector2(270, 600)), Hradov.density(Vector2(100, 200)))
	assert_lt(Hradov.density(Vector2(900, 700)), 0.1, "south of the works is still empty ground")
