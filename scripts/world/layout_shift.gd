class_name LayoutShift
extends RefCounted
## Moves everything in a layout by an offset, so a town built in its own coordinates can be
## placed in the region.

## Every EstateLayout field this knows how to move; a test fails when the engine adds one, so
## a new field is never silently left behind.
const MOVED := [&"blocks", &"buildings", &"roads", &"paths", &"parking", &"props", &"parked",
	&"pickups", &"decals", &"tram_track", &"rails", &"areas", &"places", &"spawn", &"chimney"]
## Fields with nothing positional in them.
const UNMOVED := [&"size"]


## Moves every position in `l` by `by`; `l.size` is left to the caller.
static func move_by(l: EstateLayout, by: Vector2) -> void:
	var by3 := Vector3(by.x, 0, by.y)
	for list: Array in [l.blocks, l.buildings, l.areas]:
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
	if not l.tram_track.is_empty():
		l.tram_track = {from = l.tram_track.from + by, to = l.tram_track.to + by}
	for key: StringName in l.places:
		l.places[key].pos += by3
	l.spawn += by3
	l.chimney += by
