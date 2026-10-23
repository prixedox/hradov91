class_name WeaponState
extends RefCounted
## One weapon's timing and ammunition. Melee weapons only use the cooldown.

var spec: Dictionary
var ammo_in_mag := 0
var reserve := 0

var _cooldown_s := 0.0
var _reload_s := 0.0


func _init(weapon: Dictionary) -> void:
	spec = weapon


func uses_ammo() -> bool:
	return spec.kind == &"hitscan"


func is_reloading() -> bool:
	return _reload_s > 0.0


func can_fire() -> bool:
	return _cooldown_s <= 0.0 and not is_reloading() and (not uses_ammo() or ammo_in_mag > 0)


## True when a shot or swing happens. A dry trigger with reserve ammo starts a reload.
func fire() -> bool:
	if uses_ammo() and ammo_in_mag == 0 and not is_reloading():
		start_reload()
		return false
	if not can_fire():
		return false
	_cooldown_s = spec.cooldown
	if uses_ammo():
		ammo_in_mag -= 1
	return true


func start_reload() -> bool:
	if not uses_ammo() or is_reloading() or reserve == 0 or ammo_in_mag == spec.mag:
		return false
	_reload_s = spec.reload
	return true


func cancel_reload() -> void:
	_reload_s = 0.0


## Adds rounds: they fill an empty magazine first (picking a gun up gives it loaded).
func add_ammo(rounds: int) -> void:
	var into_mag := mini(rounds, spec.get("mag", 0) - ammo_in_mag) if ammo_in_mag == 0 else 0
	ammo_in_mag += into_mag
	reserve += rounds - into_mag


func tick(dt: float) -> void:
	_cooldown_s = maxf(_cooldown_s - dt, 0.0)
	if is_reloading():
		_reload_s -= dt
		if _reload_s <= 0.0:
			_reload_s = 0.0
			var take := mini(spec.mag - ammo_in_mag, reserve)
			ammo_in_mag += take
			reserve -= take
