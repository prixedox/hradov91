class_name SavePoint
extends Area3D
## The front door of the player's block: press use here to save.

const RADIUS := 1.5

var _main: Main
var _inside := false


static func build(main: Main, at: Vector3) -> SavePoint:
	var p := SavePoint.new()
	p._main = main
	p.position = at
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = RADIUS
	cylinder.height = 2.0
	shape.shape = cylinder
	shape.position.y = 1.0
	p.add_child(shape)
	MeshKit.add_box(p, "Mat", Vector3(1.2, 0.03, 0.8), Vector3.ZERO, MeshKit.flat(Color("3f6b3a")))
	return p


func _init() -> void:
	name = "SavePoint"
	collision_layer = 0
	collision_mask = Layers.BODIES
	monitorable = false
	body_entered.connect(func(b: Node3D) -> void: _inside = _inside or b == _main.player)
	body_exited.connect(func(b: Node3D) -> void:
		if b == _main.player:
			_inside = false)


func _physics_process(_delta: float) -> void:
	if _inside and Input.is_action_just_pressed("use"):
		try_save()


## Saves unless the player is wanted, dead, in a car or mid-mission; says why on the HUD.
func try_save() -> bool:
	var refusal := ""
	if _main.wanted.stars > 0:
		refusal = "Hledaný — nelze uložit"
	elif _main.player.health.is_dead():
		refusal = "Nelze uložit"
	elif _main.player.is_driving():
		refusal = "Nejdřív vystup z auta"
	elif _main.missions.is_running():
		refusal = "Nejdřív dokonči misi"
	if refusal != "":
		_main.hud.flash_message(refusal)
		return false
	if SaveGame.write(_main.save_path, SaveGame.capture(_main)) != OK:
		_main.hud.flash_message("Uložení selhalo")
		return false
	_main.hud.flash_message("Uloženo")
	return true
