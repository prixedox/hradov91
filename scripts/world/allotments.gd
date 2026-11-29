class_name Allotments
extends RefCounted
## Zahrádkářská kolonie: the garden colony between Jih and the works' ground. Rows of plots
## either side of gravel paths, hedged, with a hut on every other plot, where the city's
## pensioners grow cabbages and drink in the shade. A new street at x 800 and one along the
## south edge close the block round it; the stadium's ground lies east of the x 800 street.

const WEST_X := EstateJih.EAST_X
const EAST_X := 800.0
const NORTH_Z := 380.0
const SOUTH_Z := EstateJih.SOUTH_Z
const STREET_WIDTH := 8.0
## The colony's own ground, inside the streets' pavements.
const COLONY := Rect2(536, 410, 248, 556)
const ROW_STEP := 70.0
const PLOT := Vector2(24.8, 30.0)
const PATH_WIDTH := 3.0
const MAIN_PATH_X := 660.0
## Where the works' football ground will stand (S2.5b, once the engine builds a stadium).
const STADIUM_GROUND := Rect2(810, 410, 360, 556)
const SEED := 1952


## Adds the streets round the colony, its paths, hedges, huts and trees to `l`.
static func add(l: EstateLayout) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var first_road := l.roads.size()
	l.roads.append({from = Vector2(EAST_X, NORTH_Z), to = Vector2(EAST_X, SOUTH_Z), width = STREET_WIDTH})
	l.roads.append({from = Vector2(WEST_X, SOUTH_Z), to = Vector2(IndustrialZone.EAST, SOUTH_Z), width = STREET_WIDTH})
	l.roads.append({from = Vector2(IndustrialZone.EAST, NORTH_Z), to = Vector2(IndustrialZone.EAST, SOUTH_Z), width = STREET_WIDTH})
	LayoutKit.add_lamps(l, range(first_road, l.roads.size()), &"lamp", 30.0)
	# The main path runs the colony's length, from the tram road's pavement to the south street's.
	var kerb := STREET_WIDTH / 2.0 + GroundBuilder.PAVEMENT_WIDTH / 2.0
	l.paths.append({from = Vector2(MAIN_PATH_X, NORTH_Z + kerb), to = Vector2(MAIN_PATH_X, SOUTH_Z - kerb), width = PATH_WIDTH, surface = &"gravel"})
	var z := COLONY.position.y
	var row := 0
	while z + ROW_STEP <= COLONY.end.y:
		var path_z := z + ROW_STEP / 2.0
		# Each cross path reaches the pavements either side, so the colony is a short cut too.
		l.paths.append({from = Vector2(WEST_X + EstateJih.RING_WIDTH / 2.0 + GroundBuilder.PAVEMENT_WIDTH / 2.0, path_z), to = Vector2(EAST_X - kerb, path_z), width = PATH_WIDTH, surface = &"gravel"})
		for side: float in [-1.0, 1.0]:
			_plots(l, path_z, side, row, rng)
		# Every other row's back is hedged: a hedge row costs about 4k triangles a cell-width.
		if row % 2 == 0:
			l.hedges.append({points = PackedVector2Array([Vector2(COLONY.position.x, z), Vector2(COLONY.end.x, z)]), kind = &"hedge"})
		z += ROW_STEP
		row += 1
	l.hedges.append({points = PackedVector2Array([Vector2(COLONY.position.x, z), Vector2(COLONY.end.x, z)]), kind = &"hedge"})
	LayoutKit.name_place(l, &"allotments_gate", Vector3(MAIN_PATH_X, 0, NORTH_Z + kerb + 4.0), LayoutKit.yaw_towards(Vector2(0, 1)))


## A row of plots along the cross path at `path_z`, on its north (`side` -1) or south side.
static func _plots(l: EstateLayout, path_z: float, side: float, row: int, rng: RandomNumberGenerator) -> void:
	var front := path_z + side * (PATH_WIDTH / 2.0 + 1.0)
	var back := front + side * PLOT.y
	var x := COLONY.position.x
	var i := 0
	while x + PLOT.x <= COLONY.end.x:
		var plot_x := x
		x += PLOT.x
		i += 1
		# The main path cuts through the middle of each row.
		if absf(plot_x + PLOT.x / 2.0 - MAIN_PATH_X) < PLOT.x / 2.0 + PATH_WIDTH:
			continue
		if (i + row) % 2 == 0:
			var hut := Rect2(plot_x + 3.0, back - 6.0 if side > 0 else back + 2.0, 4.0, 3.0)
			l.buildings.append({kind = &"hut", rect = hut, height = 2.4, seed = rng.randi()})
		LayoutKit.place(l, &"tree", Vector2(plot_x + PLOT.x - 5.0, (front + back) / 2.0), 0.0, 3.0, rng.randi())
