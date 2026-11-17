class_name EstateDruzba
extends RefCounted
## Sídliště Družba: the panel estate on the edge of Hradov where the player lives.
## Laid out from what estates of the period contained, not from any game map.
## North is low Z: garages and the long slabs there, shops and the tram on the south.

const RING_INSET := 20.0
const RING_WIDTH := 9.0
const SERVICE_WIDTH := 6.0
const TREE_COUNT := 60
const LAMP_SPACING := 30.0


static func build() -> EstateLayout:
	var l := EstateLayout.new()
	l.size = Vector2(400, 400)
	var lo := RING_INSET
	var hi := 400.0 - RING_INSET
	l.roads = [
		{from = Vector2(lo, lo), to = Vector2(hi, lo), width = RING_WIDTH},
		{from = Vector2(hi, lo), to = Vector2(hi, hi), width = RING_WIDTH},
		{from = Vector2(lo, hi), to = Vector2(hi, hi), width = RING_WIDTH},
		{from = Vector2(lo, lo), to = Vector2(lo, hi), width = RING_WIDTH},
		{from = Vector2(lo, 200), to = Vector2(hi, 200), width = SERVICE_WIDTH},
		{from = Vector2(200, lo), to = Vector2(200, 200), width = SERVICE_WIDTH},
	]
	l.blocks = [
		{rect = Rect2(40, 60, 120, 14), floors = 12, entrances = 4, seed = 1},
		{rect = Rect2(230, 60, 120, 14), floors = 12, entrances = 4, seed = 2},
		{rect = Rect2(40, 240, 14, 90), floors = 8, entrances = 3, seed = 3},
		{rect = Rect2(330, 240, 14, 90), floors = 8, entrances = 3, seed = 4},
		{rect = Rect2(180, 260, 24, 24), floors = 13, entrances = 1, seed = 5},
	]
	l.buildings = [
		{kind = &"garage_row", rect = Rect2(60, 30, 72, 7), height = 2.6, seed = 1},
		{kind = &"boiler_house", rect = Rect2(110, 130, 20, 14), height = 6.0, seed = 2},
		{kind = &"shop", rect = Rect2(240, 340, 20, 12), height = 4.0, seed = 0},
		{kind = &"pub", rect = Rect2(266, 340, 16, 12), height = 4.0, seed = 2},
		{kind = &"herna", rect = Rect2(288, 340, 12, 12), height = 4.0, seed = 3},
	]
	l.chimney = Vector2(125, 137)
	l.parking = [Rect2(40, 90, 60, 20), Rect2(230, 90, 60, 20), Rect2(220, 296, 40, 20)]
	l.paths = [
		{from = Vector2(70, 77), to = Vector2(70, 193), width = 2.5},
		{from = Vector2(270, 207), to = Vector2(270, 335), width = 2.5},
		{from = Vector2(58, 285), to = Vector2(176, 285), width = 2.5},
	]
	l.tram_track = {from = Vector2(8, 393), to = Vector2(392, 393)}
	l.props = [
		{kind = &"climbing_frame", pos = Vector2(250, 150), rot = 0.0, seed = 0},
		{kind = &"climbing_frame", pos = Vector2(272, 154), rot = 0.6, seed = 1},
		{kind = &"carpet_beater", pos = Vector2(90, 180), rot = 0.0, seed = 0},
		{kind = &"carpet_beater", pos = Vector2(310, 180), rot = 0.0, seed = 0},
		{kind = &"carpet_beater", pos = Vector2(80, 300), rot = 1.57, seed = 0},
		{kind = &"bench", pos = Vector2(255, 168), rot = 0.0, seed = 0},
		{kind = &"bench", pos = Vector2(275, 168), rot = 0.0, seed = 0},
		{kind = &"bench", pos = Vector2(150, 300), rot = 3.14, seed = 0},
		{kind = &"kiosk", pos = Vector2(170, 389), rot = 0.0, seed = 1},
		{kind = &"tram_stop", pos = Vector2(200, 389), rot = 0.0, seed = 0},
	]
	l.spawn = Vector3(70, 0, 79)
	l.pickups = [
		{kind = &"bat", pos = Vector2(96, 41)},
		{kind = &"crowbar", pos = Vector2(116, 41)},
		{kind = &"pistol", pos = Vector2(294, 335)},
		{kind = &"shotgun", pos = Vector2(136, 33)},
		{kind = &"vosa", pos = Vector2(274, 356)},
		{kind = &"ammo", pos = Vector2(120, 149)},
		{kind = &"armour", pos = Vector2(262, 140)},
	]
	_add_parked(l)
	_add_lamps(l)
	_add_trees(l)
	_add_street_furniture(l)
	_add_washing_lines(l)
	_add_catenary(l)
	_add_decals(l)
	return l


## Cars parked nose-in in the lots. None stand in a road: the service roads are too
## narrow to pass a parked car, so traffic would queue behind it for ever.
static func _add_parked(l: EstateLayout) -> void:
	var spots: Array[Array] = []
	for lot: Rect2 in l.parking:
		spots.append([lot.position + Vector2(10, 5), 0.0])
		spots.append([lot.position + Vector2(22, 15), PI])
		spots.append([lot.position + Vector2(34, 5), 0.0])
		if lot.size.x >= 60.0:
			spots.append([lot.position + Vector2(46, 15), PI])
	for i in spots.size():
		l.parked.append({kind = CarSpecs.KINDS[i % CarSpecs.KINDS.size()], pos = spots[i][0], rot = spots[i][1], seed = i})


static func _add_lamps(l: EstateLayout) -> void:
	for road: Dictionary in l.roads:
		var dir: Vector2 = (road.to - road.from).normalized()
		var side: Vector2 = Vector2(-dir.y, dir.x) * (road.width / 2.0 + 2.0)
		var length: float = road.from.distance_to(road.to)
		var d := LAMP_SPACING / 2.0
		while d < length:
			var pos: Vector2 = road.from + dir * d + side
			if _free_for_prop(l, pos, 1.0):
				l.props.append({kind = &"lamp", pos = pos, rot = 0.0, seed = 0})
			d += LAMP_SPACING


static func _add_trees(l: EstateLayout) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1991
	var placed := 0
	var attempts := 0
	while placed < TREE_COUNT and attempts < 5000:
		attempts += 1
		var pos := Vector2(rng.randf_range(30, 370), rng.randf_range(30, 370))
		if _free_for_prop(l, pos, 3.0):
			l.props.append({kind = &"tree", pos = pos, rot = rng.randf() * TAU, seed = rng.randi() % 8})
			placed += 1


## Free of buildings, roads, parking and other props.
static func _free_for_prop(l: EstateLayout, pos: Vector2, clearance: float) -> bool:
	if not l.is_point_free(pos, clearance):
		return false
	for p: Dictionary in l.props:
		if p.pos.distance_to(pos) < clearance + 1.5:
			return false
	return true


## Bins, bin bays, phone boxes, poster columns, a bike rack and the road signs at
## junctions. Placed after the trees so the existing layout keeps its places.
static func _add_street_furniture(l: EstateLayout) -> void:
	for b: Dictionary in l.blocks:
		var along_x: bool = b.rect.size.x >= b.rect.size.y
		var fronts := entrance_fronts(b, 7.0)
		var sideways := Vector2(4.0, 0.0) if along_x else Vector2(0.0, 4.0)
		_place(l, &"container_bay", fronts[fronts.size() - 1] + sideways, 0.0 if along_x else PI / 2.0, 3.0)
	for p: Dictionary in l.props.duplicate():
		match p.kind:
			&"bench":
				_place(l, &"bin", p.pos + Vector2(2.0, 0).rotated(-p.rot), 0.0, 0.2)
			&"tram_stop", &"kiosk":
				_place(l, &"bin", p.pos + Vector2(-2.9 if p.kind == &"tram_stop" else 2.2, 0.4), 0.0, 0.3)
	for b: Dictionary in l.buildings:
		if b.kind in [&"shop", &"pub", &"herna"]:
			_place(l, &"bin", Vector2(b.rect.position.x + 1.5, b.rect.end.y + 2.5), 0.0, 0.3)
	_place(l, &"phone_booth", Vector2(232, 360), 0.0, 0.8)
	_place(l, &"phone_booth", Vector2(222, 389), PI, 0.8)
	_place(l, &"poster_column", Vector2(186, 389), 0.0, 0.8)
	_place(l, &"poster_column", Vector2(304, 362), 0.0, 0.8)
	_place(l, &"bike_rack", Vector2(247, 356), 0.0, 0.8)
	var ring := RING_WIDTH
	var service := SERVICE_WIDTH
	# [junction, direction drivers approach it in, approach road width, crossing road width, sign seed]
	for approach: Array in [
		[Vector2(200, 200), Vector2(0, 1), service, service, 0],
		[Vector2(200, RING_INSET), Vector2(0, -1), service, ring, 2],
		[Vector2(RING_INSET, 200), Vector2(-1, 0), service, ring, 0],
		[Vector2(400 - RING_INSET, 200), Vector2(1, 0), service, ring, 0],
		[Vector2(RING_INSET, 200), Vector2(0, 1), ring, service, 1],
		[Vector2(400 - RING_INSET, 200), Vector2(0, -1), ring, service, 1],
		[Vector2(200, RING_INSET), Vector2(1, 0), ring, service, 1],
		[Vector2(200, 200), Vector2(-1, 0), service, service, 1],
	]:
		var d: Vector2 = approach[1]
		# Drivers keep right, so the sign stands on their right before the junction.
		var right := Vector2(-d.y, d.x)
		var pos: Vector2 = approach[0] - d * (approach[3] / 2.0 + 4.0) + right * (approach[2] / 2.0 + GroundBuilder.PAVEMENT_WIDTH + 0.6)
		_place(l, &"sign", pos, atan2(-d.x, -d.y), 0.3, approach[4])


## Washing lines on the lawn behind each block, where the entrances do not face.
static func _add_washing_lines(l: EstateLayout) -> void:
	var n := 0
	for b: Dictionary in l.blocks:
		var rect: Rect2 = b.rect
		var along_x := rect.size.x >= rect.size.y
		var back := Vector2(0, -1) if along_x else Vector2(-1, 0)
		var along := Vector2(1, 0) if along_x else Vector2(0, 1)
		var depth := (rect.size.y if along_x else rect.size.x) / 2.0
		for shift: float in [-12.0, 12.0]:
			for out: float in [12.0, 16.0, 20.0]:
				var count := l.props.size()
				_place(l, &"washing_line", rect.get_center() + back * (depth + out) + along * shift, 0.0 if along_x else PI / 2.0, 3.5, n)
				if l.props.size() > count:
					n += 1
					break


## Poles south of the tram track, each spanning its overhead line to the next.
static func _add_catenary(l: EstateLayout) -> void:
	var from: Vector2 = l.tram_track.from
	var to: Vector2 = l.tram_track.to
	var x := from.x + 5.0
	while x + PropBuilder.CATENARY_SPACING <= to.x:
		l.props.append({kind = &"catenary_pole", pos = Vector2(x, from.y + PropBuilder.CATENARY_REACH), rot = 0.0, seed = 0})
		x += PropBuilder.CATENARY_SPACING
	l.props.append({kind = &"catenary_pole", pos = Vector2(x, from.y + PropBuilder.CATENARY_REACH), rot = 0.0, seed = 1})


## Adds a prop of `kind` at `pos` when that spot is clear of buildings, roads, parking,
## paths and other props by `clearance`; furniture that does not fit is left out.
static func _place(l: EstateLayout, kind: StringName, pos: Vector2, rot: float, clearance: float, seed := 0) -> void:
	for path: Dictionary in l.paths:
		if EstateLayout.segment_rect(path, clearance).has_point(pos):
			return
	if _free_for_prop(l, pos, clearance):
		l.props.append({kind = kind, pos = pos, rot = rot, seed = seed})


## Wear and dirt: oil under parked cars, cracks and patches in the roads, puddles in the
## gutters, litter where people wait or smoke, and paths worn across lawns as shortcuts.
static func _add_decals(l: EstateLayout) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1992
	for car: Dictionary in l.parked:
		_decal(l, &"oil", car.pos + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3)), car.rot, Vector2(1.6, 2.4))
	for road: Dictionary in l.roads:
		var dir: Vector2 = (road.to - road.from).normalized()
		var side := dir.orthogonal()
		var length: float = road.from.distance_to(road.to)
		var half: float = road.width / 2.0
		var d := rng.randf_range(2.0, 8.0)
		while d < length:
			var at: Vector2 = road.from + dir * d
			var roll := rng.randf()
			if roll < 0.45:
				_decal(l, &"crack", at + side * rng.randf_range(-half + 1.0, half - 1.0), rng.randf() * TAU, Vector2.ONE * rng.randf_range(2.0, 3.5))
			elif roll < 0.7:
				_decal(l, &"patch", at + side * rng.randf_range(-half + 1.2, half - 1.2), dir.angle(), Vector2(rng.randf_range(1.2, 2.4), rng.randf_range(1.5, 3.5)))
			elif roll < 0.82:
				_decal(l, &"oil", at + side * rng.randf_range(-half * 0.5, half * 0.5), rng.randf() * TAU, Vector2.ONE * rng.randf_range(1.4, 2.4))
			if rng.randf() < 0.3:
				# Water stands in the gutter, against either kerb.
				var kerb := half - 0.7 if rng.randf() < 0.5 else -half + 0.7
				_decal(l, &"puddle", at + side * kerb, dir.angle() + PI / 2.0, Vector2(rng.randf_range(1.2, 2.0), rng.randf_range(2.0, 4.0)))
			if rng.randf() < 0.35:
				var walk := (half + GroundBuilder.PAVEMENT_WIDTH / 2.0) * (1.0 if rng.randf() < 0.5 else -1.0)
				_decal(l, &"litter", at + side * walk, rng.randf() * TAU, Vector2.ONE * rng.randf_range(0.9, 1.4))
			d += rng.randf_range(5.0, 11.0)
	for lot: Rect2 in l.parking:
		for i in 2:
			var at := lot.position + Vector2(rng.randf(), rng.randf()) * lot.size
			_decal(l, &"puddle", at, rng.randf() * TAU, Vector2(rng.randf_range(1.5, 3.0), rng.randf_range(2.0, 4.0)))
	# Where people wait, sit or smoke.
	var hangouts: Array[Vector2] = []
	for p: Dictionary in l.props:
		if p.kind in [&"bench", &"kiosk", &"tram_stop"]:
			hangouts.append(p.pos)
	for b: Dictionary in l.buildings:
		if b.kind in [&"shop", &"pub", &"herna"]:
			hangouts.append(Vector2(b.rect.get_center().x, b.rect.end.y + 2.0))
	for b: Dictionary in l.blocks:
		hangouts.append_array(entrance_fronts(b, 2.5))
	for at in hangouts:
		for i in 2:
			_decal(l, &"litter", at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.5, 2.5), rng.randf() * TAU, Vector2.ONE * rng.randf_range(0.8, 1.3))
	for shortcut: Array in [
		[Vector2(206, 170), Vector2(249, 156), 1.6],
		[Vector2(345.5, 285), Vector2(372.5, 285), 1.1],
		[Vector2(305, 75.5), Vector2(292, 94), 1.0],
		[Vector2(150, 298.5), Vector2(150, 287), 1.2],
		[Vector2(193, 286), Vector2(200, 372.5), 1.5],
	]:
		var from: Vector2 = shortcut[0]
		var to: Vector2 = shortcut[1]
		var along := to - from
		# The worn strip runs along its local Z, so turn Z onto the shortcut.
		_decal(l, &"dirt", (from + to) / 2.0, atan2(along.x, along.y), Vector2(shortcut[2], along.length()))


## Ground points `out` metres in front of each of block `b`'s entrance doors,
## matching where BuildingBuilder puts the doors.
static func entrance_fronts(b: Dictionary, out: float) -> Array[Vector2]:
	var rect: Rect2 = b.rect
	var along_x := rect.size.x >= rect.size.y
	var length := rect.size.x if along_x else rect.size.y
	var centre := rect.get_center()
	var fronts: Array[Vector2] = []
	for i: int in b.entrances:
		var offset: float = -length / 2.0 + length * (i + 0.5) / b.entrances
		if along_x:
			fronts.append(centre + Vector2(offset, rect.size.y / 2.0 + out))
		else:
			fronts.append(centre + Vector2(rect.size.x / 2.0 + out, offset))
	return fronts


static func _decal(l: EstateLayout, kind: StringName, pos: Vector2, rot: float, size: Vector2) -> void:
	l.decals.append({kind = kind, pos = pos, rot = rot, size = size, seed = l.decals.size()})
