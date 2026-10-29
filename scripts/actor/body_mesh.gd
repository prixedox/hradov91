class_name BodyMesh
extends Node3D
## A low-poly person on a skeleton, feet at the origin, facing -Z. The gait is
## procedural: speed blends idle, walk and run, and the pelvis drops so the lower
## sole always touches the ground.

const OUTFITS: Array[StringName] = [&"tracksuit", &"coat", &"jacket_jeans"]
const HAIRS: Array[StringName] = [&"mullet", &"short", &"bald", &"perm"]
const SKINS := TexGen.SKINS
const HAIR_COLORS: Array[Color] = [Color("4a3423"), Color("1e1a18"), Color("b08850"), Color("8a8580")]
const SHOES := Color("2a2a2a")
const TROUSERS := Color("2e2e34")
const LEATHER := Color("2b2420")
## One stride is two steps; it lengthens as the gait turns into a run.
const WALK_STRIDE := 1.6
const RUN_STRIDE := 3.0
## How fast the shown speed follows the real one, per second; hides start and stop pops.
const SPEED_EASE := 8.0

const B := BodyParts.Bone

## Right arm held straight out forward, as when aiming.
var aim_pose := false
var skeleton: Skeleton3D

var _speed := 0.0
var _shown_speed := 0.0
var _phase := 0.0
var _time := 0.0
var _fallen := false
var _hand: BoneAttachment3D


## Outfit and hair cycle independently so the first 12 seeds give every combination.
static func outfit_for(seed: int) -> StringName:
	return OUTFITS[posmod(seed, OUTFITS.size())]


static func hair_for(seed: int) -> StringName:
	return HAIRS[posmod(seed / OUTFITS.size(), HAIRS.size())]


static func build(seed: int) -> BodyMesh:
	var outfit := outfit_for(seed)
	var top: Material
	var legs: Material
	match outfit:
		&"tracksuit":
			top = _cloth_material(&"tracksuit", seed)
			legs = top
		&"coat":
			top = _cloth_material(&"coat", seed)
			legs = MeshKit.flat(TROUSERS)
		&"jacket_jeans":
			top = MeshKit.flat(LEATHER)
			legs = _cloth_material(&"denim", 0)
	var body := _assemble(seed, top, legs)
	body.set_meta("outfit", outfit)
	var hair := hair_for(seed)
	body.set_meta("hair", hair)
	if hair != &"bald":
		body._add_skinned("Hair", BodyParts.hair(hair), _hair_material(HAIR_COLORS[posmod(seed / 2, HAIR_COLORS.size())]))
	if outfit == &"coat":
		body._add_skinned("CoatSkirt", BodyParts.coat_skirt(), top)
	return body


## A police officer: grey-green uniform under a peaked cap.
static func build_officer(seed: int) -> BodyMesh:
	var uniform := _cloth_material(&"uniform", 0)
	var body := _assemble(seed * OUTFITS.size() * HAIRS.size() + 1, uniform, uniform)
	body.set_meta("outfit", &"uniform")
	body._add_skinned("Cap", BodyParts.cap(), MeshKit.flat(Color("3c4436")))
	return body


static func _assemble(seed: int, top: Material, legs: Material) -> BodyMesh:
	var body := BodyMesh.new()
	body.name = "BodyMesh"
	body.skeleton = BodyParts.skeleton()
	body.add_child(body.skeleton)
	var skin := posmod(seed, SKINS.size())
	var mi := body._add_skinned("Body", BodyParts.body(), null)
	mi.set_surface_override_material(BodyParts.Surface.TOP, top)
	mi.set_surface_override_material(BodyParts.Surface.LEGS, legs)
	mi.set_surface_override_material(BodyParts.Surface.SKIN, MeshKit.flat(SKINS[skin]))
	mi.set_surface_override_material(BodyParts.Surface.FACE, _cloth_material(&"face", skin + SKINS.size() * posmod(seed / 5, 2)))
	mi.set_surface_override_material(BodyParts.Surface.SHOES, MeshKit.flat(SHOES))
	body._hand = BoneAttachment3D.new()
	body._hand.name = "RightHand"
	body._hand.bone_name = BodyParts.BONE_NAMES[B.R_HAND]
	body.skeleton.add_child(body._hand)
	# Desynchronise idle fidgets so a crowd does not breathe in step.
	body._time = posmod(seed * 7919, 1000) / 100.0
	return body


static var _hair_materials: Dictionary = {}
static var _cloth: Dictionary = {}


## Shared per (kind, seed): a material only one body holds is freed with it while the
## renderer still lists it.
static func _cloth_material(kind: StringName, seed: int) -> StandardMaterial3D:
	var key := "%s:%d" % [kind, seed]
	if not _cloth.has(key):
		_cloth[key] = TexCache.material(kind, seed)
	return _cloth[key]


## Hair is an open shell, so its inside must render when seen from below.
static func _hair_material(color: Color) -> StandardMaterial3D:
	if not _hair_materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.8
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_hair_materials[color] = mat
	return _hair_materials[color]


func _add_skinned(node_name: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	if mat:
		mi.material_override = mat
	skeleton.add_child(mi)
	mi.skeleton = NodePath("..")
	mi.skin = BodyParts.skin_binds(skeleton)
	return mi


## Follows the right hand bone; held items hang from it with the barrel along its -Y.
func right_hand() -> Node3D:
	return _hand


func set_speed(m_s: float) -> void:
	_speed = m_s


## Lies flat on its back, limp, and stops animating until `rise`.
func fall() -> void:
	_fallen = true
	rotation.x = -PI / 2.0
	position.y = 0.2
	_speed = 0.0
	_shown_speed = 0.0


func rise() -> void:
	_fallen = false
	rotation.x = 0.0
	position.y = 0.0


func _process(delta: float) -> void:
	if _fallen:
		_pose_fallen()
		return
	_time += delta
	_shown_speed = lerpf(_shown_speed, _speed, 1.0 - exp(-SPEED_EASE * delta))
	var s := _shown_speed
	var run := clampf((s - FootMotor.WALK_SPEED) / (FootMotor.RUN_SPEED - FootMotor.WALK_SPEED), 0.0, 1.0)
	_phase = fmod(_phase + TAU * s / lerpf(WALK_STRIDE, RUN_STRIDE, run) * delta, TAU)
	var moving := smoothstep(0.05, 0.9, s)
	var rot := {}
	for bone in BodyParts.BONE_NAMES.size():
		rot[bone] = Vector3.ZERO
	_add_idle(rot, 1.0 - moving)
	_add_gait(rot, moving, run)
	if aim_pose:
		rot[B.R_UPPER_ARM] = Vector3(PI / 2.0, 0, -0.08)
		rot[B.R_FOREARM] = Vector3.ZERO
		rot[B.R_HAND] = Vector3.ZERO
	for bone: int in rot:
		skeleton.set_bone_pose_rotation(bone, Quaternion.from_euler(rot[bone]))
	_ground()


## Breathing, a slow weight shift and a look around.
func _add_idle(rot: Dictionary, w: float) -> void:
	if w <= 0.0:
		return
	var t := _time
	rot[B.CHEST] += Vector3(0.025 * sin(t * 1.7), 0, 0) * w
	rot[B.PELVIS] += Vector3(0, 0, 0.03 * sin(t * 0.5)) * w
	rot[B.SPINE] += Vector3(0, 0, -0.03 * sin(t * 0.5)) * w
	rot[B.HEAD] += Vector3(0.05 * sin(t * 0.31), 0.35 * sin(t * 0.21) * sin(t * 0.13), 0) * w
	for side: float in [-1.0, 1.0]:
		var arm := B.L_UPPER_ARM if side < 0.0 else B.R_UPPER_ARM
		var fore := B.L_FOREARM if side < 0.0 else B.R_FOREARM
		rot[arm] += Vector3(0.04 * sin(t * 1.7 + side), 0, side * 0.09) * w
		rot[fore] += Vector3(0.18, 0, 0) * w
	# Weight on one leg: that knee locks, the other softens.
	var shift := sin(t * 0.5)
	rot[B.L_SHIN] += Vector3(-0.08 * maxf(shift, 0.0), 0, 0) * w
	rot[B.R_SHIN] += Vector3(-0.08 * maxf(-shift, 0.0), 0, 0) * w
	rot[B.L_THIGH] += Vector3(0.04 * maxf(shift, 0.0), 0, -0.03 * shift) * w
	rot[B.R_THIGH] += Vector3(0.04 * maxf(-shift, 0.0), 0, -0.03 * shift) * w


## Walk and run share one cycle; `run` (0..1) deepens the knees, pumps the elbows
## and leans the body in. The left foot strikes at phase 0, the right at PI.
func _add_gait(rot: Dictionary, w: float, run: float) -> void:
	if w <= 0.0:
		return
	var lean := lerpf(0.06, 0.28, run)
	var twist := lerpf(0.12, 0.16, run) * cos(_phase)
	rot[B.PELVIS] += Vector3(0, -twist, 0.05 * sin(2.0 * _phase) * (1.0 - run)) * w
	rot[B.SPINE] += Vector3(-lean * 0.5, twist * 0.9, 0) * w
	rot[B.CHEST] += Vector3(-lean * 0.5, twist * 1.1, 0) * w
	rot[B.NECK] += Vector3(lean * 0.6, -twist * 0.6, 0) * w
	rot[B.HEAD] += Vector3(lean * 0.3, -twist * 0.4, 0) * w
	for side: float in [-1.0, 1.0]:
		var p := _phase if side < 0.0 else _phase + PI
		var legs := [B.L_THIGH, B.L_SHIN, B.L_FOOT] if side < 0.0 else [B.R_THIGH, B.R_SHIN, B.R_FOOT]
		var hip := lerpf(0.42, 0.7, run) * cos(p) + 0.22 * run
		var knee := -(lerpf(1.05, 1.95, run) * _wave(p, lerpf(1.3, 1.22, run) * PI, lerpf(0.5, 0.6, run) * PI)
			+ lerpf(0.18, 0.55, run) * _wave(p, 0.2 * PI, 0.3 * PI))
		# The sole's angle to the ground: heel strike toes up, push-off toes down.
		var sole := lerpf(0.3, 0.05, run) * _wave(p, 0.0, 0.25 * PI) - lerpf(0.55, 0.8, run) * _wave(p, 0.85 * PI, 0.25 * PI)
		rot[legs[0]] += Vector3(hip, 0, 0) * w
		rot[legs[1]] += Vector3(knee, 0, 0) * w
		rot[legs[2]] += Vector3(sole - hip - knee, 0, 0) * w
		# Each arm swings with the opposite leg.
		var arms := [B.L_UPPER_ARM, B.L_FOREARM] if side < 0.0 else [B.R_UPPER_ARM, B.R_FOREARM]
		var swing := -lerpf(0.38, 0.75, run) * cos(p)
		var elbow := lerpf(0.25, 1.45, run) + lerpf(0.25, 0.35, run) * maxf(swing, 0.0) / 0.75
		rot[arms[0]] += Vector3(swing - 0.05, 0, side * lerpf(0.08, 0.14, run)) * w
		rot[arms[1]] += Vector3(elbow, 0, 0) * w


## A limp sprawl, limbs flung out.
func _pose_fallen() -> void:
	var pose := {
		B.L_UPPER_ARM: Vector3(0.3, 0, -1.2), B.R_UPPER_ARM: Vector3(-0.2, 0, 1.3),
		B.L_FOREARM: Vector3(0.4, 0, 0), B.R_FOREARM: Vector3(0.2, 0, 0),
		B.L_THIGH: Vector3(0.2, 0, -0.25), B.R_THIGH: Vector3(0, 0, 0.15),
		B.L_SHIN: Vector3(-0.5, 0, 0), B.HEAD: Vector3(0, 0.6, 0),
	}
	for bone in BodyParts.BONE_NAMES.size():
		skeleton.set_bone_pose_rotation(bone, Quaternion.from_euler(pose.get(bone, Vector3.ZERO)))
	skeleton.set_bone_pose_position(B.PELVIS, BodyParts.rest_origin(B.PELVIS))


## Drops (or lifts) the pelvis so the lowest heel or toe sits on y = 0.
func _ground() -> void:
	var rest := BodyParts.rest_origin(B.PELVIS)
	skeleton.set_bone_pose_position(B.PELVIS, rest)
	var lowest := INF
	for foot: int in [B.L_FOOT, B.R_FOOT]:
		var pose := skeleton.get_bone_global_pose(foot)
		for p: Vector3 in [Vector3(0, -BodyParts.ANKLE_HEIGHT, 0.06), Vector3(0, -BodyParts.ANKLE_HEIGHT, -0.2)]:
			lowest = minf(lowest, (pose * p).y)
	skeleton.set_bone_pose_position(B.PELVIS, rest + Vector3(0, -lowest, 0))


## 1 at `centre`, easing to 0 at `centre` +- `width`, wrapping around the cycle.
static func _wave(p: float, centre: float, width: float) -> float:
	var d := absf(wrapf(p - centre, -PI, PI))
	if d >= width:
		return 0.0
	return 0.5 + 0.5 * cos(PI * d / width)
