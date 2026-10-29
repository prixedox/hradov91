class_name PropBuilder
extends RefCounted
## Street furniture from boxes and cylinders; trees from tapered limbs and leaf cards.

const PAINTS: Array[Color] = [Color("b8342a"), Color("d8a72a"), Color("2f5fa8"), Color("3f8a4a")]
const METAL := Color("6a6e70")
const LAMP_CONCRETE := Color("9a978f")
const KIOSK_GREEN := Color("4a6b3f")
const LAMP_LIGHT := Color("ffd9a0")
## Street furniture fades out here; trees, kiosks and tram stops shape the skyline for longer.
const SMALL_PROP_RANGE := 120.0
const LARGE_PROP_RANGE := 300.0
const LARGE_PROPS: Array[StringName] = [&"tree", &"kiosk", &"tram_stop"]
const TRUNK_RADIUS := 0.22
const CROWN_CLUSTERS := 12

static var _lamp_glow: StandardMaterial3D
## "kind:look" -> merged mesh. Merging reads meshes back from the GPU (tens of ms a prop
## while streaming), so each look is merged once and shared.
static var _merged: Dictionary = {}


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
		&"climbing_frame": _climbing_frame(body, _look(prop))
		&"carpet_beater": _carpet_beater(body)
		&"kiosk": _kiosk(body, _look(prop))
		&"tram_stop": _tram_stop(body)
		_:
			push_error("PropBuilder.build: unknown prop kind '%s' in %s" % [prop.kind, prop])
	if prop.kind != &"tree":
		var key := "%s:%d" % [prop.kind, _look(prop)]
		if _merged.has(key):
			MeshKit.replace_children(body, _merged[key])
		else:
			_merged[key] = MeshKit.merge_children(body).mesh
	MeshKit.show_within(body, LARGE_PROP_RANGE if prop.kind in LARGE_PROPS else SMALL_PROP_RANGE)
	return body


## Which of a kind's looks `prop` gets; props with the same kind and look are identical.
static func _look(prop: Dictionary) -> int:
	match prop.kind:
		&"climbing_frame": return prop.seed % PAINTS.size()
		&"kiosk": return posmod(prop.seed, BuildingBuilder.TEXTURE_VARIANTS)
	return 0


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


## Tapered trunk and branches, crowned with clusters of crossed leaf cards
## that fill an upright ellipsoid.
static func _tree(body: StaticBody3D, seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var trunk := rng.randf_range(2.4, 3.2)
	var radius := rng.randf_range(2.0, 2.8)
	var half_height := radius * rng.randf_range(0.55, 0.75)
	var centre := Vector3(rng.randf_range(-0.3, 0.3), trunk + half_height, rng.randf_range(-0.3, 0.3))
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	_limb(wood, Vector3.ZERO, centre + Vector3(0, half_height * 0.6, 0), TRUNK_RADIUS, 0.06)
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in CROWN_CLUSTERS:
		var half := rng.randf_range(1.0, 1.3)
		# Golden-angle spiral spreads the clusters evenly around the crown.
		var y := 1.0 - 2.0 * (i + 0.5) / CROWN_CLUSTERS
		var around := Vector3.RIGHT.rotated(Vector3.UP, i * 2.4 + rng.randf_range(-0.3, 0.3)) * sqrt(1.0 - y * y)
		var dir := around + Vector3(0, y, 0)
		var at := centre + Vector3(dir.x * radius, dir.y * half_height, dir.z * radius) * rng.randf_range(0.55, 0.75)
		at.y = maxf(at.y, trunk + half * 0.6)
		if at.y < centre.y:
			_limb(wood, Vector3(0, trunk * rng.randf_range(0.85, 1.0), 0), at, 0.08, 0.03)
		_cards(leaves, at, half, rng.randf() * PI, dir.normalized().lerp(Vector3.UP, 0.3).normalized(), trunk, centre.y + half_height + 1.3)
	wood.generate_normals()
	var trunk_mesh := wood.commit()
	trunk_mesh.surface_set_material(0, _bark())
	MeshKit.add_mesh(body, "Trunk", trunk_mesh, Vector3.ZERO)
	var crown := leaves.commit()
	crown.surface_set_material(0, _leaf_material(seed % 3))
	MeshKit.add_mesh(body, "Crown", crown, Vector3.ZERO)
	var shape := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.height = trunk
	c.radius = TRUNK_RADIUS
	shape.shape = c
	shape.position = Vector3(0, trunk / 2.0, 0)
	body.add_child(shape)


## A tapered six-sided tube from `a` to `b`, UVs in metres.
static func _limb(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	var axis := (b - a).normalized()
	var side := axis.cross(Vector3.FORWARD if absf(axis.y) > 0.9 else Vector3.UP).normalized()
	var length := a.distance_to(b)
	var sides := 6
	for i in sides:
		var quad := []
		for corner: Array in [[i, 0.0], [i + 1, 0.0], [i + 1, 1.0], [i, 1.0]]:
			var around := side.rotated(axis, TAU * corner[0] / sides)
			var t: float = corner[1]
			quad.append([a.lerp(b, t) + around * lerpf(ra, rb, t), Vector2(float(corner[0]) / sides, t * length)])
		for k: int in [0, 2, 1, 0, 3, 2]:
			st.set_uv(quad[k][1])
			st.add_vertex(quad[k][0])


## Three cards crossed through `at`: two upright, one lying flat. They share
## `normal`, pointing out of the crown, so the crown shades as one rounded mass
## and the seams where the cards cross don't show.
static func _cards(st: SurfaceTool, at: Vector3, half: float, yaw: float, normal: Vector3, low: float, high: float) -> void:
	var planes := [
		[Vector3.RIGHT.rotated(Vector3.UP, yaw), Vector3.UP],
		[Vector3.BACK.rotated(Vector3.UP, yaw), Vector3.UP],
		[Vector3.RIGHT.rotated(Vector3.UP, yaw + 0.8), Vector3.BACK.rotated(Vector3.UP, yaw + 0.8).rotated(Vector3.RIGHT.rotated(Vector3.UP, yaw + 0.8), 0.3)],
	]
	for plane: Array in planes:
		var u: Vector3 = plane[0] * half
		var v: Vector3 = plane[1] * half
		var corners := [at - u + v, at + u + v, at + u - v, at - u - v]
		var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			var p: Vector3 = corners[k]
			# Darker low in the crown, where the leaves shade each other.
			var shade := lerpf(0.65, 1.0, clampf((p.y - low) / (high - low), 0.0, 1.0))
			st.set_color(Color(shade, shade, shade))
			st.set_normal(normal)
			st.set_uv(uvs[k])
			st.add_vertex(p)


static var _leaf_cache: Dictionary = {}
static var _bark_material: StandardMaterial3D


static func _leaf_material(variant: int) -> StandardMaterial3D:
	if not _leaf_cache.has(variant):
		var mat := TexCache.material(&"leaves", variant)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.4
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 1.0
		_leaf_cache[variant] = mat
	return _leaf_cache[variant]


static func _bark() -> StandardMaterial3D:
	if _bark_material == null:
		_bark_material = TexCache.material(&"bark", 0)
		_bark_material.vertex_color_use_as_albedo = false
	return _bark_material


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
static func _climbing_frame(body: StaticBody3D, look: int) -> void:
	var paint := MeshKit.flat(PAINTS[look])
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


static func _kiosk(body: StaticBody3D, look: int) -> void:
	var size := Vector3(3.0, 2.6, 2.4)
	_solid(body, "Body", size, Vector3.ZERO, MeshKit.flat(KIOSK_GREEN))
	MeshKit.add_box(body, "Window", Vector3(2.2, 1.0, 0.05), Vector3(0, 1.0, size.z / 2.0), MeshKit.flat(BuildingBuilder.GLASS_COLOR))
	MeshKit.add_box(body, "Roof", Vector3(3.4, 0.15, 2.8), Vector3(0, size.y, 0), MeshKit.flat(Color("3a3a3a")))
	var quad := QuadMesh.new()
	quad.size = Vector2(2.8, 0.55)
	var mat := TexCache.material(&"shop_sign", look)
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
