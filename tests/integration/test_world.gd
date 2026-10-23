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
