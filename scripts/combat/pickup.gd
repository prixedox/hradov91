class_name Pickup
extends Area3D
## Something lying on the estate to grab by walking over it. Comes back a minute later.

const RADIUS := 0.8
const RESPAWN_S := 60.0
const SPIN_RATE := 2.0
const ARMOUR := 50.0
const AMMO := 24
const PISTOL_ROUNDS := 12

var kind: StringName
var _available := true


func _init() -> void:
	collision_layer = 0
	collision_mask = Layers.BODIES
	monitorable = false
	body_entered.connect(_on_body_entered)


func is_available() -> bool:
	return _available


## Gives the pickup to `player`; false when gone, when they are dead, or when it is of no use.
func take(player: Player, arsenal: Arsenal) -> bool:
	if not _available or player.health.is_dead():
		return false
	match kind:
		&"bat":
			arsenal.give(&"bat")
		&"pistol":
			arsenal.give(&"pistol", PISTOL_ROUNDS)
		&"ammo":
			if not arsenal.states.has(&"pistol"):
				return false
			arsenal.give(&"pistol", AMMO)
		&"armour":
			if player.health.armour >= Health.MAX_ARMOUR:
				return false
			player.health.add_armour(ARMOUR)
	_available = false
	visible = false
	get_tree().create_timer(RESPAWN_S, false, true).timeout.connect(_respawn)
	return true


func _respawn() -> void:
	_available = true
	visible = true


func _on_body_entered(body: Node3D) -> void:
	var player := body as Player
	if player:
		var arsenal: Arsenal = player.get_node_or_null("Arsenal")
		if arsenal:
			take(player, arsenal)


func _process(delta: float) -> void:
	get_node("Spinner").rotate_y(SPIN_RATE * delta)
