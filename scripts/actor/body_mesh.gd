class_name BodyMesh
extends Node3D
## A low-poly person built from boxes, feet at the origin, facing -Z.
## Limbs hang from pivot nodes so a walk cycle is just a rotation.

const SKIN := Color("d9a989")
const HAIR := Color("4a3423")
const SHOES := Color("2a2a2a")
## Stride frequency per m/s of ground speed, in radians.
const STRIDE_RATE := 2.4
const MAX_SWING := 0.7

var _speed := 0.0
var _phase := 0.0
var _limbs: Array[Node3D] = []


static func build(seed: int) -> BodyMesh:
	var body := BodyMesh.new()
	body.name = "BodyMesh"
	var cloth := TexCache.material(&"tracksuit", seed)
	for side: float in [-1.0, 1.0]:
		var hip := body._pivot("Leg", Vector3(side * 0.11, 0.9, 0))
		MeshKit.add_box(hip, "Thigh", Vector3(0.16, 0.85, 0.18), Vector3(0, -0.85, 0), cloth)
		MeshKit.add_box(hip, "Shoe", Vector3(0.17, 0.1, 0.28), Vector3(0, -0.9, -0.04), MeshKit.flat(SHOES))
	MeshKit.add_box(body, "Torso", Vector3(0.42, 0.6, 0.24), Vector3(0, 0.9, 0), cloth)
	for side: float in [-1.0, 1.0]:
		var shoulder := body._pivot("Arm", Vector3(side * 0.28, 1.48, 0))
		MeshKit.add_box(shoulder, "Sleeve", Vector3(0.12, 0.5, 0.14), Vector3(0, -0.5, 0), cloth)
		MeshKit.add_box(shoulder, "Hand", Vector3(0.1, 0.12, 0.11), Vector3(0, -0.62, 0), MeshKit.flat(SKIN))
	MeshKit.add_box(body, "Neck", Vector3(0.1, 0.05, 0.1), Vector3(0, 1.5, 0), MeshKit.flat(SKIN))
	MeshKit.add_box(body, "Head", Vector3(0.22, 0.25, 0.24), Vector3(0, 1.55, 0), MeshKit.flat(SKIN))
	# Short on top, long at the back.
	MeshKit.add_box(body, "Hair", Vector3(0.24, 0.07, 0.26), Vector3(0, 1.77, 0.01), MeshKit.flat(HAIR))
	MeshKit.add_box(body, "HairBack", Vector3(0.24, 0.3, 0.05), Vector3(0, 1.48, 0.13), MeshKit.flat(HAIR))
	return body


func set_speed(m_s: float) -> void:
	_speed = m_s


func _pivot(name: String, pos: Vector3) -> Node3D:
	var p := Node3D.new()
	p.name = "%s%d" % [name, _limbs.size()]
	p.position = pos
	add_child(p)
	_limbs.append(p)
	return p


func _process(delta: float) -> void:
	_phase = fmod(_phase + _speed * STRIDE_RATE * delta, TAU)
	var swing := sin(_phase) * minf(_speed / FootMotor.RUN_SPEED, 1.0) * MAX_SWING
	# Order is leg, leg, arm, arm; each arm swings against the leg on its side.
	for i in _limbs.size():
		var sign := 1.0 if i in [0, 3] else -1.0
		_limbs[i].rotation.x = swing * sign
