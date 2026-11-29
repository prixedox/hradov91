class_name StationQuarter
extends RefCounted
## Nádražní čtvrť, east of the works along the main line: the bus station, two cheap motels for
## travellers and traders, a pawnshop that asks no questions, blocks of flats over shops, and a
## goods yard of warehouses by the tracks. The avenue and the south link run on east into it,
## and three streets cut across.

const WEST_X := IndustrialZone.EAST
const EAST_X := 1980.0
const STREET_X: Array[float] = [1420.0, 1700.0, EAST_X]
const SOUTH_Z := 600.0
const STREET_WIDTH := 8.0
const BUS_STATION := Rect2(1192, 212, 216, 156)
const PAWNSHOP := Rect2(1200, 396, 24, 14)
const SEED := 1968


## Adds the quarter's streets, bus station, motels, pawnshop, flats and goods yard to `l`.
static func add(l: EstateLayout) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var first_road := l.roads.size()
	l.roads.append({from = Vector2(WEST_X, Hradov.AVENUE_Z), to = Vector2(EAST_X, Hradov.AVENUE_Z), width = Hradov.AVENUE_WIDTH})
	l.roads.append({from = Vector2(WEST_X, OldTown.SOUTH_Z), to = Vector2(EAST_X, OldTown.SOUTH_Z), width = Hradov.LINK_WIDTH})
	l.roads.append({from = Vector2(WEST_X, SOUTH_Z), to = Vector2(EAST_X, SOUTH_Z), width = STREET_WIDTH})
	for x in STREET_X:
		l.roads.append({from = Vector2(x, Hradov.AVENUE_Z), to = Vector2(x, SOUTH_Z), width = STREET_WIDTH})
	LayoutKit.add_lamps(l, range(first_road, l.roads.size()), &"lamp", 30.0)
	_bus_station(l)
	# Between the avenue and the south link: motels, then flats over shops.
	l.buildings.append({kind = &"motel", rect = Rect2(1440, 214, 60, 16), front = Vector2(0, -1), seed = rng.randi()})
	l.buildings.append({kind = &"motel", rect = Rect2(1600, 214, 60, 16), front = Vector2(0, -1), seed = rng.randi()})
	l.parking.append(Rect2(1440, 300, 220, 60))
	l.buildings.append({kind = &"modern_block", rect = Rect2(1716, 212, 120, 70), front = Vector2(0, -1), floors = 5, seed = rng.randi()})
	l.buildings.append({kind = &"modern_block", rect = Rect2(1850, 212, 118, 70), front = Vector2(0, -1), floors = 4, seed = rng.randi()})
	# South of the link: the pawnshop's row, flats, a car wash and a workshop.
	l.buildings.append({kind = &"shop", rect = PAWNSHOP, height = 4.0, seed = 9, front = Vector2(0, -1)})
	l.buildings.append({kind = &"pub", rect = Rect2(1228, 396, 18, 14), height = 4.0, seed = 10, front = Vector2(0, -1)})
	l.buildings.append({kind = &"herna", rect = Rect2(1250, 396, 14, 14), height = 4.0, seed = 11, front = Vector2(0, -1)})
	l.parking.append(Rect2(1200, 440, 100, 40))
	l.buildings.append({kind = &"modern_block", rect = Rect2(1436, 392, 120, 90), front = Vector2(0, -1), floors = 6, seed = rng.randi()})
	l.buildings.append({kind = &"car_wash", rect = Rect2(1716, 400, 30, 14), front = Vector2(0, -1), seed = rng.randi()})
	l.buildings.append({kind = &"workshop", rect = Rect2(1780, 396, 20, 16), front = Vector2(0, -1), seed = rng.randi()})
	# The goods yard by the main line, north of the avenue.
	var x := WEST_X + 20.0
	while x + 60.0 <= EAST_X:
		var kind: StringName = &"warehouse" if rng.randf() < 0.5 else &"shed"
		l.buildings.append({kind = kind, rect = Rect2(x, 60, 50, 24), height = 7.0, seed = rng.randi()})
		x += 90.0
	LayoutKit.name_place(l, &"pawnshop_door", Vector3(PAWNSHOP.get_center().x, 0, PAWNSHOP.position.y - 2.0), LayoutKit.yaw_towards(Vector2(0, 1)))
	LayoutKit.name_place(l, &"motel_office", Vector3(1470, 0, 210), LayoutKit.yaw_towards(Vector2(0, 1)))


## The bus station: a concrete apron with rows of stops under shelters and a booking hall.
static func _bus_station(l: EstateLayout) -> void:
	l.areas.append({rect = BUS_STATION, surface = &"concrete"})
	l.buildings.append({kind = &"shop", rect = Rect2(BUS_STATION.position + Vector2(8, 8), Vector2(30, 12)), height = 4.5, seed = 12, front = Vector2(0, 1)})
	for row in 3:
		var z := BUS_STATION.position.y + 50.0 + row * 34.0
		for i in 4:
			LayoutKit.place(l, &"bus_stop", Vector2(BUS_STATION.position.x + 40.0 + i * 44.0, z), 0.0, 1.0)
	LayoutKit.name_place(l, &"bus_station", Vector3(BUS_STATION.get_center().x, 0, BUS_STATION.get_center().y), 0.0)
