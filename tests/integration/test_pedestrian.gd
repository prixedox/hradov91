extends GutTest

var _layout: EstateLayout
var _graph: WalkGraph


func before_each() -> void:
	_layout = EstateDruzba.build()
	add_child_autofree(WorldBuilder.build(_layout))
	_graph = WalkGraph.from_layout(_layout)


func _spawn(node: int, seed := 3) -> Pedestrian:
	var p := Pedestrian.spawn(_graph, node, seed)
	add_child_autofree(p)
	await wait_physics_frames(10)
	return p


func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


## A node in the middle of a long straight pavement, away from crossings.
func _straight_node() -> int:
	for i in _graph.points.size():
		if _graph.neighbours[i].size() == 2 and _graph.points[i].distance_to(Vector2(20, 20)) > 60:
			var a := _graph.points[_graph.neighbours[i][0]]
			var b := _graph.points[_graph.neighbours[i][1]]
			if absf((a - _graph.points[i]).normalized().dot((b - _graph.points[i]).normalized()) + 1.0) < 0.01:
				return i
	return 0


func test_walks_along_graph() -> void:
	var p := await _spawn(_straight_node())
	var visited := {}
	var worst := 0.0
	for half_second in 120:
		await wait_seconds(0.5)
		worst = maxf(worst, _graph.distance_to_edges(_flat(p.global_position)))
		visited[p.brain.previous] = true
	assert_lte(worst, 1.5, "stays on the walk graph")
	assert_gte(visited.size(), 4, "keeps walking from node to node")


func test_blocked_pedestrian_turns_back() -> void:
	var p := await _spawn(_straight_node())
	var came_from := p.brain.previous
	var ahead := _graph.points[p.brain.target]
	var wall := CharacterBody3D.new()
	wall.collision_layer = Layers.BODIES
	MeshKit.add_box_shape(wall, Vector3(0.8, 1.8, 0.8), Vector3.ZERO)
	add_child_autofree(wall)
	var dir := (ahead - _flat(p.global_position)).normalized()
	var spot := _flat(p.global_position) + dir * 2.5
	wall.global_position = Vector3(spot.x, 0.12, spot.y)
	var closest := INF
	var turned := false
	for tick in 300:
		await wait_physics_frames(1)
		closest = minf(closest, _flat(p.global_position).distance_to(spot))
		if p.brain.target == came_from:
			turned = true
		for r in _layout.roads.size():
			assert_false(EstateLayout.segment_rect(_layout.roads[r]).has_point(_flat(p.global_position)), "never steps into the road")
	assert_true(turned, "turned back within 5 s")
	assert_gte(closest, 0.5 + 0.4, "never walks into the obstacle")


func test_hit_by_car_falls_and_gets_up() -> void:
	var p := await _spawn(_straight_node())
	var car := CarBuilder.build(&"hranatka", 1)
	add_child_autofree(car)
	# Close enough that the walking pedestrian is still in the car's path on arrival.
	var at := p.global_position
	car.global_position = at + Vector3(0, 0.3, 5)
	await wait_physics_frames(2)
	car.launch(Vector3(0, 0, -8))
	var fell := false
	for tick in 120:
		await wait_physics_frames(1)
		if p.is_down():
			fell = true
			break
	assert_true(fell, "knocked down by a car at 8 m/s")
	await wait_seconds(Pedestrian.DOWN_TIME + 1.5)
	assert_false(p.is_down(), "gets back up")
	var before := p.global_position
	await wait_seconds(1.0)
	assert_gt(before.distance_to(p.global_position), 0.5, "and walks on")


func test_flee_runs_away() -> void:
	var p := await _spawn(_straight_node())
	var threat := p.global_position + Vector3(2, 0, 0)
	var start := p.global_position.distance_to(threat)
	p.flee_from(threat)
	await wait_seconds(2.0)
	assert_gt(p.global_position.distance_to(threat) - start, 6.0)


func test_walks_on_past_a_car_it_brushes() -> void:
	# A stopped car whose bumper touches the pavement edge beside the walker: brushing it is
	# no reason to wait (a car waiting for the walker would otherwise wait for ever).
	var p := await _spawn(_straight_node())
	var ahead := _graph.points[p.brain.target]
	var dir := (ahead - _flat(p.global_position)).normalized()
	var side := Vector2(-dir.y, dir.x)
	var car := CarBuilder.build(&"lidovka", 1)
	add_child_autofree(car)
	var front: Vector2 = _flat(p.global_position) + dir * 1.0 + side * (car.spec.body.z / 2.0 + Player.RADIUS - 0.05)
	car.global_position = Vector3(front.x, 0.3, front.y)
	# Facing the walker's path, nose first.
	car.rotation.y = atan2(side.x, side.y)
	var start := _flat(p.global_position)
	await wait_seconds(3.0)
	assert_gt(_flat(p.global_position).distance_to(start), 2.5, "slides past the bumper and walks on")
