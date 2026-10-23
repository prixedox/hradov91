extends GutTest

var _layout: EstateLayout
var _graph: WalkGraph


func before_each() -> void:
	_layout = EstateDruzba.build()
	_layout.parked.clear()
	add_child_autofree(WorldBuilder.build(_layout))
	_graph = WalkGraph.from_layout(_layout)


func _world() -> World3D:
	return get_tree().root.get_world_3d()


## A pedestrian standing still at `pos` (no brain ticking), facing nowhere in particular.
func _dummy(pos: Vector3) -> Pedestrian:
	var p := Pedestrian.spawn(_graph, 0, 2)
	add_child_autofree(p)
	p.global_position = pos
	p.set_physics_process(false)
	await wait_physics_frames(2)
	return p


func _attacker(pos: Vector3) -> Player:
	var pl := Player.new()
	add_child_autofree(pl)
	pl.global_position = pos
	await wait_physics_frames(2)
	return pl


func test_melee_hits_target_in_reach() -> void:
	var me := await _attacker(Vector3(250, 0.05, 230))
	var ped := await _dummy(Vector3(250, 0.05, 228.8))
	var hits := Combat.melee_hits(_world(), me.global_position, Vector3.FORWARD, 1.7, [me.get_rid()])
	assert_true(ped in hits)


func test_melee_misses_beyond_reach() -> void:
	var me := await _attacker(Vector3(250, 0.05, 230))
	await _dummy(Vector3(250, 0.05, 227.0))
	assert_eq(Combat.melee_hits(_world(), me.global_position, Vector3.FORWARD, 1.2, [me.get_rid()]).size(), 0)


func test_melee_never_hits_self() -> void:
	var me := await _attacker(Vector3(250, 0.05, 230))
	assert_false(me in Combat.melee_hits(_world(), me.global_position, Vector3.FORWARD, 1.7, [me.get_rid()]))


func test_shot_hits_pedestrian() -> void:
	var ped := await _dummy(Vector3(250, 0.05, 215))
	var shot := Combat.shoot(_world(), Vector3(250, 1.4, 230), Vector3(250, 1.2, 215), [])
	assert_same(shot.hit, ped)


func test_wall_between_muzzle_and_target_blocks() -> void:
	# Block 0 spans x 40..160, z 60..74. Muzzle south of it, target north of it.
	var ped := await _dummy(Vector3(100, 0.05, 50))
	var shot := Combat.shoot(_world(), Vector3(100, 1.4, 80), Vector3(100, 1.2, 50), [])
	assert_ne(shot.hit, ped)
	assert_almost_eq(shot.point.z, 74.0, 0.05, "stopped at the block's south wall")


func test_shot_damages_car() -> void:
	var car := CarBuilder.build(&"hranatka", 1)
	add_child_autofree(car)
	car.global_position = Vector3(250, 0.3, 215)
	await wait_physics_frames(30)
	var shot := Combat.shoot(_world(), Vector3(250, 1.0, 230), Vector3(250, 0.8, 215), [])
	assert_same(shot.hit, car)
	shot.hit.take_damage(25.0, null)
	assert_almost_eq(car.damage.health, 96.0, 0.01)


func test_shot_ignores_shooter() -> void:
	var me := await _attacker(Vector3(250, 0.05, 230))
	var ped := await _dummy(Vector3(250, 0.05, 220))
	var shot := Combat.shoot(_world(), me.global_position + Vector3(0, 1.4, 0), Vector3(250, 1.2, 220), [me.get_rid()])
	assert_same(shot.hit, ped)


func test_damage_entry_points() -> void:
	var ped := await _dummy(Vector3(250, 0.05, 215))
	ped.take_damage(30.0, null)
	assert_almost_eq(ped.health.hp, 70.0, 0.01)
	var me := await _attacker(Vector3(250, 0.05, 230))
	me.take_damage(10.0, null)
	assert_almost_eq(me.health.hp, 90.0, 0.01)
