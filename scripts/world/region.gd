class_name Region
extends RefCounted
## A first piece of the region round Hradov, for building terrain against (S2.2): the city
## on its flat pad at the origin, one country road east over a wooded ridge to a second,
## raised pad 2 km away, and a river cut along the south. Not the game's world yet: main
## still builds Hradov alone until the city moves into the region (S2.5).

const SIZE := Vector2(3584, 1024)
## The country road leaves the avenue's east end and runs on east at the avenue's Z.
const ROAD_END_X := 3400.0
const ROAD_WIDTH := 7.0
const RIDGE_X := 2000.0
const RIDGE_HEIGHT := 45.0
const RIDGE_WIDTH := 320.0
## The far pad: a plateau with a village on the road.
const FAR_PAD := Rect2(3150, 80, 300, 240)
const FAR_PAD_HEIGHT := 12.0
const PAD_MARGIN := 60.0
const RIVER_Z := 760.0
const SEED := 1991


static func build() -> EstateLayout:
	var l := Hradov.build()
	l.size = SIZE
	l.roads.append({from = Vector2(IndustrialZone.EAST, Hradov.avenue_z()), to = Vector2(ROAD_END_X, Hradov.avenue_z()), width = ROAD_WIDTH, verge = &"grass"})
	Village.add(l, Vector2(FAR_PAD.get_center().x, Hradov.avenue_z()), ROAD_WIDTH, FAR_PAD.size.x - 40.0, SEED)
	var t := TerrainShape.new(SEED)
	# The city's own pad reaches out past its walls, so its edge streets stay level.
	t.add_pad(Rect2(Hradov.origin, Hradov.SIZE).grow(10.0), 0.0, PAD_MARGIN)
	t.add_pad(FAR_PAD, FAR_PAD_HEIGHT, PAD_MARGIN)
	t.add_ridge(PackedVector2Array([Vector2(RIDGE_X - 150.0, 0), Vector2(RIDGE_X + 100.0, SIZE.y)]), RIDGE_HEIGHT, RIDGE_WIDTH)
	t.add_cut(PackedVector2Array([Vector2(0, RIVER_Z), Vector2(1400, RIVER_Z + 60.0), Vector2(SIZE.x, RIVER_Z - 40.0)]), 22.0, 3.0)
	t.grade(l.roads)
	l.terrain = t
	return l
