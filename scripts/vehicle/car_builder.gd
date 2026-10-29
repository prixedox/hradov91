class_name CarBuilder
extends RefCounted
## Builds a Car from its spec: a lofted, bevelled body and greenhouse, details and wheels.

const CLEARANCE := 0.3
const WHEEL_MOUNT_Y := 0.4
const COM_HEIGHT := 0.15
const FRICTION_SLIP := 1.2
const ROLL_INFLUENCE := 0.05
const GLASS := Color("2a3640")
const CHROME := Color("a8aaa8")
const RUBBER := Color("1c1c1c")
const HEADLIGHT := Color("f2ecd0")
const TAILLIGHT := Color("9a1c18")
const WHITE_ROOF := Color("e8e4d8")
## Per kind: how far the nose and tail drop (fraction of body height) and over what
## length, and how far the windscreen and rear window rake forward and back, in metres.
const SHAPES := {
	&"lidovka": {nose_drop = 0.3, nose_len = 0.55, tail_drop = 0.25, tail_len = 0.5, screen = 0.45, rear_screen = 0.4},
	&"hranatka": {nose_drop = 0.22, nose_len = 0.3, tail_drop = 0.12, tail_len = 0.2, screen = 0.5, rear_screen = 0.12},
	&"dvoutaktka": {nose_drop = 0.35, nose_len = 0.6, tail_drop = 0.3, tail_len = 0.45, screen = 0.4, rear_screen = 0.3},
}
const ARCH := Color("121212")

static var _head_glow: StandardMaterial3D
static var _tail_glow: StandardMaterial3D


## Headlight and taillight materials, lit after dark.
static func head_glow() -> StandardMaterial3D:
	if _head_glow == null:
		_head_glow = StandardMaterial3D.new()
		_head_glow.albedo_color = HEADLIGHT
		_head_glow.emission = HEADLIGHT
	NightLights.register(_head_glow, 2.5)
	return _head_glow


static func tail_glow() -> StandardMaterial3D:
	if _tail_glow == null:
		_tail_glow = StandardMaterial3D.new()
		_tail_glow.albedo_color = TAILLIGHT
		_tail_glow.emission = Color("ff2a1a")
	NightLights.register(_tail_glow, 1.5)
	return _tail_glow


## The car for `kind` with paint chosen by `seed`, or null after a CarSpecs error.
static func build(kind: StringName, seed: int) -> Car:
	var spec := CarSpecs.get_spec(kind)
	if spec.is_empty():
		return null
	var err := CarSpecs.validate(spec)
	if err != "":
		push_error("CarBuilder.build: %s" % err)
		return null
	var car := Car.new()
	car.name = spec.name
	car.kind = kind
	car.spec = spec
	car.mass = spec.mass
	car.collision_layer = Layers.VEHICLES
	car.collision_mask = Layers.WORLD | Layers.BODIES | Layers.VEHICLES
	car.continuous_cd = true
	car.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	var body: Vector3 = spec.body
	# Below the wheel mounts so hard cornering slides the car instead of rolling it.
	car.center_of_mass = Vector3(0, COM_HEIGHT, 0)
	_add_body(car, spec, seed)
	_add_details(car, spec)
	_add_wheels(car, spec)
	_add_smoke(car, spec)
	return car


## A police Lidovka: white-and-green livery, a blue light bar, meta "police".
static func build_police(seed: int) -> Car:
	var car := build(&"lidovka", seed)
	car.name = "Police"
	car.set_meta("police", true)
	var body: Vector3 = car.spec.body
	var paint := TexCache.material(&"police_paint", 0)
	car.body_mesh.material_override = paint
	(car.get_node("Cabin") as MeshInstance3D).set_surface_override_material(1, paint)
	var top: float = CLEARANCE + body.y + car.spec.cabin.y + 0.06
	MeshKit.add_box(car, "LightBar", Vector3(1.0, 0.1, 0.22), Vector3(0, top, car.spec.cabin_offset), MeshKit.flat(Color("202224")))
	for side: float in [-1.0, 1.0]:
		var light := MeshKit.add_box(car, "Light", Vector3(0.36, 0.12, 0.2), Vector3(side * 0.28, top + 0.1, car.spec.cabin_offset), WeaponMeshes.emissive(Color("3a6aff")))
		light.visible = false
		car.lights.append(light)
	return car


static func _add_body(car: Car, spec: Dictionary, seed: int) -> void:
	var body: Vector3 = spec.body
	var cabin: Vector3 = spec.cabin
	var shape: Dictionary = SHAPES[car.kind]
	var paint := TexCache.material(&"car_paint", seed)
	paint.roughness = 0.35
	paint.metallic_specular = 0.7
	car.body_mesh = MeshKit.add_mesh(car, "Body", _body_mesh(body, shape, paint), Vector3(0, CLEARANCE, 0))
	var cabin_pos := Vector3(0, CLEARANCE + body.y, spec.cabin_offset)
	var roof_mat: Material = MeshKit.flat(WHITE_ROOF) if car.kind == &"dvoutaktka" else paint
	MeshKit.add_mesh(car, "Cabin", _cabin_mesh(cabin, shape, _glass(), roof_mat), cabin_pos)
	# Collision rides higher than the paint so kerbs and the tram bed pass under it.
	MeshKit.add_box_shape(car, Vector3(body.x, body.y - 0.05, body.z), Vector3(0, CLEARANCE + 0.05, 0))
	MeshKit.add_box_shape(car, cabin, cabin_pos)


static var _glass_mat: StandardMaterial3D


## Dark, glossy glass that picks up the sky.
static func _glass() -> StandardMaterial3D:
	if _glass_mat == null:
		_glass_mat = StandardMaterial3D.new()
		_glass_mat.albedo_color = GLASS
		_glass_mat.roughness = 0.08
		_glass_mat.metallic = 0.5
	return _glass_mat


## The lower body, lofted through cross-sections from nose to tail. Each section is
## an octagon: tucked-in sills, straight flanks, bevelled shoulders. Local y = 0 is the sill.
static func _body_mesh(body: Vector3, shape: Dictionary, paint: Material) -> ArrayMesh:
	var half_l := body.z / 2.0
	# [z, width fraction, top height fraction]
	var stations := [
		[-half_l, 0.9, 1.0 - shape.nose_drop],
		[-half_l + shape.nose_len * 0.35, 0.97, 1.0 - shape.nose_drop * 0.35],
		[-half_l + shape.nose_len, 1.0, 1.0],
		[half_l - shape.tail_len, 1.0, 1.0],
		[half_l - shape.tail_len * 0.35, 0.97, 1.0 - shape.tail_drop * 0.35],
		[half_l, 0.92, 1.0 - shape.tail_drop],
	]
	var sections: Array = []
	for st: Array in stations:
		var w: float = body.x / 2.0 * st[1]
		var h: float = body.y * st[2]
		sections.append([st[0], [
			Vector2(-w * 0.9, h), Vector2(w * 0.9, h), Vector2(w, h - minf(0.12, h * 0.25)), Vector2(w, 0.18),
			Vector2(w * 0.92, 0.0), Vector2(-w * 0.92, 0.0), Vector2(-w, 0.18), Vector2(-w, h - minf(0.12, h * 0.25)),
		]])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	_loft(st, sections, body, func(_span: int, _edge: int) -> bool: return false, st)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, paint)
	return mesh


## The greenhouse on the body's top, centred on its own origin: raked glass screens
## and side windows, with the roof and the pillars between the windows in `roof`.
static func _cabin_mesh(cabin: Vector3, shape: Dictionary, glass: Material, roof: Material) -> ArrayMesh:
	var half_l := cabin.z / 2.0
	var bw := cabin.x / 2.0
	var tw := bw * 0.86
	var pillar := 0.07
	var sections: Array = []
	for st: Array in [
		[-half_l - shape.screen, 0.02, 0.98], [-half_l + 0.08, cabin.y, 1.0], [-half_l + 0.08 + pillar, cabin.y, 1.0],
		[-pillar, cabin.y, 1.0], [pillar, cabin.y, 1.0],
		[half_l - 0.08 - pillar * 2.0, cabin.y, 1.0], [half_l - 0.08, cabin.y, 1.0], [half_l + shape.rear_screen, 0.02, 0.98],
	]:
		var h: float = st[1]
		var k: float = st[2]
		var top := lerpf(bw, tw, h / cabin.y) * k
		sections.append([st[0], [Vector2(-top, h), Vector2(top, h), Vector2(bw * k, 0.0), Vector2(-bw * k, 0.0)]])
	var last := sections.size() - 2
	var glass_st := SurfaceTool.new()
	glass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	glass_st.set_smooth_group(-1)
	var roof_st := SurfaceTool.new()
	roof_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	roof_st.set_smooth_group(-1)
	# Edge 0 runs along the top; edges 1 and 3 are the flanks. Spans 0 and `last` are the
	# screens, 2 and 4 the side windows; the flanks of every other span are pillars.
	var painted := func(span: int, edge: int) -> bool:
		if edge == 0:
			return span != 0 and span != last
		return not span in [2, 4]
	_loft(glass_st, sections, cabin, painted, roof_st)
	glass_st.generate_normals()
	roof_st.generate_normals()
	var mesh := glass_st.commit()
	mesh.surface_set_material(0, glass)
	roof_st.commit(mesh)
	mesh.surface_set_material(1, roof)
	return mesh


## Joins consecutive cross-sections (front to back, each a clockwise-from-the-front
## polygon at its z) and caps both ends. Faces where `to_other(span, edge)` is true go
## to `other`; span i joins sections i and i + 1.
## UVs run along the length and down from the top, so the paint's dirty band sits low.
static func _loft(st: SurfaceTool, sections: Array, size: Vector3, to_other: Callable, other: SurfaceTool) -> void:
	var uv := func(p: Vector3) -> Vector2: return Vector2(p.z / size.z + 0.5, 1.0 - p.y / size.y)
	var tri := func(target: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
		for p: Vector3 in [a, b, c]:
			target.set_color(Color.WHITE)
			target.set_uv(uv.call(p))
			target.add_vertex(p)
	for i in sections.size() - 1:
		var za: float = sections[i][0]
		var zb: float = sections[i + 1][0]
		var pa: Array = sections[i][1]
		var pb: Array = sections[i + 1][1]
		for e in pa.size():
			var n := (e + 1) % pa.size()
			var a0 := Vector3(pa[e].x, pa[e].y, za)
			var a1 := Vector3(pa[n].x, pa[n].y, za)
			var b0 := Vector3(pb[e].x, pb[e].y, zb)
			var b1 := Vector3(pb[n].x, pb[n].y, zb)
			var target: SurfaceTool = other if to_other.call(i, e) else st
			tri.call(target, a0, b1, b0)
			tri.call(target, a0, a1, b1)
	for end: int in [0, sections.size() - 1]:
		var poly: Array = sections[end][1]
		var z: float = sections[end][0]
		for k in range(1, poly.size() - 1):
			var a := Vector3(poly[0].x, poly[0].y, z)
			var b := Vector3(poly[k].x, poly[k].y, z)
			var c := Vector3(poly[k + 1].x, poly[k + 1].y, z)
			if end == 0:
				tri.call(st, a, c, b)
			else:
				tri.call(st, a, b, c)


static func _add_details(car: Car, spec: Dictionary) -> void:
	var body: Vector3 = spec.body
	var front := -body.z / 2.0
	var rear := body.z / 2.0
	var y := CLEARANCE + 0.15
	MeshKit.add_box(car, "FrontBumper", Vector3(body.x + 0.04, 0.12, 0.1), Vector3(0, y, front - 0.03), MeshKit.flat(CHROME))
	MeshKit.add_box(car, "RearBumper", Vector3(body.x + 0.04, 0.12, 0.1), Vector3(0, y, rear + 0.03), MeshKit.flat(CHROME))
	var lamp := Vector3(0.3, 0.16, 0.04) if car.kind == &"hranatka" else Vector3(0.22, 0.14, 0.04)
	for side: float in [-1.0, 1.0]:
		var x := side * (body.x / 2.0 - 0.25)
		MeshKit.add_box(car, "Headlight", lamp, Vector3(x, CLEARANCE + body.y - 0.32, front - 0.02), head_glow())
		MeshKit.add_box(car, "Taillight", Vector3(0.24, 0.1, 0.04), Vector3(x, CLEARANCE + body.y - 0.28, rear + 0.02), tail_glow())
	if car.kind == &"hranatka":
		MeshKit.add_box(car, "Grille", Vector3(body.x - 0.8, 0.14, 0.04), Vector3(0, CLEARANCE + body.y - 0.32, front - 0.02), MeshKit.flat(RUBBER))
	if car.kind == &"lidovka":
		# Engine louvres on the rear deck.
		for i in 4:
			MeshKit.add_box(car, "Louvre%d" % i, Vector3(body.x - 0.5, 0.02, 0.06), Vector3(0, CLEARANCE + body.y, rear - 0.25 - i * 0.14), MeshKit.flat(RUBBER))


static func _add_wheels(car: Car, spec: Dictionary) -> void:
	var tyre := CylinderMesh.new()
	tyre.top_radius = 0.3
	tyre.bottom_radius = 0.3
	tyre.height = 0.2
	tyre.radial_segments = 16
	tyre.rings = 1
	tyre.material = MeshKit.flat(RUBBER)
	var hubcap := CylinderMesh.new()
	hubcap.top_radius = 0.17
	hubcap.bottom_radius = 0.19
	hubcap.height = 0.02
	hubcap.radial_segments = 12
	hubcap.rings = 1
	hubcap.material = MeshKit.flat(CHROME)
	var arch := CylinderMesh.new()
	arch.top_radius = 0.38
	arch.bottom_radius = 0.38
	arch.height = 0.01
	arch.radial_segments = 16
	arch.rings = 1
	arch.material = MeshKit.flat(ARCH)
	var rear_drive: bool = spec.drive == &"rear"
	for z_sign: float in [-1.0, 1.0]:
		for x_sign: float in [-1.0, 1.0]:
			var front := z_sign < 0.0
			var w := VehicleWheel3D.new()
			w.name = "%s%s" % ["Front" if front else "Rear", "Left" if x_sign < 0.0 else "Right"]
			w.position = Vector3(x_sign * spec.track / 2.0, WHEEL_MOUNT_Y, z_sign * spec.wheelbase / 2.0)
			w.use_as_steering = front
			w.use_as_traction = front != rear_drive
			w.wheel_radius = 0.3
			w.wheel_rest_length = 0.15
			w.suspension_travel = 0.2
			w.suspension_stiffness = 40.0
			w.suspension_max_force = 12000.0
			w.damping_compression = 1.5
			w.damping_relaxation = 2.5
			w.wheel_friction_slip = FRICTION_SLIP
			w.wheel_roll_influence = ROLL_INFLUENCE
			var mi := MeshInstance3D.new()
			mi.name = "Tyre"
			mi.mesh = tyre
			mi.rotation.z = PI / 2.0
			w.add_child(mi)
			var cap := MeshInstance3D.new()
			cap.name = "Hubcap"
			cap.mesh = hubcap
			cap.rotation.z = -x_sign * PI / 2.0
			cap.position.x = x_sign * 0.1
			w.add_child(cap)
			# The shadowed wheel well, painted on the flank just outside the paint.
			var well := MeshInstance3D.new()
			well.name = "Arch"
			well.mesh = arch
			well.rotation.z = PI / 2.0
			well.position = Vector3(x_sign * (spec.body.x / 2.0 + 0.004), WHEEL_MOUNT_Y - 0.08, w.position.z)
			car.add_child(well)
			car.add_child(w)
			car.wheels.append(w)


static func _add_smoke(car: Car, spec: Dictionary) -> void:
	var body: Vector3 = spec.body
	var smoke := CPUParticles3D.new()
	smoke.name = "Smoke"
	smoke.emitting = false
	smoke.amount = 24
	smoke.lifetime = 1.6
	smoke.direction = Vector3.UP
	smoke.spread = 20.0
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 2.0
	smoke.gravity = Vector3(0, 0.6, 0)
	smoke.scale_amount_min = 0.4
	smoke.scale_amount_max = 0.9
	smoke.color = spec.smoke_tint
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.7))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	smoke.color_ramp = fade
	var puff := SphereMesh.new()
	puff.radius = 0.25
	puff.height = 0.5
	puff.radial_segments = 6
	puff.rings = 3
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = mat
	smoke.mesh = puff
	var engine_z: float = body.z / 2.0 - 0.6 if spec.drive == &"rear" else -body.z / 2.0 + 0.6
	smoke.position = Vector3(0, CLEARANCE + body.y + 0.1, engine_z)
	car.add_child(smoke)
	car.smoke = smoke
