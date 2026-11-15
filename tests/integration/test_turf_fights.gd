extends "res://tests/support/story_test.gd"
## Racketeer crews round town: walk into a red beacon, put the crew down, take their takings.


func test_beating_a_crew_pays_and_quiets_the_spot() -> void:
	var main: Node = await _boot()
	var progress: int = main.campaign.progress
	var spot: Vector3 = main.turf_fights.spots[0].at
	assert_has(main.minimap.turf.call(), spot, "the crew is on the radar")
	main.player.global_position = spot + Vector3.UP * 0.2
	await wait_physics_frames(3)
	assert_true(main.missions.is_running(), "walking into the beacon starts the fight")
	assert_eq(main.missions.mission.id, TurfFights.ID)
	assert_does_not_have(main.minimap.turf.call(), spot, "no beacons while it runs")
	var money: int = main.wallet.money
	for k: int in main.turf_fights.spots[0].crew:
		var thug: Pedestrian = main.missions.actors().person(StringName("v%d" % k))
		assert_not_null(thug, "crew member %d stands there" % k)
		thug.take_damage(500.0, main.player)
	await wait_physics_frames(3)
	assert_false(main.missions.is_running(), "the crew is down")
	assert_eq(main.wallet.money, money + main.turf_fights.spots[0].pay, "their takings are Pavel's")
	assert_eq(main.campaign.progress, progress, "fights are not chapters")
	await wait_physics_frames(3)
	assert_false(main.missions.is_running(), "a cleared spot does not start again at once")
	assert_does_not_have(main.minimap.turf.call(), spot, "nor shows on the radar")


func test_every_crew_stands_in_the_open() -> void:
	var main: Node = await _boot()
	var layout: EstateLayout = main.layout
	for i in main.turf_fights.spots.size():
		var fight: Dictionary = main.turf_fights.fight_at(i)
		for step: Dictionary in fight.steps:
			if step.type != &"spawn":
				continue
			for f: Dictionary in layout.footprints():
				assert_false(f.rect.grow(0.5).has_point(Vector2(step.at.x, step.at.z)), "spot %d: %s stands inside %s" % [i, step.id, f.name])
		assert_true(main.missions.start(fight), "spot %d is a well-formed mission" % i)
		main.missions.fail("test")


func test_standing_on_a_spot_when_a_mission_ends_starts_nothing() -> void:
	var main: Node = await _boot()
	var spot: Vector3 = main.turf_fights.spots[0].at
	main.missions.start({id = &"errand", title = "", start = spot, steps = [{type = &"wait", seconds = 0.2}]})
	main.player.global_position = spot + Vector3.UP * 0.2
	await wait_seconds(0.5)
	assert_false(main.missions.is_running(), "the errand ended with Pavel on the crew's spot")
	await wait_physics_frames(5)
	assert_false(main.missions.is_running(), "no fight springs on him for standing there")
