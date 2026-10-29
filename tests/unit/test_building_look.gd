extends GutTest

const BLOCK := {rect = Rect2(40, 60, 120, 14), floors = 12, entrances = 4, seed = 1}
const TOWER := {rect = Rect2(180, 260, 24, 24), floors = 13, entrances = 1, seed = 5}


func _block(spec: Dictionary) -> StaticBody3D:
	var block := BuildingBuilder.block(spec)
	autofree(block)
	return block


func test_balconies_hang_off_the_facades_above_the_ground_floor() -> void:
	for spec: Dictionary in [BLOCK, TOWER]:
		var block := _block(spec)
		var balconies: MeshInstance3D = block.get_node("Balconies")
		var aabb := balconies.get_aabb()
		var body := (block.get_node("Body") as MeshInstance3D).get_aabb()
		assert_gte(aabb.position.y, BuildingBuilder.FLOOR_HEIGHT - 0.01, "none on the ground floor")
		assert_lt(aabb.end.y, body.end.y, "none above the roof")
		var along_x: bool = spec.rect.size.x >= spec.rect.size.y
		var depth := aabb.size.z - body.size.z if along_x else aabb.size.x - body.size.x
		assert_almost_eq(depth, 2.0 * BuildingBuilder.BALCONY_DEPTH, 0.01, "both facades carry balconies")


func test_balcony_columns_line_up_with_the_window_bays() -> void:
	var block := _block(BLOCK)
	var faces := (block.get_node("Balconies") as MeshInstance3D).mesh.get_faces()
	var front := 7.0 + BuildingBuilder.BALCONY_DEPTH
	for v: Vector3 in faces:
		if absf(v.z - front) < 0.01:
			# Bays start at the facade's left edge, as the facade texture does.
			var bay := fposmod(v.x + 60.0, BuildingBuilder.BAY_WIDTH)
			assert_true(bay < 0.25 or bay > BuildingBuilder.BAY_WIDTH - 0.25 or absf(bay - BuildingBuilder.BAY_WIDTH / 2.0) > 1.3, "balcony edge at x %.2f sits between the window and the bay edge" % v.x)
			return
	fail_test("no balcony front found on the south facade")


func test_roof_has_a_parapet_not_a_lid() -> void:
	var block := _block(BLOCK)
	var roof := (block.get_node("Roof") as MeshInstance3D).get_aabb()
	var height: float = BLOCK.floors * BuildingBuilder.FLOOR_HEIGHT
	assert_almost_eq(roof.position.y, height, 0.01)
	assert_gt(roof.size.y, 0.6, "parapet stands up round the roof")
	assert_lt((block.get_node("Roof") as MeshInstance3D).mesh.get_faces().size() / 3, 60, "a ring of four walls")


func test_shops_get_an_awning_and_a_cornice() -> void:
	var shop := BuildingBuilder.building({kind = &"shop", rect = Rect2(100, 100, 20, 12), height = 4.0, seed = 0})
	autofree(shop)
	assert_true(shop.has_node("Awning"))
	assert_true(shop.has_node("Cornice"))
	var awning := (shop.get_node("Awning") as MeshInstance3D)
	assert_gt(awning.position.z + awning.get_aabb().end.z, 6.5, "awning sticks out past the shop front")


func test_garage_doors_are_split_by_pillars() -> void:
	var row := BuildingBuilder.building({kind = &"garage_row", rect = Rect2(60, 30, 72, 7), height = 2.6, seed = 1})
	autofree(row)
	var pillars := (row.get_node("Pillars") as MeshInstance3D).mesh.get_faces().size() / 36
	assert_eq(pillars, 72 / int(BuildingBuilder.GARAGE_WIDTH) + 1, "one post per door seam")


func test_blocks_share_a_few_texture_variants() -> void:
	var a := BuildingBuilder.facade_material(3)
	assert_eq(BuildingBuilder.facade_material(3 + BuildingBuilder.TEXTURE_VARIANTS * 125), a, "a far block reuses a facade instead of painting a new one")
	assert_eq(BuildingBuilder.gable_material(4 + BuildingBuilder.TEXTURE_VARIANTS), BuildingBuilder.gable_material(4))


func test_small_buildings_reuse_textures_across_districts() -> void:
	var before := TexCache.generated_count()
	for district in 3:
		for kind: StringName in [&"shop", &"garage_row", &"boiler_house"]:
			autofree(BuildingBuilder.building({kind = kind, rect = Rect2(100, 100, 20, 12), height = 4.0, seed = 2 + district * BuildingBuilder.TEXTURE_VARIANTS * 1000, chimney = Vector2(110, 106)}))
		if district == 0:
			before = TexCache.generated_count()
	assert_eq(TexCache.generated_count(), before, "later districts paint nothing new")
