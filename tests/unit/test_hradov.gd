extends GutTest

const STORY_PLACES: Array[StringName] = [
	&"station_square", &"station_door", &"buffet_door", &"eldorado_door", &"prosperita_door",
	&"police_hq", &"bank_door", &"old_town_square", &"bazaar_gate", &"chop_shop", &"rail_yard",
	&"steelworks_gate",
]

var _city: EstateLayout


func before_all() -> void:
	_city = Hradov.build()


func test_city_validates() -> void:
	assert_eq(_city.validate(), "")
	assert_eq(_city.size, Hradov.SIZE)


func test_every_story_place_stands_on_walkable_ground() -> void:
	for name in STORY_PLACES:
		assert_true(_city.places.has(name), "place %s exists" % name)
		if not _city.places.has(name):
			continue
		var p: Dictionary = _city.places[name]
		assert_true(_city.is_walkable(Vector2(p.pos.x, p.pos.z)), "%s at %s is walkable" % [name, p.pos])
		assert_true(is_finite(p.facing), "%s has a facing" % name)


func test_doors_face_out_to_the_pavement_they_stand_on() -> void:
	for name: StringName in [&"eldorado_door", &"prosperita_door", &"police_hq", &"bank_door", &"buffet_door"]:
		var p: Dictionary = _city.places[name]
		var at := Vector2(p.pos.x, p.pos.z)
		var look := Vector2(-sin(p.facing), -cos(p.facing))
		# Behind the person is their building; ahead is the pavement or the street.
		assert_false(_city.is_walkable(at - look * 1.5), "%s has its building behind it" % name)
		var ahead := at + look * 0.5
		assert_true(_city.is_walkable(ahead) or _on_any_road(ahead), "%s looks out" % name)


func _on_any_road(at: Vector2) -> bool:
	for road: Dictionary in _city.roads:
		if EstateLayout.segment_rect(road).has_point(at):
			return true
	return false


func test_druzba_is_unchanged_in_place() -> void:
	var druzba := EstateDruzba.build()
	for i in druzba.blocks.size():
		assert_eq(_city.blocks[i].rect, druzba.blocks[i].rect, "block %d" % i)
	for i in druzba.buildings.size():
		assert_eq(_city.buildings[i].rect, druzba.buildings[i].rect, "building %d" % i)
	for i in druzba.roads.size():
		assert_eq(_city.roads[i], druzba.roads[i], "road %d" % i)
	assert_eq(_city.spawn, druzba.spawn)
	assert_eq(_city.parked.slice(0, druzba.parked.size()), druzba.parked)


func test_traffic_can_drive_everywhere() -> void:
	var lanes := LaneGraph.from_layout(_city)
	assert_true(lanes.is_strongly_connected(), "every lane reaches every other")
	var east := lanes.nearest_lane(Vector2(1180, 300))
	assert_gt(lanes.lanes[east].points[0].x, 1000.0, "lanes reach the industrial zone")


func test_people_can_walk_between_districts() -> void:
	var walk := WalkGraph.from_layout(_city)
	var comps := walk.components()
	var largest := 0
	for c in comps:
		largest = maxi(largest, c.size())
	assert_gte(float(largest) / walk.points.size(), 0.95)
	var route := walk.path(Vector2(70, 79), Vector2(1100, 210))
	assert_gt(route[route.size() - 1].x, 1000.0, "a walk from home reaches the industrial zone")


func test_districts_have_their_landmarks() -> void:
	var kinds := {}
	for b: Dictionary in _city.buildings:
		kinds[b.kind] = kinds.get(b.kind, 0) + 1
	assert_gt(kinds.get(&"town_row", 0), 30, "the old town's streets are lined with houses")
	for k: StringName in [&"furnace", &"shed", &"warehouse", &"hut"]:
		assert_gt(kinds.get(k, 0), 0, k)
	var props := {}
	for p: Dictionary in _city.props:
		props[p.kind] = props.get(p.kind, 0) + 1
	for k: StringName in [&"stack", &"gantry_crane", &"wagon", &"fence", &"flag", &"price_board", &"column", &"lantern", &"market_stall"]:
		assert_gt(props.get(k, 0), 0, k)
	assert_gt(_city.rails.size(), 4, "the main line and the yard's sidings")
	assert_gt(_city.tram_track.to.x, 700.0, "the tram runs on into the old town")


func test_story_signs_are_on_their_houses() -> void:
	var signs := {}
	for b: Dictionary in _city.buildings:
		if b.kind == &"town_row":
			for h: Dictionary in b.houses:
				if h.sign >= 0:
					signs[TexGen.TOWN_SIGNS[h.sign]] = true
	for text: String in ["HLAVNI NADRAZI", "BUFET", "ELDORADO", "PROSPERITA IPF", "POLICIE", "BANKA SMENARNA"]:
		assert_true(signs.has(text), text)



func test_story_places_can_be_reached_by_car() -> void:
	var lanes := LaneGraph.from_layout(_city)
	for name: StringName in [&"station_square", &"buffet_door", &"eldorado_door", &"prosperita_door", &"police_hq", &"bank_door", &"bazaar_gate", &"chop_shop", &"rail_yard", &"steelworks_gate"]:
		var at := Vector2(_city.places[name].pos.x, _city.places[name].pos.z)
		var best := INF
		for info: Dictionary in lanes.lanes:
			for p: Vector2 in info.points:
				best = minf(best, p.distance_to(at))
		assert_lt(best, 35.0, "%s is a short walk from a lane a car can stop in" % name)


func test_the_square_is_lit_at_night() -> void:
	var square := OldTown.SQUARE
	var lanterns := _city.props.filter(func(p: Dictionary) -> bool: return p.kind == &"lantern" and square.has_point(p.pos))
	assert_gte(lanterns.size(), 12, "lanterns ring the square and line its walk")
	assert_true(lanterns.any(func(p: Dictionary) -> bool: return p.pos.distance_to(square.get_center()) < 10.0), "one stands by the middle")


func test_density_is_busiest_in_the_old_town_and_empty_outside() -> void:
	assert_eq(Hradov.density(Vector2(600, 200)), 1.0, "old town")
	assert_lt(Hradov.density(Vector2(100, 200)), 1.0, "estate a little less")
	assert_lt(Hradov.density(Vector2(1000, 200)), Hradov.density(Vector2(100, 200)), "the works quieter")
	assert_lt(Hradov.density(Vector2(2500, 200)), 0.1, "next to no one outside town")


func test_chats_fit_the_hour_and_the_weather() -> void:
	var morning := Remarks.chat_pool(7 * 60, 0.0)
	assert_has(morning, Remarks.TIMED_CHATS[&"morning"][0], "rolls in the morning")
	assert_does_not_have(morning, Remarks.TIMED_CHATS[&"evening"][0], "no pub talk at seven")
	var wet_evening := Remarks.chat_pool(20 * 60, 0.8)
	assert_has(wet_evening, Remarks.TIMED_CHATS[&"evening"][0])
	assert_has(wet_evening, Remarks.TIMED_CHATS[&"rain"][0], "the rain is talked about")
	assert_eq(Remarks.chat_pool(14 * 60, 0.0).size(), Remarks.CHATS.size(), "only everyday talk at two")
	var count := Remarks.CHATS.size()
	for pool: Array in Remarks.TIMED_CHATS.values():
		count += pool.size()
	assert_gte(count, 15, "a town's worth of small talk")
