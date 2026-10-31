class_name SnackCounter
extends Node3D
## The Družba shop's window counter: stand on the mat and press E for a roll and a
## lemonade, which puts some health back.

const COST := 40
const HEAL := 50.0
const REACH := 1.0

var _main: Main
var _on := false


static func build(main: Main, at: Vector3) -> SnackCounter:
	var c := SnackCounter.new()
	c._main = main
	c.name = "SnackCounter"
	c.position = at
	MeshKit.add_box(c, "Mat", Vector3(1.2, 0.03, 0.9), Vector3.ZERO, MeshKit.flat(Color("8a6a2a")))
	return c


func player_on_mat() -> bool:
	var p := _main.player
	return not p.is_driving() and Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length() <= REACH


## Whether E means "buy" right now, not "get in the car".
func claims_use() -> bool:
	return player_on_mat()


func _physics_process(_delta: float) -> void:
	var on := player_on_mat()
	if on and not _on:
		_main.hud.flash_message("Rohlík a limonáda: E za %d Kčs" % COST, 3.0)
	_on = on
	if on and Input.is_action_just_pressed("use"):
		_main.hud.flash_message(buy())


## Sells a snack; returns the line to show either way.
func buy() -> String:
	var health := _main.player.health
	if health.hp >= health.max_hp:
		return "Hlad nemáš."
	if not _main.wallet.pay(COST):
		return "Svačina stojí %d Kčs." % COST
	health.heal(HEAL)
	Sfx.ui(&"till")
	return "Hned je líp."
