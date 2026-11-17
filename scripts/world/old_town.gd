class_name OldTown
extends RefCounted
## Staré město, east of Družba (x 380 to 800): cobbled streets in a grid of perimeter
## blocks of plastered houses, the main square with the Marian column, and the station
## square to the north with the main-line station and its buffet. Places in it are named
## for the story: the station, the Eldorado, Prosperita, the police and the bank.

const STREET_WIDTH := 8.0
const AVENUE_WIDTH := 9.0
const ROW_DEPTH := 12.0
## Street grid: north-south streets at these X, east-west at these Z.
const WEST := 380.0
const EAST := 800.0
const STREET_X: Array[float] = [520.0, 680.0]
const STREET_Z: Array[float] = [110.0, 290.0]
const AVENUE_Z := 200.0
const SOUTH_Z := 380.0
const FORECOURT_Z := 46.0
## Pavement edges of the city blocks: west column, square column, east column.
const COLUMNS: Array[Vector2] = [Vector2(387.0, 513.5), Vector2(526.5, 673.5), Vector2(686.5, 793.5)]
## North band, between the street at z 110 and the avenue, between the avenue and z 290, south band.
const BANDS: Array[Vector2] = [Vector2(20.0, 103.5), Vector2(116.5, 193.0), Vector2(207.0, 283.5), Vector2(296.5, 373.5)]
const SQUARE := Rect2(526.5, 207.0, 147.0, 76.5)
const STATION_SQUARE := Rect2(526.5, 52.5, 104.0, 51.0)
const STATION_PARKING := Rect2(634.0, 56.0, 36.0, 44.0)
const STATION_SPOT := Vector2(600.0, 30.0)


## Adds the old town's roads, buildings, squares, props and places to `l`.
static func add(l: EstateLayout) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1890
	var first_road := l.roads.size()
	for z in STREET_Z:
		l.roads.append({from = Vector2(WEST, z), to = Vector2(EAST, z), width = STREET_WIDTH, surface = &"cobble"})
	for x in STREET_X:
		l.roads.append({from = Vector2(x, FORECOURT_Z), to = Vector2(x, SOUTH_Z), width = STREET_WIDTH, surface = &"cobble"})
	l.roads.append({from = Vector2(STREET_X[0], FORECOURT_Z), to = Vector2(STREET_X[1], FORECOURT_Z), width = STREET_WIDTH, surface = &"cobble"})
	var cobbled := range(first_road, l.roads.size())
	l.areas.append({rect = SQUARE, surface = &"cobble"})
	l.areas.append({rect = STATION_SQUARE, surface = &"cobble"})
	l.parking.append(STATION_PARKING)
	l.paths.append({from = Vector2(SQUARE.position.x, SQUARE.get_center().y), to = Vector2(SQUARE.end.x, SQUARE.get_center().y), width = 3.0})
	l.paths.append({from = Vector2(SQUARE.get_center().x, SQUARE.position.y), to = Vector2(SQUARE.get_center().x, SQUARE.end.y), width = 3.0})
	l.paths.append({from = Vector2(STATION_SQUARE.position.x, 78.0), to = Vector2(STATION_SQUARE.end.x, 78.0), width = 3.0})
	_station(l)
	var rows := {}
	for c in COLUMNS.size():
		for b in BANDS.size():
			if c == 1 and (b == 0 or b == 2):
				continue
			var x: Vector2 = COLUMNS[c]
			var z: Vector2 = BANDS[b]
			rows[Vector2i(c, b)] = _block(l, Rect2(x.x, z.x, x.y - x.x, z.y - z.x), rng)
	_specials(l, rows)
	LayoutKit.add_lamps(l, cobbled, &"lantern", 26.0)
	_furnish(l, rng)


## The main-line station facing its square: two wings, the booking hall under the
## clock, and the buffet at the east end, where the story's frame is told.
static func _station(l: EstateLayout) -> void:
	var houses: Array[Dictionary] = [
		{bays = 4, floors = 2, paint = 0, style = 2, ground = &"door", sign = -1},
		{bays = 7, floors = 3, paint = 0, style = 1, ground = &"gate", sign = 0, clock = true},
		{bays = 4, floors = 2, paint = 0, style = 2, ground = &"door", sign = -1},
		{bays = 3, floors = 1, paint = 4, style = 2, ground = &"shop", sign = 1},
	]
	var length := TownBuilder.row_length(houses)
	var spec := {kind = &"town_row", rect = Rect2(STATION_SPOT.x - length / 2.0, 20.0, length, 18.0), front = Vector2(0, 1), seed = 7, houses = houses, height = 14.0}
	l.buildings.append(spec)
	var out := Vector2(0, 1)
	LayoutKit.name_place(l, &"station_door", TownBuilder.house_front(spec, 1, 1.5), LayoutKit.yaw_towards(out))
	LayoutKit.name_place(l, &"buffet_door", TownBuilder.house_front(spec, 3, 1.5), LayoutKit.yaw_towards(out))
	LayoutKit.name_place(l, &"station_square", Vector3(STATION_SQUARE.get_center().x, 0, STATION_SQUARE.get_center().y), LayoutKit.yaw_towards(-out))


## Rows of houses round the edge of a city block `r`, one per side, each facing its street.
## Returns the rows by side: &"n", &"s", &"w", &"e".
static func _block(l: EstateLayout, r: Rect2, rng: RandomNumberGenerator) -> Dictionary:
	var rows := {}
	rows[&"n"] = _row(l, Vector2(r.position.x, r.position.y), r.size.x, Vector2(0, -1), rng)
	rows[&"s"] = _row(l, Vector2(r.position.x, r.end.y - ROW_DEPTH), r.size.x, Vector2(0, 1), rng)
	var inner := r.size.y - 2.0 * ROW_DEPTH - 1.0
	rows[&"w"] = _row(l, Vector2(r.position.x, r.position.y + ROW_DEPTH + 0.5), inner, Vector2(-1, 0), rng)
	rows[&"e"] = _row(l, Vector2(r.end.x - ROW_DEPTH, r.position.y + ROW_DEPTH + 0.5), inner, Vector2(1, 0), rng)
	return rows


## A row of houses filling up to `length` from `corner` (the footprint's low X, low Z
## corner), facing `front`. Houses are whole bays, so the row is centred in its length.
static func _row(l: EstateLayout, corner: Vector2, length: float, front: Vector2, rng: RandomNumberGenerator) -> Dictionary:
	var houses: Array[Dictionary] = []
	var bays_left := floori(length / TownBuilder.BAY)
	while bays_left >= 3:
		var bays := mini(rng.randi_range(3, 6), bays_left)
		if bays_left - bays < 3:
			bays = bays_left
		houses.append({
			bays = bays, floors = rng.randi_range(3, 4), paint = rng.randi() % TownBuilder.PAINTS.size(),
			style = rng.randi() % TexGen.TOWN_STYLES, ground = TownBuilder.GROUNDS[rng.randi() % TownBuilder.GROUNDS.size()],
			sign = 7 if rng.randf() < 0.12 else -1,
		})
		bays_left -= bays
	var actual := TownBuilder.row_length(houses)
	var slack := (length - actual) / 2.0
	var along_x := absf(front.y) > 0.5
	var rect := Rect2(corner + Vector2(slack, 0), Vector2(actual, ROW_DEPTH)) if along_x else Rect2(corner + Vector2(0, slack), Vector2(ROW_DEPTH, actual))
	var spec := {kind = &"town_row", rect = rect, front = front, seed = rng.randi(), houses = houses, height = 18.0}
	l.buildings.append(spec)
	return spec


## The story's houses: each takes over the middle house of a row on the main square
## (the Eldorado faces it across the avenue), and gets its look and its place name.
static func _specials(l: EstateLayout, rows: Dictionary) -> void:
	# West column, the row facing the square across the street: the police.
	_special(l, rows[Vector2i(0, 2)][&"e"], {bays = 7, floors = 4, paint = 6, style = 2, ground = &"door", sign = 4}, &"police_hq")
	# The square's south side: Prosperita in a baroque house.
	_special(l, rows[Vector2i(1, 3)][&"n"], {bays = 5, floors = 4, paint = 0, style = 0, ground = &"door", sign = 3}, &"prosperita_door")
	# East column, facing the square: the bank and exchange office.
	_special(l, rows[Vector2i(2, 2)][&"w"], {bays = 4, floors = 3, paint = 4, style = 2, ground = &"shop", sign = 5}, &"bank_door")
	# North of the square, across the avenue: the Eldorado and its neon.
	_special(l, rows[Vector2i(1, 1)][&"s"], {bays = 5, floors = 3, paint = 3, style = 1, ground = &"door", sign = 2}, &"eldorado_door")
	LayoutKit.name_place(l, &"old_town_square", Vector3(SQUARE.get_center().x, 0, SQUARE.get_center().y), 0.0)


## Gives the middle house of `row` the `look` (keeping the row's length by trading bays
## with its neighbour) and names the pavement at its door `place`.
static func _special(l: EstateLayout, row: Dictionary, look: Dictionary, place: StringName) -> void:
	var houses: Array = row.houses
	var i := houses.size() / 2
	var extra: int = look.bays - houses[i].bays
	var neighbour := i + 1 if i + 1 < houses.size() else i - 1
	if houses[neighbour].bays - extra < 3:
		look.bays = houses[i].bays
	else:
		houses[neighbour].bays -= extra
	houses[i] = look
	LayoutKit.name_place(l, place, TownBuilder.house_front(row, i, 1.5), LayoutKit.yaw_towards(row.front))


## Trees, benches and lanterns on the squares, the Marian column, a kiosk and the taxis
## waiting at the station.
static func _furnish(l: EstateLayout, rng: RandomNumberGenerator) -> void:
	var c := SQUARE.get_center()
	l.props.append({kind = &"column", pos = c + Vector2(22, -14), rot = 0.0, seed = 0})
	for k in 8:
		var at := Vector2(SQUARE.position.x + 12.0 + k * 17.5, SQUARE.position.y + (8.0 if k % 2 == 0 else SQUARE.size.y - 8.0))
		LayoutKit.place(l, &"tree", at, rng.randf() * TAU, 2.0, rng.randi() % 8)
	for k in 6:
		var at := c + Vector2(-48.0 + k * 19.0, 5.0 if k % 2 == 0 else -5.0)
		LayoutKit.place(l, &"bench", at, 0.0 if k % 2 == 0 else PI, 0.5)
	LayoutKit.place(l, &"kiosk", c + Vector2(-40, -22), 0.0, 1.0, 3)
	LayoutKit.place(l, &"poster_column", c + Vector2(44, 20), 0.0, 0.8)
	LayoutKit.place(l, &"phone_booth", c + Vector2(-62, 28), PI / 2.0, 0.8)
	# A hunting rifle in its case, leaning on the phone booth for someone who never came.
	l.pickups.append({kind = &"bolt_rifle", pos = c + Vector2(-58, 28)})
	# A ring of lanterns just inside the square's edge, so it is not a black pit at night.
	var inner := SQUARE.grow(-3.5)
	for side: Array in [[inner.position, Vector2(1, 0), inner.size.x], [Vector2(inner.position.x, inner.end.y), Vector2(1, 0), inner.size.x],
			[inner.position, Vector2(0, 1), inner.size.y], [Vector2(inner.end.x, inner.position.y), Vector2(0, 1), inner.size.y]]:
		var steps := maxi(1, roundi(side[2] / 24.0))
		for k in steps + 1:
			LayoutKit.place(l, &"lantern", side[0] + side[1] * side[2] * k / steps, 0.0, 1.0)
	for dz: float in [-24.0, -4.0, 4.0, 24.0]:
		for dx: float in [-3.5, 3.5]:
			LayoutKit.place(l, &"lantern", c + Vector2(dx, dz), 0.0, 1.0)
	# The Saturday market of the new freedom: a double row of stalls facing each other.
	for k in 5:
		for side: float in [-1.0, 1.0]:
			LayoutKit.place(l, &"market_stall", c + Vector2(-66.0 + k * 4.2, -22.0 + side * 3.6), 0.0 if side < 0 else PI, 1.8, k * 2 + int(side > 0))
	l.pickups.append({kind = &"knife", pos = c + Vector2(-71.0, -22.0)})
	for k in 4:
		LayoutKit.place(l, &"tree", Vector2(STATION_SQUARE.position.x + 10.0 + k * 26.0, STATION_SQUARE.end.y - 6.0), rng.randf() * TAU, 2.0, rng.randi() % 8)
		LayoutKit.place(l, &"bench", Vector2(STATION_SQUARE.position.x + 18.0 + k * 26.0, STATION_SQUARE.end.y - 6.0), PI, 0.5)
	LayoutKit.place(l, &"poster_column", Vector2(STATION_SQUARE.position.x + 8.0, 62.0), 0.0, 0.8)
	LayoutKit.place(l, &"bin", Vector2(STATION_SQUARE.position.x + 40.0, 60.0), 0.0, 0.3)
	# A crate of bottles somebody filled from a car's tank, left by the station's bins.
	l.pickups.append({kind = &"molotov", pos = Vector2(STATION_SQUARE.position.x + 44.0, 62.0)})
	for k in 3:
		l.parked.append({kind = CarSpecs.KINDS[k % CarSpecs.KINDS.size()], pos = STATION_PARKING.position + Vector2(8.0 + k * 10.0, 8.0), rot = 0.0, seed = 300 + k})
