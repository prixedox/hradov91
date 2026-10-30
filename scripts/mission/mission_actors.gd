class_name MissionActors
extends Node
## The people and cars a mission puts into the world: spawns them, turns enemies on the
## player, counts who is still standing, gets allies in and out of the player's car,
## and lets everyone go when the mission ends.

## Below this share of health an enemy gives up and runs: beaten, as far as the story goes.
const BEATEN_SHARE := 0.5
## An ally gets in once the player's car stops this close.
const BOARD_REACH := 8.0
const STOPPED_SPEED := 1.0
## Close enough to talk to someone.
const MEET_REACH := 2.5
## Released story people walk off and are freed this long after, out of the way by then.
const RELEASE_S := 40.0
## A fire set in a mission burns on this long after it ends.
const FIRE_S := 120.0

var _player: Player
var _seat: CarSeat
var _walk: WalkGraph
var _world: Node3D
## id -> Pedestrian for people, id -> Car for cars.
var _people: Dictionary = {}
var _cars: Dictionary = {}
## id -> tag, for people spawned with one.
var _tags: Dictionary = {}
var _beaten: Dictionary = {}
var _aboard: Dictionary = {}
var _set_pieces: Array[Node3D] = []


func setup(ctx: MissionContext) -> void:
	_player = ctx.player
	_seat = ctx.seat
	_walk = ctx.walk
	_world = ctx.world


func person(id: StringName) -> Pedestrian:
	return _people.get(id)


func car(id: StringName) -> Car:
	return _cars.get(id)


## Puts cast member `who` at `at`, facing `facing` radians, standing still.
func spawn_person(id: StringName, who: StringName, at: Vector3, facing: float, tag: StringName) -> Pedestrian:
	var p := Pedestrian.spawn(_walk, _nearest_node(at), Cast.seed_of(who))
	p.name = "Story_" + String(id)
	p.hold = true
	p.tough = true
	p.onlooked = _player
	p.set_meta("who", who)
	_world.add_child(p)
	p.global_position = at + Vector3.UP * 0.05
	p.face(facing)
	_people[id] = p
	if tag != &"":
		_tags[id] = tag
	return p


## Parks a `kind` car painted by `paint` at `at`, turned `yaw` radians.
func spawn_car(id: StringName, kind: StringName, paint: int, at: Vector3, yaw: float) -> void:
	var c := CarBuilder.build(kind, paint)
	var parent := _world.get_node_or_null("Cars")
	(parent if parent else _world).add_child(c)
	c.global_position = at + Vector3.UP * 0.3
	c.rotation.y = yaw
	_cars[id] = c


## Sends everyone tagged `tag` at the player.
func turn_on_player(tag: StringName) -> void:
	for id: StringName in _tagged(tag):
		var p: Pedestrian = _people[id]
		p.hold = false
		p.attack(_player)


## How many tagged `tag` are neither dead nor beaten.
func standing(tag: StringName) -> int:
	var n := 0
	for id: StringName in _tagged(tag):
		if not _beaten.has(id):
			n += 1
	return n


func is_aboard(id: StringName) -> bool:
	return _aboard.has(id)


func _physics_process(_delta: float) -> void:
	for id: StringName in _tags:
		if _beaten.has(id) or not _people.has(id):
			continue
		var p: Pedestrian = _people[id]
		if not is_instance_valid(p) or p.is_dead():
			_beaten[id] = true
		elif p.health.hp <= p.health.max_hp * BEATEN_SHARE:
			_beaten[id] = true
			p.hold = false
			p.flee_from(_player.global_position)
		elif not p.hold and not p.is_fighting() and not p.is_down():
			# A fighter who lost interest comes back while the fight is on.
			p.attack(_player)


## Gets `id` into the player's car once it stops near them; true when they are in.
func try_board(id: StringName) -> bool:
	if _aboard.has(id):
		return true
	var c := _seat.car if _seat else null
	var p: Pedestrian = _people.get(id)
	if c == null or p == null or c.linear_velocity.length() > STOPPED_SPEED:
		return false
	if c.global_position.distance_to(p.global_position) > BOARD_REACH:
		return false
	c.seat(BodyMesh.build(Cast.seed_of(_who(id))), Car.RIGHT)
	_world.remove_child(p)
	_aboard[id] = c
	return true


## Lets `id` out of the car they ride in once it stops; true when they are out.
func try_leave(id: StringName) -> bool:
	if not _aboard.has(id):
		return true
	var c: Car = _aboard[id]
	if is_instance_valid(c) and c.linear_velocity.length() > STOPPED_SPEED:
		return false
	var p: Pedestrian = _people[id]
	_world.add_child(p)
	if is_instance_valid(c):
		c.unseat(Car.RIGHT)
		p.global_position = c.door_point(Car.RIGHT) + Vector3.UP * 0.1
	_aboard.erase(id)
	return true


## Whether story person `id` was spawned and has since died.
func is_killed(id: StringName) -> bool:
	if not _people.has(id):
		return false
	var p: Pedestrian = _people[id]
	return not is_instance_valid(p) or p.is_dead()


## Whether the player, on foot, stands where E would talk to `id`.
func in_meet_reach(id: StringName) -> bool:
	var p: Pedestrian = _people.get(id)
	return p != null and p.is_inside_tree() and not _player.is_driving() and _player.global_position.distance_to(p.global_position) <= MEET_REACH


## True on the tick the player, on foot and within MEET_REACH of `id`, presses E.
func try_meet(id: StringName) -> bool:
	var p: Pedestrian = _people.get(id)
	if p == null or _player.is_driving() or not Input.is_action_just_pressed("use"):
		return false
	return _player.global_position.distance_to(p.global_position) <= MEET_REACH


## Sends car `id` to `to`, with cast member `who` driving when given.
func drive(id: StringName, to: Vector3, who: StringName, lanes: LaneGraph) -> void:
	var c: Car = _cars[id]
	_seat_driver(c, who)
	StoryDriver.drive_to(c, lanes, to)


## Car `id` runs from the player, with cast member `who` driving when given.
func flee(id: StringName, who: StringName, lanes: LaneGraph) -> void:
	var c: Car = _cars[id]
	_seat_driver(c, who)
	StoryDriver.flee(c, lanes, _player)


func _seat_driver(c: Car, who: StringName) -> void:
	if who != &"":
		c.seat(BodyMesh.build(Cast.seed_of(who)), Car.LEFT)


## Whether car `id`'s story driver has reached where it was going.
func has_arrived(id: StringName) -> bool:
	var c: Car = _cars.get(id)
	var d: StoryDriver = c.get_node_or_null("StoryDriver") if c else null
	return d != null and d.has_arrived


## Car `id` is wrecked, or stands still with the player close by.
func is_caught(id: StringName) -> bool:
	var c: Car = _cars.get(id)
	if c == null or not is_instance_valid(c):
		return true
	if c.is_wrecked():
		return true
	var from := _seat.car.global_position if _seat and _seat.car else _player.global_position
	return absf(c.forward_speed()) < 1.0 and c.global_position.distance_to(from) <= MissionStep.CATCH_REACH


## How far car `id` is from the player (or the player's car).
func distance_to_car(id: StringName) -> float:
	var c: Car = _cars.get(id)
	var from := _seat.car.global_position if _seat and _seat.car else _player.global_position
	return c.global_position.distance_to(from) if c and is_instance_valid(c) else INF


## True on the tick the player, on foot within MEET_REACH of `at`, presses E.
func try_interact(at: Vector3) -> bool:
	return not _player.is_driving() and Input.is_action_just_pressed("use") and _player.global_position.distance_to(at) <= MEET_REACH


## Puts down set piece `kind` at `at`, turned `facing`; it goes when the mission ends.
func place_set_piece(kind: StringName, at: Vector3, facing: float) -> void:
	var piece: Node3D
	match kind:
		&"sludge_tank":
			piece = SetPieces.sludge_tank()
	_world.add_child(piece)
	piece.global_position = at
	piece.rotation.y = facing
	_set_pieces.append(piece)


## Sends `id` round `points` in a loop.
func patrol(id: StringName, points: Array) -> void:
	_people[id].beat = PackedVector3Array(points)


## Whether anyone tagged `tag`, still on their feet, has the player in sight.
func any_sees_player(tag: StringName) -> bool:
	for id: StringName in _tagged(tag):
		var p: Pedestrian = _people[id]
		if is_instance_valid(p) and not _beaten.has(id) and p.is_inside_tree() and p.can_see(_player, MissionStep.SIGHT_REACH, MissionStep.SIGHT_HALF_ANGLE):
			return true
	return false


## True once the player, on foot at the ignite step's spot, presses E; the fire starts then.
func try_ignite(step: Dictionary) -> bool:
	if _player.is_driving() or not Input.is_action_just_pressed("use"):
		return false
	if _player.global_position.distance_to(step.at) > MEET_REACH:
		return false
	var fire := Fire.make(step.size)
	_world.add_child(fire)
	fire.global_position = step.fire_at
	get_tree().create_timer(FIRE_S, false, true).timeout.connect(fire.queue_free)
	return true


## The mission is over: people walk off and are freed later; cars stay where they are.
func release() -> void:
	for id: StringName in _aboard.keys():
		try_leave(id)
	for id: StringName in _people:
		var p: Pedestrian = _people[id]
		if not is_instance_valid(p):
			continue
		p.hold = false
		p.onlooked = null
		# Bound to the person, not a lambda: freed early with the scene, the call just drops.
		get_tree().create_timer(RELEASE_S, false, true).timeout.connect(p.queue_free)
	for piece in _set_pieces:
		if is_instance_valid(piece):
			piece.queue_free()
	_set_pieces.clear()
	_people.clear()
	_cars.clear()
	_tags.clear()
	_beaten.clear()
	_aboard.clear()


func _tagged(tag: StringName) -> Array:
	return _tags.keys().filter(func(id: StringName) -> bool: return _tags[id] == tag)


## The cast member `id` was spawned as.
func _who(id: StringName) -> StringName:
	return _people[id].get_meta("who")


func _nearest_node(at: Vector3) -> int:
	var best := 0
	var flat := Vector2(at.x, at.z)
	for i in _walk.points.size():
		if _walk.points[i].distance_to(flat) < _walk.points[best].distance_to(flat):
			best = i
	return best
