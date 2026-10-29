class_name MissionStep
extends RefCounted
## What one mission step asks of the player and whether it is done. A step is a
## Dictionary with a `type` and the fields that type needs; `text` is the objective
## line shown on the HUD (none for instant steps).
##
## Types:
## - go_to {at: Vector3, radius}: be there on foot or in a car.
## - enter_car {kind?: StringName}: sit in any car, or one of `kind`.
## - drive_to {at, radius, kind?}: arrive there driving (a car of `kind`).
## - lose_wanted {}: no stars.
## - wait {seconds}: time passes.
## - talk {lines: [[speaker id, text], ...], shot?: {from, at}}: a cutscene plays out.

const TYPES: Array[StringName] = [&"go_to", &"enter_car", &"drive_to", &"lose_wanted", &"wait", &"talk"]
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
## foot), stars: int, step_s: seconds since the step began, talking: bool}.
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
	return false


static func _kind_ok(step: Dictionary, state: Dictionary) -> bool:
	return not step.has("kind") or StringName(step.kind) == state.car_kind


static func _near(pos: Vector3, at: Vector3, radius: float) -> bool:
	return Vector2(pos.x, pos.z).distance_to(Vector2(at.x, at.z)) <= radius
