class_name PropBuilder
extends RefCounted
## Street furniture and trees from boxes, cylinders and low-poly spheres.

const PAINTS: Array[Color] = [Color("b8342a"), Color("d8a72a"), Color("2f5fa8"), Color("3f8a4a")]
const METAL := Color("6a6e70")
const LAMP_CONCRETE := Color("9a978f")
const KIOSK_GREEN := Color("4a6b3f")
const LAMP_LIGHT := Color("ffd9a0")
## Street furniture fades out here; trees, kiosks and tram stops shape the skyline for longer.
const SMALL_PROP_RANGE := 120.0
const LARGE_PROP_RANGE := 300.0
const LARGE_PROPS: Array[StringName] = [&"tree", &"kiosk", &"tram_stop"]

static var _lamp_glow: StandardMaterial3D


## The street lamps' bulb material, glowing after dark.
static func lamp_glow() -> StandardMaterial3D:
	if _lamp_glow == null:
		_lamp_glow = StandardMaterial3D.new()
		_lamp_glow.albedo_color = Color("d8d4c8")
		_lamp_glow.emission = LAMP_LIGHT
	NightLights.register(_lamp_glow, 3.0)
	return _lamp_glow


static func build(prop: Dictionary) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = String(prop.kind).to_pascal_case()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.position = Vector3(prop.pos.x, 0, prop.pos.y)
	body.rotation.y = prop.rot
	match prop.kind:
		&"tree": _tree(body, prop.seed)
		&"lamp": _lamp(body)
		&"bench": _bench(body)
		&"climbing_frame": _climbing_frame(body, prop.seed)
		&"carpet_beater": _carpet_beater(body)
		&"kiosk": _kiosk(body, prop.seed)
		&"tram_stop": _tram_stop(body)
		_:
			push_error("PropBuilder.build: unknown prop kind '%s' in %s" % [prop.kind, prop])
	MeshKit.show_within(body, LARGE_PROP_RANGE if prop.kind in LARGE_PROPS else SMALL_PROP_RANGE)
	return body


static func _cylinder(body: StaticBody3D, name: String, height: float, radius: float, pos: Vector3, mat: Material, collide: bool) -> void:
	var cyl := CylinderMesh.new()
	cyl.height = height
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.radial_segments = 6
	cyl.rings = 1
	cyl.material = mat
	var centre := pos + Vector3(0, height / 2.0, 0)
	MeshKit.add_mesh(body, name, cyl, centre)
	if collide:
		var shape := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.height = height
		c.radius = maxf(radius, 0.1)
		shape.shape = c
		shape.position = centre
		body.add_child(shape)


## A solid box that is also a collider.
static func _solid(body: StaticBody3D, name: String, size: Vector3, pos: Vector3, mat: Material) -> void:
	MeshKit.add_box(body, name, size, pos, mat)
	MeshKit.add_box_shape(body, size, pos)


static func _tree(body: StaticBody3D, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var trunk := rng.randf_range(2.5, 4.0)
	_cylinder(body, "Trunk", trunk, 0.18, Vector3.ZERO, TexCache.material(&"bark", 0), true)
	var leaves := TexCache.material(&"leaves", seed % 3)
	for i in rng.randi_range(2, 3):
		var crown := SphereMesh.new()
		var r := rng.randf_range(1.4, 2.3)
		crown.radius = r
		crown.height = r * 1.7
		crown.radial_segments = 7
		crown.rings = 4
		crown.material = leaves
		var offset := Vector3(rng.randf_range(-0.8, 0.8), trunk + r * 0.6 + i * 0.9, rng.randf_range(-0.8, 0.8))
		MeshKit.add_mesh(body, "Crown%d" % i, crown, offset)


static func _lamp(body: StaticBody3D) -> void:
	_cylinder(body, "Pole", 6.0, 0.1, Vector3.ZERO, MeshKit.flat(LAMP_CONCRETE), true)
	MeshKit.add_box(body, "Arm", Vector3(0.08, 0.08, 1.4), Vector3(0, 5.9, -0.7), MeshKit.flat(METAL))
	MeshKit.add_box(body, "Head", Vector3(0.35, 0.18, 0.6), Vector3(0, 5.75, -1.3), MeshKit.flat(METAL))
	MeshKit.add_box(body, "Bulb", Vector3(0.3, 0.04, 0.5), Vector3(0, 5.72, -1.3), lamp_glow())


static func _bench(body: StaticBody3D) -> void:
	var wood := MeshKit.flat(Color("6b4a2e"))
	_solid(body, "Seat", Vector3(1.8, 0.08, 0.45), Vector3(0, 0.42, 0), wood)
	MeshKit.add_box(body, "Back", Vector3(1.8, 0.35, 0.06), Vector3(0, 0.6, -0.22), wood)
	for x: float in [-0.8, 0.8]:
		MeshKit.add_box(body, "Leg", Vector3(0.08, 0.42, 0.4), Vector3(x, 0, 0), MeshKit.flat(METAL))


## A painted pipe cube (prolézačka): colliders on the posts only, so kids' gaps stay open.
static func _climbing_frame(body: StaticBody3D, seed: int) -> void:
	var paint := MeshKit.flat(PAINTS[seed % PAINTS.size()])
	var size := Vector3(3.0, 2.0, 2.0)
	for x: float in [-size.x / 2.0, 0.0, size.x / 2.0]:
		for z: float in [-size.z / 2.0, size.z / 2.0]:
			_solid(body, "Post", Vector3(0.07, size.y, 0.07), Vector3(x, 0, z), paint)
	for y: float in [0.7, 1.4, 2.0]:
		for z: float in [-size.z / 2.0, size.z / 2.0]:
			MeshKit.add_box(body, "RailX", Vector3(size.x, 0.06, 0.06), Vector3(0, y, z), paint)
		for x: float in [-size.x / 2.0, 0.0, size.x / 2.0]:
			MeshKit.add_box(body, "RailZ", Vector3(0.06, 0.06, size.z), Vector3(x, y, 0), paint)


## Klepadlo: the frame for beating carpets that stood between every pair of blocks.
static func _carpet_beater(body: StaticBody3D) -> void:
	var metal := MeshKit.flat(METAL)
	for x: float in [-1.5, 1.5]:
		_solid(body, "Post", Vector3(0.08, 1.9, 0.08), Vector3(x, 0, 0), metal)
	MeshKit.add_box(body, "Bar", Vector3(3.1, 0.07, 0.07), Vector3(0, 1.85, 0), metal)


static func _kiosk(body: StaticBody3D, seed: int) -> void:
	var size := Vector3(3.0, 2.6, 2.4)
	_solid(body, "Body", size, Vector3.ZERO, MeshKit.flat(KIOSK_GREEN))
	MeshKit.add_box(body, "Window", Vector3(2.2, 1.0, 0.05), Vector3(0, 1.0, size.z / 2.0), MeshKit.flat(BuildingBuilder.GLASS_COLOR))
	MeshKit.add_box(body, "Roof", Vector3(3.4, 0.15, 2.8), Vector3(0, size.y, 0), MeshKit.flat(Color("3a3a3a")))
	var quad := QuadMesh.new()
	quad.size = Vector2(2.8, 0.55)
	var mat := TexCache.material(&"shop_sign", seed)
	mat.uv1_scale = Vector3(0.8, 0.25, 1)
	mat.uv1_offset = Vector3(0.1, 0.375, 0)
	quad.material = mat
	MeshKit.add_mesh(body, "Sign", quad, Vector3(0, 2.3, size.z / 2.0 + 0.04))


static func _tram_stop(body: StaticBody3D) -> void:
	var metal := MeshKit.flat(METAL)
	for x: float in [-2.0, 2.0]:
		_solid(body, "Post", Vector3(0.08, 2.4, 0.08), Vector3(x, 0, -0.6), metal)
	MeshKit.add_box(body, "Roof", Vector3(4.4, 0.1, 1.6), Vector3(0, 2.4, 0), MeshKit.flat(Color("4a4f52")))
	_solid(body, "Back", Vector3(4.0, 1.8, 0.05), Vector3(0, 0.4, -0.65), MeshKit.flat(Color("7a8a90")))
	_solid(body, "Seat", Vector3(3.0, 0.06, 0.4), Vector3(0, 0.45, -0.4), MeshKit.flat(Color("6b4a2e")))
