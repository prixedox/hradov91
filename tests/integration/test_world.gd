extends GutTest

const BLOCK := {rect = Rect2(40, 60, 120, 14), floors = 12, entrances = 4, seed = 1}


func _ray_down(from: Vector3, mask: int = Layers.WORLD) -> Dictionary:
	var space := get_tree().root.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 200.0, mask)
	return space.intersect_ray(q)


func test_block_dimensions() -> void:
	var block := BuildingBuilder.block(BLOCK)
	add_child_autofree(block)
	var height: float = BLOCK.floors * BuildingBuilder.FLOOR_HEIGHT
	var aabb := (block.get_node("Body") as MeshInstance3D).get_aabb()
	assert_almost_eq(aabb.size.y, height, 0.5)
	assert_almost_eq(aabb.size.x, 120.0, 0.01)
	assert_almost_eq(aabb.size.z, 14.0, 0.01)
	assert_eq(block.position, Vector3(100, 0, 67))


func test_block_collides() -> void:
	var block := BuildingBuilder.block(BLOCK)
	add_child_autofree(block)
	await wait_physics_frames(2)
	var hit := _ray_down(Vector3(100, 60, 67))
	assert_false(hit.is_empty(), "ray should hit the roof")
	if not hit.is_empty():
		assert_almost_eq(hit.position.y, BLOCK.floors * BuildingBuilder.FLOOR_HEIGHT, 0.1)


func test_small_buildings_build() -> void:
	for kind: StringName in [&"shop", &"pub", &"herna", &"garage_row", &"boiler_house"]:
		var spec := {kind = kind, rect = Rect2(100, 100, 20, 12), height = 4.0, seed = 0, chimney = Vector2(110, 106)}
		var b := BuildingBuilder.building(spec)
		add_child_autofree(b)
		assert_true(b is StaticBody3D, "%s is a StaticBody3D" % kind)
		assert_eq(b.collision_layer, Layers.WORLD)


func _overlapping_layout() -> EstateLayout:
	var l := EstateLayout.new()
	l.spawn = Vector3(200, 0, 200)
	l.blocks = [
		{rect = Rect2(50, 50, 40, 12), floors = 8, entrances = 1, seed = 0},
		{rect = Rect2(60, 55, 40, 12), floors = 8, entrances = 1, seed = 0},
	]
	return l


func test_druzba_builds() -> void:
	var world := WorldBuilder.build(EstateDruzba.build())
	assert_not_null(world)
	if world == null:
		return
	add_child_autofree(world)
	for child: String in ["Ground", "Buildings", "Props", "Boundary"]:
		assert_true(world.has_node(child), "world has %s" % child)
	var blocks := world.get_node("Buildings").get_children().filter(func(n: Node) -> bool: return n.name.begins_with("Block"))
	assert_eq(blocks.size(), 5)


func test_invalid_layout_fails_loudly() -> void:
	assert_null(WorldBuilder.build(_overlapping_layout()))
	assert_push_error("overlaps")


func test_ground_under_spawn() -> void:
	var layout := EstateDruzba.build()
	add_child_autofree(WorldBuilder.build(layout))
	await wait_physics_frames(2)
	var hit := _ray_down(layout.spawn + Vector3.UP * 2.0)
	assert_false(hit.is_empty(), "ground under spawn")
	if not hit.is_empty():
		assert_almost_eq(hit.position.y, layout.spawn.y, 0.3)


func test_road_pavement_has_kerb() -> void:
	var layout := EstateDruzba.build()
	add_child_autofree(WorldBuilder.build(layout))
	await wait_physics_frames(2)
	# Ring road north edge runs along z = 20; its pavement starts beyond the half width.
	var road := _ray_down(Vector3(100, 5, 20))
	var pavement := _ray_down(Vector3(100, 5, 20 + EstateDruzba.RING_WIDTH / 2.0 + 1.0))
	assert_almost_eq(road.position.y, 0.0, 0.02)
	assert_almost_eq(pavement.position.y, GroundBuilder.KERB_HEIGHT, 0.02)


func test_boundary_blocks_player() -> void:
	add_child_autofree(WorldBuilder.build(EstateDruzba.build()))
	var body := CharacterBody3D.new()
	body.collision_layer = Layers.BODIES
	body.collision_mask = Layers.WORLD
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.8
	capsule.radius = 0.35
	shape.shape = capsule
	shape.position.y = 0.9
	body.add_child(shape)
	add_child_autofree(body)
	body.position = Vector3(2, 0.2, 200)
	for i in 120:
		body.velocity = Vector3(-7.2, body.velocity.y - 19.6 / 60.0, 0)
		body.move_and_slide()
		await wait_physics_frames(1)
	assert_gte(body.position.x, 0.0)


func _geometry(root: Node) -> Array[Node]:
	return root.find_children("*", "GeometryInstance3D", true, false)


func test_block_detail_hides_beyond_detail_range() -> void:
	var block := BuildingBuilder.block(BLOCK)
	add_child_autofree(block)
	var parts := _geometry(block)
	assert_gt(parts.size(), 3)
	var life := block.get_node("Life")
	for g: GeometryInstance3D in parts:
		# Aerials, washing and the like are small enough to go well before the rest.
		var expected := FacadeLife.RANGE if life.is_ancestor_of(g) else BuildingBuilder.DETAIL_RANGE
		assert_eq(g.visibility_range_end, expected, "%s" % g.name)
		assert_eq(g.visibility_range_fade_mode, GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF)


func test_impostor_matches_block_and_shares_materials() -> void:
	var block := BuildingBuilder.block(BLOCK)
	add_child_autofree(block)
	var imp := BuildingBuilder.impostor(BLOCK)
	add_child_autofree(imp)
	var body := block.get_node("Body") as MeshInstance3D
	assert_true(imp.get_aabb().size.is_equal_approx(body.get_aabb().size))
	assert_eq(imp.position, block.position)
	assert_eq(imp.visibility_range_begin, BuildingBuilder.DETAIL_RANGE)
	assert_eq(imp.visibility_range_end, 0.0, "impostors show all the way out")
	assert_eq(imp.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for s in body.mesh.get_surface_count():
		assert_same(imp.mesh.surface_get_material(s), body.mesh.surface_get_material(s))


func test_prop_ranges_by_kind() -> void:
	var lamp := PropBuilder.build({kind = &"lamp", pos = Vector2.ZERO, rot = 0.0, seed = 0})
	var tree := PropBuilder.build({kind = &"tree", pos = Vector2.ZERO, rot = 0.0, seed = 0})
	autofree(lamp)
	autofree(tree)
	for g: GeometryInstance3D in _geometry(lamp):
		assert_eq(g.visibility_range_end, PropBuilder.SMALL_PROP_RANGE)
	for g: GeometryInstance3D in _geometry(tree):
		assert_eq(g.visibility_range_end, PropBuilder.LARGE_PROP_RANGE)
	assert_eq(PropBuilder.SMALL_PROP_RANGE, 120.0)
	assert_eq(PropBuilder.LARGE_PROP_RANGE, 300.0)


func test_facade_material_cached() -> void:
	NightLights.clear()
	var a := BuildingBuilder.facade_material(4242)
	assert_same(BuildingBuilder.facade_material(4242), a)
	assert_same(BuildingBuilder.gable_material(4242), BuildingBuilder.gable_material(4242))
	assert_eq(NightLights.count(), 1, "a cached facade registers its night glow once")


func _placed(parent: Node) -> Dictionary:
	var out := {}
	for n: Node3D in parent.get_children():
		out[String(n.name)] = n.position
	return out


func test_cells_rebuild_the_whole_world() -> void:
	var layout := EstateDruzba.build()
	var whole := WorldBuilder.build(layout)
	autofree(whole)
	var expected := _placed(whole.get_node("Buildings"))
	expected.merge(_placed(whole.get_node("Props")))
	expected.merge(_placed(whole.get_node("Detail")))
	var index := WorldCells.index(layout)
	var got := {}
	for cell: Vector2i in index:
		var node := WorldBuilder.build_cell(layout, cell, index)
		autofree(node)
		assert_eq(String(node.name), "Cell_%d_%d" % [cell.x, cell.y])
		var placed := _placed(node)
		for k: String in placed:
			assert_false(got.has(k), "%s built in two cells" % k)
		got.merge(placed)
	assert_eq(got, expected)


func test_streamed_world_has_far_layer_and_no_detail() -> void:
	var layout := EstateDruzba.build()
	var world := WorldBuilder.build_streamed(layout)
	autofree(world)
	for child: String in ["Ground", "Far", "Cars", "Pickups", "Boundary", "Cells"]:
		assert_true(world.has_node(child), child)
	assert_eq(world.get_node("Far").get_child_count(), layout.blocks.size())
	assert_true(world.has_node("Far/Impostor0"))
	assert_eq(world.get_node("Cells").get_child_count(), 0)
	assert_false(world.has_node("Buildings"))
	assert_null(WorldBuilder.build_streamed(_overlapping_layout()))
	assert_push_error("overlaps")


func test_reload_does_not_grow_night_lights() -> void:
	var layout := EstateDruzba.build()
	var index := WorldCells.index(layout)
	WorldBuilder.build_cell(layout, Vector2i(0, 0), index).free()
	var lights := NightLights.count()
	var textures := TexCache.generated_count()
	WorldBuilder.build_cell(layout, Vector2i(0, 0), index).free()
	assert_eq(NightLights.count(), lights)
	assert_eq(TexCache.generated_count(), textures)
