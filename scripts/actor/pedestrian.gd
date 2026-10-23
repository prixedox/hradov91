class_name Pedestrian
extends CharacterBody3D
## A townsperson walking the WalkGraph. Waits for people and cars in the way,
## turns back if they stay, falls over when a car hits them, and can be made to flee.

const WALK_SPEED := 1.4
const ARRIVE_RADIUS := 0.6
const PROBE_DISTANCE := 1.2
## A car moving faster than this knocks a pedestrian over.
const KNOCK_SPEED := 4.0
const DOWN_TIME := 3.0
const HIT_RADIUS := 0.55
const TURN_RATE := 8.0

var brain: PedBrain
var health := Health.new()

var _body: BodyMesh
var _down_s := 0.0
var _hit_probe: PhysicsShapeQueryParameters3D


static func spawn(graph: WalkGraph, node: int, seed: int) -> Pedestrian:
	var p := Pedestrian.new()
	p.brain = PedBrain.new(graph, node, seed)
	p._body = BodyMesh.build(seed)
	p.add_child(p._body)
	var at := graph.points[node]
	p.position = Vector3(at.x, GroundBuilder.KERB_HEIGHT + 0.05, at.y)
	return p


func _init() -> void:
	name = "Pedestrian"
	_stand_up()
	floor_snap_length = 0.3
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = Player.HEIGHT
	capsule.radius = Player.RADIUS
	shape.shape = capsule
	shape.position.y = Player.HEIGHT / 2.0
	add_child(shape)
	_hit_probe = PhysicsShapeQueryParameters3D.new()
	var probe := CapsuleShape3D.new()
	probe.height = Player.HEIGHT
	probe.radius = HIT_RADIUS
	_hit_probe.shape = probe
	_hit_probe.collision_mask = Layers.VEHICLES


func take_damage(amount: float, _from: Node3D) -> void:
	health.damage(amount)


func is_down() -> bool:
	return _down_s > 0.0


func flee_from(pos: Vector3) -> void:
	brain.flee_from(Vector2(pos.x, pos.z))


func knock_down() -> void:
	_down_s = DOWN_TIME
	# Lying down, out of everyone's way, so the car that hit them drives on.
	collision_layer = 0
	collision_mask = Layers.WORLD
	_body.rotation.x = -PI / 2.0
	_body.position.y = 0.2
	_body.set_speed(0.0)
	brain.clear()


func _stand_up() -> void:
	collision_layer = Layers.BODIES
	collision_mask = Layers.WORLD | Layers.BODIES | Layers.VEHICLES
	if _body:
		_body.rotation.x = 0.0
		_body.position.y = 0.0


func _physics_process(delta: float) -> void:
	brain.tick(delta)
	if is_down():
		_down_s -= delta
		if _down_s <= 0.0:
			_down_s = 0.0
			_stand_up()
		velocity = FootMotor.step(velocity, Vector3.ZERO, FootMotor.Gait.WALK, is_on_floor(), false, delta)
		move_and_slide()
		return
	if _hit_by_car():
		knock_down()
		return
	var wish := _wish_dir()
	var gait := FootMotor.Gait.RUN if brain.is_fleeing() else FootMotor.Gait.WALK
	# Someone fleeing shoulders past and slides along obstacles instead of waiting.
	if wish != Vector3.ZERO and not brain.is_fleeing() and _blocked(wish):
		brain.blocked(delta)
		wish = Vector3.ZERO
	else:
		brain.clear()
	# FootMotor's slowest gait is a brisk walk; townspeople stroll.
	var scale := 1.0 if brain.is_fleeing() else WALK_SPEED / FootMotor.WALK_SPEED
	velocity = FootMotor.step(velocity, wish * scale, gait, is_on_floor(), false, delta)
	StepUp.apply(self, delta, Player.RADIUS, Player.STEP_HEIGHT)
	move_and_slide()
	var flat := Vector3(velocity.x, 0, velocity.z)
	_body.set_speed(flat.length())
	if flat.length() > 0.2:
		_body.rotation.y = lerp_angle(_body.rotation.y, atan2(-flat.x, -flat.z), 1.0 - exp(-TURN_RATE * delta))


func _wish_dir() -> Vector3:
	var target := brain.graph.points[brain.target]
	var here := Vector2(global_position.x, global_position.z)
	if here.distance_to(target) < ARRIVE_RADIUS:
		brain.arrive()
		target = brain.graph.points[brain.target]
	var to := target - here
	if to.length() < 0.01:
		return Vector3.ZERO
	var d := to.normalized()
	return Vector3(d.x, 0, d.y)


## Someone or some car stands in the way within PROBE_DISTANCE (world clutter is walked around).
func _blocked(wish: Vector3) -> bool:
	var hit := KinematicCollision3D.new()
	if not test_move(global_transform, wish * PROBE_DISTANCE, hit):
		return false
	var other := hit.get_collider()
	return other is CharacterBody3D or other is Car


func _hit_by_car() -> bool:
	_hit_probe.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * Player.HEIGHT / 2.0)
	for hit in get_world_3d().direct_space_state.intersect_shape(_hit_probe, 4):
		var car := hit.collider as Car
		if car and car.linear_velocity.length() > KNOCK_SPEED:
			return true
	return false
