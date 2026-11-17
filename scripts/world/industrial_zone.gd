class_name IndustrialZone
extends RefCounted
## The industrial zone east of the old town (x 800 to 1180): the rail yard behind the main
## line, the steelworks with its furnace, stacks and crane, Bureš's used-car bazaar with
## the chop shop behind it, and warehouses, all behind patched and broken fences.

const ROAD_WIDTH := 8.0
const WEST := 800.0
const EAST := 1180.0
const MIDDLE := 1000.0
const NORTH_Z := 40.0
## The lane behind the bazaar, so the chop shop's yard can be reached by car.
const BACK_LANE_Z := 310.0
## Pavement edges of the four plots: west and east columns, north and south bands.
const COLUMNS: Array[Vector2] = [Vector2(806.5, 993.5), Vector2(1006.5, 1173.5)]
const BANDS: Array[Vector2] = [Vector2(46.5, 193.0), Vector2(207.0, 373.5)]
const SIDINGS: Array[float] = [60.0, 67.0, 74.0, 81.0]
const SIDING_X := Vector2(818.0, 985.0)
const BAZAAR_LOT := Rect2(812.0, 216.0, 64.0, 40.0)
const BAZAAR_GATE := Vector2(844.0, 212.0)


## Adds the zone's roads, plots, buildings, props and places to `l`.
static func add(l: EstateLayout) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1948
	var first_road := l.roads.size()
	l.roads.append({from = Vector2(WEST, NORTH_Z), to = Vector2(EAST, NORTH_Z), width = ROAD_WIDTH})
	l.roads.append({from = Vector2(EAST, NORTH_Z), to = Vector2(EAST, OldTown.SOUTH_Z), width = ROAD_WIDTH})
	l.roads.append({from = Vector2(MIDDLE, NORTH_Z), to = Vector2(MIDDLE, OldTown.SOUTH_Z), width = ROAD_WIDTH})
	l.roads.append({from = Vector2(WEST, BACK_LANE_Z), to = Vector2(MIDDLE, BACK_LANE_Z), width = 7.0})
	LayoutKit.add_lamps(l, range(first_road, l.roads.size()), &"lamp", 34.0)
	_rail_yard(l, rng)
	_steelworks(l, rng)
	_bazaar(l, rng)
	_warehouses(l)
	_wear(l, rng)


## Sidings fanned out beside the main line, freight wagons standing on them, a goods
## shed, and gravel everywhere.
static func _rail_yard(l: EstateLayout, rng: RandomNumberGenerator) -> void:
	var plot := _plot(0, 0)
	l.areas.append({rect = plot, surface = &"gravel"})
	for z in SIDINGS:
		l.rails.append({from = Vector2(SIDING_X.x, z), to = Vector2(SIDING_X.y, z)})
		l.props.append({kind = &"buffer_stop", pos = Vector2(SIDING_X.x + 1.0, z), rot = 0.0, seed = 0})
		var x := SIDING_X.x + 12.0 + rng.randf_range(0.0, 10.0)
		while x + PropBuilder.WAGON_LENGTH < SIDING_X.y:
			if rng.randf() < 0.7:
				l.props.append({kind = &"wagon", pos = Vector2(x + PropBuilder.WAGON_LENGTH / 2.0, z), rot = 0.0, seed = rng.randi()})
			x += PropBuilder.WAGON_LENGTH + rng.randf_range(1.0, 12.0)
	l.buildings.append({kind = &"shed", rect = Rect2(830.0, 120.0, 110.0, 24.0), height = 9.0, seed = 0, front = Vector2(0, -1)})
	l.buildings.append({kind = &"hut", rect = Rect2(955.0, 150.0, 8.0, 5.0), height = 3.0, seed = 0})
	# Inside the yard's gate from the avenue, where a car can pull in, looking at the sidings.
	LayoutKit.name_place(l, &"rail_yard", Vector3(900.0, 0, 175.0), LayoutKit.yaw_towards(Vector2(0, -1)))
	# Army surplus nobody signed for, behind the yard's hut.
	l.pickups.append({kind = &"samopal", pos = Vector2(959.0, 160.0)})
	LayoutKit.add_fence(l, Vector2(plot.position.x, plot.end.y - 1.0), Vector2(plot.end.x, plot.end.y - 1.0), false, 0.25, Vector2(900, plot.end.y), 6.0)


## The steelworks over both eastern plots: the blast furnace and its stacks, the melting
## shop, the stockyard under the gantry crane, the rolling mill and stores.
static func _steelworks(l: EstateLayout, rng: RandomNumberGenerator) -> void:
	var north := _plot(1, 0)
	var south := _plot(1, 1)
	l.areas.append({rect = north, surface = &"concrete"})
	l.areas.append({rect = south, surface = &"concrete"})
	l.buildings.append({kind = &"furnace", rect = Rect2(1016.0, 58.0, 44.0, 44.0), height = 34.0, seed = 0})
	l.buildings.append({kind = &"shed", rect = Rect2(1072.0, 56.0, 94.0, 46.0), height = 22.0, seed = 1, front = Vector2(0, 1)})
	for k in 3:
		l.props.append({kind = &"stack", pos = Vector2(1080.0 + k * 14.0, 112.0), rot = 0.0, seed = 0})
	l.props.append({kind = &"gantry_crane", pos = Vector2(1100.0, 160.0), rot = 0.0, seed = 0})
	for k in 5:
		l.props.append({kind = &"scrap", pos = Vector2(1060.0 + k * 9.0 + rng.randf_range(-1, 1), 150.0 + (k % 2) * 16.0), rot = rng.randf() * TAU, seed = k})
	l.buildings.append({kind = &"shed", rect = Rect2(1016.0, 216.0, 150.0, 48.0), height = 16.0, seed = 3, roof = &"saw", front = Vector2(0, 1)})
	l.buildings.append({kind = &"warehouse", rect = Rect2(1016.0, 290.0, 64.0, 36.0), height = 10.0, seed = 0, front = Vector2(0, 1)})
	l.buildings.append({kind = &"shed", rect = Rect2(1100.0, 290.0, 66.0, 70.0), height = 14.0, seed = 2, front = Vector2(-1, 0)})
	# The works' wall along the road, a gate and a guard hut where the shift goes in.
	var gate := Vector2(north.position.x, 126.0)
	LayoutKit.add_fence(l, Vector2(north.position.x + 1.0, north.position.y + 2.0), Vector2(north.position.x + 1.0, north.end.y - 2.0), true, 0.08, gate, 7.0)
	LayoutKit.add_fence(l, Vector2(south.position.x + 1.0, south.position.y + 2.0), Vector2(south.position.x + 1.0, south.end.y - 2.0), true, 0.12)
	l.buildings.append({kind = &"hut", rect = Rect2(north.position.x + 4.0, 134.0, 5.0, 4.0), height = 2.8, seed = 1})
	# The works' civil-defence store, never inventoried since the old regime fell.
	l.pickups.append({kind = &"grenade", pos = Vector2(north.position.x + 6.5, 141.0)})
	LayoutKit.name_place(l, &"steelworks_gate", Vector3(gate.x + 3.0, 0, gate.y), LayoutKit.yaw_towards(Vector2(-1, 0)))


## Bureš's bazaar: a fenced lot of cars with prices on, pennants along the road, the
## office hut with its sign, and the chop shop out of sight behind.
static func _bazaar(l: EstateLayout, rng: RandomNumberGenerator) -> void:
	var lot := BAZAAR_LOT
	l.parking.append(lot)
	var kinds := CarSpecs.KINDS
	var k := 0
	for row in 2:
		for col in 5:
			var at := lot.position + Vector2(7.0 + col * 11.0, 9.0 + row * 20.0)
			if rng.randf() < 0.85:
				l.parked.append({kind = kinds[k % kinds.size()], pos = at, rot = PI if row == 0 else 0.0, seed = 400 + k})
				l.props.append({kind = &"price_board", pos = at + Vector2(0.0, -3.6 if row == 1 else 3.6), rot = 0.0 if row == 1 else PI, seed = 0})
				k += 1
	# Its sign faces the avenue, for customers driving by.
	l.buildings.append({kind = &"hut", rect = Rect2(lot.end.x + 3.0, lot.position.y + 2.0, 10.0, 6.0), height = 3.2, seed = 2, sign = 6, front = Vector2(0, -1)})
	LayoutKit.add_fence(l, Vector2(lot.position.x - 1.5, lot.position.y - 1.5), Vector2(lot.end.x + 1.5, lot.position.y - 1.5), false, 0.1, BAZAAR_GATE, 7.0)
	LayoutKit.add_fence(l, Vector2(lot.position.x - 1.5, lot.position.y - 1.5), Vector2(lot.position.x - 1.5, lot.end.y + 1.5), false, 0.1)
	LayoutKit.add_fence(l, Vector2(lot.position.x - 1.5, lot.end.y + 1.5), Vector2(lot.end.x + 1.5, lot.end.y + 1.5), false, 0.3)
	for f in 6:
		l.props.append({kind = &"flag", pos = Vector2(lot.position.x + 4.0 + f * 11.5, lot.position.y - 3.0), rot = 0.0, seed = f})
	LayoutKit.name_place(l, &"bazaar_gate", Vector3(BAZAAR_GATE.x, 0, BAZAAR_GATE.y), LayoutKit.yaw_towards(Vector2(0, -1)))
	# Behind the lot, its doors away from the road: where stolen cars lose their numbers.
	var chop := Rect2(lot.position.x + 4.0, lot.end.y + 12.0, 36.0, 16.0)
	l.buildings.append({kind = &"shed", rect = chop, height = 6.0, seed = 2, front = Vector2(0, 1)})
	l.areas.append({rect = Rect2(chop.position.x, chop.end.y + 0.5, chop.size.x, 14.0), surface = &"concrete"})
	LayoutKit.name_place(l, &"chop_shop", Vector3(chop.get_center().x, 0, chop.end.y + 4.0), LayoutKit.yaw_towards(Vector2(0, -1)))
	# Left among the scrap by whoever stripped the last car.
	l.pickups.append({kind = &"sokol", pos = Vector2(chop.end.x + 4.0, chop.get_center().y)})
	for s in 3:
		l.props.append({kind = &"scrap", pos = Vector2(chop.end.x + 8.0 + s * 7.0, chop.get_center().y + (s % 2) * 6.0), rot = rng.randf() * TAU, seed = s})


## Brick and sheet warehouses along the zone's middle road.
static func _warehouses(l: EstateLayout) -> void:
	l.buildings.append({kind = &"warehouse", rect = Rect2(906.0, 214.0, 80.0, 30.0), height = 9.0, seed = 1, front = Vector2(-1, 0)})
	l.buildings.append({kind = &"shed", rect = Rect2(906.0, 320.0, 80.0, 46.0), height = 11.0, seed = 0, front = Vector2(-1, 0)})
	var plot := _plot(0, 1)
	LayoutKit.add_fence(l, Vector2(plot.position.x + 1.0, plot.end.y - 1.0), Vector2(plot.end.x - 1.0, plot.end.y - 1.0), false, 0.35)


## Oil, puddles, cracks and litter over the zone's yards and roads.
static func _wear(l: EstateLayout, rng: RandomNumberGenerator) -> void:
	for i in 160:
		var at := Vector2(rng.randf_range(WEST + 6.0, EAST - 6.0), rng.randf_range(NORTH_Z + 6.0, OldTown.SOUTH_Z - 6.0))
		var roll := rng.randf()
		var kind: StringName = &"puddle" if roll < 0.35 else (&"oil" if roll < 0.6 else (&"crack" if roll < 0.85 else &"litter"))
		var size := Vector2.ONE * rng.randf_range(1.0, 2.4)
		l.decals.append({kind = kind, pos = at, rot = rng.randf() * TAU, size = size, seed = l.decals.size()})


## The plot between the pavements in column `c`, band `b`.
static func _plot(c: int, b: int) -> Rect2:
	return Rect2(COLUMNS[c].x, BANDS[b].x, COLUMNS[c].y - COLUMNS[c].x, BANDS[b].y - BANDS[b].x)
