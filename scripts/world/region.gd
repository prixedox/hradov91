class_name Region
extends RefCounted
## The region round Hradov (specs/2026-11-28-region.md): a 6144 m square with the city at
## HRADOV_AT, the wooded ridge north of it and the river south. State roads run to the sites of
## Lázně Kamenec (north-west, over the ridge) and Hraničná (south-east, on the border), and
## country roads go round through the villages Dolní Lhota and Dolany. The two other towns are
## flat pads with placeholder streets until S2.6 and S2.7. Not the game's world yet: main still
## builds Hradov alone until the city moves into the region (S2.5).

const SIZE := Vector2(6144, 6144)
## Callers set Hradov.origin to this before build(); see build().
const HRADOV_AT := Vector2(2000, 2600)
const ROAD_WIDTH := 7.0
const DAM_ROAD_WIDTH := 6.0
const MOTORWAY_WIDTH := 15.0
const RIDGE_HEIGHT := 60.0
const RIDGE_WIDTH := 500.0
const RIDGE := [Vector2(600, 2150), Vector2(2200, 1750), Vector2(4400, 1300)]
## South of the city's pad for now; S2.5's river front brings it through town as water.
const RIVER := [Vector2(0, 4000), Vector2(1800, 3800), Vector2(3600, 3800), Vector2(6144, 3950)]
const PAD_MARGIN := 60.0
const KAMENEC_PAD := Rect2(700, 650, 800, 700)
const KAMENEC_HEIGHT := 25.0
const HRANICNA_PAD := Rect2(4950, 4950, 900, 900)
const HRANICNA_HEIGHT := 4.0
## Village centres on their through roads, and each village's height.
const DOLNI_LHOTA := Vector2(900, 3300)
const DOLNI_LHOTA_HEIGHT := 6.0
const DOLANY := Vector2(1500, 4900)
const DOLANY_HEIGHT := 3.0
const VILLAGE_LENGTH := 260.0
const TOWN_STREET_INSET := 20.0
const BEND_RADIUS := 60.0
const BEND_STEP := deg_to_rad(20.0)
const SEED := 1991


## The flat ground a village stands on, round its centre.
static func village_pad(centre: Vector2) -> Rect2:
	return Rect2(centre.x - 150.0, centre.y - 120.0, 300.0, 240.0)


## The polylines of the regional network, in world coordinates: [{points, width}].
static func network() -> Array[Dictionary]:
	var avenue_east := Hradov.xz(Vector2(StationQuarter.EAST_X, Hradov.AVENUE_Z))
	var south_east := Hradov.xz(Vector2(IndustrialZone.EAST, Allotments.SOUTH_Z))
	var west_ring := Hradov.xz(Vector2(EstateDruzba.RING_INSET, Hradov.AVENUE_Z))
	var foot := Vector2(1700, west_ring.y)
	var kc := KAMENEC_PAD.get_center()
	var hc := HRANICNA_PAD.get_center()
	var lhota_w := DOLNI_LHOTA - Vector2(VILLAGE_LENGTH / 2.0 + 10.0, 0)
	var lhota_e := DOLNI_LHOTA + Vector2(VILLAGE_LENGTH / 2.0 + 10.0, 0)
	var dolany_w := DOLANY - Vector2(VILLAGE_LENGTH / 2.0 + 10.0, 0)
	var dolany_e := DOLANY + Vector2(VILLAGE_LENGTH / 2.0 + 10.0, 0)
	var turn := Vector2(avenue_east.x + 300.0, avenue_east.y)
	var r: Array[Dictionary] = []
	# State road 1: the avenue on east, then south-east to the border town's west street.
	r.append({points = [avenue_east, turn, Vector2(4400, 3500), Vector2(4300, 4400), Vector2(HRANICNA_PAD.position.x + TOWN_STREET_INSET, hc.y)], width = ROAD_WIDTH})
	# State road 2: out of Družba's west ring, a serpentine up the ridge, down to Kamenec.
	r.append({points = [west_ring, foot, Vector2(1600, 2500), Vector2(1850, 2300), Vector2(1650, 2100), Vector2(1900, 1900), Vector2(1600, 1700), Vector2(1350, 1550), Vector2(kc.x, KAMENEC_PAD.end.y - TOWN_STREET_INSET)], width = ROAD_WIDTH})
	# Kamenec and Hraničná placeholder streets, a cross each.
	# They stop short of the pads' edges, so the roads out leave across the edge, not along it.
	var k := KAMENEC_PAD.grow(-TOWN_STREET_INSET)
	var h := HRANICNA_PAD.grow(-TOWN_STREET_INSET)
	r.append({points = [Vector2(k.position.x, kc.y), Vector2(k.end.x, kc.y)], width = ROAD_WIDTH})
	r.append({points = [Vector2(kc.x, k.position.y), Vector2(kc.x, k.end.y)], width = ROAD_WIDTH})
	r.append({points = [Vector2(h.position.x, hc.y), Vector2(h.end.x, hc.y)], width = ROAD_WIDTH})
	r.append({points = [Vector2(hc.x, h.position.y), Vector2(hc.x, h.end.y)], width = ROAD_WIDTH})
	# The country road round the west and south, through both villages' through roads.
	r.append({points = [Vector2(KAMENEC_PAD.position.x + TOWN_STREET_INSET, kc.y), Vector2(560, 1040), Vector2(550, 1700), Vector2(650, 2600), lhota_w], width = ROAD_WIDTH})
	r.append({points = [lhota_w, lhota_e], width = ROAD_WIDTH})
	r.append({points = [lhota_w, Vector2(700, 3500), Vector2(800, 4200), dolany_w], width = ROAD_WIDTH})
	r.append({points = [dolany_w, dolany_e], width = ROAD_WIDTH})
	r.append({points = [dolany_e, Vector2(2600, 5300), Vector2(3600, 5500), Vector2(hc.x, HRANICNA_PAD.end.y - TOWN_STREET_INSET)], width = ROAD_WIDTH})
	# Dolní Lhota's road on to the foot of state road 2.
	r.append({points = [lhota_e, Vector2(1400, 3050), foot], width = ROAD_WIDTH})
	# The unfinished motorway: from the city's south-east corner toward the border, ending in the fields.
	r.append({points = [south_east, Vector2(3900, 3750), Vector2(4700, 4300)], width = MOTORWAY_WIDTH})
	# The dam road, north to where the reservoir will be.
	# It leaves state road 1's straight, not its corner: rounded() turns corners into arcs.
	r.append({points = [Vector2(avenue_east.x + 150.0, avenue_east.y), Vector2(4200, 2000), Vector2(4500, 1500)], width = DAM_ROAD_WIDTH})
	for road: Dictionary in r:
		road.points = rounded(road.points)
	return r


## `points` with every corner turned on an arc of BEND_RADIUS in steps of at most BEND_STEP,
## so the legs either side never lie close enough for their graded strips to overlap: a sharp
## hairpin left the ground between its legs 20 % steep. A corner with legs too short for the
## arc gets the largest arc that fits.
static func rounded(points: Array) -> Array:
	var out: Array = [points[0]]
	for i in range(1, points.size() - 1):
		var a: Vector2 = out[-1]
		var b: Vector2 = points[i]
		var c: Vector2 = points[i + 1]
		var u1 := (b - a).normalized()
		var u2 := (c - b).normalized()
		var turn := u1.angle_to(u2)
		if absf(turn) < BEND_STEP:
			out.append(b)
			continue
		# Half of each leg at most, so the next corner's arc still has room.
		var cut := minf(BEND_RADIUS * tan(absf(turn) / 2.0), minf(a.distance_to(b), b.distance_to(c)) / 2.0)
		var radius := cut / tan(absf(turn) / 2.0)
		var start := b - u1 * cut
		var centre := start + u1.orthogonal() * radius * (-signf(turn))
		var steps := ceili(absf(turn) / BEND_STEP)
		for s in steps + 1:
			out.append(centre + (start - centre).rotated(turn * s / steps))
	out.append(points[-1])
	return out


## Woods on the ridge and round Kamenec, the cooperative's fields in the south-west and by
## Dolany, hedges between them.
static func _countryside(l: EstateLayout) -> void:
	# Kept to about one tree per 100 m² so a wooded cell stays within FrameBudget.
	l.forests.append({rect = Rect2(1900, 1500, 700, 500), density = 0.9, seed = 1})
	l.forests.append({rect = Rect2(2700, 1250, 800, 500), density = 0.9, seed = 2})
	l.forests.append({rect = Rect2(200, 300, 400, 900), density = 0.7, seed = 3})
	l.fields.append({rect = Rect2(1000, 3500, 600, 500), crop = &"wheat"})
	l.fields.append({rect = Rect2(1000, 4100, 500, 600), crop = &"ploughed"})
	l.fields.append({rect = Rect2(1900, 4300, 700, 600), crop = &"rapeseed"})
	l.fields.append({rect = Rect2(2700, 4300, 800, 500), crop = &"meadow"})
	l.hedges.append({points = PackedVector2Array([Vector2(1000, 4050), Vector2(1600, 4050)]), kind = &"hedge"})
	l.hedges.append({points = PackedVector2Array([Vector2(2650, 4300), Vector2(2650, 4800)]), kind = &"hedge"})


## The region's layout. Hradov.origin must be HRADOV_AT first: the city's positions all read
## it, so the caller places the city and keeps it placed for as long as it uses the layout.
static func build() -> EstateLayout:
	if Hradov.origin != HRADOV_AT:
		push_error("Region.build: Hradov.origin is %s, not Region.HRADOV_AT %s; set it before building the region" % [Hradov.origin, HRADOV_AT])
		return null
	var l := Hradov.build()
	l.size = SIZE
	for road: Dictionary in network():
		var pts: Array = road.points
		for i in pts.size() - 1:
			l.roads.append({from = pts[i], to = pts[i + 1], width = road.width, verge = &"grass"})
	for v: Array in [[DOLNI_LHOTA, 1], [DOLANY, 2]]:
		Village.add(l, v[0], ROAD_WIDTH, VILLAGE_LENGTH, SEED + v[1])
	_countryside(l)
	var t := TerrainShape.new(SEED)
	# The city's own pad reaches out past its walls, so its edge streets stay level.
	t.add_pad(Hradov.rect(Rect2(Vector2.ZERO, Hradov.SIZE)).grow(10.0), 0.0, PAD_MARGIN)
	t.add_pad(KAMENEC_PAD, KAMENEC_HEIGHT, PAD_MARGIN)
	t.add_pad(HRANICNA_PAD, HRANICNA_HEIGHT, PAD_MARGIN)
	t.add_pad(village_pad(DOLNI_LHOTA), DOLNI_LHOTA_HEIGHT, PAD_MARGIN)
	t.add_pad(village_pad(DOLANY), DOLANY_HEIGHT, PAD_MARGIN)
	t.add_ridge(PackedVector2Array(RIDGE), RIDGE_HEIGHT, RIDGE_WIDTH)
	t.add_cut(PackedVector2Array(RIVER), 22.0, 3.0)
	t.grade(l.roads)
	l.terrain = t
	return l
