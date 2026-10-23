class_name GroundBuilder
extends RefCounted
## Grass, roads with raised pavements, footpaths, parking and the tram bed.

const KERB_HEIGHT := 0.12
const PAVEMENT_WIDTH := 2.5
const SLAB_DEPTH := 0.1
## Visual-only surfaces sit a hair above the grass to avoid z-fighting.
const ROAD_TOP := 0.01
const PATH_TOP := 0.02
const TRAM_BED := Vector2(3.0, 0.15)
const RAIL_GAUGE := 1.435


static func build(layout: EstateLayout) -> Node3D:
	var ground := Node3D.new()
	ground.name = "Ground"
	var whole := Rect2(Vector2.ZERO, layout.size)
	_slab(ground, "Grass", whole, 0.0, 1.0, TexCache.material(&"grass", 0), Vector2(0.25, 0.25), true)
	var asphalt := TexCache.material(&"asphalt", 0)
	var pavement := TexCache.material(&"pavement", 0)
	for i in layout.roads.size():
		_slab(ground, "Road%d" % i, EstateLayout.segment_rect(layout.roads[i]), ROAD_TOP, SLAB_DEPTH, asphalt, Vector2(0.25, 0.25), false)
		var pieces := pavement_rects(layout, i)
		for j in pieces.size():
			_slab(ground, "Pavement%d_%d" % [i, j], pieces[j], KERB_HEIGHT, SLAB_DEPTH, pavement, Vector2(0.5, 0.5), true)
	for i in layout.paths.size():
		_slab(ground, "Path%d" % i, EstateLayout.segment_rect(layout.paths[i]), PATH_TOP, SLAB_DEPTH, pavement, Vector2(0.5, 0.5), false)
	for i in layout.parking.size():
		_slab(ground, "Parking%d" % i, layout.parking[i], ROAD_TOP, SLAB_DEPTH, asphalt, Vector2(0.25, 0.25), false)
	if not layout.tram_track.is_empty():
		_tram(ground, layout.tram_track)
	return ground


## The pavement strips on both sides of road `i`, cut where other roads cross them.
## Strips along Z also stop short of crossing roads' pavements so corners never overlap.
static func pavement_rects(layout: EstateLayout, i: int) -> Array[Rect2]:
	var road: Dictionary = layout.roads[i]
	var along_x: bool = absf(road.to.x - road.from.x) >= absf(road.to.y - road.from.y)
	var core := EstateLayout.segment_rect(road)
	var strips: Array[Rect2] = []
	if along_x:
		strips.append(Rect2(core.position.x, core.position.y - PAVEMENT_WIDTH, core.size.x, PAVEMENT_WIDTH))
		strips.append(Rect2(core.position.x, core.end.y, core.size.x, PAVEMENT_WIDTH))
	else:
		strips.append(Rect2(core.position.x - PAVEMENT_WIDTH, core.position.y, PAVEMENT_WIDTH, core.size.y))
		strips.append(Rect2(core.end.x, core.position.y, PAVEMENT_WIDTH, core.size.y))
	var out: Array[Rect2] = []
	for strip in strips:
		var pieces: Array[Rect2] = [strip]
		for k in layout.roads.size():
			if k == i:
				continue
			var cut := EstateLayout.segment_rect(layout.roads[k], 0.0 if along_x else PAVEMENT_WIDTH)
			var next: Array[Rect2] = []
			for p in pieces:
				next.append_array(_subtract_along(p, cut, along_x))
			pieces = next
		out.append_array(pieces)
	return out


## `r` minus `cut`, splitting only along the strip's long axis.
static func _subtract_along(r: Rect2, cut: Rect2, along_x: bool) -> Array[Rect2]:
	if not r.intersects(cut):
		return [r]
	var out: Array[Rect2] = []
	if along_x:
		if cut.position.x > r.position.x:
			out.append(Rect2(r.position.x, r.position.y, cut.position.x - r.position.x, r.size.y))
		if cut.end.x < r.end.x:
			out.append(Rect2(cut.end.x, r.position.y, r.end.x - cut.end.x, r.size.y))
	else:
		if cut.position.y > r.position.y:
			out.append(Rect2(r.position.x, r.position.y, r.size.x, cut.position.y - r.position.y))
		if cut.end.y < r.end.y:
			out.append(Rect2(r.position.x, cut.end.y, r.size.x, r.end.y - cut.end.y))
	return out.filter(func(p: Rect2) -> bool: return p.size.x > 0.05 and p.size.y > 0.05)


## A flat slab whose top face is at `top`; colliding slabs are solid down to their base.
static func _slab(parent: Node3D, name: String, rect: Rect2, top: float, depth: float, mat: Material, uvpm: Vector2, collide: bool) -> void:
	var size := Vector3(rect.size.x, depth, rect.size.y)
	var centre := rect.get_center()
	var pos := Vector3(centre.x, top - depth, centre.y)
	if not collide:
		MeshKit.add_box(parent, name, size, pos, mat, uvpm)
		return
	var body := StaticBody3D.new()
	body.name = name
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.position = pos
	parent.add_child(body)
	MeshKit.add_box(body, "Mesh", size, Vector3.ZERO, mat, uvpm)
	MeshKit.add_box_shape(body, size, Vector3.ZERO)


static func _tram(parent: Node3D, track: Dictionary) -> void:
	var rect := EstateLayout.segment_rect({from = track.from, to = track.to, width = TRAM_BED.x})
	_slab(parent, "TramBed", rect, TRAM_BED.y, TRAM_BED.y + 0.05, TexCache.material(&"concrete", 3), Vector2(0.5, 0.5), true)
	var steel := MeshKit.flat(Color("5a5550"))
	for side: float in [-1.0, 1.0]:
		var rail := Rect2(rect.position.x, rect.get_center().y + side * RAIL_GAUGE / 2.0 - 0.04, rect.size.x, 0.08)
		var c := rail.get_center()
		MeshKit.add_box(parent, "Rail%d" % (0 if side < 0 else 1), Vector3(rail.size.x, 0.1, rail.size.y), Vector3(c.x, TRAM_BED.y, c.y), steel)
