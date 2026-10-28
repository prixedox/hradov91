class_name BuildingBuilder
extends RefCounted
## Panel blocks and the estate's small buildings, built from boxes.

const FLOOR_HEIGHT := 2.8
const BAY_WIDTH := 3.6
const CHIMNEY_HEIGHT := 40.0
const DOOR_COLOR := Color("3a2e25")
const GLASS_COLOR := Color("1a2026")
## Beyond this many metres from the camera a block is drawn by its impostor.
const DETAIL_RANGE := 250.0

static var _facades: Dictionary = {}
static var _gables: Dictionary = {}
static var _roof: StandardMaterial3D


## A panel block from an EstateLayout block spec.
static func block(spec: Dictionary) -> StaticBody3D:
	var rect: Rect2 = spec.rect
	var height: float = spec.floors * FLOOR_HEIGHT
	var size := Vector3(rect.size.x, height, rect.size.y)
	var body := _static_body("Block", rect, size)
	var along_x := rect.size.x >= rect.size.y
	MeshKit.add_mesh(body, "Body", _block_mesh(spec), Vector3.ZERO)
	var concrete := Vector2(0.25, 0.25)
	_add_box(body, "Roof", Vector3(size.x + 0.3, 0.5, size.z + 0.3), Vector3(0, height, 0), &"concrete", concrete)
	var motor_offset := Vector3(-size.x / 4.0, height + 0.5, 0) if along_x else Vector3(0, height + 0.5, -size.z / 4.0)
	_add_box(body, "LiftMotor", Vector3(4, 2.5, 4), motor_offset, &"concrete", concrete)
	_add_entrances(body, size, along_x, spec.entrances)
	MeshKit.show_within(body, DETAIL_RANGE)
	return body


## The far stand-in for a block: its walls and roof as one box, no collision, no shadow.
static func impostor(spec: Dictionary) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Impostor"
	mi.mesh = _block_mesh(spec)
	var centre: Vector2 = spec.rect.get_center()
	mi.position = Vector3(centre.x, 0, centre.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	MeshKit.show_beyond(mi, DETAIL_RANGE)
	return mi


## A block's long-wall material, shared by its detail and its impostor so both light up at night.
static func facade_material(seed: int) -> StandardMaterial3D:
	if not _facades.has(seed):
		var facade := TexCache.material(&"panel_facade", seed)
		# Lit windows: the same tile layout, glowing where the mask says.
		facade.emission_texture = TexCache.texture(&"panel_facade_lit", seed)
		facade.emission = Color.WHITE
		facade.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		_facades[seed] = facade
	# Registering again is harmless and re-registers after NightLights.clear().
	NightLights.register(_facades[seed], 1.0)
	return _facades[seed]


static func gable_material(seed: int) -> StandardMaterial3D:
	if not _gables.has(seed):
		_gables[seed] = TexCache.material(&"panel_side", seed)
	return _gables[seed]


static func _block_mesh(spec: Dictionary) -> ArrayMesh:
	var rect: Rect2 = spec.rect
	var size := Vector3(rect.size.x, spec.floors * FLOOR_HEIGHT, rect.size.y)
	# One facade tile is 2 bays wide and 2 floors tall.
	var mesh := MeshKit.box(size, Vector2(1.0 / (2.0 * BAY_WIDTH), 1.0 / (2.0 * FLOOR_HEIGHT)))
	var along_x := rect.size.x >= rect.size.y
	var facade := facade_material(spec.seed)
	var gable := gable_material(spec.seed)
	mesh.surface_set_material(MeshKit.Surface.Z_FACES, facade if along_x else gable)
	mesh.surface_set_material(MeshKit.Surface.X_FACES, gable if along_x else facade)
	if _roof == null:
		_roof = TexCache.material(&"concrete", 0)
	mesh.surface_set_material(MeshKit.Surface.Y_FACES, _roof)
	return mesh


## A small building (shop, pub, herna, garage_row, boiler_house) from a building spec.
## A boiler_house spec also carries `chimney: Vector2` in layout coordinates.
static func building(spec: Dictionary) -> StaticBody3D:
	var rect: Rect2 = spec.rect
	var size := Vector3(rect.size.x, spec.height, rect.size.y)
	var body := _static_body(String(spec.kind).to_pascal_case(), rect, size)
	match spec.kind:
		&"shop", &"pub", &"herna":
			var mesh := MeshKit.box(size, Vector2(0.25, 0.25))
			_set_all(mesh, TexCache.material(&"concrete", spec.seed))
			MeshKit.add_mesh(body, "Body", mesh, Vector3.ZERO)
			_add_flat_box(body, "Windows", Vector3(size.x * 0.8, 1.6, 0.06), Vector3(0, 1.1, size.z / 2.0), GLASS_COLOR)
			_add_flat_box(body, "Door", Vector3(1.4, 2.2, 0.08), Vector3(size.x * 0.3, 0, size.z / 2.0), DOOR_COLOR)
			_add_sign(body, spec.seed, Vector3(0, size.y - 0.9, size.z / 2.0 + 0.05))
		&"garage_row":
			var mesh := MeshKit.box(size, Vector2(1.0 / 6.0, 1.0 / size.y))
			mesh.surface_set_material(MeshKit.Surface.Z_FACES, TexCache.material(&"garage_door", spec.seed))
			mesh.surface_set_material(MeshKit.Surface.X_FACES, TexCache.material(&"concrete", spec.seed))
			mesh.surface_set_material(MeshKit.Surface.Y_FACES, TexCache.material(&"concrete", spec.seed))
			MeshKit.add_mesh(body, "Body", mesh, Vector3.ZERO)
		&"boiler_house":
			var mesh := MeshKit.box(size, Vector2(0.25, 0.25))
			_set_all(mesh, TexCache.material(&"brick", spec.seed))
			MeshKit.add_mesh(body, "Body", mesh, Vector3.ZERO)
			_add_chimney(body, spec.chimney - rect.get_center())
		_:
			push_error("BuildingBuilder.building: unknown kind '%s' in %s; expected shop, pub, herna, garage_row or boiler_house" % [spec.kind, spec])
	return body


static func _static_body(name: String, rect: Rect2, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = name
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	var centre := rect.get_center()
	body.position = Vector3(centre.x, 0, centre.y)
	var shape := CollisionShape3D.new()
	shape.name = "Shape"
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3(0, size.y / 2.0, 0)
	body.add_child(shape)
	return body


static func _set_all(mesh: ArrayMesh, mat: Material) -> void:
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i, mat)


static func _add_box(parent: Node3D, name: String, size: Vector3, pos: Vector3, kind: StringName, uvpm: Vector2) -> void:
	MeshKit.add_box(parent, name, size, pos, TexCache.material(kind, 0), uvpm)


static func _add_flat_box(parent: Node3D, name: String, size: Vector3, pos: Vector3, color: Color) -> void:
	MeshKit.add_box(parent, name, size, pos, MeshKit.flat(color))


static func _add_entrances(body: Node3D, size: Vector3, along_x: bool, count: int) -> void:
	var length := size.x if along_x else size.z
	for i in count:
		var offset := -length / 2.0 + length * (i + 0.5) / count
		var face := Vector3(offset, 0, size.z / 2.0) if along_x else Vector3(size.x / 2.0, 0, offset)
		var out := Vector3(0, 0, 0.8) if along_x else Vector3(0.8, 0, 0)
		var canopy := Vector3(3.2, 0.2, 1.6) if along_x else Vector3(1.6, 0.2, 3.2)
		var door := Vector3(1.6, 2.2, 0.1) if along_x else Vector3(0.1, 2.2, 1.6)
		_add_box(body, "Canopy%d" % i, canopy, face + out + Vector3(0, 2.6, 0), &"concrete", Vector2(0.25, 0.25))
		_add_flat_box(body, "Door%d" % i, door, face, DOOR_COLOR)


static func _add_sign(body: Node3D, seed: int, pos: Vector3) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(4.8, 1.5)
	var mat := TexCache.material(&"shop_sign", seed)
	# Crop to the band of the 256 px texture that holds the lettering.
	mat.uv1_scale = Vector3(0.8, 0.25, 1)
	mat.uv1_offset = Vector3(0.1, 0.375, 0)
	mat.vertex_color_use_as_albedo = false
	mat.emission_enabled = true
	mat.emission_texture = mat.albedo_texture
	mat.emission_energy_multiplier = 0.4
	quad.material = mat
	MeshKit.add_mesh(body, "Sign", quad, pos)


static func _add_chimney(body: Node3D, local: Vector2) -> void:
	var cyl := CylinderMesh.new()
	cyl.height = CHIMNEY_HEIGHT
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.6
	cyl.radial_segments = 10
	cyl.material = TexCache.material(&"brick", 7, Vector3(3, 10, 1))
	var mi := MeshKit.add_mesh(body, "Chimney", cyl, Vector3(local.x, CHIMNEY_HEIGHT / 2.0, local.y))
	var shape := CollisionShape3D.new()
	shape.name = "ChimneyShape"
	var c := CylinderShape3D.new()
	c.height = CHIMNEY_HEIGHT
	c.radius = 1.6
	shape.shape = c
	shape.position = mi.position
	body.add_child(shape)
