extends GutTest

var _layout: EstateLayout
var _graph: WalkGraph


func before_each() -> void:
	_layout = EstateDruzba.build()
	_layout.parked.clear()
	add_child_autofree(WorldBuilder.build(_layout))
	_graph = WalkGraph.from_layout(_layout)


func _seed(tough: bool) -> int:
	var s := 1
	while Pedestrian.tough_for(s) != tough:
		s += 1
	return s


## A pedestrian on a straight stretch of pavement, and the player 2 m away on it.
func _pair(tough: bool) -> Array:
	var node := 0
	for i in _graph.points.size():
		if _graph.neighbours[i].size() == 2 and _graph.points[i].distance_to(Vector2(20, 20)) > 60:
			node = i
			break
	var ped := Pedestrian.spawn(_graph, node, _seed(tough))
	add_child_autofree(ped)
	var player := Player.new()
	add_child_autofree(player)
	player.set_input_enabled(false)
	var at := _graph.points[node]
	player.global_position = Vector3(at.x + 2.0, 0.15, at.y)
	await wait_physics_frames(10)
	return [ped, player]


func test_shot_pedestrian_flees() -> void:
	var pair := await _pair(false)
	var ped: Pedestrian = pair[0]
	ped.take_damage(25.0, pair[1])
	assert_true(ped.brain.is_fleeing())
	assert_false(ped.is_fighting())


func test_tough_pedestrian_fights_back() -> void:
	var pair := await _pair(true)
	var ped: Pedestrian = pair[0]
	var player: Player = pair[1]
	ped.take_damage(8.0, player)
	assert_true(ped.is_fighting())
	await wait_seconds(3.0)
	assert_lt(player.health.hp, 100.0, "the tough one landed a punch")


func test_tough_gives_up_when_player_drives() -> void:
	var pair := await _pair(true)
	var ped: Pedestrian = pair[0]
	var player: Player = pair[1]
	ped.take_damage(8.0, player)
	await wait_seconds(2.0)
	player.set_driving(true)
	await wait_seconds(1.0)
	assert_false(ped.is_fighting())
	var hp := player.health.hp
	await wait_seconds(3.0)
	assert_eq(player.health.hp, hp, "no more punches once the player is in a car")


func test_tough_gives_up_after_fifteen_seconds_or_twenty_metres() -> void:
	var pair := await _pair(true)
	var ped: Pedestrian = pair[0]
	var player: Player = pair[1]
	ped.take_damage(8.0, player)
	player.global_position += Vector3(0, 0, 25)
	await wait_seconds(1.0)
	assert_false(ped.is_fighting(), "gave up on a player 25 m away")
	player.global_position = ped.global_position + Vector3(1.5, 0, 0)
	player.health.reset()
	ped.take_damage(1.0, player)
	await wait_seconds(Pedestrian.FIGHT_TIME + 1.0)
	assert_false(ped.is_fighting(), "gave up after the time limit")


func test_gunshot_nearby_scatters() -> void:
	var pair := await _pair(false)
	var ped: Pedestrian = pair[0]
	ped.hear_gunshot(ped.global_position + Vector3(5, 0, 0))
	assert_true(ped.brain.is_fleeing())


func test_dead_pedestrian_lies_then_vanishes() -> void:
	var pair := await _pair(false)
	var ped: Pedestrian = pair[0]
	watch_signals(ped)
	ped.take_damage(500.0, pair[1])
	assert_true(ped.is_dead())
	assert_signal_emitted(ped, "died")
	assert_eq(ped.collision_layer, 0, "the body does not block anyone")
	var at := ped.global_position
	await wait_seconds(5.0)
	assert_lt(at.distance_to(ped.global_position), 0.3, "the dead stay put")
	await wait_seconds(Pedestrian.CORPSE_TIME)
	assert_false(is_instance_valid(ped), "removed after a while")
