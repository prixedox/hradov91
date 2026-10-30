class_name MissionRunner
extends Node
## Plays one mission at a time: shows the current step's objective and marker, moves on
## when the step is done, and fails the mission if the player dies or is arrested.

## `choices` holds every story choice, including the ones this mission made.
signal completed(id: StringName, choices: Dictionary)
signal failed(id: StringName, why: String)
## The objective line changed ("" when no mission is running).
signal objective_changed(text: String)
## Whole seconds left on the current step's clock, or -1 when it has none.
signal countdown_changed(seconds: int)

var mission: Dictionary = {}
var step_index := -1

var _ctx: MissionContext
var _actors: MissionActors
var _marker: MissionMarker
var _step_s := 0.0
var _protected: Array[StringName] = []
var _watchers: Array[StringName] = []
var _shown_countdown := -1
var _lost_s := 0.0
var _choices: Dictionary = {}


func setup(ctx: MissionContext) -> void:
	_ctx = ctx
	_actors = MissionActors.new()
	_actors.name = "MissionActors"
	add_child(_actors)
	_actors.setup(ctx)
	ctx.player.died.connect(func() -> void: fail("Konvička je mrtvý."))


func is_running() -> bool:
	return not mission.is_empty()


## `m` is {id: StringName, title: String, steps: Array[Dictionary]}; `choices` are the story
## choices made so far, which `when` steps read. Returns false after a push_error when a
## step is malformed, and starts nothing.
func start(m: Dictionary, choices: Dictionary = {}) -> bool:
	for step: Dictionary in m.steps:
		var problem := MissionStep.validate(step)
		if problem == "":
			problem = _ctx.missing_for(step.type)
		if problem == "" and step.type == &"either":
			for option: Array in step.options:
				problem = _ctx.missing_for(option[1].type)
				if problem != "":
					break
		if problem != "":
			push_error("MissionRunner.start: mission '%s': %s" % [m.id, problem])
			return false
	mission = m
	step_index = -1
	_choices = choices.duplicate()
	_advance()
	return true


func current_step() -> Dictionary:
	return mission.steps[step_index] if is_running() else {}


## Ends the running mission as a failure, e.g. arrested or a key character killed.
func fail(why: String) -> void:
	if not is_running():
		return
	var id: StringName = mission.id
	_stop()
	failed.emit(id, why)


func _physics_process(delta: float) -> void:
	if not is_running():
		return
	_step_s += delta
	for id: StringName in _protected:
		var p := _actors.person(id)
		if p == null or not is_instance_valid(p) or p.is_dead():
			fail("%s je po smrti." % Cast.speaker_name(p.get_meta("who") if is_instance_valid(p) else id))
			return
	for tag: StringName in _watchers:
		if _actors.any_sees_player(tag):
			fail("Viděli tě.")
			return
	var step := current_step()
	if step.type == &"either":
		var value: Variant = MissionStep.chosen(step, _state())
		if value != null:
			_choices[step.key] = value
			_advance()
			return
	elif MissionStep.is_done(step, _state()):
		if step.has("record"):
			_choices[step.record[0]] = step.record[1]
		_advance()
		return
	if current_step().type == &"follow":
		var far: float = current_step().get("far", MissionStep.FOLLOW_FAR)
		_lost_s = _lost_s + delta if _actors.distance_to_car(current_step().id) > far else 0.0
		if _lost_s >= MissionStep.FOLLOW_LOST_S:
			fail("Ztratil jsi ho z očí.")
			return
	var left := MissionStep.time_left(current_step(), _step_s)
	_show_countdown(ceili(left) if left >= 0.0 else -1)
	if left == 0.0:
		if step.has("lapse"):
			_choices[step.lapse[0]] = step.lapse[1]
			_advance()
		else:
			fail("Nestihl jsi to včas.")


func _state() -> Dictionary:
	var car := _ctx.seat.car if _ctx.seat else null
	return {
		pos = car.global_position if car else _ctx.player.global_position,
		car_kind = car.kind if car else &"",
		stars = _ctx.wanted.stars if _ctx.wanted else 0,
		step_s = _step_s,
		talking = _ctx.cutscene != null and _ctx.cutscene.is_playing(),
		standing = _actors.standing,
		boarded = _actors.try_board,
		left = _actors.try_leave,
		met = _actors.try_meet,
		arrived = _actors.has_arrived,
		caught = _actors.is_caught,
		lit = _actors.try_ignite,
		used = _actors.try_interact,
		dead = _actors.is_killed,
	}


## The story characters and cars of the running mission.
func actors() -> MissionActors:
	return _actors


func _advance() -> void:
	step_index += 1
	_step_s = 0.0
	_lost_s = 0.0
	while step_index < mission.steps.size() and not _plays(mission.steps[step_index]):
		step_index += 1
	if step_index >= mission.steps.size():
		var id: StringName = mission.id
		var choices := _choices
		_stop()
		completed.emit(id, choices)
		return
	var step := current_step()
	objective_changed.emit(step.get("text", ""))
	_place_marker(MissionStep.marker_at(step))
	match StringName(step.type):
		&"talk":
			if _ctx.cutscene:
				_ctx.cutscene.play(step.lines.filter(func(line: Array) -> bool: return line.size() == 2 or _matches(line[2])), step.get("shot", {}))
		&"spawn":
			var person := _actors.spawn_person(step.id, step.who, step.at, step.get("facing", 0.0), step.get("tag", &""))
			if step.get("armed", false):
				person.arm(step.get("weapon", &"pistol"))
		&"spawn_car":
			_actors.spawn_car(step.id, step.kind, step.get("paint", 0), step.at, step.get("yaw", 0.0))
		&"defeat":
			_actors.turn_on_player(step.tag)
		&"give":
			_ctx.arsenal.give(step.weapon, step.get("ammo", 0))
			_ctx.arsenal.select(step.weapon)
		&"pay":
			if step.amount >= 0:
				_ctx.wallet.earn(step.amount)
			else:
				_ctx.wallet.penalise(-step.amount)
		&"wanted":
			_ctx.wanted.report(step.crime)
		&"time":
			_ctx.clock.minutes = float(step.minutes)
		&"protect":
			_protected.append(step.id)
		&"drive":
			_actors.drive(step.id, step.to, step.get("who", &""), _ctx.lanes)
		&"flee":
			_actors.flee(step.id, step.get("who", &""), _ctx.lanes)
		&"patrol":
			_actors.patrol(step.id, step.points)
		&"watch":
			_watchers.append(step.tag)
		&"set_piece":
			_actors.place_set_piece(step.kind, step.at, step.get("facing", 0.0))
	# Instant steps chain straight on, so a mission can set its stage in one tick.
	if step.type in MissionStep.INSTANT:
		_advance()


## Whether `step` plays given the choices made so far.
func _plays(step: Dictionary) -> bool:
	return not step.has("when") or _matches(step.when)


## Whether choice `condition[0]` was made as `condition[1]`.
func _matches(condition: Array) -> bool:
	return _choices.get(condition[0]) == condition[1]


func _place_marker(at: Variant) -> void:
	if at == null:
		if _marker:
			_marker.queue_free()
			_marker = null
		return
	if _marker == null:
		_marker = MissionMarker.new()
		_ctx.world.add_child(_marker)
	_marker.global_position = at


## Whether E means "talk" or "light it" right now, not "get in the car".
func claims_use() -> bool:
	if not is_running():
		return false
	var step := current_step()
	if step.type == &"either":
		return step.options.any(func(option: Array) -> bool: return _claims_use_for(option[1]))
	return _claims_use_for(step)


func _claims_use_for(step: Dictionary) -> bool:
	match StringName(step.type):
		&"meet":
			return _actors.in_meet_reach(step.id)
		&"ignite", &"interact":
			return _ctx.player.global_position.distance_to(step.at) <= MissionActors.MEET_REACH
	return false


## Where the current objective is, for the radar; null without one.
func marker_position() -> Variant:
	return _marker.global_position if _marker else null


func _show_countdown(seconds: int) -> void:
	if seconds != _shown_countdown:
		_shown_countdown = seconds
		countdown_changed.emit(seconds)


func _stop() -> void:
	_protected.clear()
	_watchers.clear()
	_choices = {}
	_show_countdown(-1)
	_actors.release()
	mission = {}
	step_index = -1
	_place_marker(null)
	objective_changed.emit("")
