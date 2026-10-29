extends GutTest


func _lawn_with_path() -> EstateLayout:
	var l := EstateLayout.new()
	l.size = Vector2(64, 64)
	l.paths = [{from = Vector2(0, 16), to = Vector2(64, 16), width = 2.0}]
	l.props = [{kind = &"tree", pos = Vector2(48, 48), rot = 0.0, seed = 0}]
	return l


func test_tufts_grow_on_lawn_and_mostly_along_edges() -> void:
	var l := _lawn_with_path()
	var hard := GroundDetail.hard_rects(l)
	var near_edge := 0
	var all := 0
	for chunk: Vector2i in GroundDetail.chunks_in(l, Vector2i.ZERO):
		for t in GroundDetail.tuft_transforms(l, chunk):
			var at := Vector2(t.origin.x, t.origin.z)
			all += 1
			for r: Rect2 in hard:
				assert_false(r.has_point(at), "tuft at %s stands on a path" % at)
			assert_eq(t.origin.y, 0.0, "rooted in the lawn")
			var edge := absf(at.y - 16.0) - 1.0
			if edge <= GroundDetail.EDGE_BAND or at.distance_to(Vector2(48, 48)) <= GroundDetail.EDGE_BAND + GroundDetail.RING_RADIUS:
				near_edge += 1
	assert_gt(all, 20)
	assert_gt(float(near_edge) / all, 0.5, "the edges are where the mower misses")


func test_tufts_are_the_same_every_time() -> void:
	var l := _lawn_with_path()
	assert_eq(GroundDetail.tuft_transforms(l, Vector2i(1, 0)), GroundDetail.tuft_transforms(l, Vector2i(1, 0)))
	assert_ne(GroundDetail.tuft_transforms(l, Vector2i(1, 0)), GroundDetail.tuft_transforms(l, Vector2i(0, 1)))


func test_chunks_tile_the_cells_of_the_layout() -> void:
	var l := EstateDruzba.build()
	var seen := {}
	for cell: Vector2i in WorldCells.index(l):
		for chunk: Vector2i in WorldCells.index(l)[cell].detail:
			assert_false(seen.has(chunk), "chunk %s in two cells" % chunk)
			seen[chunk] = true
			assert_eq(WorldCells.cell_of(Vector2(chunk) * GroundDetail.CHUNK), cell)
	var per_side := ceili(l.size.x / GroundDetail.CHUNK)
	assert_eq(seen.size(), per_side * per_side, "every part of the estate has its chunk")


func test_surface_height_follows_the_ground() -> void:
	var l := EstateDruzba.build()
	var road: Dictionary = l.roads[0]
	var on_road: Vector2 = road.from.lerp(road.to, 0.25)
	assert_eq(GroundDetail.surface_height(l, on_road), GroundBuilder.ROAD_TOP)
	var kerb_side := on_road + Vector2(0, road.width / 2.0 + 1.0)
	assert_eq(GroundDetail.surface_height(l, kerb_side), GroundBuilder.KERB_HEIGHT, "pavement")
	assert_eq(GroundDetail.surface_height(l, Vector2(150, 160)), 0.0, "lawn")


func test_decal_lies_flat_and_turned_on_its_surface() -> void:
	var l := EstateDruzba.build()
	var decal := {kind = &"puddle", pos = Vector2(150, 160), rot = PI / 2.0, size = Vector2(2, 4), seed = 0}
	var t := GroundDetail.decal_transform(l, decal)
	assert_almost_eq(t.origin.y, 0.02, 0.001, "just above the lawn")
	assert_almost_eq((t.basis * Vector3(0, 0, 1)).length(), 4.0, 0.001, "length along local Z")
	assert_almost_eq((t.basis * Vector3(0, 0, 1)).normalized().x, 1.0, 0.001, "turned by rot")
	assert_almost_eq((t.basis * Vector3.UP).y, 1.0, 0.001, "still lying flat")


func test_druzba_has_every_decal_kind_and_validates_them() -> void:
	var l := EstateDruzba.build()
	var kinds := {}
	for d: Dictionary in l.decals:
		kinds[d.kind] = true
	for k: StringName in EstateLayout.DECAL_KINDS:
		assert_true(kinds.has(k), "some %s" % k)
	l.decals.append({kind = &"graffiti", pos = Vector2(10, 10), rot = 0.0, size = Vector2.ONE, seed = 0})
	assert_string_contains(l.validate(), "unknown kind 'graffiti'")


func test_chunk_builds_tufts_and_its_decals() -> void:
	var l := EstateDruzba.build()
	var d: Dictionary = l.decals.filter(func(x: Dictionary) -> bool: return x.kind == &"puddle")[0]
	var node := GroundDetail.build(l, GroundDetail.chunk_of(d.pos))
	autofree(node)
	assert_true(node.has_node("Puddle0"))
	var tufts: MultiMeshInstance3D = node.get_node("Tufts")
	assert_eq(tufts.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	assert_eq(tufts.visibility_range_end, GroundDetail.TUFT_RANGE)
	assert_gt(GroundDetail.TUFT_RANGE, Wind.GRASS_FADE.y + GroundDetail.CHUNK * 0.71, "the shader fades tufts before their chunk vanishes")


func test_switching_layouts_never_reuses_another_layouts_lookup() -> void:
	var a := _lawn_with_path()
	var b := EstateDruzba.build()
	var first := GroundDetail.tuft_transforms(a, Vector2i(0, 0))
	var other := GroundDetail.tuft_transforms(b, Vector2i(0, 0))
	assert_ne(first, other, "a road crosses Družba's first chunk, not the plain lawn's")
	assert_eq(GroundDetail.tuft_transforms(a, Vector2i(0, 0)), first)
