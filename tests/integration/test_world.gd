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
