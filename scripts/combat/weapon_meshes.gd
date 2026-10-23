class_name WeaponMeshes
extends RefCounted
## Held weapons and shot effects, built from boxes like everything else.

const WOOD := Color("8a6a42")
const STEEL := Color("2c2e30")
const FLASH := Color("ffd27a")
const TRACER := Color("fff0c0")


## The mesh held in the right hand for `id` (null for fists). Hand origin, barrel along -Z.
static func held(id: StringName) -> Node3D:
	if not id in [&"bat", &"pistol"]:
		return null
	var root := Node3D.new()
	root.name = "Held_%s" % id
	match id:
		&"bat":
			MeshKit.add_box(root, "Handle", Vector3(0.04, 0.04, 0.3), Vector3(0, -0.02, -0.1), MeshKit.flat(WOOD))
			MeshKit.add_box(root, "Barrel", Vector3(0.07, 0.07, 0.55), Vector3(0, -0.035, -0.5), MeshKit.flat(WOOD))
		&"pistol":
			MeshKit.add_box(root, "Grip", Vector3(0.035, 0.11, 0.05), Vector3(0, -0.09, 0), MeshKit.flat(STEEL))
			MeshKit.add_box(root, "Slide", Vector3(0.035, 0.04, 0.19), Vector3(0, 0.0, -0.07), MeshKit.flat(STEEL))
	return root


static func emissive(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 3.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


## A short-lived glowing box at `at`, freed after `seconds`.
static func flash(parent: Node, at: Vector3, seconds: float) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.12, 0.12, 0.12)
	box.material = emissive(FLASH)
	mi.mesh = box
	parent.add_child(mi)
	mi.global_position = at
	parent.get_tree().create_timer(seconds, false, true).timeout.connect(mi.queue_free)


## A thin bright box stretched from `from` to `to`, freed after `seconds`.
static func tracer(parent: Node, from: Vector3, to: Vector3, seconds: float) -> void:
	var length := from.distance_to(to)
	if length < 0.05:
		return
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.02, 0.02, length)
	box.material = emissive(TRACER)
	mi.mesh = box
	parent.add_child(mi)
	mi.look_at_from_position((from + to) / 2.0, to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
	parent.get_tree().create_timer(seconds, false, true).timeout.connect(mi.queue_free)
