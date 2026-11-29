extends GutTest
## The station quarter east of the works: the bus station, the motels and the pawnshop
## stand on reachable streets, and it is as busy as the old town.

var _city: EstateLayout


func before_all() -> void:
	_city = Hradov.build()


func test_the_bus_station_has_its_stops() -> void:
	var stops := _city.props.filter(func(p: Dictionary) -> bool:
		return p.kind == &"bus_stop" and StationQuarter.BUS_STATION.has_point(p.pos))
	assert_gte(stops.size(), 10, "a bus station, not a stop")
	assert_true(_city.places.has(&"bus_station"))


func test_motels_and_the_pawnshop_stand_where_people_walk() -> void:
	var motels := _city.buildings.filter(func(b: Dictionary) -> bool: return b.kind == &"motel")
	assert_eq(motels.size(), 2)
	for name: StringName in [&"pawnshop_door", &"motel_office", &"bus_station"]:
		var p: Dictionary = _city.places[name]
		assert_true(_city.is_walkable(Vector2(p.pos.x, p.pos.z)), "%s is walkable" % name)
	var walk := WalkGraph.from_layout(_city)
	var door: Dictionary = _city.places[&"pawnshop_door"]
	var route := walk.path(Vector2(70, 79), Vector2(door.pos.x, door.pos.z))
	assert_lt(route[route.size() - 1].distance_to(Vector2(door.pos.x, door.pos.z)), 10.0, "home to the pawnshop on foot")


func test_cars_drive_to_the_quarter_east_edge() -> void:
	var lanes := LaneGraph.from_layout(_city)
	assert_true(lanes.is_strongly_connected())
	var east := lanes.nearest_lane(Vector2(StationQuarter.EAST_X, 400))
	assert_almost_eq(lanes.lanes[east].points[0].x, StationQuarter.EAST_X, 4.0)


func test_as_busy_as_the_old_town() -> void:
	assert_eq(Hradov.density(Vector2(1550, 300)), Hradov.density(Vector2(600, 200)))
