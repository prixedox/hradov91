extends GutTest
## Hradov's own weapons register, bringing the roster to thirty, each in a number-key group.


func test_thirty_weapons_each_in_one_group() -> void:
	WeaponCatalogue.register_all()
	assert_eq(WeaponSpecs.order().size(), 30)
	for id: StringName in WeaponCatalogue.WEAPONS:
		assert_eq(WeaponSpecs.validate(WeaponSpecs.get_spec(id)), "", String(id))
		assert_eq(WeaponSpecs.group_of(id), WeaponCatalogue.WEAPONS[id].group, "%s sits in its group" % id)


func test_every_rack_item_is_a_known_weapon() -> void:
	WeaponCatalogue.register_all()
	for item: Array in GunDealer.STOCK:
		assert_has(WeaponSpecs.order(), item[0])
		assert_gt(item[1], 0)

