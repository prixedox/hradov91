extends GutTest

var _layout: EstateLayout
var _world: Node3D
var _player: Player
var _cam: FollowCamera
var _arsenal: Arsenal


func before_each() -> void:
	_layout = EstateDruzba.build()
	_layout.parked.clear()
	_world = WorldBuilder.build(_layout)
	add_child_autofree(_world)
	_cam = FollowCamera.new()
	add_child_autofree(_cam)
	_player = Player.new()
	_player.camera_yaw_source = _cam.yaw_pivot
	add_child_autofree(_player)
	_player.global_position = Vector3(250, 0.1, 230)
	_cam.follow(_player)
	_arsenal = Arsenal.new()
	_player.add_child(_arsenal)
	_arsenal.setup(_player, _cam)
	await wait_physics_frames(5)


func _pickup(kind: StringName) -> Pickup:
	for p: Pickup in _world.get_node("Pickups").get_children():
		if p.kind == kind:
			return p
	fail_test("no %s pickup" % kind)
	return null


func test_walk_over_pistol_gives_it() -> void:
	var p := _pickup(&"pistol")
	_player.teleport(p.global_position + Vector3(0, 0.1, 0))
	await wait_physics_frames(10)
	assert_true(&"pistol" in _arsenal.owned())
	assert_false(p.is_available())


func test_pickup_taken_once() -> void:
	var p := _pickup(&"bat")
	assert_true(p.take(_player, _arsenal))
	assert_false(p.take(_player, _arsenal), "already gone")


func test_pickup_respawns_after_a_minute() -> void:
	var p := _pickup(&"armour")
	assert_true(p.take(_player, _arsenal))
	assert_eq(_player.health.armour, 50.0)
	await wait_seconds(Pickup.RESPAWN_S + 0.5)
	assert_true(p.is_available())
	assert_true(p.take(_player, _arsenal))
	assert_eq(_player.health.armour, 100.0)


func test_dead_player_takes_nothing() -> void:
	_player.take_damage(500.0, null)
	assert_false(_pickup(&"bat").take(_player, _arsenal))


func test_ammo_needs_the_pistol() -> void:
	var ammo := _pickup(&"ammo")
	assert_false(ammo.take(_player, _arsenal), "no gun to load")
	_arsenal.give(&"pistol", 12)
	assert_true(ammo.take(_player, _arsenal))
	assert_eq(_arsenal.states[&"pistol"].reserve, 24)


func test_hud_shows_state() -> void:
	var hud := Hud.new()
	add_child_autofree(hud)
	var wallet := Wallet.new()
	hud.setup(_player, _arsenal, wallet)
	_arsenal.give(&"pistol", 24)
	_arsenal.select(&"pistol")
	await wait_physics_frames(2)
	var text := hud.status_text()
	assert_string_contains(text, "100")
	assert_string_contains(text, "Pistole P91")
	assert_string_contains(text, "12/12")
	assert_string_contains(text, "500 Kčs")
