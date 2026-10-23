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
		{kind = &"pistol", pos = Vector2(294, 335)},
		{kind = &"ammo", pos = Vector2(120, 149)},
		{kind = &"armour", pos = Vector2(262, 140)},
	]
	_add_parked(l)
	_add_lamps(l)
	_add_trees(l)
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
