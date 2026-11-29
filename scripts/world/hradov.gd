class_name Hradov
extends RefCounted
## The city as one layout: sídliště Družba where it always was (x 0 to 400), the old town
## east of it and the industrial zone beyond, joined by an avenue through the middle and
## the tram road along the south. The main line runs along the north edge. South of the
## tram, the city grows (S2.5): sídliště Jih and the garden colony; east of the works, the
## station quarter.

const SIZE := Vector2(2000, 1000)
## The tram line's side of the first city; everything south of it is S2.5's growth.
const TRAM_Z := 400.0
## The avenue carries Družba's east-west service road on through both districts.
const AVENUE_Z := 200.0
const AVENUE_WIDTH := 9.0
const LINK_WIDTH := 8.0
const TRAM_END := 792.0
const MAIN_LINE_Z := 14.0

## Where the city's own (0, 0) lies in the world. The districts are written in city
## coordinates; build() moves them here, and every other city-coordinate position the game
## uses goes through at(), xz() or rect(). Zero until the region places the city.
static var origin := Vector2.ZERO


## A city-coordinate point in world coordinates.
static func at(city: Vector3) -> Vector3:
	return city + Vector3(origin.x, 0, origin.y)


static func xz(city: Vector2) -> Vector2:
	return city + origin


static func rect(city: Rect2) -> Rect2:
	return Rect2(city.position + origin, city.size)


## How busy the streets are at world `xz`, 0 to 1, for the Population pool: the old town
## fullest, the estate a little less, the works quieter, and nearly no one outside town.
static func density(xz: Vector2) -> float:
	var city := xz - origin
	if city.x < 0.0 or city.y < 0.0 or city.x > SIZE.x or city.y > SIZE.y:
		return 0.02
	if city.x > IndustrialZone.EAST:
		return 1.0 if city.y < StationQuarter.SOUTH_Z + 10.0 else 0.02
	if city.y > TRAM_Z:
		if city.x < EstateJih.EAST_X + 10.0:
			return 0.8
		return 0.3 if city.x < Allotments.EAST_X + 10.0 else 0.02
	if city.x < 400.0:
		return 0.8
	if city.x < IndustrialZone.WEST:
		return 1.0
	return 0.45


## The avenue's centre line in world Z.
static func avenue_z() -> float:
	return AVENUE_Z + origin.y


static func build() -> EstateLayout:
	CarCatalogue.register_all()
	var l := EstateDruzba.build()
	l.size = SIZE
	var first_road := l.roads.size()
	# Družba's service road crosses its east ring and carries on as the avenue.
	l.roads.append({from = Vector2(400.0 - EstateDruzba.RING_INSET, AVENUE_Z), to = Vector2(IndustrialZone.EAST, AVENUE_Z), width = AVENUE_WIDTH})
	l.roads.append({from = Vector2(400.0 - EstateDruzba.RING_INSET, OldTown.SOUTH_Z), to = Vector2(IndustrialZone.EAST, OldTown.SOUTH_Z), width = LINK_WIDTH})
	l.roads.append({from = Vector2(OldTown.EAST, IndustrialZone.NORTH_Z), to = Vector2(OldTown.EAST, OldTown.SOUTH_Z), width = LINK_WIDTH})
	LayoutKit.add_lamps(l, range(first_road, l.roads.size()), &"lamp", 30.0)
	l.rails.append({from = Vector2(404.0, MAIN_LINE_Z), to = Vector2(SIZE.x - 4.0, MAIN_LINE_Z)})
	_extend_tram(l)
	OldTown.add(l)
	IndustrialZone.add(l)
	EstateJih.add(l)
	Allotments.add(l)
	StationQuarter.add(l)
	_drop_buried_props(l)
	StuntJumps.add_ramps(l)
	if origin != Vector2.ZERO:
		LayoutShift.move_by(l, origin)
		l.size = SIZE + origin
	return l


## Družba placed a few things just past its ring road, on ground the old town now builds
## on: a road sign, the odd decal. Those that ended up inside a building or on a new road go.
static func _drop_buried_props(l: EstateLayout) -> void:
	var feet := l.footprints()
	l.props = l.props.filter(func(p: Dictionary) -> bool:
		for f: Dictionary in feet:
			if (f.rect as Rect2).has_point(p.pos):
				return false
		for r in l.roads.size():
			if l.road_rect(r).has_point(p.pos):
				return false
		return true)


## Runs Družba's tram on east along the old town's south edge, with its overhead line.
static func _extend_tram(l: EstateLayout) -> void:
	var poles := l.props.filter(func(p: Dictionary) -> bool: return p.kind == &"catenary_pole")
	var last: Dictionary = poles[poles.size() - 1]
	# The estate's last pole carried no span; the line now goes on from it.
	last.seed = 0
	l.tram_track = {from = l.tram_track.from, to = Vector2(TRAM_END, l.tram_track.to.y)}
	var x: float = last.pos.x + PropBuilder.CATENARY_SPACING
	while x + PropBuilder.CATENARY_SPACING <= TRAM_END:
		l.props.append({kind = &"catenary_pole", pos = Vector2(x, last.pos.y), rot = 0.0, seed = 0})
		x += PropBuilder.CATENARY_SPACING
	l.props.append({kind = &"catenary_pole", pos = Vector2(x, last.pos.y), rot = 0.0, seed = 1})
	l.props.append({kind = &"tram_stop", pos = Vector2(600.0, l.tram_track.to.y - 4.0), rot = 0.0, seed = 0})
