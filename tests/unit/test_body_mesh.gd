extends GutTest


func test_every_outfit_and_hair_builds() -> void:
	var outfits := {}
	var hairs := {}
	for seed in 41:
		var body := BodyMesh.build(seed)
		outfits[body.get_meta("outfit")] = true
		hairs[body.get_meta("hair")] = true
		assert_true(body.has_node("Torso"), "seed %d has a torso" % seed)
		assert_true(body.has_node("Head"), "seed %d has a head" % seed)
		body.free()
	for o: StringName in BodyMesh.OUTFITS:
		assert_true(outfits.has(o), "outfit %s appears" % o)
	for h: StringName in BodyMesh.HAIRS:
		assert_true(hairs.has(h), "hair %s appears" % h)


func test_same_seed_same_look() -> void:
	for seed in 10:
		assert_eq(BodyMesh.outfit_for(seed), BodyMesh.outfit_for(seed))
		assert_eq(BodyMesh.hair_for(seed), BodyMesh.hair_for(seed))


func test_coat_has_skirt() -> void:
	var seed := 0
	while BodyMesh.outfit_for(seed) != &"coat":
		seed += 1
	var body := BodyMesh.build(seed)
	assert_true(body.has_node("CoatSkirt"))
	body.free()


func test_bald_has_no_hair() -> void:
	var seed := 0
	while BodyMesh.hair_for(seed) != &"bald":
		seed += 1
	var body := BodyMesh.build(seed)
	assert_false(body.has_node("Hair"))
	body.free()
