extends GutTest

const MAIN := preload("res://scenes/main.tscn")


func test_ten_minute_soak() -> void:
	var main: Node = MAIN.instantiate()
	add_child_autofree(main)
	await wait_seconds(1.0)
	var pop: Population = main.population
	var walk: WalkGraph = main.walk_graph
	var starts: Array[Vector3] = []
	for p in pop.pedestrians:
		starts.append(p.global_position)
	for second in 600:
		await wait_seconds(1.0)
		if second == 60:
			# A burst of gunfire into the air: people scatter, then life goes back to normal.
			main.arsenal.give(&"pistol", 12)
			main.arsenal.select(&"pistol")
			main.camera.pitch = deg_to_rad(30)
			Input.action_press("fire")
			await wait_seconds(4.0)
			Input.action_release("fire")
		for p in pop.pedestrians:
			if p.is_down() or p.brain.is_fleeing():
				continue
			var off := walk.distance_to_edges(Vector2(p.global_position.x, p.global_position.z))
			if off > 1.5:
				fail_test("pedestrian %s is %.1f m off the walk graph at %s, %d s in" % [p.name, off, p.global_position, second])
				return
		for car in pop.traffic:
			var driver: TrafficDriver = car.get_node_or_null("TrafficDriver")
			if driver and driver.standstill_s > 30.0:
				fail_test("traffic %s standing still for %.0f s at %s (%d s in), blocked by %s" % [car.name, driver.standstill_s, car.global_position, second, driver.blocked_by])
				return
	var walked := 0
	for i in pop.pedestrians.size():
		if pop.pedestrians[i].global_position.distance_to(starts[i]) > 30.0:
			walked += 1
	assert_gte(walked, 20, "people get around the estate")
	assert_eq(main.wanted.stars, 0, "the gunfire at 60 s is long forgotten")
	assert_eq(main.police.active_units(), 0)
	var moving := 0
	for car in pop.traffic:
		if car.get_node("TrafficDriver").blocked_by == null:
			moving += 1
	assert_gte(moving, 4, "most traffic is not queuing at the end")
