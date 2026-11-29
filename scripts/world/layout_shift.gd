class_name LayoutShift
extends RefCounted
## Moves everything in a layout by an offset, so a town built in its own coordinates can be
## placed in the region.

## Every EstateLayout field this knows how to move; a test fails when the engine adds one, so
## a new field is never silently left behind.
const MOVED := [&"blocks", &"buildings", &"roads", &"paths", &"parking", &"props", &"parked",
	&"pickups", &"decals", &"tram_track", &"rails", &"areas", &"places", &"spawn", &"chimney",
	&"forests", &"fields", &"hedges"]
## Fields with nothing positional in them, and `terrain`, which is built for the whole region
## after its towns are placed, so a town is moved before it has any.
const UNMOVED := [&"size", &"terrain"]


## Moves every position in `l` by `by`; `l.size` is left to the caller. Refuses a layout with
## terrain, whose ridges, pads and cuts are baked in place.
static func move_by(l: EstateLayout, by: Vector2) -> void:
	if l.terrain != null:
		push_error("LayoutShift.move_by: the layout already has terrain, baked where it is; place the towns first, then build the terrain")
		return
	var by3 := Vector3(by.x, 0, by.y)
	for list: Array in [l.blocks, l.buildings, l.areas, l.forests, l.fields]:
		for e: Dictionary in list:
			e.rect = Rect2(e.rect.position + by, e.rect.size)
	for list: Array in [l.roads, l.paths, l.rails]:
		for e: Dictionary in list:
			e.from += by
			e.to += by
	for i in l.parking.size():
		l.parking[i] = Rect2(l.parking[i].position + by, l.parking[i].size)
	for list: Array in [l.props, l.parked, l.pickups, l.decals]:
		for e: Dictionary in list:
			e.pos += by
	for h: Dictionary in l.hedges:
		var pts := PackedVector2Array()
		for p: Vector2 in h.points:
			pts.append(p + by)
		h.points = pts
	if not l.tram_track.is_empty():
		l.tram_track = {from = l.tram_track.from + by, to = l.tram_track.to + by}
	for key: StringName in l.places:
		l.places[key].pos += by3
	l.spawn += by3
	l.chimney += by
