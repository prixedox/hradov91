class_name BuildingBuilder
extends RefCounted
## Panel blocks and the estate's small buildings, built from boxes.

const FLOOR_HEIGHT := 2.8
const BAY_WIDTH := 3.6
const CHIMNEY_HEIGHT := 40.0
const DOOR_COLOR := Color("3a2e25")
const GLASS_COLOR := Color("1a2026")


## A panel block from an EstateLayout block spec.
static func block(spec: Dictionary) -> StaticBody3D:
	var rect: Rect2 = spec.rect
	var height: float = spec.floors * FLOOR_HEIGHT
	var size := Vector3(rect.size.x, height, rect.size.y)
	var body := _static_body("Block", rect, size)
	# One facade tile is 2 bays wide and 2 floors tall.
	var mesh := MeshKit.box(size, Vector2(1.0 / (2.0 * BAY_WIDTH), 1.0 / (2.0 * FLOOR_HEIGHT)))
	var along_x := rect.size.x >= rect.size.y
	var facade := TexCache.material(&"panel_facade", spec.seed)
	var gable := TexCache.material(&"panel_side", spec.seed)
	mesh.surface_set_material(MeshKit.Surface.Z_FACES, facade if along_x else gable)
	mesh.surface_set_material(MeshKit.Surface.X_FACES, gable if along_x else facade)
	mesh.surface_set_material(MeshKit.Surface.Y_FACES, TexCache.material(&"concrete", 0))
	_add_mesh(body, "Body", mesh, Vector3.ZERO)
	var concrete := Vector2(0.25, 0.25)
	_add_box(body, "Roof", Vector3(size.x + 0.3, 0.5, size.z + 0.3), Vector3(0, height, 0), &"concrete", concrete)
	var motor_offset := Vector3(-size.x / 4.0, height + 0.5, 0) if along_x else Vector3(0, height + 0.5, -size.z / 4.0)
	_add_box(body, "LiftMotor", Vector3(4, 2.5, 4), motor_offset, &"concrete", concrete)
	_add_entrances(body, size, along_x, spec.entrances)
	return body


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
			_add_mesh(body, "Body", mesh, Vector3.ZERO)
			_add_flat_box(body, "Windows", Vector3(size.x * 0.8, 1.6, 0.06), Vector3(0, 1.1, size.z / 2.0), GLASS_COLOR)
			_add_flat_box(body, "Door", Vector3(1.4, 2.2, 0.08), Vector3(size.x * 0.3, 0, size.z / 2.0), DOOR_COLOR)
			_add_sign(body, spec.seed, Vector3(0, size.y - 0.9, size.z / 2.0 + 0.05))
		&"garage_row":
			var mesh := MeshKit.box(size, Vector2(1.0 / 6.0, 1.0 / size.y))
			mesh.surface_set_material(MeshKit.Surface.Z_FACES, TexCache.material(&"garage_door", spec.seed))
			mesh.surface_set_material(MeshKit.Surface.X_FACES, TexCache.material(&"concrete", spec.seed))
			mesh.surface_set_material(MeshKit.Surface.Y_FACES, TexCache.material(&"concrete", spec.seed))
			_add_mesh(body, "Body", mesh, Vector3.ZERO)
		&"boiler_house":
			var mesh := MeshKit.box(size, Vector2(0.25, 0.25))
			_set_all(mesh, TexCache.material(&"brick", spec.seed))
			_add_mesh(body, "Body", mesh, Vector3.ZERO)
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


static func _add_mesh(parent: Node3D, name: String, mesh: Mesh, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _set_all(mesh: ArrayMesh, mat: Material) -> void:
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i, mat)


static func _add_box(parent: Node3D, name: String, size: Vector3, pos: Vector3, kind: StringName, uvpm: Vector2) -> void:
	var mesh := MeshKit.box(size, uvpm, false)
	_set_all(mesh, TexCache.material(kind, 0))
	_add_mesh(parent, name, mesh, pos)


static func _add_flat_box(parent: Node3D, name: String, size: Vector3, pos: Vector3, color: Color) -> void:
	var mesh := MeshKit.box(size, Vector2.ONE, false)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.4
	_set_all(mesh, mat)
	_add_mesh(parent, name, mesh, pos)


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
	_add_mesh(body, "Sign", quad, pos)


static func _add_chimney(body: Node3D, local: Vector2) -> void:
	var cyl := CylinderMesh.new()
	cyl.height = CHIMNEY_HEIGHT
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.6
	cyl.radial_segments = 10
	cyl.material = TexCache.material(&"brick", 7, Vector3(3, 10, 1))
	var mi := _add_mesh(body, "Chimney", cyl, Vector3(local.x, CHIMNEY_HEIGHT / 2.0, local.y))
	var shape := CollisionShape3D.new()
	shape.name = "ChimneyShape"
	var c := CylinderShape3D.new()
	c.height = CHIMNEY_HEIGHT
	c.radius = 1.6
	shape.shape = c
	shape.position = mi.position
	body.add_child(shape)
