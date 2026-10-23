class_name NightLights
extends RefCounted
## Materials that glow after dark (lamp heads, lit windows, car lamps). DayCycle
## scales their emission with the night factor; builders register them.

static var _entries: Array[Dictionary] = []


## Registers `mat` to glow at `energy` at full night. Registering twice is harmless.
static func register(mat: StandardMaterial3D, energy: float) -> void:
	for e in _entries:
		if e.mat == mat:
			return
	mat.emission_enabled = true
	mat.emission_energy_multiplier = 0.0
	_entries.append({mat = mat, energy = energy})


static func apply(night: float) -> void:
	for e in _entries:
		e.mat.emission_energy_multiplier = e.energy * night


static func clear() -> void:
	_entries.clear()


static func count() -> int:
	return _entries.size()


## True when every registered light glows at `fraction` of its full energy or more.
static func all_at_least(fraction: float) -> bool:
	return _entries.all(func(e: Dictionary) -> bool: return e.mat.emission_energy_multiplier >= e.energy * fraction - 0.0001)
