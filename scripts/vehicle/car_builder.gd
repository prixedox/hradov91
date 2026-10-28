class_name CarBuilder
extends RefCounted
## Builds a Car from its spec: a painted box body, glass cabin, details and wheels.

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
	var paint := TexCache.material(&"car_paint", seed)
	car.body_mesh = MeshKit.add_box(car, "Body", body, Vector3(0, CLEARANCE, 0), paint, Vector2(1.0 / body.z, 1.0 / body.y))
	var cabin_pos := Vector3(0, CLEARANCE + body.y, spec.cabin_offset)
	MeshKit.add_box(car, "Cabin", cabin, cabin_pos, MeshKit.flat(GLASS))
	var roof_mat: Material = MeshKit.flat(WHITE_ROOF) if car.kind == &"dvoutaktka" else paint
	MeshKit.add_box(car, "Roof", Vector3(cabin.x + 0.02, 0.06, cabin.z + 0.02), cabin_pos + Vector3(0, cabin.y, 0), roof_mat)
	# Collision rides higher than the paint so kerbs and the tram bed pass under it.
	MeshKit.add_box_shape(car, Vector3(body.x, body.y - 0.05, body.z), Vector3(0, CLEARANCE + 0.05, 0))
	MeshKit.add_box_shape(car, cabin, cabin_pos)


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
	tyre.radial_segments = 10
	tyre.rings = 1
	tyre.material = MeshKit.flat(RUBBER)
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
