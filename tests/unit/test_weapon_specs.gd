extends GutTest


func test_all_weapons_validate() -> void:
	for id: StringName in WeaponSpecs.ORDER:
		assert_eq(WeaponSpecs.validate(WeaponSpecs.get_spec(id)), "", "weapon %s" % id)


func test_unknown_weapon_errors() -> void:
	assert_eq(WeaponSpecs.get_spec(&"bazooka"), {})
	assert_push_error("unknown weapon 'bazooka'")


func test_validate_catches_missing_magazine() -> void:
	var spec := WeaponSpecs.get_spec(&"pistol")
	spec.erase("mag")
	assert_string_contains(WeaponSpecs.validate(spec), "mag")


func test_wallet_pay_and_penalise() -> void:
	var w := Wallet.new()
	assert_eq(w.money, 500)
	assert_true(w.pay(200))
	assert_eq(w.money, 300)
	assert_false(w.pay(400))
	assert_eq(w.money, 300)
	w.penalise(1000)
	assert_eq(w.money, 0)
	w.earn(50)
	assert_eq(w.money, 50)
