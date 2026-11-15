extends GutTest


func _empty() -> EstateLayout:
	var l := EstateLayout.new()
	l.size = Vector2(400, 400)
	l.spawn = Vector3(200, 0, 200)
	return l


func _block(rect: Rect2, floors := 8) -> Dictionary:
	return {rect = rect, floors = floors, entrances = 2, seed = 0}


func test_druzba_validates() -> void:
	assert_eq(EstateDruzba.build().validate(), "")


func test_empty_layout_validates() -> void:
	assert_eq(_empty().validate(), "")


func test_overlap_detected() -> void:
	var l := _empty()
	l.blocks = [_block(Rect2(50, 50, 40, 12)), _block(Rect2(60, 55, 40, 12))]
	assert_string_contains(l.validate(), "block 1 overlaps block 0")


func test_block_on_road_detected() -> void:
	var l := _empty()
	l.roads = [{from = Vector2(20, 100), to = Vector2(380, 100), width = 8.0}]
	l.blocks = [_block(Rect2(50, 98, 40, 12))]
	assert_string_contains(l.validate(), "block 0 overlaps road 0")


func test_outside_bounds_detected() -> void:
	var l := _empty()
	l.blocks = [_block(Rect2(380, 50, 40, 12))]
	assert_string_contains(l.validate(), "block 0 is outside the 400x400 estate")


func test_prop_inside_building_detected() -> void:
	var l := _empty()
	l.buildings = [{kind = &"shop", rect = Rect2(100, 100, 20, 12), height = 4.0, seed = 0}]
	l.props = [{kind = &"tree", pos = Vector2(110, 105), rot = 0.0, seed = 0}]
	assert_string_contains(l.validate(), "prop 0 (tree) at (110.0, 105.0) is inside building 0 (shop)")


func test_spawn_on_road_detected() -> void:
	var l := _empty()
	l.roads = [{from = Vector2(20, 200), to = Vector2(380, 200), width = 8.0}]
	assert_string_contains(l.validate(), "spawn")


func test_floors_out_of_range_detected() -> void:
	var l := _empty()
	l.blocks = [_block(Rect2(50, 50, 40, 12), 3)]
	assert_string_contains(l.validate(), "block 0 has 3 floors, expected 4..13")


func test_druzba_has_required_places() -> void:
	var l := EstateDruzba.build()
	var kinds := {}
	for b: Dictionary in l.buildings:
		kinds[b.kind] = kinds.get(b.kind, 0) + 1
	for k: StringName in [&"shop", &"pub", &"herna", &"boiler_house"]:
		assert_eq(kinds.get(k, 0), 1, "exactly one %s" % k)
	assert_gte(kinds.get(&"garage_row", 0), 1)
	var props := {}
	for p: Dictionary in l.props:
		props[p.kind] = props.get(p.kind, 0) + 1
	assert_gte(props.get(&"kiosk", 0), 1)
	assert_gte(props.get(&"tram_stop", 0), 1)
	assert_gte(props.get(&"tree", 0), 40)
	assert_eq(l.blocks.size(), 5)


func test_parked_car_off_road_detected() -> void:
	var l := _empty()
	l.parked = [{kind = &"lidovka", pos = Vector2(300, 300), rot = 0.0, seed = 0}]
	assert_string_contains(l.validate(), "parked car 0 (lidovka) at (300.0, 300.0) is not on a road or parking lot")


func test_parked_cars_too_close_detected() -> void:
	var l := _empty()
	l.parking = [Rect2(100, 100, 40, 20)]
	l.parked = [
		{kind = &"lidovka", pos = Vector2(110, 105), rot = 0.0, seed = 0},
		{kind = &"hranatka", pos = Vector2(113, 105), rot = 0.0, seed = 0},
	]
	assert_string_contains(l.validate(), "parked car 1 is 3.0 m from parked car 0")


func test_druzba_has_parked_cars() -> void:
	var l := EstateDruzba.build()
	assert_gte(l.parked.size(), 10)
	var kinds := {}
	for p: Dictionary in l.parked:
		kinds[p.kind] = true
	for k: StringName in CarSpecs.KINDS:
		assert_true(kinds.has(k), "a parked %s" % k)


func test_no_parked_car_in_a_lane() -> void:
	var l := EstateDruzba.build()
	for p: Dictionary in l.parked:
		for r: Dictionary in l.roads:
			assert_false(EstateLayout.segment_rect(r).has_point(p.pos), "parked %s at %s stands in a road" % [p.kind, p.pos])


func test_the_city_has_every_pickup() -> void:
	var l := Hradov.build()
	var kinds := {}
	for p: Dictionary in l.pickups:
		kinds[p.kind] = true
	for k: StringName in EstateLayout.PICKUP_KINDS:
		assert_true(kinds.has(k), "a %s pickup" % k)


func test_unknown_pickup_kind_detected() -> void:
	var l := _empty()
	l.pickups = [{kind = &"rocket", pos = Vector2(200, 150)}]
	assert_string_contains(l.validate(), "pickup 0 has unknown kind 'rocket'")


func test_pickup_inside_building_detected() -> void:
	var l := _empty()
	l.buildings = [{kind = &"shop", rect = Rect2(100, 100, 20, 12), height = 4.0, seed = 0}]
	l.pickups = [{kind = &"bat", pos = Vector2(110, 105)}]
	assert_string_contains(l.validate(), "pickup 0 (bat)")


func test_druzba_has_street_furniture_on_the_lawns() -> void:
	var l := EstateDruzba.build()
	var hard := GroundDetail.hard_rects(l)
	var kinds := {}
	for p: Dictionary in l.props:
		if not p.kind in [&"bin", &"container_bay", &"phone_booth", &"poster_column", &"bike_rack", &"sign", &"washing_line"]:
			continue
		kinds[p.kind] = kinds.get(p.kind, 0) + 1
		for r: Rect2 in hard:
			assert_false(r.has_point(p.pos), "%s at %s stands on a road, pavement or path, in people's way" % [p.kind, p.pos])
	for k: StringName in [&"bin", &"container_bay", &"phone_booth", &"poster_column", &"bike_rack"]:
		assert_gte(kinds.get(k, 0), 1, k)
	assert_gte(kinds.get(&"sign", 0), 8, "signs at every junction")
	assert_gte(kinds.get(&"container_bay", 0), l.blocks.size(), "a bin bay for every block")
	assert_gte(kinds.get(&"washing_line", 0), l.blocks.size(), "a washing line behind every block")


func test_tram_line_poles_hand_their_span_to_the_next() -> void:
	var l := EstateDruzba.build()
	var poles := l.props.filter(func(p: Dictionary) -> bool: return p.kind == &"catenary_pole")
	assert_gt(poles.size(), 5)
	for i in poles.size():
		assert_almost_eq(poles[i].pos.y - PropBuilder.CATENARY_REACH, l.tram_track.from.y, 0.001, "the arm reaches over the track")
		if i + 1 < poles.size():
			assert_eq(poles[i].seed, 0, "carries a span")
			assert_almost_eq(poles[i + 1].pos.x - poles[i].pos.x, PropBuilder.CATENARY_SPACING, 0.001, "the span ends at the next pole")
	assert_eq(poles[poles.size() - 1].seed, 1, "the last pole carries none")
	assert_lte(poles[poles.size() - 1].pos.x, l.tram_track.to.x)
	assert_almost_eq(PropBuilder.messenger_height(0.0), PropBuilder.messenger_height(1.0), 0.001, "both ends hang from an arm")
	assert_gt(PropBuilder.messenger_height(0.5), PropBuilder.CONTACT_HEIGHT, "the messenger sags but stays above the contact wire")
