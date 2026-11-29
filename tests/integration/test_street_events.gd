extends "res://tests/support/story_test.gd"
## Muggings: a thug jumps a passer-by near the player and runs; stop him for the wallet.


## Puts the player 40 m from some townsperson, so a victim is in range.
func _near_someone(main: Node) -> void:
	var p: Pedestrian = main.population.pedestrians[0]
	main.player.global_position = p.global_position + Vector3(40, 0.2, 0)
	await wait_physics_frames(3)


func test_stopping_a_mugger_pays_the_wallet() -> void:
	var main: Node = await _boot()
	await _near_someone(main)
	assert_true(main.street_events.start_mugging(), "someone is near enough to be mugged")
	var m: Pedestrian = main.street_events.mugger
	assert_true(m.is_fighting(), "he goes for his victim")
	await wait_physics_frames(10)
	for p: Pedestrian in main.population.pedestrians:
		assert_lt(p.global_position.y, 1.0, "nobody is lifted onto the mugger's head")
	assert_eq(main.minimap.alerts.call().size(), 1, "he is on the radar")
	await wait_seconds(StreetEvents.ATTACK_S + 0.5)
	assert_false(m.is_fighting(), "then he runs")
	assert_true(m.brain.is_fleeing())
	var money: int = main.wallet.money
	var stars: int = main.wanted.stars
	m.take_damage(50.0, main.player)
	await wait_physics_frames(2)
	assert_gt(main.wallet.money, money, "the wallet is Pavel's")
	assert_null(main.street_events.mugger, "the event is over")
	assert_eq(main.wanted.stars, stars, "stopping a thief is no crime")
	assert_true(m.is_down(), "he goes down")


func test_a_mugger_left_alone_gets_away() -> void:
	var main: Node = await _boot()
	await _near_someone(main)
	assert_true(main.street_events.start_mugging())
	var m: Pedestrian = main.street_events.mugger
	main.player.global_position = m.global_position + Vector3(StreetEvents.ESCAPE_M + 20.0, 0.2, 0)
	await wait_physics_frames(3)
	assert_null(main.street_events.mugger, "out of reach, he is gone")
	assert_eq(main.minimap.alerts.call().size(), 0)


func test_a_patrol_car_chases_a_stolen_car_and_wrecking_it_pays() -> void:
	var main: Node = await _boot()
	assert_true(main.street_events.start_police_chase(), "a lane is clear for the chase")
	var thief: Car = main.street_events.thief_car
	var police: Car = main.street_events.police_car
	assert_true(police.siren, "siren on")
	assert_not_null(thief.get_node_or_null("StoryDriver"), "the thief drives himself")
	assert_not_null(police.get_node_or_null("StoryDriver"), "and the police after him")
	var start := thief.global_position
	await wait_seconds(3.0)
	assert_gt(thief.global_position.distance_to(start), 10.0, "the thief is off")
	assert_gt(police.linear_velocity.length(), 3.0, "the police follow")
	assert_eq(main.minimap.alerts.call().size(), 1, "the stolen car is on the radar")
	var money: int = main.wallet.money
	thief.damage.wreck()
	await wait_physics_frames(2)
	assert_eq(main.wallet.money, money + StreetEvents.CHASE_REWARD, "the police pay a reward")
	assert_false(main.street_events.is_busy(), "the event is over")
	assert_false(police.siren)


func test_a_chase_out_of_sight_is_cleared_away() -> void:
	var main: Node = await _boot()
	assert_true(main.street_events.start_police_chase())
	var thief: Car = main.street_events.thief_car
	main.player.global_position = thief.global_position + Vector3(StreetEvents.CHASE_GONE_M + 30.0, 0.2, 0)
	await wait_physics_frames(3)
	assert_false(is_instance_valid(thief) and not thief.is_queued_for_deletion(), "both cars go")
	assert_false(main.street_events.is_busy())


func test_a_drunk_picks_a_fight_and_putting_him_down_is_thanked() -> void:
	var main: Node = await _boot()
	await _near_someone(main)
	assert_true(main.street_events.start_brawl(), "someone is near enough to be picked on")
	var drunk: Pedestrian = main.street_events.drunk
	var victim: Pedestrian = main.street_events.brawler
	await wait_seconds(1.0)
	assert_true(drunk.is_fighting(), "the drunk swings")
	assert_lt(absf(victim.global_position.y - drunk.global_position.y), 0.5, "both on their feet, neither on the other's head")
	assert_true(victim.is_fighting(), "and the other gives as good as he gets")
	assert_eq(main.minimap.alerts.call().size(), 1, "the brawl is on the radar")
	var money: int = main.wallet.money
	main.arsenal.fired.emit(&"fists", {hit = drunk})
	drunk.take_damage(50.0, main.player)
	await wait_physics_frames(2)
	assert_eq(main.wallet.money, money + StreetEvents.THANKS, "thanks from the one he went for")
	assert_false(main.street_events.is_busy(), "the brawl is over")
	assert_false(victim.is_fighting())


func test_a_brawl_left_alone_ends_by_itself_and_the_watchers_move_on() -> void:
	var main: Node = await _boot()
	await _near_someone(main)
	assert_true(main.street_events.start_brawl())
	var onlookers: Array = main.population.pedestrians.filter(func(p: Pedestrian) -> bool: return p.hold and p.onlooked == main.street_events.drunk)
	var money: int = main.wallet.money
	await wait_seconds(StreetEvents.BRAWL_S + 1.0)
	assert_false(main.street_events.is_busy(), "over within its time")
	assert_eq(main.wallet.money, money, "no thanks for watching")
	for p: Pedestrian in onlookers:
		assert_false(p.hold, "watchers walk on")


func test_every_event_can_come_up() -> void:
	var main: Node = await _boot()
	var names: Array = main.street_events.events().map(func(c: Callable) -> StringName: return c.get_method())
	assert_eq(names, [&"start_mugging", &"start_police_chase", &"start_brawl", &"start_breakdown"])


func test_mending_a_broken_down_car_is_paid_and_it_drives_off() -> void:
	var main: Node = await _boot()
	assert_true(main.street_events.start_breakdown(), "an open stretch of road nearby")
	var car: Car = main.street_events.broken_car
	var driver: Pedestrian = main.street_events.stranded
	assert_true(car.smoke.emitting, "smoke from the bonnet")
	assert_true(driver.hold, "the driver waits by it")
	var across := (driver.global_position - car.global_position).dot(car.global_basis.x)
	assert_gt(across, 2.0, "out at the kerb side, clear of the lane, so traffic can pass")
	assert_eq(main.minimap.alerts.call().size(), 1, "on the radar")
	var money: int = main.wallet.money
	main.player.global_position = main.street_events.bonnet_point() + Vector3.UP * 0.2
	await wait_seconds(StreetEvents.FIX_S + 0.5)
	assert_eq(main.wallet.money, money + StreetEvents.FIX_PAY, "paid for the fix")
	assert_false(main.street_events.is_busy())
	assert_false(car.smoke.emitting, "mended")
	assert_not_null(car.get_node_or_null("StoryDriver"), "and off it goes")


func test_taking_the_broken_down_car_is_theft() -> void:
	var main: Node = await _boot()
	assert_true(main.street_events.start_breakdown())
	var car: Car = main.street_events.broken_car
	var driver: Pedestrian = main.street_events.stranded
	main.player.global_position = car.door_point(Car.LEFT)
	main.seat.use()
	await wait_physics_frames(5)
	assert_eq(main.seat.car, car, "in the car")
	assert_true(main.witnesses.is_calling(driver), "the driver saw it")
	await wait_seconds(Witnesses.WITNESS_S + 0.5)
	assert_eq(main.wanted.stars, Wanted.STARS[Wanted.Crime.CARJACK], "and called it in")
	assert_false(main.street_events.is_busy())


func test_the_drunk_comes_from_a_side_nobody_stands_on() -> void:
	var main: Node = await _boot()
	var walk: WalkGraph = main.walk_graph
	var ev: StreetEvents = main.street_events
	var pool: Array = main.population.pedestrians
	var victim: Pedestrian = pool[0]
	var node := walk.nearest(Vector2(victim.global_position.x, victim.global_position.z))
	var here := Vector2(victim.global_position.x, victim.global_position.z)
	var ways: PackedInt32Array = walk.neighbours[node]
	assert_gt(ways.size(), 1, "a pavement node with two ways along it")
	# Someone stands a metre and a half along the first way.
	var first := here + (walk.points[ways[0]] - here).normalized() * 1.5
	var blocker: Pedestrian = pool[1]
	blocker.global_position = Vector3(first.x, victim.global_position.y, first.y)
	var at := ev._clear_approach(victim, node)
	assert_true(at.is_finite(), "another way is free")
	assert_gt(at.distance_to(first), StreetEvents.BRAWL_GAP, "the drunk comes from the other side")
	# Block every way: no brawl starts there.
	for i in ways.size():
		var p: Pedestrian = pool[2 + i]
		var on := here + (walk.points[ways[i]] - here).normalized() * 1.5
		p.global_position = Vector3(on.x, victim.global_position.y, on.y)
	assert_false(ev._clear_approach(victim, node).is_finite(), "every way taken: nowhere to come from")
