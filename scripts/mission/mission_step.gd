class_name MissionStep
extends RefCounted
## What one mission step asks of the player and whether it is done. A step is a
## Dictionary with a `type` and the fields that type needs; `text` is the objective
## line shown on the HUD (none for instant steps).
##
## Types:
## - go_to {at: Vector3, radius}: be there on foot or in a car.
## - enter_car {kind?: StringName, at?}: sit in any car, or one of `kind` (beacon at `at`).
## - drive_to {at, radius, kind?}: arrive there driving (a car of `kind`).
## - lose_wanted {}: no stars.
## - wait {seconds}: time passes.
## - talk {lines: [[speaker id, text], ...], shot?: {from, at}}: a cutscene plays out. A line
##   may end with a [key, value] condition and is then said only when that choice was made.
## - spawn {id, who: cast id, at, facing?, tag?, armed?, weapon?}: a story character appears,
##   with a gun when `armed`: `weapon` (&"pistol", &"shotgun" or &"vosa"), a pistol by
##   default (instant).
## - spawn_car {id, kind, paint?, at, yaw?}: a car is parked (instant).
## - defeat {tag}: everyone with `tag` turns on the player; done when none stand.
## - board {id}: `id` gets into the player's car when it stops by them.
## - leave {id}: `id` gets out when the car stops.
## - meet {id}: walk up to `id` and press E.
## - give {weapon, ammo?}: the player is handed a weapon (instant).
## - pay {amount}: the player is paid `amount` Kčs; a negative amount takes it (instant).
## - wanted {crime: Wanted.Crime}: the police saw it (instant).
## - exit_car {}: the player is out of the car, on foot.
## - time {minutes}: the clock jumps to `minutes` past midnight (instant).
## - protect {id}: from now on the mission fails if `id` dies (instant).
## - drive {id, to, who?}: car `id` sets off for `to`, with cast member `who` at the wheel (instant).
## - flee {id, who?}: car `id` runs from the player (instant).
## - follow {id, far?}: keep within `far` metres of car `id` until it arrives; losing it
##   for FOLLOW_LOST_S fails the mission.
## - stop_car {id}: wreck car `id`, or bring it to a standstill with the player beside it.
## - ignite {at, fire_at, size}: on foot at `at`, E sets a `size` fire burning at `fire_at`.
## - interact {at}: on foot at `at`, press E (search a boot, open a drawer).
## - patrol {id, points}: `id` walks the points in a loop (instant).
## - watch {tag}: from now on the mission fails if anyone tagged `tag` sees the player (instant).
## - set_piece {kind, at, facing?}: one-off scenery from SetPieces stands there until the
##   mission ends (instant); kinds are in SET_PIECES.
## - kill {id}: `id` is dead.
## - either {key, options: [[value, step], ...]}: done when any option's step is done, and
##   the choice `key` is set to that option's value. Option steps are only checked, never
##   started, so they are waiting steps such as meet, kill or go_to.
##
## Any waiting step may carry `limit` (seconds): run out of time and the mission fails,
## unless the step also has `lapse` ([key, value]): then the choice is set and play goes on.
## Any step may carry `record` ([key, value]), setting the choice when it is done, and
## `when` ([key, value]), playing only when the choice already has that value. Choices are
## kept by the campaign once the mission is won.

const TYPES: Array[StringName] = [
	&"go_to", &"enter_car", &"drive_to", &"lose_wanted", &"wait", &"talk",
	&"spawn", &"spawn_car", &"defeat", &"board", &"leave", &"meet",
	&"give", &"pay", &"wanted", &"exit_car", &"time", &"protect",
	&"drive", &"flee", &"follow", &"stop_car", &"ignite", &"interact", &"patrol", &"watch",
	&"set_piece", &"kill", &"either",
]
const SET_PIECES: Array[StringName] = [&"sludge_tank"]
## Steps that happen at once and never wait for the player.
const INSTANT: Array[StringName] = [&"spawn", &"spawn_car", &"give", &"pay", &"wanted", &"time", &"protect", &"drive", &"flee", &"patrol", &"watch", &"set_piece"]
## A watcher sees this far ahead, within this half-angle either side of where they face.
const SIGHT_REACH := 13.0
const SIGHT_HALF_ANGLE := 0.9
const FOLLOW_FAR := 45.0
const FOLLOW_LOST_S := 6.0
## Caught: the car stands, and the player is this close to it.
const CATCH_REACH := 12.0
const DEFAULT_RADIUS := 4.0


## "" when `step` is well formed, else what is wrong with it.
static func validate(step: Dictionary) -> String:
	var type: StringName = step.get("type", &"")
	if not type in TYPES:
		return "mission step type '%s' is not one of %s" % [type, TYPES]
	if type in [&"go_to", &"drive_to"] and not step.get("at") is Vector3:
		return "mission step %s needs 'at' as a Vector3" % type
	if type == &"wait" and not (step.get("seconds") is float or step.get("seconds") is int):
		return "mission step wait needs 'seconds' as a number"
	if type == &"ignite" and not (step.get("at") is Vector3 and step.get("fire_at") is Vector3 and step.get("size") is Vector3):
		return "mission step ignite needs 'at', 'fire_at' and 'size' as Vector3s"
	if type == &"interact" and not step.get("at") is Vector3:
		return "mission step interact needs 'at' as a Vector3"
	if type == &"patrol" and not (step.get("points") is Array and step.points.size() >= 2):
		return "mission step patrol needs two or more 'points'"
	if type == &"set_piece" and not (step.get("kind", &"") in SET_PIECES and step.get("at") is Vector3):
		return "mission step set_piece needs a 'kind' from %s and 'at' as a Vector3" % [SET_PIECES]
	for field in ["when", "record", "lapse"]:
		if step.has(field) and not (step[field] is Array and step[field].size() == 2):
			return "mission step %s: '%s' is not [key, value]" % [type, field]
	if step.has("lapse") and not step.has("limit"):
		return "mission step %s has a 'lapse' but no 'limit' to run out" % type
	if type == &"either":
		if not step.has("key") or not step.get("options") is Array or step.options.size() < 2:
			return "mission step either needs a 'key' and two or more 'options'"
		for option in step.options:
			if not (option is Array and option.size() == 2 and option[1] is Dictionary):
				return "mission step either option %s is not [value, step]" % [option]
			var inner := validate(option[1])
			if inner != "":
				return "mission step either option '%s': %s" % [option[0], inner]
			if option[1].type in INSTANT or option[1].type in [&"either", &"talk"]:
				return "mission step either option '%s' must be a waiting step, not %s" % [option[0], option[1].type]
	if type == &"watch" and not step.has("tag"):
		return "mission step watch needs a 'tag'"
	if type == &"drive" and not step.get("to") is Vector3:
		return "mission step drive needs 'to' as a Vector3"
	if type in [&"spawn", &"spawn_car"] and not step.get("at") is Vector3:
		return "mission step %s needs 'at' as a Vector3" % type
	if step.has("limit") and not ((step.limit is int or step.limit is float) and step.limit > 0):
		return "mission step %s has a 'limit' that is not a positive number of seconds" % type
	if type in [&"spawn", &"spawn_car", &"board", &"leave", &"meet", &"protect", &"drive", &"flee", &"follow", &"stop_car", &"patrol", &"kill"] and not step.has("id"):
		return "mission step %s needs an 'id'" % type
	if type == &"spawn" and not (Cast.PEOPLE.has(step.get("who", &"")) and Cast.PEOPLE[step.who].has("seed")):
		return "mission step spawn: '%s' is not a cast member with a look" % step.get("who")
	if type == &"spawn" and step.has("weapon") and not WeaponSpecs.get_spec(step.weapon).has("enemy"):
		return "mission step spawn: weapon '%s' is not a gun anyone can be given" % step.weapon
	if type == &"spawn_car":
		CarCatalogue.register_all()
		if not step.get("kind", &"") in CarSpecs.kinds():
			return "mission step spawn_car: kind '%s' is not one of %s" % [step.get("kind"), CarSpecs.kinds()]
	if type == &"give":
		WeaponCatalogue.register_all()
		if not step.get("weapon", &"") in WeaponSpecs.order():
			return "mission step give: weapon '%s' is not one of %s" % [step.get("weapon"), WeaponSpecs.order()]
	if type == &"pay" and not step.get("amount") is int:
		return "mission step pay needs a whole 'amount'"
	if type == &"wanted" and not step.get("crime") in Wanted.Crime.values():
		return "mission step wanted needs a Wanted.Crime as 'crime'"
	if type == &"time" and not ((step.get("minutes") is int or step.get("minutes") is float) and step.minutes >= 0 and step.minutes < GameClock.DAY):
		return "mission step time needs 'minutes' within one day"
	if type == &"defeat" and not step.has("tag"):
		return "mission step defeat needs a 'tag'"
	if type == &"talk":
		if not step.get("lines") is Array or step.lines.is_empty():
			return "mission step talk needs 'lines' as a non-empty array"
		for line in step.lines:
			if not line is Array or not line.size() in [2, 3] or not line[1] is String:
				return "mission step talk line %s is not [speaker, text] or [speaker, text, condition]" % [line]
			if line.size() == 3 and not (line[2] is Array and line[2].size() == 2):
				return "mission step talk line %s has a condition that is not [key, value]" % [line]
	return ""


## Where the step's marker stands, or null when it has none.
static func marker_at(step: Dictionary) -> Variant:
	if step.type == &"either":
		for option: Array in step.options:
			if option[1].has("at"):
				return option[1].at
	return step.get("at")


## Whether `step` is done in world `state`: {pos: Vector3, car_kind: StringName (&"" on
## foot), stars: int, step_s: seconds since the step began, talking: bool, standing:
## Callable(tag) -> int, boarded: Callable(id) -> bool, left: Callable(id) -> bool,
## met: Callable(id) -> bool, arrived: Callable(id) -> bool, caught: Callable(id) -> bool,
## lit: Callable(step) -> bool, used: Callable(at) -> bool, dead: Callable(id) -> bool}.
static func is_done(step: Dictionary, state: Dictionary) -> bool:
	var radius: float = step.get("radius", DEFAULT_RADIUS)
	match StringName(step.type):
		&"go_to":
			return _near(state.pos, step.at, radius)
		&"enter_car":
			return state.car_kind != &"" and _kind_ok(step, state)
		&"drive_to":
			return state.car_kind != &"" and _kind_ok(step, state) and _near(state.pos, step.at, radius)
		&"lose_wanted":
			return state.stars == 0
		&"wait":
			return state.step_s >= float(step.seconds)
		&"talk":
			return state.step_s > 0.0 and not state.talking
		&"spawn", &"spawn_car", &"give", &"pay", &"wanted", &"time", &"protect", &"drive", &"flee", &"patrol", &"watch", &"set_piece":
			return true
		&"interact":
			return state.used.call(step.at)
		&"follow":
			return state.arrived.call(step.id)
		&"stop_car":
			return state.caught.call(step.id)
		&"ignite":
			return state.lit.call(step)
		&"exit_car":
			return state.car_kind == &""
		&"meet":
			return state.met.call(step.id)
		&"defeat":
			return state.standing.call(step.tag) == 0
		&"board":
			return state.boarded.call(step.id)
		&"leave":
			return state.left.call(step.id)
		&"kill":
			return state.dead.call(step.id)
		&"either":
			return chosen(step, state) != null
	return false


## The value of the first option of either-step `step` that is done in `state`, or null.
static func chosen(step: Dictionary, state: Dictionary) -> Variant:
	for option: Array in step.options:
		if is_done(option[1], state):
			return option[0]
	return null


static func _kind_ok(step: Dictionary, state: Dictionary) -> bool:
	return not step.has("kind") or StringName(step.kind) == state.car_kind


static func _near(pos: Vector3, at: Vector3, radius: float) -> bool:
	return Vector2(pos.x, pos.z).distance_to(Vector2(at.x, at.z)) <= radius


## Seconds left before `step` runs out of time, or -1 when it has no limit.
static func time_left(step: Dictionary, step_s: float) -> float:
	return maxf(float(step.limit) - step_s, 0.0) if step.has("limit") else -1.0
