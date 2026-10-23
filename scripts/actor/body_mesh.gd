class_name BodyMesh
extends Node3D
## A low-poly person built from boxes, feet at the origin, facing -Z.
## Limbs hang from pivot nodes so a walk cycle is just a rotation.

const OUTFITS: Array[StringName] = [&"tracksuit", &"coat", &"jacket_jeans"]
const HAIRS: Array[StringName] = [&"mullet", &"short", &"bald", &"perm"]
const SKINS: Array[Color] = [Color("d9a989"), Color("e3b896"), Color("c99474")]
const HAIR_COLORS: Array[Color] = [Color("4a3423"), Color("1e1a18"), Color("b08850"), Color("8a8580")]
const SHOES := Color("2a2a2a")
const TROUSERS := Color("2e2e34")
const LEATHER := Color("2b2420")
## Stride frequency per m/s of ground speed, in radians.
const STRIDE_RATE := 2.4
const MAX_SWING := 0.7

## Right arm held straight out forward, as when aiming.
var aim_pose := false

var _speed := 0.0
var _phase := 0.0
var _limbs: Array[Node3D] = []


## Outfit and hair cycle independently so the first 12 seeds give every combination.
static func outfit_for(seed: int) -> StringName:
	return OUTFITS[posmod(seed, OUTFITS.size())]


static func hair_for(seed: int) -> StringName:
	return HAIRS[posmod(seed / OUTFITS.size(), HAIRS.size())]


static func build(seed: int) -> BodyMesh:
	var body := BodyMesh.new()
	body.name = "BodyMesh"
	var outfit := outfit_for(seed)
	var hair := hair_for(seed)
	body.set_meta("outfit", outfit)
	body.set_meta("hair", hair)
	var skin := MeshKit.flat(SKINS[posmod(seed, SKINS.size())])
	var top: Material
	var legs: Material
	match outfit:
		&"tracksuit":
			top = TexCache.material(&"tracksuit", seed)
			legs = top
		&"coat":
			top = TexCache.material(&"coat", seed)
			legs = MeshKit.flat(TROUSERS)
		&"jacket_jeans":
			top = MeshKit.flat(LEATHER)
			legs = TexCache.material(&"denim", 0)
	for side: float in [-1.0, 1.0]:
		var hip := body._pivot("Leg", Vector3(side * 0.11, 0.9, 0))
		MeshKit.add_box(hip, "Thigh", Vector3(0.16, 0.85, 0.18), Vector3(0, -0.85, 0), legs)
		MeshKit.add_box(hip, "Shoe", Vector3(0.17, 0.1, 0.28), Vector3(0, -0.9, -0.04), MeshKit.flat(SHOES))
	MeshKit.add_box(body, "Torso", Vector3(0.42, 0.6, 0.24), Vector3(0, 0.9, 0), top)
	if outfit == &"coat":
		MeshKit.add_box(body, "CoatSkirt", Vector3(0.46, 0.42, 0.28), Vector3(0, 0.5, 0), top)
	for side: float in [-1.0, 1.0]:
		var shoulder := body._pivot("Arm", Vector3(side * 0.28, 1.48, 0))
		MeshKit.add_box(shoulder, "Sleeve", Vector3(0.12, 0.5, 0.14), Vector3(0, -0.5, 0), top)
		MeshKit.add_box(shoulder, "Hand", Vector3(0.1, 0.12, 0.11), Vector3(0, -0.62, 0), skin)
	MeshKit.add_box(body, "Neck", Vector3(0.1, 0.05, 0.1), Vector3(0, 1.5, 0), skin)
	MeshKit.add_box(body, "Head", Vector3(0.22, 0.25, 0.24), Vector3(0, 1.55, 0), skin)
	_add_hair(body, hair, MeshKit.flat(HAIR_COLORS[posmod(seed / 2, HAIR_COLORS.size())]))
	return body


## A police officer: grey-green uniform, short hair under a peaked cap.
static func build_officer(seed: int) -> BodyMesh:
	var body := build(seed * OUTFITS.size() * HAIRS.size() + 1)
	body.set_meta("outfit", &"uniform")
	var uniform := TexCache.material(&"uniform", 0)
	for part in ["Torso", "Leg0/Thigh", "Leg1/Thigh", "Arm2/Sleeve", "Arm3/Sleeve"]:
		body.get_node(part).material_override = uniform
	if body.has_node("CoatSkirt"):
		body.get_node("CoatSkirt").free()
	for hair in ["Hair", "HairBack"]:
		if body.has_node(hair):
			body.get_node(hair).free()
	var cap := MeshKit.flat(Color("3c4436"))
	MeshKit.add_box(body, "Cap", Vector3(0.26, 0.09, 0.28), Vector3(0, 1.77, 0), cap)
	MeshKit.add_box(body, "Peak", Vector3(0.22, 0.02, 0.1), Vector3(0, 1.77, -0.17), MeshKit.flat(Color("1e1e1e")))
	return body


static func _add_hair(body: BodyMesh, hair: StringName, mat: Material) -> void:
	match hair:
		&"mullet":
			# Short on top, long at the back.
			MeshKit.add_box(body, "Hair", Vector3(0.24, 0.07, 0.26), Vector3(0, 1.77, 0.01), mat)
			MeshKit.add_box(body, "HairBack", Vector3(0.24, 0.3, 0.05), Vector3(0, 1.48, 0.13), mat)
		&"short":
			MeshKit.add_box(body, "Hair", Vector3(0.24, 0.06, 0.26), Vector3(0, 1.77, 0.01), mat)
		&"perm":
			MeshKit.add_box(body, "Hair", Vector3(0.32, 0.18, 0.32), Vector3(0, 1.68, 0.02), mat)


## The right arm's shoulder pivot; held items hang from it.
func right_hand() -> Node3D:
	return _limbs[3]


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
	if aim_pose:
		_limbs[3].rotation.x = PI / 2.0
