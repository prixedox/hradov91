extends "res://tests/support/story_test.gd"
## Privatisation: buy a business on its gold mat, collect its takings every morning.


func _press_use() -> void:
	Input.action_press("use")
	await wait_physics_frames(1)
	Input.action_release("use")
	await wait_physics_frames(2)


func test_buying_a_business_pays_each_morning_and_is_saved() -> void:
	var main: Node = await _boot()
	var biz: Businesses = main.businesses
	assert_eq(biz.offers.size(), 3, "the herna, the pub and the kiosk are for sale")
	var o: Dictionary = biz.offers[0]
	assert_has(main.minimap.for_sale.call(), o.at, "on the radar while for sale")
	main.wallet.money = o.price - 1
	main.player.global_position = o.at + Vector3.UP * 0.2
	await wait_physics_frames(3)
	assert_true(main.seat.e_claimed.call(), "E means buy, not get in a car")
	await _press_use()
	assert_eq(biz.owned.size(), 0, "too poor to buy")
	main.wallet.money = o.price + 100
	await _press_use()
	assert_eq(biz.owned, [o.id] as Array[StringName], "bought")
	assert_eq(main.wallet.money, 100)
	assert_does_not_have(main.minimap.for_sale.call(), o.at, "off the radar once bought")
	main.clock.minutes = Businesses.OPENING - 1.0
	await wait_seconds(3.0)
	assert_eq(main.wallet.money, 100 + o.income, "the morning takings come in at six")
	var data := SaveGame.capture(main)
	assert_eq(SaveGame.validate(data), "")
	biz.owned.clear()
	SaveGame.apply(data, main)
	assert_eq(biz.owned, [o.id] as Array[StringName], "ownership survives a save")


func test_every_mat_lies_on_open_ground() -> void:
	var main: Node = await _boot()
	for o: Dictionary in main.businesses.offers:
		for f: Dictionary in main.layout.footprints():
			assert_false(f.rect.grow(0.7).has_point(Vector2(o.at.x, o.at.z)), "%s's mat is inside %s" % [o.name, f.name])
