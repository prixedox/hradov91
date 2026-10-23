class_name Population
extends Node3D
## The estate's townspeople and ambient traffic. Pedestrians live under this node;
## traffic cars go into the world's Cars node so the player can carjack them.

const PEDESTRIANS := 24
const TRAFFIC := 6
const CLEAR_OF_SPAWN := 25.0
const TRAFFIC_GAP := 30.0

var pedestrians: Array[Pedestrian] = []
var traffic: Array[Car] = []
var junction_locks := JunctionLocks.new()


## `player` keeps stuck traffic from being recycled where it can be seen.
static func spawn(layout: EstateLayout, walk: WalkGraph, lanes: LaneGraph, seed: int, cars: Node3D, player: Node3D) -> Population:
	var pop := Population.new()
	pop.name = "Population"
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var home := Vector2(layout.spawn.x, layout.spawn.z)
	var nodes := range(walk.points.size()).filter(func(i: int) -> bool: return walk.points[i].distance_to(home) >= CLEAR_OF_SPAWN)
	for k in PEDESTRIANS:
		var node: int = nodes[rng.randi() % nodes.size()]
		var p := Pedestrian.spawn(walk, node, rng.randi())
		p.name = "Pedestrian%d" % k
		pop.add_child(p)
		pop.pedestrians.append(p)
		# The dead are removed after a while; stop tracking them when they go.
		p.tree_exiting.connect(pop.pedestrians.erase.bind(p))
	var order := range(lanes.lanes.size())
	for i in order.size():
		var j := rng.randi_range(i, order.size() - 1)
		var t: int = order[i]
		order[i] = order[j]
		order[j] = t
	var placed: Array[Vector2] = []
	for lane: int in order:
		if pop.traffic.size() == TRAFFIC:
			break
		var info: Dictionary = lanes.lanes[lane]
		var pts: PackedVector2Array = info.points
		var at := pts[pts.size() / 2]
		if placed.any(func(q: Vector2) -> bool: return q.distance_to(at) < TRAFFIC_GAP):
			continue
		var kind: StringName = CarSpecs.KINDS[pop.traffic.size() % CarSpecs.KINDS.size()]
		var car := CarBuilder.build(kind, 100 + pop.traffic.size())
		car.name = "Traffic%d" % pop.traffic.size()
		car.position = Vector3(at.x, WorldBuilder.PARKED_DROP, at.y)
		car.rotation.y = atan2(-info.dir.x, -info.dir.y)
		cars.add_child(car)
		TrafficDriver.attach(car, lanes, lane, rng.randi(), pop.junction_locks).keep_clear_of = player
		pop.traffic.append(car)
		placed.append(at)
	return pop


## A loud noise at `at`: everyone within `radius` reacts.
func hear(at: Vector3, radius: float) -> void:
	for p in pedestrians:
		if p.global_position.distance_to(at) <= radius:
			p.hear_gunshot(at)
