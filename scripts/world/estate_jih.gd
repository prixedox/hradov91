class_name EstateJih
extends RefCounted
## Sídliště Jih: the newer estate south of the tram line, taller and rougher than Družba.
## It has four 13-storey towers, long slabs along its ring, a small shopping centre on the
## middle road and garages on the south edge. Družba's west ring and the old town's street
## at x 520 run on south across the tram to make its ring.

const WEST_X := EstateDruzba.RING_INSET
const EAST_X := 520.0
const NORTH_Z := 380.0
const MIDDLE_Z := 700.0
const SOUTH_Z := 980.0
const RING_WIDTH := 9.0
const SERVICE_WIDTH := 7.0
const TOWER_FLOORS := 13
const TOWERS: Array[Rect2] = [Rect2(50, 430, 24, 24), Rect2(466, 430, 24, 24), Rect2(80, 740, 24, 24), Rect2(420, 800, 24, 24)]
## Kept short enough that no cell passes FrameBudget's triangles: a slab costs about 135 a metre.
const SLABS: Array[Rect2] = [Rect2(120, 430, 110, 14), Rect2(290, 430, 140, 14), Rect2(476, 500, 14, 120), Rect2(150, 740, 160, 14), Rect2(140, 880, 220, 14)]
const CENTRE := Rect2(200, 650, 80, 12)
const PLAYGROUND := Vector2(330, 580)
const SEED := 1975


## Adds the estate's roads, blocks, shops and grounds to `l`.
static func add(l: EstateLayout) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var first_road := l.roads.size()
	l.roads.append({from = Vector2(WEST_X, NORTH_Z), to = Vector2(WEST_X, SOUTH_Z), width = RING_WIDTH})
	l.roads.append({from = Vector2(EAST_X, NORTH_Z), to = Vector2(EAST_X, SOUTH_Z), width = RING_WIDTH})
	l.roads.append({from = Vector2(WEST_X, SOUTH_Z), to = Vector2(EAST_X, SOUTH_Z), width = RING_WIDTH})
	l.roads.append({from = Vector2(WEST_X, MIDDLE_Z), to = Vector2(EAST_X, MIDDLE_Z), width = SERVICE_WIDTH})
	for i in TOWERS.size():
		l.blocks.append({rect = TOWERS[i], floors = TOWER_FLOORS, entrances = 1, seed = 20 + i})
	for i in SLABS.size():
		var r := SLABS[i]
		var length := maxf(r.size.x, r.size.y)
		l.blocks.append({rect = r, floors = 8 if i % 2 == 0 else 10, entrances = maxi(2, int(length / 30.0)), seed = 30 + i})
	l.buildings.append({kind = &"shop", rect = Rect2(CENTRE.position, Vector2(24, CENTRE.size.y)), height = 4.0, seed = 4})
	l.buildings.append({kind = &"pub", rect = Rect2(CENTRE.position + Vector2(28, 0), Vector2(18, CENTRE.size.y)), height = 4.0, seed = 5})
	l.buildings.append({kind = &"herna", rect = Rect2(CENTRE.position + Vector2(50, 0), Vector2(14, CENTRE.size.y)), height = 4.0, seed = 6})
	l.buildings.append({kind = &"garage_row", rect = Rect2(60, 950, 72, 7), height = 2.6, seed = 7})
	l.buildings.append({kind = &"garage_row", rect = Rect2(300, 950, 72, 7), height = 2.6, seed = 8})
	l.parking.append(Rect2(120, 470, 60, 20))
	l.parking.append(Rect2(300, 470, 60, 20))
	l.parking.append(Rect2(380, 900, 40, 20))
	l.paths.append({from = Vector2(WEST_X + 8.0, 600.0), to = Vector2(EAST_X - 8.0, 600.0), width = 2.5})
	l.paths.append({from = Vector2(270.0, 708.0), to = Vector2(270.0, 870.0), width = 2.5})
	LayoutKit.place(l, &"climbing_frame", PLAYGROUND, 0.0, 3.0)
	LayoutKit.place(l, &"climbing_frame", PLAYGROUND + Vector2(20, 6), 0.6, 3.0, 1)
	for x: float in [PLAYGROUND.x - 10.0, PLAYGROUND.x + 30.0]:
		LayoutKit.place(l, &"bench", Vector2(x, PLAYGROUND.y + 18.0), 0.0, 1.5)
	LayoutKit.place(l, &"kiosk", CENTRE.position + Vector2(70, -10), 0.0, 2.0, 2)
	LayoutKit.place(l, &"carpet_beater", Vector2(100, 820), 0.0, 2.0)
	LayoutKit.place(l, &"carpet_beater", Vector2(400, 620), 1.57, 2.0)
	_door_paths(l)
	LayoutKit.add_lamps(l, range(first_road, l.roads.size()), &"lamp", 30.0)
	_trees(l, rng)


## A footpath from each entrance straight out to the next street, so people can reach the
## doors; one that would run through a building is left out. They end on a pavement, not on
## the cross path: the walk graph joins a path's ends to pavements only.
static func _door_paths(l: EstateLayout) -> void:
	var pavement := GroundBuilder.PAVEMENT_WIDTH / 2.0
	for b: Dictionary in l.blocks:
		if not b.rect.intersects(Rect2(WEST_X, NORTH_Z, EAST_X - WEST_X, SOUTH_Z - NORTH_Z)):
			continue
		var along_x: bool = b.rect.size.x >= b.rect.size.y
		for door: Vector2 in EstateDruzba.entrance_fronts(b, 0.0):
			var to := door
			if along_x:
				# Doors open to +Z: the middle road or the south ring, whichever comes first.
				var ends: Array[float] = [MIDDLE_Z - SERVICE_WIDTH / 2.0 - pavement, SOUTH_Z - RING_WIDTH / 2.0 - pavement]
				to.y = ends.filter(func(z: float) -> bool: return z > door.y + 2.0).min()
			else:
				to.x = (EAST_X - RING_WIDTH / 2.0 - pavement) if door.x < EAST_X else door.x
			if to == door or _crosses_building(l, door, to):
				continue
			l.paths.append({from = door, to = to, width = 2.0})


static func _crosses_building(l: EstateLayout, a: Vector2, b: Vector2) -> bool:
	var strip := Rect2(a, Vector2.ZERO).expand(b).grow(1.5)
	for list: Array in [l.blocks, l.buildings]:
		for other: Dictionary in list:
			# Its own block is where the path starts, at the facade.
			if other.rect.grow(-0.1).has_point(a) or other.rect.has_point(a + (b - a).normalized() * -0.5):
				continue
			if strip.intersects(other.rect):
				return true
	return false


## Trees scattered over the grass between the blocks, kept clear of everything else.
static func _trees(l: EstateLayout, rng: RandomNumberGenerator) -> void:
	var planted := 0
	var tries := 0
	while planted < 40 and tries < 400:
		tries += 1
		var p := Vector2(rng.randf_range(WEST_X + 10.0, EAST_X - 10.0), rng.randf_range(NORTH_Z + 30.0, SOUTH_Z - 10.0))
		if LayoutKit.place(l, &"tree", p, 0.0, 4.0, rng.randi()):
			planted += 1
