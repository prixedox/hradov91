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
## - talk {lines: [[speaker id, text], ...], shot?: {from, at}}: a cutscene plays out.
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

const TYPES: Array[StringName] = [
	&"go_to", &"enter_car", &"drive_to", &"lose_wanted", &"wait", &"talk",
	&"spawn", &"spawn_car", &"defeat", &"board", &"leave", &"meet",
	&"give", &"pay", &"wanted", &"exit_car", &"time",
]
## Steps that happen at once and never wait for the player.
const INSTANT: Array[StringName] = [&"spawn", &"spawn_car", &"give", &"pay", &"wanted", &"time"]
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
	if type in [&"spawn", &"spawn_car"] and not step.get("at") is Vector3:
		return "mission step %s needs 'at' as a Vector3" % type
	if type in [&"spawn", &"spawn_car", &"board", &"leave", &"meet"] and not step.has("id"):
		return "mission step %s needs an 'id'" % type
	if type == &"spawn" and not (Cast.PEOPLE.has(step.get("who", &"")) and Cast.PEOPLE[step.who].has("seed")):
		return "mission step spawn: '%s' is not a cast member with a look" % step.get("who")
	if type == &"spawn" and step.has("weapon") and not WeaponSpecs.get_spec(step.weapon).has("enemy"):
		return "mission step spawn: weapon '%s' is not a gun anyone can be given" % step.weapon
	if type == &"spawn_car" and not step.get("kind", &"") in CarSpecs.KINDS:
		return "mission step spawn_car: kind '%s' is not one of %s" % [step.get("kind"), CarSpecs.KINDS]
	if type == &"give" and not step.get("weapon", &"") in WeaponSpecs.ORDER:
		return "mission step give: weapon '%s' is not one of %s" % [step.get("weapon"), WeaponSpecs.ORDER]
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
			if not line is Array or line.size() != 2 or not line[1] is String:
				return "mission step talk line %s is not [speaker, text]" % [line]
	return ""


## Where the step's marker stands, or null when it has none.
static func marker_at(step: Dictionary) -> Variant:
	return step.get("at")


## Whether `step` is done in world `state`: {pos: Vector3, car_kind: StringName (&"" on
## foot), stars: int, step_s: seconds since the step began, talking: bool, standing:
## Callable(tag) -> int, boarded: Callable(id) -> bool, left: Callable(id) -> bool,
## met: Callable(id) -> bool}.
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
		&"spawn", &"spawn_car", &"give", &"pay", &"wanted", &"time":
			return true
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
	return false


static func _kind_ok(step: Dictionary, state: Dictionary) -> bool:
	return not step.has("kind") or StringName(step.kind) == state.car_kind


static func _near(pos: Vector3, at: Vector3, radius: float) -> bool:
	return Vector2(pos.x, pos.z).distance_to(Vector2(at.x, at.z)) <= radius
