class_name WeaponSpecs
extends RefCounted
## The player's weapons. Fictional names, no real manufacturer marks.

const ORDER: Array[StringName] = [&"fists", &"bat", &"pistol"]
const MELEE_KEYS: Array[String] = ["name", "kind", "damage", "cooldown", "reach"]
const HITSCAN_KEYS: Array[String] = ["name", "kind", "damage", "cooldown", "mag", "reload", "range", "spread_move", "spread_aim"]

const _SPECS := {
	&"fists": {name = "pěst", kind = &"melee", damage = 8.0, cooldown = 0.45, reach = 1.2},
	&"bat": {name = "pálka", kind = &"melee", damage = 22.0, cooldown = 0.75, reach = 1.7},
	&"pistol": {
		name = "Pistole P91", kind = &"hitscan", damage = 25.0, cooldown = 0.25, mag = 12,
		reload = 1.6, range = 80.0, spread_move = 1.5, spread_aim = 0.4,
	},
}


## A copy of the spec, or {} after a push_error for an unknown id.
static func get_spec(id: StringName) -> Dictionary:
	if not _SPECS.has(id):
		push_error("WeaponSpecs.get_spec: unknown weapon '%s', expected one of %s" % [id, ORDER])
		return {}
	var spec: Dictionary = _SPECS[id].duplicate()
	spec.id = id
	return spec


static func validate(spec: Dictionary) -> String:
	if not spec.has("kind"):
		return "weapon spec %s has no kind" % spec
	var keys := MELEE_KEYS if spec.kind == &"melee" else HITSCAN_KEYS
	for key in keys:
		if not spec.has(key):
			return "weapon %s is missing '%s'" % [spec.get("name", "?"), key]
	if spec.damage <= 0.0 or spec.cooldown <= 0.0:
		return "weapon %s needs positive damage and cooldown" % spec.name
	return ""
