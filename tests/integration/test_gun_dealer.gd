extends GutTest

const MAIN := preload("res://scenes/main.tscn")
const PATH := "user://test_gun_dealer.json"


func after_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


func _boot() -> Node:
	var main := MAIN.instantiate()
	main.save_path = PATH
	add_child_autofree(main)
	await wait_seconds(1.0)
	return main


func _press_use() -> void:
	Input.action_press("use")
	await wait_physics_frames(1)
	Input.action_release("use")
	await wait_physics_frames(2)


func test_the_mats_lie_on_open_ground() -> void:
	var main: Node = await _boot()
	for mat: Vector3 in [GunDealer.AMMO_MAT, GunDealer.VEST_MAT, GunDealer.RACK_MAT]:
		var at: Vector3 = main.gun_dealer.to_global(mat)
		assert_true(main.layout.is_point_free(Vector2(at.x, at.z), 0.8), "mat at %s is clear of buildings and roads" % at)
	assert_has(main.minimap.shops, main.gun_dealer.global_position, "the radar shows where the dealer is")
	assert_has(main.minimap.shops, main.snack_counter.global_position)


func test_e_on_the_ammo_mat_buys_rounds_for_the_gun_in_hand() -> void:
	var main: Node = await _boot()
	main.wallet.money = 1000
	main.arsenal.give(&"pistol", 12)
	main.arsenal.select(&"pistol")
	var before: int = main.arsenal.states[&"pistol"].reserve + main.arsenal.states[&"pistol"].ammo_in_mag
	main.player.teleport(main.gun_dealer.to_global(GunDealer.AMMO_MAT) + Vector3.UP * 0.2)
	await wait_physics_frames(3)
	assert_true(main.gun_dealer.claims_use(), "E buys here")
	await _press_use()
	var after: int = main.arsenal.states[&"pistol"].reserve + main.arsenal.states[&"pistol"].ammo_in_mag
	assert_eq(after - before, 12 * GunDealer.AMMO_MAGS)
	assert_eq(main.wallet.money, 1000 - GunDealer.AMMO_COST)
	assert_null(main.seat.car, "and did not climb into a car")


func test_the_dealer_refuses_what_he_cannot_sell() -> void:
	var main: Node = await _boot()
	main.wallet.money = 1000
	assert_string_contains(main.gun_dealer.buy(&"ammo"), "bouchačku", "no rounds for fists")
	assert_eq(main.wallet.money, 1000)
	main.wallet.money = 100
	assert_string_contains(main.gun_dealer.buy(&"vest"), "stojí", "no credit")
	assert_eq(main.player.health.armour, 0.0)


func test_a_vest_adds_armour_up_to_full() -> void:
	var main: Node = await _boot()
	main.wallet.money = 1000
	assert_eq(main.gun_dealer.buy(&"vest"), "Koupeno: vesta.")
	assert_eq(main.player.health.armour, GunDealer.VEST)
	main.player.health.add_armour(Health.MAX_ARMOUR)
	assert_string_contains(main.gun_dealer.buy(&"vest"), "už máš")
	assert_eq(main.wallet.money, 1000 - GunDealer.VEST_COST, "a full vest is not sold twice")


func test_the_rack_sells_the_next_gun_cheapest_first() -> void:
	var main: Node = await _boot()
	main.wallet.money = 5000
	main.player.teleport(main.gun_dealer.to_global(GunDealer.RACK_MAT) + Vector3.UP * 0.2)
	await wait_physics_frames(3)
	assert_eq(main.gun_dealer.mat_under_player(), &"rack")
	await _press_use()
	var first: Array = GunDealer.STOCK[0]
	assert_has(main.arsenal.owned(), first[0], "bought the cheapest")
	assert_eq(main.wallet.money, 5000 - first[1])
	assert_eq(main.gun_dealer.next_offer(), GunDealer.STOCK[1], "the next one is offered")
	main.wallet.money = 0
	assert_string_contains(main.gun_dealer.buy(&"rack"), "stojí", "no credit")
	for item: Array in GunDealer.STOCK:
		main.arsenal.give(item[0], 0)
	assert_string_contains(main.gun_dealer.buy(&"rack"), "máš všechno")
	var data := SaveGame.capture(main)
	assert_eq(SaveGame.validate(data), "", "a save holding the rack's guns is accepted")
	await wait_physics_frames(1)
