class_name Arsenal
extends Node
## The player's weapons: what they own, what is in hand, and pulling the trigger.

signal fired(id: StringName, hit: Dictionary)
## Something loud happened at `at`; people within `radius` hear it.
signal noise(at: Vector3, radius: float)
signal changed

const GUNSHOT_RADIUS := 25.0
const MUZZLE_OFFSET := Vector3(0.3, 1.4, -0.3)
const FLASH_S := 0.05
const TRACER_S := 0.06

var current: StringName = &"fists"
var states: Dictionary = {}
var aiming := false

var _player: Player
var _camera: FollowCamera
var _enabled := true
var _held: Node3D
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	name = "Arsenal"
	states[&"fists"] = WeaponState.new(WeaponSpecs.get_spec(&"fists"))


func setup(player: Player, camera: FollowCamera) -> void:
	_player = player
	_camera = camera


func owned() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in WeaponSpecs.ORDER:
		if states.has(id):
			out.append(id)
	return out


func give(id: StringName, ammo := 0) -> void:
	if not states.has(id):
		states[id] = WeaponState.new(WeaponSpecs.get_spec(id))
	if ammo > 0:
		states[id].add_ammo(ammo)
	changed.emit()


func select(id: StringName) -> void:
	if not states.has(id) or id == current:
		return
	states[current].cancel_reload()
	current = id
	_show_held()
	changed.emit()


## Next (+1) or previous (-1) owned weapon, wrapping.
func cycle(step: int) -> void:
	var list := owned()
	select(list[posmod(list.find(current) + step, list.size())])


func strip_to_fists() -> void:
	for id in states.keys():
		if id != &"fists":
			states.erase(id)
	current = &"fists"
	_show_held()
	changed.emit()


func set_enabled(on: bool) -> void:
	_enabled = on
	if not on:
		_set_aim(false)


func _can_act() -> bool:
	return _enabled and not _player.is_driving() and not _player.health.is_dead()


func _unhandled_input(event: InputEvent) -> void:
	if not _can_act():
		return
	for k in 3:
		if event.is_action_pressed("slot_%d" % (k + 1)):
			select(WeaponSpecs.ORDER[k])
	if event.is_action_pressed("next_weapon"):
		cycle(1)
	elif event.is_action_pressed("prev_weapon"):
		cycle(-1)


func _physics_process(delta: float) -> void:
	for state: WeaponState in states.values():
		state.tick(delta)
	if not _can_act():
		_set_aim(false)
		return
	_set_aim(Input.is_action_pressed("aim"))
	if Input.is_action_just_pressed("reload"):
		states[current].start_reload()
	if Input.is_action_pressed("fire") and states[current].fire():
		_attack()
		changed.emit()


func _set_aim(on: bool) -> void:
	if on == aiming:
		return
	aiming = on
	_camera.set_aim(on)
	_player.set_aiming(on)


func _attack() -> void:
	var spec: Dictionary = states[current].spec
	var exclude: Array[RID] = [_player.get_rid()]
	if spec.kind == &"melee":
		var hits := Combat.melee_hits(_player.get_world_3d(), _player.global_position, _player.facing(), spec.reach, exclude)
		for target in hits:
			target.take_damage(spec.damage, _player)
		fired.emit(current, {hit = hits[0] if not hits.is_empty() else null})
		return
	var muzzle := _player.global_transform * MUZZLE_OFFSET
	var aim_point := _crosshair_point(spec.range, exclude)
	var dir := _spread((aim_point - muzzle).normalized(), spec)
	var result := Combat.shoot(_player.get_world_3d(), muzzle, muzzle + dir * spec.range, exclude)
	if result.hit:
		result.hit.take_damage(spec.damage, _player)
	WeaponMeshes.flash(_player.get_parent(), muzzle, FLASH_S)
	WeaponMeshes.tracer(_player.get_parent(), muzzle, result.point, TRACER_S)
	fired.emit(current, result)
	noise.emit(muzzle, GUNSHOT_RADIUS)


## Where the crosshair (screen centre) points, out to `reach`.
func _crosshair_point(reach: float, exclude: Array[RID]) -> Vector3:
	var cam := _camera.camera
	var from := cam.global_position
	var to := from - cam.global_basis.z * reach
	var r := Combat.shoot(_player.get_world_3d(), from, to, exclude)
	return r.point


func _spread(dir: Vector3, spec: Dictionary) -> Vector3:
	var still := Vector2(_player.velocity.x, _player.velocity.z).length() < 0.5
	var degrees: float = spec.spread_aim if aiming and still else spec.spread_move
	var axis := dir.cross(Vector3.UP).normalized() if absf(dir.y) < 0.99 else Vector3.RIGHT
	axis = axis.rotated(dir, _rng.randf() * TAU)
	return dir.rotated(axis, deg_to_rad(degrees) * sqrt(_rng.randf()))


func _show_held() -> void:
	if _held:
		_held.queue_free()
		_held = null
	_held = WeaponMeshes.held(current)
	if _held:
		_player.right_hand().add_child(_held)
		_held.position = Vector3(0, -0.62, -0.03)
