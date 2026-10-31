class_name Respray
extends Node3D
## Bureš's paint shop behind the bazaar: drive onto the striped pad while wanted, pay,
## and the car comes out a new colour with the police no longer looking for it.

const COST := 500
const PAD := Vector2(5.0, 7.0)
## The car must all but stand on the pad, so a chase cannot shake the police by driving over it.
const STOPPED_SPEED := 2.0

var _main: Main
## True while the current visit has been dealt with, so leaving and coming back is a new one.
var _served := false


static func build(main: Main, at: Vector3, yaw: float) -> Respray:
	var r := Respray.new()
	r._main = main
	r.name = "Respray"
	r.position = at
	r.rotation.y = yaw
	MeshKit.add_box(r, "Pad", Vector3(PAD.x, 0.03, PAD.y), Vector3.ZERO, MeshKit.flat(Color("4a4c4e")))
	var stripe := MeshKit.flat(Color("e0b020"))
	for x: float in [-PAD.x / 2.0, PAD.x / 2.0]:
		MeshKit.add_box(r, "Stripe", Vector3(0.25, 0.04, PAD.y), Vector3(x, 0, 0), stripe)
	return r


func _physics_process(_delta: float) -> void:
	var car := _main.seat.car
	if car == null or not covers(car.global_position):
		_served = false
		return
	if _served or _main.wanted.stars == 0 or car.linear_velocity.length() > STOPPED_SPEED:
		return
	_served = true
	if not _main.wallet.pay(COST):
		_main.hud.flash_message("Lakovna stojí %d Kčs." % COST)
		return
	_main.wanted.clear()
	Sfx.ui(&"till")
	CarBuilder.repaint(car, randi())
	_main.hud.flash_message("Přelakováno za %d Kčs. Policie hledá jiné auto." % COST)


## Whether `pos` stands on the pad.
func covers(pos: Vector3) -> bool:
	var local := to_local(pos)
	return absf(local.x) <= PAD.x / 2.0 and absf(local.z) <= PAD.y / 2.0
