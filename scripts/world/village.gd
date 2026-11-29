class_name Village
extends RefCounted
## A Czech village strung along its through road: a square (náves) with the pub and a chapel
## tree, a bus stop, and family houses in fenced plots on both sides. Built from the engine's
## house kinds; it stands on a flat terrain pad.

## Plot size of a detached house, along the street and back from it.
const PLOT := Vector2(13.0, ModernBuilder.MIN_SIZE[&"house"].y)
## Houses start this far from the road's centre line: half the road, its pavement, a strip.
const SET_BACK := 1.0
const SQUARE := Vector2(60.0, 34.0)


## Adds a village centred on `centre`, on an east-west road of `road_width` through it,
## `length` metres long; deterministic for `seed`. Returns the square's rect.
static func add(l: EstateLayout, centre: Vector2, road_width: float, length: float, seed: int) -> Rect2:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var kerb := road_width / 2.0 + GroundBuilder.PAVEMENT_WIDTH + SET_BACK
	var west := centre.x - length / 2.0
	# The square opens north of the road in the middle; houses line the rest of both sides.
	var square := Rect2(centre.x - SQUARE.x / 2.0, centre.y - kerb - SQUARE.y, SQUARE.x, SQUARE.y)
	l.areas.append({rect = square, surface = &"cobble"})
	_houses(l, Vector2(west, centre.y - kerb - PLOT.y), square.position.x - west, Vector2(0, 1), rng)
	_houses(l, Vector2(square.end.x, centre.y - kerb - PLOT.y), west + length - square.end.x, Vector2(0, 1), rng)
	_houses(l, Vector2(west, centre.y + kerb), length, Vector2(0, -1), rng)
	l.buildings.append({kind = &"pub", rect = Rect2(square.position.x + 4.0, square.position.y + 2.0, 16.0, 11.0), height = 4.5, seed = rng.randi()})
	LayoutKit.place(l, &"tree", square.get_center() + Vector2(14, 4), 0.0, 3.0, rng.randi())
	LayoutKit.place(l, &"bench", square.get_center() + Vector2(14, 10), PI, 1.0)
	LayoutKit.place(l, &"bus_stop", Vector2(centre.x + 18.0, centre.y - road_width / 2.0 - 1.4), 0.0, 1.0)
	return square


## Fenced plots in a row from `corner` along +X for `length` metres, facing `front`.
static func _houses(l: EstateLayout, corner: Vector2, length: float, front: Vector2, rng: RandomNumberGenerator) -> void:
	var x := 1.0
	while true:
		var semi := rng.randf() < 0.25
		var width: float = PLOT.x * (1.4 if semi else 1.0)
		if x + width > length - 1.0:
			return
		l.buildings.append({kind = &"semi_house" if semi else &"house", rect = Rect2(corner + Vector2(x, 0), Vector2(width, PLOT.y)),
			front = front, seed = rng.randi()})
		x += width + rng.randf_range(1.0, 6.0)
